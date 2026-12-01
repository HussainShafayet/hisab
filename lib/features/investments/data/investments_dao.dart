import 'package:drift/drift.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/investments/data/investments_table.dart';
import 'package:hishab/features/investments/domain/investment.dart';

part 'investments_dao.g.dart';

/// An investment row with its sums, in poisha.
typedef InvestmentRowWithSums = ({
  InvestmentRow investment,
  int putIn,
  int profit,
  int takenBack,
  int shared,
  int othersIn,
  int othersBack,
});

@DriftAccessor(tables: [Investments, InvestmentEntries])
class InvestmentsDao extends DatabaseAccessor<AppDatabase>
    with _$InvestmentsDaoMixin {
  InvestmentsDao(super.attachedDatabase);

  Expression<int> _sumOf(InvestmentEntryKind kind) => investmentEntries.amount
      .sum(filter: investmentEntries.kind.equals(kind.name));

  /// A sum of the lines of each kind.
  Map<InvestmentEntryKind, Expression<int>> _sums() => {
    for (final kind in InvestmentEntryKind.values) kind: _sumOf(kind),
  };

  JoinedSelectStatement<HasResultSet, dynamic> _withSums(
    Map<InvestmentEntryKind, Expression<int>> sums,
  ) {
    return select(investments).join([
        leftOuterJoin(
          investmentEntries,
          investmentEntries.investmentId.equalsExp(investments.id),
        ),
      ])
      ..addColumns(sums.values)
      ..groupBy([investments.id])
      ..orderBy([OrderingTerm.asc(investments.id)]);
  }

  InvestmentRowWithSums _row(
    TypedResult row,
    Map<InvestmentEntryKind, Expression<int>> sums,
  ) {
    int of(InvestmentEntryKind kind) => row.read(sums[kind]!) ?? 0;
    return (
      investment: row.readTable(investments),
      putIn: of(InvestmentEntryKind.putIn),
      profit: of(InvestmentEntryKind.profit),
      takenBack: of(InvestmentEntryKind.takeBack),
      shared: of(InvestmentEntryKind.profitShare),
      othersIn: of(InvestmentEntryKind.othersIn),
      othersBack: of(InvestmentEntryKind.othersBack),
    );
  }

  /// Every investment, oldest first, with the sum of each kind of its lines.
  Stream<List<InvestmentRowWithSums>> watchWithSums() {
    final sums = _sums();
    return _withSums(sums)
        .watch()
        .map((rows) => [for (final row in rows) _row(row, sums)]);
  }

  Future<InvestmentRowWithSums?> getWithSums(int id) async {
    final sums = _sums();
    final query = _withSums(sums)..where(investments.id.equals(id));
    final row = await query.getSingleOrNull();
    return row == null ? null : _row(row, sums);
  }

  Future<InvestmentRow?> getInvestment(int id) =>
      (select(investments)..where((i) => i.id.equals(id))).getSingleOrNull();

  Future<List<InvestmentRow>> getAllInvestments() =>
      (select(investments)..orderBy([(i) => OrderingTerm.asc(i.id)])).get();

  Future<List<InvestmentEntryRow>> getAllEntries() => (select(
    investmentEntries,
  )..orderBy([(e) => OrderingTerm.asc(e.id)])).get();

  /// The lines of an investment, oldest first.
  Future<List<InvestmentEntryRow>> getEntries(int investmentId) =>
      (select(investmentEntries)
            ..where((e) => e.investmentId.equals(investmentId))
            ..orderBy([(e) => OrderingTerm.asc(e.id)]))
          .get();

  /// The lines of an investment, newest first.
  Stream<List<InvestmentEntryRow>> watchEntries(int investmentId) =>
      (select(investmentEntries)
            ..where((e) => e.investmentId.equals(investmentId))
            ..orderBy([
              (e) => OrderingTerm.desc(e.date),
              (e) => OrderingTerm.desc(e.id),
            ]))
          .watch();

  Future<InvestmentEntryRow?> getEntry(int id) => (select(
    investmentEntries,
  )..where((e) => e.id.equals(id))).getSingleOrNull();

  Future<int> insertInvestment(InvestmentsCompanion investment) =>
      into(investments).insert(investment);

  Future<bool> updateInvestment(InvestmentRow investment) =>
      update(investments).replace(investment);

  /// Deletes the investment and, with it, its lines.
  Future<int> deleteInvestment(int id) =>
      (delete(investments)..where((i) => i.id.equals(id))).go();

  Future<int> insertEntry(InvestmentEntriesCompanion entry) =>
      into(investmentEntries).insert(entry);

  Future<bool> updateEntry(InvestmentEntryRow entry) =>
      update(investmentEntries).replace(entry);

  /// The shares paid out of the profit line [profitEntryId].
  Future<List<InvestmentEntryRow>> getSharesOf(int profitEntryId) => (select(
    investmentEntries,
  )..where((e) => e.sourceEntryId.equals(profitEntryId))).get();

  Future<int> deleteEntry(int id) =>
      (delete(investmentEntries)..where((e) => e.id.equals(id))).go();
}
