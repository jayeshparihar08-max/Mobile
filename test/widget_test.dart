import 'package:flutter_test/flutter_test.dart';
import 'package:ludo_king/main.dart';
import 'package:ludo_king/widgets/ludo_board.dart';
import 'package:ludo_king/widgets/ludo_dice.dart';
import 'package:ludo_king/widgets/ludo_token_widget.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets(
      'Ludo King lobby renders modes, passes a11y guidelines, and starts Quick Play',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const LudoKingApp());
      await tester.pumpAndSettle();

      expect(find.text('LUDO KING'), findsOneWidget);
      expect(find.text('ONLINE MULTIPLAYER'), findsOneWidget);
      expect(find.text('VS COMPUTER'), findsOneWidget);
      expect(find.text('PASS & PLAY'), findsOneWidget);
      expect(find.text('QUICK LUDO'), findsOneWidget);
      expect(find.text('BOARD THEMES'), findsOneWidget);

      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
      await expectLater(tester, meetsGuideline(textContrastGuideline));

      await tester.tap(find.text('ONLINE MULTIPLAYER'));
      await tester.pumpAndSettle();
      expect(find.text('Online Multiplayer'), findsOneWidget);
      expect(find.text('QUICK MATCH'), findsOneWidget);
      expect(find.text('CREATE ROOM'), findsOneWidget);
      await tester.tap(find.byTooltip('Close online lobby'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('QUICK PLAY (4P VS BOTS)'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.byType(LudoBoard), findsOneWidget);
      expect(find.byType(LudoDice), findsOneWidget);
      expect(find.byType(LudoTokenWidget), findsNWidgets(16));
    } finally {
      handle.dispose();
    }
  });

  testWidgets(
      'Pass & Play setup opens, passes a11y guidelines, and starts a 2-player match',
      (WidgetTester tester) async {
    final handle = tester.ensureSemantics();
    try {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 2.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(const LudoKingApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('PASS & PLAY'));
      await tester.pumpAndSettle();

      expect(find.text('Pass & Play Match'), findsOneWidget);
      await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
      await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      await tester.tap(find.text('2 Players'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('PLAY LUDO'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(LudoBoard), findsOneWidget);
      expect(find.byType(LudoTokenWidget), findsNWidgets(8));
      expect(find.text('CLASSIC'), findsOneWidget);
      expect(find.text('2 Players'), findsOneWidget);
      expect(find.text('TURN'), findsOneWidget);

      await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));

      // Tap the active player's dice to roll
      await tester.tap(find.byType(LudoDice));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 1200));
    } finally {
      handle.dispose();
    }
  });
}
