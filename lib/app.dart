import 'dart:async';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/notifications/alert_route.dart';
import 'package:hishab/core/router/app_router.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/app_theme.dart';
import 'package:hishab/core/theme/opening_look.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/features/backup/presentation/providers/backup_providers.dart';
import 'package:hishab/features/categories/domain/category_label.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';
import 'package:hishab/features/lock/presentation/app_lock_gate.dart';
import 'package:hishab/features/notifications/presentation/providers/notification_providers.dart';
import 'package:hishab/features/reminders/alert_watcher.dart';
import 'package:hishab/features/reminders/reminder_sync.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';
import 'package:hishab/features/transactions/data/form_draft_store.dart';

/// Root widget. A [ConsumerStatefulWidget] is a StatefulWidget that has a
/// `ref` for reading Riverpod providers, like a component using hooks.
class HishabApp extends ConsumerStatefulWidget {
  const HishabApp({super.key});

  @override
  ConsumerState<HishabApp> createState() => _HishabAppState();
}

class _HishabAppState extends ConsumerState<HishabApp> {
  /// When the app comes back to the front, a new day may have started, so
  /// what is due is worked out again.
  late final AppLifecycleListener _lifecycle;
  Timer? _midnight;

  /// Whether something changed since the automatic backup last wrote its file.
  /// True at the start, so the first time the app is left it writes one.
  bool _changed = true;
  bool _backingUp = false;

  /// The same for the copy in Google Drive, which also needs the internet, so
  /// it is tried again the next time the app is left until it works.
  bool _driveChanged = true;
  bool _driveBusy = false;

  /// When the app is left, a copy of the data goes to Downloads/Hishab (see
  /// docs/specs/backup/auto-backup.md), if it is on and something changed.
  Future<void> _saveAutoBackup() async {
    if (!_changed || _backingUp || !mounted) return;
    if (!ref.read(preferencesProvider).autoBackup) return;
    _backingUp = true;
    _changed = false;
    try {
      final saved = await ref
          .read(autoBackupServiceProvider)
          .run(ref.read(clockProvider)());
      // A problem, or nothing to save yet: try again the next time.
      if (!saved) _changed = true;
    } finally {
      _backingUp = false;
    }
  }

  /// When the app is left, the copy in Google Drive is written too, if it is
  /// on (Settings > Data) and something changed.
  Future<void> _saveDriveBackup() async {
    if (!_driveChanged || _driveBusy || !mounted) return;
    _driveBusy = true;
    try {
      final saved = await ref
          .read(driveBackupServiceProvider)
          .run(ref.read(clockProvider)());
      if (saved) _driveChanged = false;
    } finally {
      _driveBusy = false;
    }
  }

  @override
  void initState() {
    super.initState();
    // Made here, not where it is declared: a `late` field with a value is only
    // made when it is first used, and nothing uses it until the app ends.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _takeInNewDay();
        _waitForTomorrow();
      },
      onPause: () {
        _saveAutoBackup();
        _saveDriveBackup();
      },
    );
    _waitForTomorrow();
    // A tap on a notification on the phone opens the screen it is about.
    pendingNotificationRoute.addListener(_openTappedNotification);
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _openTappedNotification(),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _bringBackForm());
    ref.listenManual(
      preferencesProvider.select((p) => p.theme),
      (_, theme) => ref.read(openingLookProvider).set(theme.name),
      fireImmediately: true,
    );
  }

  /// Works out again what depends on the time: the day (it changes nothing
  /// when it is the same one), the bell, and what is due and to be reminded of.
  void _takeInNewDay() {
    ref.invalidate(todayProvider);
    ref.invalidate(notificationsProvider);
    ref.invalidate(unseenNotificationsProvider);
    ref.invalidate(reminderSyncProvider);
  }

  /// For an app left open: takes in the new day just after midnight.
  void _waitForTomorrow() {
    _midnight?.cancel();
    final now = ref.read(clockProvider)();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(
      tomorrow.difference(now) + const Duration(seconds: 1),
      () {
        _takeInNewDay();
        _waitForTomorrow();
      },
    );
  }

  /// Android may close the app while the camera takes the photo of a receipt.
  /// The entry that was being written then comes back, with the photo.
  Future<void> _bringBackForm() async {
    final draft = await ref
        .read(formDraftStoreProvider)
        .bringBack(ref.read(clockProvider)());
    if (draft == null || !mounted) return;
    final id = draft.editId;
    unawaited(
      ref
          .read(routerProvider)
          .push(
            id == null
                ? AppRoutes.addTransaction
                : AppRoutes.editTransaction(id),
          ),
    );
  }

  void _openTappedNotification() {
    final route = pendingNotificationRoute.value;
    if (route == null || !mounted) return;
    pendingNotificationRoute.value = null;
    openRouteWith(ref.read(routerProvider), route);
  }

  @override
  void dispose() {
    pendingNotificationRoute.removeListener(_openTappedNotification);
    _lifecycle.dispose();
    _midnight?.cancel();
    super.dispose();
  }

  /// Goes up when the Bangla names of categories changed under the screens.
  int _namesRound = 0;

  @override
  Widget build(BuildContext context) {
    // Adds what is due for the recurring items that add themselves, and sets
    // their reminders. Kept alive here for as long as the app runs.
    ref.watch(reminderSyncProvider);
    // Funny alerts for the budget and for habits, when an expense is written.
    ref.watch(alertWatcherProvider);
    // Entries, accounts, categories and budgets changing means a new copy.
    ref.listen(dataChangesProvider, (_, _) {
      _changed = true;
      _driveChanged = true;
    });
    final preferences = ref.watch(preferencesProvider);
    // Set before anything below is built, so every `tr` already answers in
    // the chosen language.
    setAppLanguage(preferences.language);
    // The Bangla names of the person's own categories. A form that saves one
    // has set it already; a restored backup brings others.
    final names = ref.watch(ownBanglaNamesProvider).value;
    if (names != null && !mapEquals(names, ownBanglaNames)) {
      setOwnBanglaNames(names);
      if (isBangla) _namesRound++;
    }

    return MaterialApp.router(
      // Texts are looked up while building, not through the context, so a new
      // language (or other category names) needs the whole tree to be built again. A new key does that.
      key: ValueKey((preferences.language, _namesRound)),
      scaffoldMessengerKey: ref.watch(rootMessengerKeyProvider),
      onGenerateTitle: (_) => tr('Taka Gelo Koi'),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: switch (preferences.theme) {
        ThemePreference.system => ThemeMode.system,
        ThemePreference.light => ThemeMode.light,
        ThemePreference.dark => ThemeMode.dark,
      },
      locale: preferences.language.locale,
      supportedLocales: [for (final l in AppLanguage.values) l.locale],
      // The standard texts of Flutter's own widgets (date pickers, "OK",
      // "Cancel", the text selection menu) in both languages.
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      routerConfig: ref.watch(routerProvider),
      // The letters get bigger or smaller on top of the phone's own setting,
      // and the lock of App lock covers everything.
      builder: (context, child) {
        final screens = AppLockGate(child: child ?? const SizedBox());
        final scale = preferences.textSize.scale;
        if (scale == 1.0) return screens;
        final media = MediaQuery.of(context);
        return MediaQuery(
          data: media.copyWith(
            textScaler: TextScaler.linear(media.textScaler.scale(1) * scale),
          ),
          child: screens,
        );
      },
    );
  }
}
