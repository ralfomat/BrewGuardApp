import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'device.dart';

class Backup {
  static const maxBytes = 131072;
  static const _magic = [66, 71, 66, 1]; // BGB, format 1
  final String source;
  final DateTime created;
  final int seconds;
  final List<Tag> tags;
  Backup._(this.source, this.created, this.seconds, this.tags) {
    final ids = <String>{};
    if (tags.isEmpty ||
        tags.length > 256 ||
        seconds < 1 ||
        seconds > 255 ||
        !RegExp(r'^[0-9a-f]{64}$').hasMatch(source) ||
        !tags.any((u) => u.role == 'admin')) {
      throw const Failure('backup');
    }
    for (final tag in tags) {
      if (!ids.add(tag.id) ||
          !RegExp(r'^(0|[1-9][0-9]{0,24})$').hasMatch(tag.id) ||
          BigInt.parse(tag.id).bitLength > 80 ||
          tag.count < 0 ||
          tag.count > 0x7fffffff ||
          !['user', 'admin'].contains(tag.role) ||
          tag.name.trim() != tag.name ||
          utf8.encode(tag.name).length > 64 ||
          RegExp(r'[\x00-\x1f\x7f-\x9f\u202a-\u202e\u2066-\u2069]')
              .hasMatch(tag.name)) {
        throw const Failure('backup');
      }
    }
  }

  factory Backup.capture(Device device, Snapshot data) => Backup._(
    device.pin,
    data.synced.toUtc(),
    data.info['seconds'],
    List.unmodifiable(data.tags),
  );

  bool retainsAdmin(Snapshot target) {
    final existing = target.tags
        .where((u) => u.role == 'admin')
        .map((u) => u.id)
        .toSet();
    return tags.any((u) => u.role == 'admin' && existing.contains(u.id));
  }

  static Future<SecretKey> _key(String password, List<int> salt) {
    if (password.length < 12 || password.length > 128) {
      throw const Failure('backup');
    }
    return Argon2id(
      parallelism: 1,
      memory: 19456,
      iterations: 2,
      hashLength: 32,
    ).deriveKey(secretKey: SecretKey(utf8.encode(password)), nonce: salt);
  }

  Future<Uint8List> encrypt(String password) => Isolate.run(() async {
    final rng = Random.secure();
    final salt = List.generate(16, (_) => rng.nextInt(256));
    final data = utf8.encode(
      jsonEncode({
        'source': source,
        'created': created.toIso8601String(),
        'seconds': seconds,
        'tags': tags.map((u) => u.toJson()).toList(),
      }),
    );
    final box = await AesGcm.with256bits().encrypt(
      data,
      secretKey: await _key(password, salt),
      aad: _magic,
    );
    final bytes = Uint8List.fromList([
      ..._magic,
      ...salt,
      ...box.concatenation(),
    ]);
    if (bytes.length > maxBytes) throw const Failure('capacity');
    return bytes;
  });

  static Future<Backup> decrypt(Uint8List bytes, String password) =>
      Isolate.run(() async {
        try {
          if (bytes.length > maxBytes ||
              bytes.length <= 48 ||
              !_magic.asMap().entries.every((e) => bytes[e.key] == e.value)) {
            throw const Failure('backup');
          }
          final box = SecretBox.fromConcatenation(
            bytes.sublist(20),
            nonceLength: 12,
            macLength: 16,
          );
          final data = await AesGcm.with256bits().decrypt(
            box,
            secretKey: await _key(password, bytes.sublist(4, 20)),
            aad: _magic,
          );
          final Json j = jsonDecode(utf8.decode(data));
          return Backup._(
            j['source'],
            DateTime.parse(j['created']),
            j['seconds'],
            (j['tags'] as List).map((u) => Tag(u)).toList(),
          );
        } catch (_) {
          throw const Failure('backup');
        }
      });
}
