import 'dart:convert';
import 'dart:typed_data';

import 'package:brewguard/backup.dart';
import 'package:brewguard/controller.dart';
import 'package:brewguard/device.dart';
import 'package:flutter_test/flutter_test.dart';

import 'controller_test.dart' show Memory, Lab;

void main() {
  test('single module input is refused before transfer', () {
    expect(
      () => FirmwarePackage.parse(utf8.encode('print(42)')),
      throwsA(isA<Failure>()),
    );
  });
  test('labels accept only the fixed direct profile', () {
    final raw = 'BREWGUARD:1:ABC123${"F" * 58}';
    final pin = Device.readLabel(raw)!;
    expect(Device.ssid(pin), 'BrewGuard-ABC123');
    expect(pin, 'abc123${"f" * 58}');
    for (final invalid in [
      'https://example.org',
      'WIFI:T:WPA;',
      raw.substring(1),
      '$raw/host',
      raw.replaceAll(':1:', ':2:'),
      raw.toLowerCase(),
      '$raw\n',
    ]) {
      expect(Device.readLabel(invalid), isNull);
    }
  });

  test(
    'alias survives reload and stale restore never reaches transport',
    () async {
      final lab = Lab();
      final vault = Memory();
      final c = Controller(Repository(lab), vault);
      await c.pair('localhost', 'a' * 64, '000000');
      final d = c.selected!;
      final backup = Backup.capture(d, c.snapshot!);
      expect(await c.rename(d, 'Office'), isTrue);
      expect(vault.items.single.name, 'Office');
      expect(vault.items.single.token, d.token);
      expect(await c.restore(backup, d, 'a'), isFalse);
      expect(await c.restore(backup, c.selected!, 'old'), isFalse);
      expect(lab.calls, isNot(contains('restoreStart')));
    },
  );

  test('encrypted backup roundtrip, bad password and corrupt data', () async {
    final d = Device.pair('localhost', 'a' * 64);
    final s = await Repository(Lab()).read(d);
    final data = Backup.capture(d, s);
    const pass = 'test-only-password';
    final bytes = await data.encrypt(pass);
    final raw = latin1.decode(bytes);
    expect(raw, isNot(contains(d.token)));
    expect(raw, isNot(contains(s.tags.first.id)));
    final copy = await Backup.decrypt(bytes, pass);
    expect(copy.source, d.pin);
    expect(copy.tags.last.name, 'Zoë');
    expect(copy.tags.first.count, 2);
    expect(copy.seconds, 30);
    expect(copy.retainsAdmin(s), isTrue);
    expect(copy.retainsAdmin(Snapshot({}, [s.tags.last], 'other')), isFalse);
    final invalid = throwsA(
      isA<Failure>().having((e) => e.code, 'code', 'backup'),
    );
    await expectLater(Backup.decrypt(bytes, 'bad-password-long'), invalid);
    bytes.last ^= 1;
    await expectLater(Backup.decrypt(bytes, pass), invalid);
    await expectLater(Backup.decrypt(Uint8List(20), pass), invalid);
  }, timeout: const Timeout(Duration(minutes: 2)));
}
