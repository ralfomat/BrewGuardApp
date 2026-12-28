import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTabBar;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:brewguard/controller.dart';
import 'package:brewguard/device.dart';
import 'package:brewguard/main.dart';

import 'controller_test.dart' show Lab, Memory;

void main() {
  testWidgets(
    'device scroll offset and certificate expansion stay independent',
    (tester) async {
      tester.view.physicalSize = const Size(390, 720);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final store = Memory()
        ..items = [Device.pair(Device.hotspotHost, 'b' * 64)];
      await tester.pumpWidget(BrewGuard(Controller(Repository(Lab()), store)));
      await tester.pumpAndSettle();
      Future<void> go(IconData icon) async {
        await tester.tap(find.byIcon(icon));
        await tester.pumpAndSettle();
      }

      await go(Icons.tune_rounded);
      await tester.drag(find.byType(ListView), const Offset(0, -280));
      await tester.pumpAndSettle();
      await go(Icons.space_dashboard_rounded);
      await go(Icons.tune_rounded);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text('SHA-256'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('SHA-256'));
      await tester.pumpAndSettle();
      await go(Icons.space_dashboard_rounded);
      await go(Icons.tune_rounded);
      expect(tester.takeException(), isNull);
      expect(find.byType(SelectableText), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets('German setup does not show invented totals', (tester) async {
    tester.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(tester.platformDispatcher.clearLocalesTestValue);
    await tester.pumpWidget(BrewGuard(Controller(Repository(Lab()), Memory())));
    await tester.pumpAndSettle();
    expect(find.text('Gerät verbinden'), findsOneWidget);
    expect(find.text('Kaffees insgesamt'), findsNothing);
    await tester.tap(find.text('Gerät verbinden'));
    await tester.pumpAndSettle();
    expect(find.text('Gerät koppeln'), findsOneWidget);
    await tester.tap(find.text('BrewGuard-Hotspot'));
    await tester.pumpAndSettle();
    expect(
      find.widgetWithText(TextFormField, Device.hotspotHost),
      findsOneWidget,
    );
    expect(find.textContaining('VPN'), findsOneWidget);
    expect(find.text('SHA-256'), findsOneWidget);
    expect(find.text('OLED Code'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('English navigation and dismissing destructive operations', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final store = Memory()..items = [Device.pair('localhost', 'b' * 64)];
    final lab = Lab();
    await tester.pumpWidget(BrewGuard(Controller(Repository(lab), store)));
    await tester.pumpAndSettle();
    expect(find.text('Total coffees'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.bar_chart_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Coffee shares'), findsOneWidget);
    await tester.tap(find.byIcon(Icons.people_alt_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Add tag'), findsOneWidget);
    await tester.ensureVisible(find.text('Reset all counters'));
    await tester.tap(find.text('Reset all counters'));
    await tester.pumpAndSettle();
    expect(find.textContaining('2 tags'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(lab.calls, isNot(contains('resetAll')));
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('iOS navigation and dark theme', (tester) async {
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    await tester.pumpWidget(BrewGuard(Controller(Repository(Lab()), Memory())));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoTabBar), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));
}
