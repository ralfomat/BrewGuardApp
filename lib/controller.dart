import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'backup.dart';
import 'device.dart';

abstract interface class Vault {
  Future<List<Device>> load();
  Future<void> save(List<Device> devices);
}

class KeyStore implements Vault {
  final _storage = const FlutterSecureStorage(
    iOptions: IOSOptions(
      accessibility: KeychainAccessibility.unlocked_this_device,
    ),
  );
  static const _key = 'brewguard.devices.v1';
  @override
  Future<List<Device>> load() async {
    final value = await _storage.read(key: _key);
    if (value == null) {
      return [];
    }
    return (jsonDecode(value) as List).map((j) => Device.fromJson(j)).toList();
  }

  @override
  Future<void> save(List<Device> devices) =>
      _storage.write(key: _key, value: jsonEncode(devices));
}

class Controller extends ChangeNotifier {
  final Repository repo;
  final Vault vault;
  Controller(this.repo, this.vault);
  List<Device> devices = [];
  Device? selected;
  Snapshot? snapshot;
  bool busy = false, online = false;
  String? error;
  double? progress;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void emit() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  Future<bool> _guard(Future<void> Function() work) async {
    if (busy) {
      return false;
    }
    busy = true;
    error = null;
    emit();
    try {
      await work();
      return true;
    } on Failure catch (e) {
      error = e.code;
      if ([
        'identity',
        'offline',
        'hotspotOffline',
        'hotspotTimeout',
        'timeout',
        'auth',
        'version',
        'invalid',
      ].contains(error)) {
        online = false;
      }
      if (error == 'auth' || error == 'identity') {
        snapshot = null;
      }
    } catch (_) {
      online = false;
      error = 'unexpected';
    } finally {
      busy = false;
      progress = null;
      emit();
    }
    return false;
  }

  Future<void> _sync() async {
    snapshot = await repo.read(selected!, previous: snapshot);
    online = true;
  }

  Future<void> _store(Device d) async {
    final next = [d, ...devices.where((p) => p.pin != d.pin)];
    await vault.save(next);
    devices = next;
  }

  void _select(Device? d) {
    selected = d;
    snapshot = null;
    online = false;
    error = null;
  }

  Future<bool> init() => _guard(() async {
    devices = await vault.load();
    if (devices.isNotEmpty) {
      _select(devices.first);
      await _sync();
    }
  });
  Future<bool> connect(Device d) => _guard(() async {
    _select(d);
    emit();
    await _sync();
    await _store(d);
  });
  void disconnect() {
    if (!busy) {
      _select(null);
      emit();
    }
  }

  Future<bool> refresh() => _guard(_sync);
  Future<bool> pair(String host, String pin, String code) => _guard(() async {
    final candidate = Device.pair(host, pin);
    if (devices.any((d) => d.pin == candidate.pin)) {
      throw const Failure('saved');
    }
    final result = await repo.request(candidate, 'pair', {'code': code});
    final d = candidate.copy(name: result['data']['name']);
    await _store(d);
    _select(d);
    emit();
    await _sync();
  });
  Future<bool> rename(Device device, String name) => _guard(() async {
    final updated = device.copy(name: name);
    final next = [for (final d in devices) d.pin == updated.pin ? updated : d];
    await vault.save(next);
    devices = next;
    if (selected?.pin == updated.pin) selected = updated;
  });

  Future<bool> restore(Backup data, Device target, String revision) =>
      _guard(() async {
        if (!online ||
            selected != target ||
            snapshot?.revision != revision ||
            snapshot!.info['busy'] != false ||
            snapshot!.info['enrollment'] != 'idle') {
          throw const Failure('conflict');
        }
        if (!data.retainsAdmin(snapshot!)) throw const Failure('last_admin');
        online = false;
        snapshot = await repo.restore(
          target,
          revision,
          data.seconds,
          data.tags,
          (fraction) {
            progress = fraction;
            emit();
          },
        );
        online = true;
      });

  Future<bool> price(int cents) => _guard(() async {
    final d = selected!.copy(price: cents);
    await _store(d);
    selected = d;
  });
  Future<bool> change(String op, Json args, String revision) =>
      _guard(() async {
        if (snapshot?.revision != revision || !online) {
          throw const Failure('conflict');
        }
        await repo.request(selected!, op, {'rev': revision, ...args});
        await _sync();
        if (op == 'duration' && snapshot!.info['seconds'] != args['seconds']) {
          throw const Failure('conflict');
        }
      });
  Future<bool> upload(
    FirmwarePackage package,
    Device device,
    String revision,
  ) => _guard(() async {
    final s = snapshot;
    if (!online ||
        device != selected ||
        s == null ||
        s.revision != revision ||
        s.info['packageFormat'] != 1 ||
        s.info['updateKey'] != true ||
        s.info['pendingFirmware'] != null ||
        s.info['busy'] != false ||
        s.info['enrollment'] != 'idle') {
      throw const Failure('conflict');
    }
    await repo.upload(device, revision, package, (v) {
      progress = v;
      emit();
    });
    await _sync();
    if (snapshot!.info['pendingFirmware'] != package.version) {
      throw const Failure('conflict');
    }
  });
  Future<bool> forget(Device d, bool revoke) => _guard(() async {
    if (revoke) {
      if (!online || selected != d) {
        throw const Failure('offline');
      }
      await repo.request(d, 'revoke', {'rev': snapshot!.revision});
    }
    final next = devices.where((p) => p.pin != d.pin).toList();
    await vault.save(next);
    devices = next;
    if (selected?.pin == d.pin) {
      _select(null);
    }
  });
}
