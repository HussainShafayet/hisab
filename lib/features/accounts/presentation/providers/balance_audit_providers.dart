import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/features/accounts/data/balance_audit_repository.dart';
import 'package:hishab/features/accounts/domain/balance_audit.dart';

final balanceAuditRepositoryProvider = Provider<BalanceAuditRepository>(
  (ref) => BalanceAuditRepository(ref.watch(appDatabaseProvider)),
);

/// The checks of one account, newest first.
final balanceAuditsProvider = StreamProvider.autoDispose
    .family<List<BalanceAudit>, int>(
      (ref, accountId) =>
          ref.watch(balanceAuditRepositoryProvider).watch(accountId),
    );
