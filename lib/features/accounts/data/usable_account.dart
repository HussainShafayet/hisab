import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/utils/validation_exception.dart';

/// The rule for an account that something new is written on, the same for
/// entries, loans and investments.
extension UsableAccount on AppDatabase {
  /// Throws when account [id] is not there or is archived. No account (null)
  /// is fine, and so is an archived one that is [unchanged] in an edit.
  Future<void> requireUsableAccount(int? id, {int? unchanged}) async {
    if (id == null) return;
    final account = await accountsDao.getById(id);
    if (account == null) throw ValidationException(tr('Account not found.'));
    if (account.isArchived && id != unchanged) {
      throw ValidationException(
        tr('The account "{name}" is archived.', {'name': account.name}),
      );
    }
  }
}
