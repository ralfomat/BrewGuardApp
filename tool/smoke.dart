import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:brewguard/backup.dart';
import 'package:brewguard/device.dart';
import 'package:brewguard/transport.dart';

void check(bool valid, String what) {
  if (!valid) {
    throw StateError(what);
  }
}

Future<void> rejects(Future<dynamic> future, String code) async {
  try {
    await future;
  } on Failure catch (e) {
    check(e.code == code, e.code);
    return;
  }
  throw StateError('Expected $code');
}

Future<void> main(List<String> args) async {
  final child = await Process.start(Platform.isWindows ? 'py' : 'python3', [
    '-B',
    args.isEmpty ? '../CafeTrack-/tools/mobile/simulator.py' : args.first,
    '--port',
    '0',
  ]);
  child.stderr.listen(stderr.add);
  try {
    final first = Completer<String>();
    child.stdout.transform(utf8.decoder).transform(const LineSplitter()).listen(
      (s) {
        if (!first.isCompleted) {
          first.complete(s);
        }
      },
    );
    final line = await first.future.timeout(const Duration(seconds: 10));
    final fields = line.split(' ');
    check(fields.first == 'SIMULATOR', 'wrong server');
    final repo = Repository(PinnedTls(port: int.parse(fields[1])));
    final d = Device.pair('127.0.0.1', fields[2]);
    await rejects(
      repo.request(Device.pair(d.host, '0' * 64), 'status'),
      'identity',
    );
    await rejects(repo.request(d, 'status'), 'auth');
    await repo.request(d, 'pair', {'code': fields[3]});
    final initial = await repo.read(d);
    check(initial.total == 8 && initial.tags.length == 2, 'baseline');
    Future<void> mutate(String op, [Json args = const {}]) async {
      final s = await repo.read(d);
      await repo.request(d, op, {'rev': s.revision, ...args});
    }

    await mutate('duration', {'seconds': 47});
    check((await repo.read(d)).info['seconds'] == 47, 'duration');
    await rejects(
      repo.request(d, 'resetAll', {'rev': initial.revision, 'confirm': true}),
      'conflict',
    );
    await mutate('start');
    await mutate('cancel');
    await mutate('start');
    await Future<void>.delayed(const Duration(milliseconds: 1400));
    final scan = await repo.read(d);
    check(scan.info['enrollment'] == 'ready', 'scan');
    final id = scan.info['id'];
    await mutate('create', {'name': 'Åsa ☕', 'role': 'user', 'id': id});
    await mutate('edit', {'name': '李', 'role': 'admin', 'id': id});
    check((await repo.read(d)).tags.last.name == '李', 'unicode');
    await mutate('reset', {'id': '2', 'confirm': true});
    await mutate('resetAll', {'confirm': true});
    await mutate('delete', {'id': id, 'confirm': true});
    check((await repo.read(d)).total == 0, 'reset');
    final backup = Backup.capture(d, initial);
    final encrypted = await backup.encrypt('only-in-this-test');
    final restored = await Backup.decrypt(encrypted, 'only-in-this-test');
    final phones = initial.info['phones'] as List;
    check(phones.single['current'] == true, 'current phone');
    await mutate('phoneName', {'phone': phones.single['id'], 'name': 'Test ☕'});
    check(
      (await repo.read(d)).info['phones'].single['name'] == 'Test ☕',
      'alias',
    );
    final after = await repo.restore(
      d,
      (await repo.read(d)).revision,
      restored.seconds,
      restored.tags,
      (_) {},
    );
    check(after.total == 8 && after.info['seconds'] == 30, 'restore');
    check(
      after.info['phones'].single['name'] == 'Test ☕',
      'restore preserves pairings',
    );
    final progress = <double>[];
    final image = FirmwarePackage.parse(
      await File(utf8.decode(base64Decode(fields[4]))).readAsBytes(),
    );
    await repo.upload(d, (await repo.read(d)).revision, image, progress.add);
    check(progress.length > 2 && progress.last == 1, 'package upload');
    check(
      (await repo.read(d)).info['pendingFirmware'] == image.version,
      'pending firmware',
    );
    await mutate('revoke');
    await rejects(repo.request(d, 'status'), 'auth');
    stdout.writeln(
      'PASS: pinned TLS, auth, enrollment, edits, conflict, duration, resets, delete, encrypted restore, phone alias, upload and revocation',
    );
  } finally {
    child.kill();
    await child.exitCode;
  }
}
