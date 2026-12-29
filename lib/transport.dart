import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'device.dart';

class PinnedTls implements PackageTransport {
  final int port;
  final Duration timeout;
  const PinnedTls({
    this.port = 8443,
    this.timeout = const Duration(seconds: 7),
  });

  // A VPN can route this private address away from the Pico even when
  // Android shows the right SSID. Only give guidance, never bypass routing.
  static Failure unreachable(Device device, {required bool timedOut}) {
    if (device.host == Device.hotspotHost) {
      return Failure(timedOut ? 'hotspotTimeout' : 'hotspotOffline');
    }
    return Failure(timedOut ? 'timeout' : 'offline');
  }

  @override
  Future<Json> send(Device device, Json body) =>
      _connected(device, (channel) => channel.send(device, body));

  @override
  Future<void> withPackageChannel(
    Device device,
    Future<void> Function(Transport channel) transfer,
  ) => _connected(device, transfer);

  Future<T> _connected<T>(
    Device device,
    Future<T> Function(Transport channel) transfer,
  ) async {
    bool matches(X509Certificate cert) {
      final now = DateTime.now();
      return sha256.convert(cert.der).toString() == device.pin &&
          now.isAfter(cert.startValidity) &&
          now.isBefore(cert.endValidity);
    }

    SecureSocket? socket;
    try {
      var expired = false;
      final channel =
          await SecureSocket.connect(
                device.host,
                port,
                context: SecurityContext(withTrustedRoots: false),
                onBadCertificate: matches,
                timeout: timeout,
              )
              .then((value) {
                if (expired) {
                  value.destroy();
                }
                return value;
              })
              .timeout(
                timeout,
                onTimeout: () {
                  expired = true;
                  throw unreachable(device, timedOut: true);
                },
              );
      socket = channel;
      final cert = channel.peerCertificate;
      if (cert == null || !matches(cert)) {
        throw const Failure('identity');
      }
      return await transfer(_Channel(device, channel, timeout));
    } on HandshakeException {
      throw const Failure('identity');
    } on TimeoutException {
      throw unreachable(device, timedOut: true);
    } on SocketException {
      throw unreachable(device, timedOut: false);
    } on TlsException {
      throw const Failure('identity');
    } finally {
      socket?.destroy();
    }
  }
}

class _Channel implements Transport {
  final Device device;
  final SecureSocket socket;
  final Duration timeout;
  final StreamIterator<List<int>> incoming;
  bool failed = false;

  _Channel(this.device, this.socket, this.timeout)
    : incoming = StreamIterator<List<int>>(socket);

  @override
  Future<Json> send(Device d, Json body) async {
    if (d != device || failed) throw const Failure('offline');
    final bytes = utf8.encode(jsonEncode(body));
    if (bytes.length > (body['op'] == 'package' ? 4608 : 1536)) {
      throw const Failure('invalid');
    }
    try {
      socket.add([bytes.length >> 8, bytes.length & 255, ...bytes]);
      await socket.flush().timeout(timeout);
      return await _read().timeout(timeout);
    } catch (_) {
      // A late reply cannot be attributed to another request on this stream.
      failed = true;
      rethrow;
    }
  }

  Future<Json> _read() async {
    final buffer = <int>[];
    while (await incoming.moveNext()) {
      final part = incoming.current;
      if (buffer.length + part.length > 8194) {
        throw const Failure('invalid');
      }
      buffer.addAll(part);
      if (buffer.length < 2) {
        continue;
      }
      final n = buffer[0] * 256 + buffer[1];
      if (n < 2 || n > 8192 || buffer.length > n + 2) {
        throw const Failure('invalid');
      }
      if (buffer.length == n + 2) {
        final data = jsonDecode(utf8.decode(buffer.sublist(2)));
        if (data is! Json) {
          throw const Failure('invalid');
        }
        return data;
      }
    }
    throw const Failure('offline');
  }
}
