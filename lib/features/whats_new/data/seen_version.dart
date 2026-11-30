import 'package:hishab/core/app_info.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/backup/domain/backup_settings.dart';

/// Called as the app starts. The first time, it notes which version has been
/// seen: an app with entries already in it came from an earlier version, so its
/// news is still to be shown; an empty one is new and has nothing to catch up
/// on.
Future<void> noteInstalledVersion(AppDatabase db) async {
  final saved = await db.settingsDao.getAll();
  if (saved.containsKey(seenVersionKey)) return;
  final used = await (db.select(db.transactions)..limit(1)).get();
  await db.settingsDao.put(seenVersionKey, used.isEmpty ? appVersion : '');
}

/// The news of this version was opened or put away.
Future<void> markNewsSeen(AppDatabase db) =>
    db.settingsDao.put(seenVersionKey, appVersion);

/// Whether Home should point to the news: a version was noted and it is not
/// this one.
bool newsPending(Map<String, String> settings) {
  final seen = settings[seenVersionKey];
  return seen != null && seen != appVersion;
}
