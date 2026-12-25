import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';
import 'package:hishab/features/transactions/data/receipt_picker.dart';
import 'package:hishab/features/transactions/domain/form_draft.dart';

/// Keeps the entry form while the camera or the photo picker is open, and
/// brings it back when the app was closed in the meantime.
class FormDraftStore {
  FormDraftStore(this._db, this._picker);

  final AppDatabase _db;
  final ReceiptPicker _picker;

  ({FormDraft draft, Uint8List? photo})? _waiting;

  Future<void> keep(FormDraft draft) =>
      _db.settingsDao.put(entryDraftKey, draft.encode());

  Future<void> forget() => _db.settingsDao.put(entryDraftKey, null);

  /// At the start of the app: the form that was left behind, if any, with the
  /// photo that was taken. It waits for the form to [take] it, and is only
  /// brought back once.
  Future<FormDraft?> bringBack(DateTime now) async {
    final text = (await _db.settingsDao.getAll())[entryDraftKey];
    if (text == null) return null;
    await forget();
    final photo = await _picker.lost();
    final draft = FormDraft.decode(text);
    if (draft == null || !draft.isFresh(now)) return null;
    _waiting = (draft: draft, photo: photo);
    return draft;
  }

  /// What waits for the form of the entry [editId] (null for a new one).
  ({FormDraft draft, Uint8List? photo})? take(int? editId) {
    final waiting = _waiting;
    if (waiting == null || waiting.draft.editId != editId) return null;
    _waiting = null;
    return waiting;
  }
}

final formDraftStoreProvider = Provider<FormDraftStore>(
  (ref) => FormDraftStore(
    ref.watch(appDatabaseProvider),
    ref.watch(receiptPickerProvider),
  ),
);
