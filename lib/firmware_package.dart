part of 'device.dart';

/// BGFW1 has a fixed file order, a SHA-256 trailer and a 384-byte signature.
/// The controller authenticates the signature against its provisioned key.
class FirmwarePackage {
  static const maxBytes = 512 * 1024;
  static const chunkSize = 3072;
  final Uint8List bytes;
  final String version;
  final String digest;

  FirmwarePackage._(this.bytes, this.version, this.digest);

  factory FirmwarePackage.parse(Uint8List bytes) {
    if (bytes.length > maxBytes) throw const Failure('packageSize');
    final view = ByteData.sublistView(bytes);
    if (bytes.length >= 4 && view.getUint32(0) == 0x504b0304) {
      throw const Failure('packageZip');
    }
    final end = bytes.length - 384 - 32;
    if (end < 20) throw const Failure('package');
    final nl = bytes.indexOf(10);
    if (nl < 0 || nl > 40) throw const Failure('package');
    final header = ascii.decode(bytes.sublist(0, nl), allowInvalid: true);
    final match = RegExp(r'^BGFW1 PICO2W ([0-9]{1,3}\.[0-9]{1,3}\.[0-9]{1,3})$')
        .firstMatch(header);
    if (match == null) throw const Failure('package');
    var at = nl + 1;
    for (var i = 0; i < 22; i++) {
      if (at + 4 > end) throw const Failure('package');
      final size = view.getUint32(at);
      if (size == 0 || size > 65536) throw const Failure('package');
      at += 4 + size;
    }
    if (at != end) throw const Failure('package');
    final digest = sha256.convert(bytes.sublist(0, end));
    if (digest != Digest(bytes.sublist(end, end + 32))) {
      throw const Failure('digest');
    }
    return FirmwarePackage._(bytes, match[1]!, digest.toString());
  }
}
