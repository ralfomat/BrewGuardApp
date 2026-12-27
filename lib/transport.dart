import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'device.dart';

class PinnedTls implements Transport {
  final int port;
  final Duration timeout;
  const PinnedTls({
    this.port = 8443,
    this.timeout = const Duration(seconds: 7),
  });

  @override
  Future<Json> send(Device device, Json body) async {
    final bytes = utf8.encode(jsonEncode(body));
    if (bytes.length > 1536) {
      throw const Failure('invalid');
    }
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
                  throw const Failure('timeout');
                },
              );
      socket = channel;
      final cert = channel.peerCertificate;
      if (cert == null || !matches(cert)) {
        throw const Failure('identity');
      }
      channel.add([bytes.length >> 8, bytes.length & 255, ...bytes]);
      await channel.flush().timeout(timeout);
      return await _read(channel).timeout(timeout);
    } on HandshakeException {
      throw const Failure('identity');
    } on TimeoutException {
      throw const Failure('timeout');
    } on SocketException {
      throw const Failure('offline');
    } on TlsException {
      throw const Failure('identity');
    } finally {
      socket?.destroy();
    }
  }

  Future<Json> _read(Stream<List<int>> stream) async {
    final buffer = <int>[];
    await for (final part in stream) {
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
