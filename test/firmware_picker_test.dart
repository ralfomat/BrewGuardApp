import 'dart:convert';
import 'dart:typed_data';

import 'package:brewguard/controller.dart';
import 'package:brewguard/device.dart';
import 'package:brewguard/main.dart';
import 'package:file_selector_platform_interface/file_selector_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'controller_test.dart' show Lab, Memory;
import 'firmware_package_test.dart' show fixture;

class _Picker extends FileSelectorPlatform {
  final Future<XFile?> Function() select;
  _Picker(this.select);

  @override
  Future<XFile?> openFile({
    List<XTypeGroup>? acceptedTypeGroups,
    String? initialDirectory,
    String? confirmButtonText,
  }) => select();
}

class _Device extends Lab {
  final transferred = BytesBuilder();
  String? pending;

  @override
  Future<Json> send(Device d, Json request) async {
    final reply = await super.send(d, request);
    if (request['op'] == 'status') {
      reply['data'].addAll(<String, dynamic>{
        'packageFormat': 1,
        'updateKey': true,
        'firmware': '0.7.0',
        'pendingFirmware': pending,
      });
    } else if (request['op'] == 'package') {
      transferred.add(base64Decode(request['chunk']));
      if (transferred.length == request['size']) {
        pending = FirmwarePackage.parse(transferred.toBytes()).version;
      }
      reply['data'] = <String, dynamic>{
        'next': transferred.length,
        'pendingFirmware': pending,
      };
    }
    return reply;
  }
}

Future<_Device> _choose(
  WidgetTester tester,
  Future<XFile?> Function() pick,
) async {
  final original = FileSelectorPlatform.instance;
  addTearDown(() => FileSelectorPlatform.instance = original);
  FileSelectorPlatform.instance = _Picker(pick);
  final vault = Memory()..items = [Device.pair('localhost', 'c' * 64)];
  final lab = _Device();
  await tester.pumpWidget(BrewGuard(Controller(Repository(lab), vault)));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.tune_rounded));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.text('Update firmware'),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Update firmware'));
  await tester.tap(find.text('Update firmware'));
  await tester.pumpAndSettle();
  return lab;
}

void main() {
  for (final path in [
    'BrewGuard-0.7.1.bgfw',
    'BrewGuard-0.7.1.bin',
    'cache-item',
  ]) {
    testWidgets('firmware preview uses the package bytes from $path', (
      tester,
    ) async {
      final bytes = fixture(version: '0.7.1');
      final parsed = FirmwarePackage.parse(bytes);
      final lab = await _choose(
        tester,
        () async => XFile.fromData(
          bytes,
          path: path,
          name: 'BrewGuard-0.7.1.bgfw',
          mimeType: 'application/octet-stream',
          length: bytes.length,
        ),
      );
      expect(find.text('Transfer firmware?'), findsOneWidget);
      expect(find.textContaining('0.7.0 → ${parsed.version}'), findsOneWidget);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(lab.calls, isNot(contains('package')));
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('confirmed Android cache file sends the unchanged image', (
    tester,
  ) async {
    final bytes = fixture(version: '0.7.1');
    final lab = await _choose(
      tester,
      () async =>
          XFile.fromData(bytes, path: 'image.bin', length: bytes.length),
    );
    expect(lab.calls, isNot(contains('package')));
    await tester.tap(find.text('Transfer'));
    await tester.pumpAndSettle();
    expect(lab.transferred.toBytes(), orderedEquals(bytes));
    expect(find.textContaining('Restart BrewGuard now.'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('checksum mismatch still blocks a renamed image', (tester) async {
    final bytes = fixture(version: '0.7.1')..[77] ^= 1;
    final lab = await _choose(
      tester,
      () async =>
          XFile.fromData(bytes, path: 'image.bin', length: bytes.length),
    );
    expect(find.textContaining('Checksum mismatch'), findsOneWidget);
    expect(find.text('Transfer firmware?'), findsNothing);
    expect(lab.calls, isNot(contains('package')));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a USB ZIP renamed to .bgfw cannot reach confirmation', (
    tester,
  ) async {
    final lab = await _choose(
      tester,
      () async => XFile.fromData(
        Uint8List.fromList([80, 75, 3, 4]),
        path: 'image.bgfw',
        length: 4,
      ),
    );
    expect(find.text('Transfer firmware?'), findsNothing);
    expect(find.textContaining('USB'), findsOneWidget);
    expect(lab.calls, isNot(contains('package')));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('picker errors are distinct from invalid contents', (
    tester,
  ) async {
    final lab = await _choose(
      tester,
      () async => throw StateError('read failed'),
    );
    expect(find.textContaining('Could not read'), findsOneWidget);
    expect(find.text('Transfer firmware?'), findsNothing);
    expect(lab.calls, isNot(contains('package')));
    await tester.pumpWidget(const SizedBox());
  });
}
