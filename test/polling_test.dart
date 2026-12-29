import 'dart:async';

import 'package:brewguard/controller.dart';
import 'package:brewguard/device.dart';
import 'package:brewguard/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'controller_test.dart' show Lab, Memory;

class _DelayedLab extends Lab {
  Completer<void>? gate;
  String revision = 'a';
  bool local = false;
  int reads = 0;

  @override
  Future<Json> send(Device d, Json request) async {
    if (request['op'] == 'status') {
      reads++;
      await gate?.future;
    }
    final reply = await super.send(d, request);
    reply['rev'] = revision;
    if (request['op'] == 'status') reply['data']['busy'] = local;
    return reply;
  }
}

Controller _controller(_DelayedLab lab) {
  final vault = Memory()..items = [Device.pair('localhost', 'c' * 64)];
  return Controller(Repository(lab), vault);
}

void main() {
  testWidgets(
    'automatic reads keep controls, scroll position and page layout stable',
    (tester) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      final lab = _DelayedLab();
      final c = _controller(lab);
      await tester.pumpWidget(BrewGuard(c));
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.tune_rounded));
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView), const Offset(0, -180));
      await tester.pumpAndSettle();
      final scroll = tester
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position;
      final offset = scroll.pixels;
      final row = find.text('Brew duration');
      final y = tester.getTopLeft(row).dy;
      lab.gate = Completer<void>();
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(seconds: 2));
      }
      await tester.pump();
      expect(lab.reads, 2);
      expect(c.busy, isFalse);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expect(
        tester
            .widget<ListTile>(
              find.ancestor(of: row, matching: find.byType(ListTile)),
            )
            .onTap,
        isNotNull,
      );
      expect(tester.getTopLeft(row).dy, y);
      expect(scroll.pixels, offset);
      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(seconds: 2));
      }
      expect(lab.reads, 2);
      lab.gate!.complete();
      await tester.pumpAndSettle();
      expect(tester.getTopLeft(row).dy, y);
      expect(scroll.pixels, offset);
      await tester.pumpWidget(const SizedBox());
    },
  );

  test('polling keeps cached values, reports real changes and coalesces manual refresh', () async {
    final lab = _DelayedLab();
    final c = _controller(lab);
    await c.init();
    final tags = c.snapshot!.tags;
    lab.gate = Completer<void>();
    final first = c.poll();
    final second = c.poll();
    expect(c.busy, isFalse);
    expect(c.snapshot!.tags, same(tags));
    expect(lab.reads, 2);
    final manual = c.refresh();
    expect(c.busy, isTrue);
    lab.gate!.complete();
    expect(await first, isTrue);
    expect(await second, isTrue);
    expect(await manual, isTrue);
    expect(lab.reads, 2);
    expect(c.busy, isFalse);
    var updates = 0;
    c.addListener(() => updates++);
    lab.local = true;
    await c.poll();
    expect(c.snapshot!.info['busy'], isTrue);
    expect(updates, 1);
    lab.local = false;
    lab.duration = 38;
    lab.revision = 'b';
    await c.poll();
    expect(c.snapshot!.info['seconds'], 38);
    expect(updates, 2);
  });

  test(
    'an edit waits for the current read and rechecks the revision',
    () async {
      final lab = _DelayedLab();
      final c = _controller(lab);
      await c.init();
      lab.gate = Completer<void>();
      final reading = c.poll();
      final edit = c.change('resetAll', {'confirm': true}, 'a');
      expect(c.busy, isTrue);
      expect(await c.poll(), isFalse);
      expect(lab.calls, isNot(contains('resetAll')));
      lab.revision = 'b';
      lab.gate!.complete();
      await reading;
      expect(await edit, isFalse);
      expect(c.error, 'conflict');
      expect(lab.calls, isNot(contains('resetAll')));
    },
  );

  test('disconnect ignores the late response from a pending poll', () async {
    final lab = _DelayedLab();
    final c = _controller(lab);
    await c.init();
    lab.gate = Completer<void>();
    final reading = c.poll();
    c.disconnect();
    lab.gate!.complete();
    expect(await reading, isFalse);
    expect(c.selected, isNull);
    expect(c.snapshot, isNull);
    expect(c.online, isFalse);
    expect(c.error, isNull);
  });

  test(
    'background failures remain visible and auth failure clears sensitive data',
    () async {
      final lab = _DelayedLab();
      final c = _controller(lab);
      await c.init();
      lab.failure = 'timeout';
      expect(await c.poll(), isFalse);
      expect(c.online, isFalse);
      expect(c.snapshot!.total, 9);
      expect(c.error, 'timeout');
      lab.failure = null;
      expect(await c.poll(), isTrue);
      expect(c.online, isTrue);
      expect(c.error, isNull);
      lab.failure = 'auth';
      expect(await c.poll(), isFalse);
      expect(c.error, 'auth');
      expect(c.snapshot, isNull);
      expect(c.online, isFalse);
    },
  );
}
