import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/files/file_gateway.dart';
import 'package:hishab/core/utils/dates.dart';
import 'package:hishab/features/reports/domain/account_total.dart';
import 'package:hishab/features/reports/domain/category_total.dart';
import 'package:hishab/features/reports/domain/period_totals.dart';
import 'package:hishab/features/reports/domain/report_data.dart';
import 'package:hishab/features/reports/presentation/report_pdf.dart';
import 'package:hishab/features/transactions/domain/transaction_type.dart';

import '../../../helpers/fake_file_gateway.dart';
import '../../../helpers/fixtures.dart';
import '../../../helpers/pump_app.dart';

ReportData report({int categories = 3}) => ReportData(
  range: monthRange(DateTime(2026, 10)),
  totals: const PeriodTotals(income: 5000000, expense: 3000000),
  previousRange: monthRange(DateTime(2026, 9)),
  previousTotals: const PeriodTotals(income: 0, expense: 0),
  categories: [
    for (var i = 0; i < categories; i++)
      CategoryTotal(
        categoryId: i,
        name: 'Category $i',
        icon: 'category',
        color: 0xFF1565C0,
        total: 1000 * (categories - i),
      ),
  ],
  months: const [],
  topExpenses: const [],
  accounts: const [
    AccountTotal(accountId: 1, name: 'Cash', income: 5000000, expense: 100),
  ],
);

int pageCount(Uint8List pdf) => int.parse(
  RegExp(r'/Count (\d+)').firstMatch(latin1.decode(pdf))!.group(1)!,
);

void main() {
  testWidgets('a short report is one page, a long one goes on', (tester) async {
    await tester.runAsync(() async {
      Future<int> pages(int categories) async => pageCount(
        await buildReportPdf(
          report(categories: categories),
          period: 'October 2026',
          madeAt: DateTime(2026, 10, 11),
        ),
      );
      expect(await pages(3), 1);
      expect(await pages(40), 2);
    });
  });

  testWidgets('without income the file is another one', (tester) async {
    await tester.runAsync(() async {
      Future<Uint8List> make({required bool withIncome}) => buildReportPdf(
        report(),
        period: 'October 2026',
        madeAt: DateTime(2026, 10, 11),
        withIncome: withIncome,
      );
      final all = await make(withIncome: true);
      final less = await make(withIncome: false);
      expect(less, isNot(all));
      expect(less, await make(withIncome: false));
    });
  });

  testWithDatabase('the button on Reports shares the PDF', (tester, db) async {
    useTallScreen(tester);
    final b = await seedBasics(db);
    await addTransaction(
      db,
      type: TransactionType.expense,
      amount: 5000,
      accountId: b.cash,
      categoryId: b.food,
      date: DateTime(2026, 10, 5, 12),
    );
    final files = FakeFileGateway();
    await pumpAppWithDatabase(
      tester,
      db,
      overrides: [fileGatewayProvider.overrideWithValue(files)],
    );
    await tester.tap(find.text('Reports').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('report-pdf')));
    // Drawing the pages happens outside the clock of the test.
    for (var i = 0; i < 100 && files.shared.isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump();
    }

    expect(files.shared.single.fileName, 'taka-gelo-koi-2026-10-01.pdf');
    expect(files.shared.single.mimeType, 'application/pdf');
  });
}
