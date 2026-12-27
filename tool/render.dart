import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:brewguard/main.dart';
import 'package:brewguard/controller.dart';
import 'package:brewguard/device.dart';

import '../test/controller_test.dart' show Memory, Lab;

void main() {
  testWidgets('Export the original vector launcher and simulator screen', (
    tester,
  ) async {
    final key = GlobalKey();
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    await tester.runAsync(() async {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      canvas.drawColor(const Color(0xff46291c), BlendMode.src);
      canvas.translate(125, 80);
      canvas.scale(9);
      const CoffeeArt().paint(canvas, const Size(86, 96));
      final icon = await recorder.endRecording().toImage(1024, 1024);
      File('tool/coffee.png').writeAsBytesSync(
        (await icon.toByteData(format: ui.ImageByteFormat.png))!.buffer
            .asUint8List(),
      );
      final loader = FontLoader('Roboto')
        ..addFont(
          Future.value(
            ByteData.sublistView(
              File('C:/Windows/Fonts/segoeui.ttf').readAsBytesSync(),
            ),
          ),
        );
      await loader.load();
      final icons = FontLoader('MaterialIcons')
        ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
      await icons.load();
    });
    final vault = Memory()
      ..items = [
        Device.pair('localhost', 'b' * 64).copy(name: 'BrewGuard SIM'),
      ];
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: BrewGuard(Controller(Repository(Lab()), vault)),
      ),
    );
    await tester.pumpAndSettle();
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await boundary.toImage();
      File('build/dashboard.png').writeAsBytesSync(
        (await image.toByteData(format: ui.ImageByteFormat.png))!.buffer
            .asUint8List(),
      );
    });
    await tester.pumpWidget(const SizedBox());
  });
}
