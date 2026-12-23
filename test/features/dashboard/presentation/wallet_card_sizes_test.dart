import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/accounts/domain/account.dart';
import 'package:hishab/features/accounts/domain/account_type.dart';
import 'package:hishab/features/accounts/presentation/widgets/account_card.dart';
import 'package:hishab/features/dashboard/presentation/widgets/dashboard_cards.dart';

import '../../../helpers/fonts.dart';

Account _account(String name, AccountType type) => Account(
  id: 1,
  name: name,
  type: type,
  openingBalance: 0,
  includeInTotal: true,
  isArchived: false,
);

/// A card the way Home's strip draws it: [screen] wide, letters [scale] times
/// the usual size.
Future<void> _pump(
  WidgetTester tester, {
  required double screen,
  required double scale,
  required Account account,
  bool hide = false,
}) async {
  tester.view.physicalSize = Size(screen, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(
    MaterialApp(
      builder: (context, child) => MediaQuery(
        data: MediaQuery.of(context)
            .copyWith(textScaler: TextScaler.linear(scale)),
        child: child!,
      ),
      home: Scaffold(
        body: Builder(
          builder: (context) => Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: walletCardWidth(MediaQuery.sizeOf(context).width),
              child: AccountCard(
                account: account,
                balance: 1234567,
                hideBalance: hide,
                showAllowance: false,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// How wide the column with the name is. (The test font is as wide as it is
/// tall for every letter, so a name cannot be measured here: the room it has
/// can.)
double _nameRoom(WidgetTester tester, String name) => tester
    .getSize(
      find.ancestor(of: find.text(name), matching: find.byType(Expanded)).first,
    )
    .width;

void main() {
  group('walletCardWidth', () {
    test('is the same on a phone of any common width', () {
      expect(walletCardWidth(427), 280);
      expect(walletCardWidth(412), 280);
      expect(walletCardWidth(360), 280);
      expect(walletCardWidth(320), 280);
    });

    test('shrinks to fit a very small screen, with its margins', () {
      expect(walletCardWidth(300), 268);
      expect(walletCardWidth(240), 208);
    });

    test('is never narrower than a card can be drawn', () {
      expect(walletCardWidth(100), 200);
    });

    test('stops growing on a tablet', () {
      expect(walletCardWidth(1280), 280);
    });
  });

  group('a wallet card on Home', () {
    for (final screen in [320.0, 360.0, 427.0, 800.0]) {
      testWidgets('gives the name room for "Money Bag", '
          '${screen.toInt()} wide', (tester) async {
        await _pump(
          tester,
          screen: screen,
          scale: 1,
          account: _account('Money Bag', AccountType.mobileBanking),
        );
        // It was 79 when the card was 250 wide; "Money Bag" needs about 80.
        expect(_nameRoom(tester, 'Money Bag'), greaterThanOrEqualTo(90));
        expect(tester.takeException(), isNull);
      });
    }

    for (final scale in [1.0, 1.3, 2.0]) {
      for (final screen in [320.0, 427.0]) {
        testWidgets('does not overflow, letters x$scale, '
            '${screen.toInt()} wide', (tester) async {
          for (final hide in [false, true]) {
            await _pump(
              tester,
              screen: screen,
              scale: scale,
              account: _account(
                'A very long account name for one wallet',
                AccountType.bank,
              ),
              hide: hide,
            );
            expect(tester.takeException(), isNull, reason: 'hide: $hide');
          }
        });
      }
    }
  });

  group('with the real font', () {
    bool cut(WidgetTester tester, String text) => tester
        .renderObject<RenderParagraph>(
          find.descendant(
            of: find.byType(AccountCard),
            matching: find.text(text),
          ),
        )
        .didExceedMaxLines;

    for (final screen in [320.0, 360.0, 427.0]) {
      testWidgets('"Money Bag" and "Mobile banking" are whole, '
          '${screen.toInt()} wide', (tester) async {
        await tester.runAsync(loadRealFonts);
        await _pump(
          tester,
          screen: screen,
          scale: 1,
          account: _account('Money Bag', AccountType.mobileBanking),
        );
        expect(cut(tester, 'Money Bag'), isFalse);
        expect(cut(tester, 'Mobile banking'), isFalse);
      });
    }
  });
}
