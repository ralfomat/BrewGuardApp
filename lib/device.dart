import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

typedef Json = Map<String, dynamic>;

class Failure implements Exception {
  final String code;
  const Failure(this.code);
}

class Device {
  static const hotspotHost = '192.168.4.1';
  final String host, pin, token, name;
  final int price;
  const Device(this.host, this.pin, this.token, this.name, [this.price = 0]);

  factory Device.pair(String host, String pin) {
    final clean = pin.replaceAll(RegExp(r'[:\s]'), '').toLowerCase();
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(clean) || host.trim().isEmpty) {
      throw const Failure('identity');
    }
    final rng = Random.secure();
    final token = List.generate(
      32,
      (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ).join();
    return Device(host.trim(), clean, token, 'BrewGuard');
  }

  Device copy({String? host, String? name, int? price}) => Device(
    host ?? this.host,
    pin,
    token,
    name ?? this.name,
    price ?? this.price,
  );
  Json toJson() => {
    'host': host,
    'pin': pin,
    'token': token,
    'name': name,
    'price': price,
  };
  factory Device.fromJson(Json j) =>
      Device(j['host'], j['pin'], j['token'], j['name'], j['price']);
}

class Tag {
  final String id, name, role;
  final int count;
  Tag(Json j)
    : id = j['id'],
      name = j['name'],
      role = j['role'],
      count = j['count'];
  String get label => name.isEmpty ? 'RFID $id' : name;
}

class Snapshot {
  final Json info;
  final List<Tag> tags;
  final String revision;
  final DateTime synced = DateTime.now();
  Snapshot(this.info, this.tags, this.revision);
  int get total => info['total'];
  List<Tag> sorted(String query, bool alphabetic) {
    final q = query.toLowerCase().trim();
    final list = tags
        .where((u) => u.id.contains(q) || u.label.toLowerCase().contains(q))
        .toList();
    list.sort((a, b) {
      final rank = alphabetic ? 0 : b.count.compareTo(a.count);
      return rank != 0
          ? rank
          : a.label.toLowerCase().compareTo(b.label.toLowerCase());
    });
    return list;
  }
}

abstract interface class Transport {
  Future<Json> send(Device device, Json body);
}

class Repository {
  final Transport transport;
  Repository(this.transport);

  Future<Json> request(Device d, String op, [Json args = const {}]) async {
    final reply = await transport.send(d, {
      ...args,
      'op': op,
      'token': d.token,
      'v': 1,
    });
    if (reply['v'] != 1) {
      throw const Failure('version');
    }
    if (reply['ok'] != true) {
      throw Failure(reply['error'] ?? 'invalid');
    }
    if (reply['rev'] is! String || reply['data'] is! Json) {
      throw const Failure('invalid');
    }
    return reply;
  }

  Future<Snapshot> read(Device d, {Snapshot? previous}) async {
    final r = await request(d, 'status');
    final Json info = r['data'];
    final int count = info['count'];
    final String rev = r['rev'];
    if (count < 0 || count > 4096) {
      throw const Failure('capacity');
    }
    if (previous?.revision == rev) {
      return Snapshot(info, previous!.tags, rev);
    }
    final tags = <Tag>[];
    while (tags.length < count) {
      final page = await request(d, 'users', {
        'offset': tags.length,
        'rev': rev,
      });
      final List rows = page['data']['items'];
      if (page['rev'] != rev || rows.isEmpty || rows.length > 8) {
        throw const Failure('invalid');
      }
      tags.addAll(rows.map((j) => Tag(j)));
    }
    if (tags.length != count ||
        tags.map((u) => u.id).toSet().length != count ||
        tags.fold<int>(0, (n, u) => n + u.count) != info['total']) {
      throw const Failure('invalid');
    }
    return Snapshot(info, tags, rev);
  }

  Future<void> upload(
    Device d,
    String revision,
    Uint8List bytes,
    void Function(double) progress,
  ) async {
    if (bytes.isEmpty || bytes.length > 65536) {
      throw const Failure('invalid');
    }
    final hash = sha256.convert(bytes).toString();
    var rev = revision;
    for (int at = 0; at < bytes.length; at += 768) {
      final end = min(bytes.length, at + 768);
      final reply = await request(d, 'upload', {
        'rev': rev,
        'digest': hash,
        'offset': at,
        'confirm': true,
        'chunk': base64Encode(bytes.sublist(at, end)),
      });
      if (reply['data']['installed'] != (end == bytes.length)) {
        throw const Failure('approval');
      }
      rev = reply['rev'];
      progress(end / bytes.length);
    }
  }
}
