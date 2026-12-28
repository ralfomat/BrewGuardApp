import 'dart:io';

import 'package:brewguard/controller.dart';
import 'package:brewguard/device.dart';
import 'package:brewguard/transport.dart';
import 'package:flutter_test/flutter_test.dart';

class Memory implements Vault {
  List<Device> items = [];
  @override
  Future<List<Device>> load() async => items;
  @override
  Future<void> save(List<Device> devices) async {
    items = devices;
  }
}

class Lab implements Transport {
  final calls = <String>[];
  String? failure;
  int duration = 30;
  @override
  Future<Json> send(Device d, Json request) async {
    final String op = request['op'];
    calls.add(op);
    if (failure != null) {
      throw Failure(failure!);
    }
    final data = switch (op) {
      'status' => <String, dynamic>{
        'name': 'Test',
        'count': 2,
        'admins': 1,
        'total': 9,
        'seconds': duration,
        'busy': false,
        'firmware': 'test',
        'restoreLimit': 256,
        'phones': [
          {'id': 'a' * 24, 'name': 'My phone', 'current': true},
          {'id': 'b' * 24, 'name': 'Office', 'current': false},
        ],
        'enrollment': 'idle',
      },
      'users' => <String, dynamic>{
        'items': [
          {
            'id': '1208925819614629174706175',
            'name': 'Ada',
            'count': 2,
            'role': 'admin',
          },
          {'id': '0', 'name': 'Zoë', 'count': 7, 'role': 'user'},
        ],
      },
      _ => <String, dynamic>{'name': 'Test'},
    };
    return {'ok': true, 'v': 1, 'data': data, 'rev': 'a'};
  }
}

void main() {
  test('direct hotspot has specific routing hints only on network errors', () {
    final ap = Device.pair(Device.hotspotHost, 'b' * 64);
    expect(PinnedTls.unreachable(ap, timedOut: true).code, 'hotspotTimeout');
    expect(PinnedTls.unreachable(ap, timedOut: false).code, 'hotspotOffline');
    expect(
      PinnedTls.unreachable(
        ap.copy(host: 'brewguard.local'),
        timedOut: false,
      ).code,
      'offline',
    );
  });
  test('pair, rank, filter, secure persistence and offline recovery', () async {
    final lab = Lab(), store = Memory();
    final c = Controller(Repository(lab), store);
    expect(await c.pair('localhost', 'a' * 64, '000000'), isTrue);
    expect(store.items.single.token, hasLength(64));
    expect(c.snapshot!.sorted('', false).first.label, 'Zoë');
    expect(c.snapshot!.sorted('ADA', true).single.count, 2);
    expect(c.snapshot!.sorted('no match', false), isEmpty);
    lab.failure = 'timeout';
    expect(await c.refresh(), isFalse);
    expect(c.online, isFalse);
    expect(await c.change('resetAll', {'confirm': true}, 'a'), isFalse);
    expect(lab.calls, isNot(contains('resetAll')));
    lab.failure = null;
    expect(await c.refresh(), isTrue);
    expect(c.online, isTrue);
    expect(await c.price(29), isTrue);
    expect(store.items.single.price, 29);
    expect(await c.forget(c.selected!, true), isTrue);
    expect(store.items, isEmpty);
    expect(c.snapshot, isNull);
  });
  test('identity and auth failures clear live state', () async {
    for (final code in ['auth', 'identity']) {
      final lab = Lab();
      final c = Controller(Repository(lab), Memory());
      await c.pair('localhost', 'a' * 64, '123456');
      lab.failure = code;
      await c.refresh();
      expect(c.snapshot, isNull);
      expect(c.error, code);
    }
  });
  test(
    'stale UI and failed readback cannot report a successful change',
    () async {
      final lab = Lab();
      final c = Controller(Repository(lab), Memory());
      await c.pair('localhost', 'b' * 64, '123456');
      expect(await c.change('resetAll', {'confirm': true}, 'old'), isFalse);
      expect(lab.calls, isNot(contains('resetAll')));
      expect(await c.change('duration', {'seconds': 42}, 'a'), isFalse);
      expect(c.error, 'conflict');
    },
  );
  test('a stalled TLS peer times out', () async {
    final listener = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
    final client = listener.first;
    final transport = PinnedTls(
      port: listener.port,
      timeout: const Duration(milliseconds: 300),
    );
    await expectLater(
      transport.send(Device.pair('127.0.0.1', 'a' * 64), {}),
      throwsA(isA<Failure>().having((e) => e.code, 'code', 'timeout')),
    );
    (await client).destroy();
    await listener.close();
  });
}
