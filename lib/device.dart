import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';

part 'firmware_package.dart';

typedef Json = Map<String, dynamic>;

class Failure implements Exception {
  final String code;
  const Failure(this.code);
}

class Device {
  static const hotspotHost = '192.168.4.1';
  // Only accept the fixed AP profile. Labels cannot supply arbitrary URLs.
  static String? readLabel(String value) =>
      RegExp(r'^BREWGUARD:1:([0-9A-F]{64})$')
          .firstMatch(value)
          ?.group(1)
          ?.toLowerCase();
  static String ssid(String pin) =>
      'BrewGuard-${pin.substring(0, 6).toUpperCase()}';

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
  Json toJson() => {'id': id, 'name': name, 'role': role, 'count': count};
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

/// Optional batch transport for the one authenticated package transfer.
abstract interface class PackageTransport implements Transport {
  Future<void> withPackageChannel(
    Device device,
    Future<void> Function(Transport channel) transfer,
  );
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
    final phones = info['phones'];
    if (phones != null) {
      if (phones is! List ||
          phones.length > 8 ||
          phones.any(
            (p) =>
                p is! Json ||
                p['id'] is! String ||
                !RegExp(r'^[0-9a-f]{24}$').hasMatch(p['id']) ||
                p['name'] is! String ||
                p['current'] is! bool,
          ) ||
          phones.where((p) => p['current'] == true).length != 1 ||
          phones.map((p) => p['id']).toSet().length != phones.length) {
        throw const Failure('invalid');
      }
    }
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

  Future<Snapshot> restore(
    Device d,
    String revision,
    int seconds,
    List<Tag> tags,
    void Function(double) progress,
  ) async {
    final start = await request(d, 'restoreStart', {
      'rev': revision,
      'seconds': seconds,
      'count': tags.length,
    });
    String rev = start['rev'];
    try {
      for (var i = 0; i < tags.length; i++) {
        final response = await request(d, 'restoreRow', {
          'rev': rev,
          'offset': i,
          ...tags[i].toJson(),
        });
        rev = response['rev'];
        progress((i + 1) / (tags.length + 1));
      }
    } catch (_) {
      try {
        await request(d, 'restoreCancel', {'rev': rev});
      } catch (_) {
        // A lost response can invalidate rev. The Pico expires staging itself.
      }
      rethrow;
    }
    // Never replay commit after an ambiguous response.
    await request(d, 'restoreCommit', {'rev': rev, 'confirm': true});
    final after = await read(d);
    final rows = {for (final u in after.tags) u.id: u};
    if (after.info['seconds'] != seconds ||
        rows.length != tags.length ||
        !tags.every(
          (u) =>
              rows[u.id]?.name == u.name &&
              rows[u.id]?.role == u.role &&
              rows[u.id]?.count == u.count,
        )) {
      throw const Failure('conflict');
    }
    progress(1);
    return after;
  }

  Future<void> upload(
    Device d,
    String revision,
    FirmwarePackage package,
    void Function(double) progress,
  ) async {
    final connection = transport;
    if (connection is PackageTransport) {
      return connection.withPackageChannel(
        d,
        (channel) =>
            Repository(channel)._transfer(d, revision, package, progress),
      );
    }
    await _transfer(d, revision, package, progress);
  }

  Future<void> _transfer(
    Device d,
    String revision,
    FirmwarePackage package,
    void Function(double) progress,
  ) async {
    final bytes = package.bytes;
    var rev = revision;
    var at = 0;
    try {
      while (at < bytes.length) {
        final end = min(bytes.length, at + FirmwarePackage.chunkSize);
        final reply = await request(d, 'package', {
          'rev': rev,
          'digest': package.digest,
          'offset': at,
          'size': bytes.length,
          'confirm': true,
          'chunk': base64Encode(bytes.sublist(at, end)),
        });
        rev = reply['rev'];
        final Json result = reply['data'];
        if (result['next'] != end ||
            result['pendingFirmware'] !=
                (end == bytes.length ? package.version : null)) {
          throw const Failure('package');
        }
        at = end;
        progress(at / bytes.length);
      }
    } catch (_) {
      if (at > 0) {
        try {
          await request(d, 'packageCancel', {'rev': rev});
        } catch (_) {
          // A lost acknowledgement can invalidate the revision. Staging expires.
        }
      }
      rethrow;
    }
  }
}
