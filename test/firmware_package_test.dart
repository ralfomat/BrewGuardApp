import 'dart:convert';
import 'dart:typed_data';

import 'package:brewguard/device.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List fixture({String version = '0.7.0'}) {
  final body = <int>[
    ...ascii.encode('BGFW1 PICO2W $version\n'),
    for (var i = 0; i < 22; i++) ...[0, 0, 1, 0, ...List.filled(256, i)],
  ];
  return Uint8List.fromList([
    ...body,
    ...sha256.convert(body).bytes,
    ...List.filled(384, 1),
  ]);
}

class Receiver implements Transport {
  final received = <int>[];
  final operations = <String>[];
  bool fail = false;
  @override
  Future<Json> send(Device d, Json body) async {
    operations.add(body['op']);
    if (body['op'] == 'packageCancel') {
      return {'ok': true, 'v': 1, 'rev': 'x', 'data': <String, dynamic>{}};
    }
    expect(body['op'], 'package');
    expect(utf8.encode(jsonEncode(body)).length, lessThanOrEqualTo(4608));
    expect(body['offset'], received.length);
    expect(body['rev'], 'r${operations.length - 1}');
    if (fail && received.isNotEmpty) throw const Failure('storage');
    received.addAll(base64Decode(body['chunk']));
    return {
      'ok': true,
      'v': 1,
      'rev': 'r${operations.length}',
      'data': <String, dynamic>{
        'next': received.length,
        'pendingFirmware': received.length == body['size'] ? '0.7.0' : null,
      },
    };
  }
}

void main() {
  test(
    'malformed, wrong target, damaged or oversized packages are refused',
    () {
      for (final data in [
        Uint8List(0),
        utf8.encode('print(1)'),
        fixture()..[7] = 88,
        fixture()..[77] ^= 1,
        Uint8List(FirmwarePackage.maxBytes + 1),
        fixture()..[19] = 255,
      ]) {
        expect(() => FirmwarePackage.parse(data), throwsA(isA<Failure>()));
      }
    },
  );
  test('one package uses ordered offsets, revisions and a final staging acknowledgement', () async {
    final receiver = Receiver();
    final values = <double>[];
    final p = FirmwarePackage.parse(fixture());
    expect(p.version, '0.7.0');
    await Repository(receiver)
        .upload(Device.pair('localhost', 'a' * 64), 'r0', p, values.add);
    expect(receiver.received, orderedEquals(p.bytes));
    expect(values.length, greaterThan(1));
    expect(values.last, 1);
  });
  test(
    'interrupted package cancels staging without reporting success',
    () async {
      final receiver = Receiver()..fail = true;
      final values = <double>[];
      await expectLater(
        Repository(receiver).upload(
          Device.pair('localhost', 'a' * 64),
          'r0',
          FirmwarePackage.parse(fixture()),
          values.add,
        ),
        throwsA(isA<Failure>()),
      );
      expect(receiver.operations.last, 'packageCancel');
      expect(values.last, lessThan(1));
    },
  );
}
