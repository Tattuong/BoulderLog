import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'factory_test.dart';
import 'package:app_boulderlog/main.dart';
import 'package:app_boulderlog/config.dart';
import 'package:app_boulderlog/ui.dart';
import 'package:app_boulderlog/wallet.dart';
import 'package:app_boulderlog/activity.dart';

Future<void> boot(WidgetTester t, Wallet w) async {
  await initialize(w);
  await t.pumpWidget(Root(w, FakePlay(w)));
  await t.pumpAndSettle();
}

void main() {
  test('Send once after a project and keep the best grade', () async {
    final w = Wallet(Memory());
    final e = <String, dynamic>{'id': 'a', 'sent': false, 'grade': 5};
    await record(w, e);
    expect(w.coins, 0);
    e['sent'] = true;
    await record(w, e);
    await record(w, e);
    expect(bestGrade(w.groups), 5);
    expect(w.groups.length, 1);
    expect(w.coins, 2);
  });
  testWidgets('Log a project, change it to a send, resume trends', (t) async {
    final w = Wallet(Memory());
    await boot(t, w);
    await tap(t, find.byTooltip('Higher grade'));
    await tap(t, find.text('Project'));
    await t.enterText(find.byType(TextField).first, 'Orange');
    await tap(t, find.byTooltip('Plus attempt'));
    await tap(t, find.text('Save climb'));
    expect(w.groups.single['tries'], 2);
    await tap(t, find.text('Orange'));
    await tap(t, find.text('Still working'));
    await tap(t, find.text('Save climb'));
    expect(w.coins, 2);
    await t.pumpWidget(const SizedBox());
    await boot(t, Wallet(w.box));
    await tap(t, find.text('Trends'));
    expect(find.textContaining('Best grade V4'), findsOneWidget);
  });
  testWidgets(
    'Use each Shop option from a compact phone, return to home and reset',
    (t) async {
      t.view.physicalSize = const Size(360, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final w = Wallet(Memory());
      await w.deliver(packs.keys.last, 'test');

      await boot(t, w);
      for (final item in Item.values) {
        await tap(t, find.byTooltip('Shop'));
        final section = switch (item.category) {
          Category.theme => 'Colors',
          Category.skin => 'Badges',
          Category.wallpaper => 'Scenes',
          Category.tools => 'Tools',
        };
        await tap(t, find.text(section));
        final button = find.byKey(ValueKey(item.name));
        if (button.evaluate().isEmpty) {
          await t.scrollUntilVisible(
            button,
            110,
            scrollable: find.byType(Scrollable).last,
          );
        }
        await tap(t, button);
        expect(w.active(item), true);
        await t.pageBack();
        await t.pumpAndSettle();
        expect(
          Theme.of(t.element(find.byType(Home))).colorScheme.primary,
          w.tone,
        );
        if (item.category == Category.wallpaper) expect(w.tint, isNotNull);
        if (item == Item.twice) expect(w.multiplier, 2);

        if (item.category == Category.skin) {
          expect(
            t
                .widget<Icon>(
                  find.byIcon(item == Item.rare ? Icons.terrain : Icons.route),
                )
                .color,
            item == Item.first
                ? const Color(0xff10657b)
                : item == Item.second
                ? const Color(0xffac3621)
                : const Color(0xff866008),
          );
        }
        if (item == Item.toolA) {
          expect(find.textContaining('Send rate'), findsOneWidget);
        }
        if (item == Item.toolB) {
          expect(find.byTooltip('Copy log'), findsOneWidget);
        }
        if (item == Item.toolC) {
          await tap(t, find.text('Trends'));
          await t.drag(find.byType(CustomScrollView), const Offset(0, -500));
          await t.pumpAndSettle();
          expect(find.text('Sends by grade'), findsOneWidget);
          await t.drag(find.byType(CustomScrollView), const Offset(0, 500));
          await t.pumpAndSettle();
        }
      }
      await w.resetLook();
      await t.pumpAndSettle();
      expect(w.tint, isNull);
      t.view.physicalSize = const Size(640, 320);
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    },
  );
}
