import 'package:hishab/core/l10n/app_language.dart';
import 'package:hishab/features/settings/domain/app_features.dart';

/// How the app looks: follow the phone, or always light or dark.
enum ThemePreference { system, light, dark }

/// How the amount of a new transaction is typed.
enum AmountEntry {
  /// A plain number on the keyboard, with the calculator one tap away.
  keyboard,

  /// The calculator keypad from the start.
  calculator,
}

/// The day weeks start on, for "this week".
enum WeekStart {
  saturday(DateTime.saturday),
  sunday(DateTime.sunday),
  monday(DateTime.monday);

  const WeekStart(this.weekday);

  /// A `DateTime.weekday` value.
  final int weekday;
}

/// How big the letters of the app are, on top of the phone's own setting.
enum TextSize {
  small(0.9),
  normal(1.0),
  large(1.15),
  extraLarge(1.3);

  const TextSize(this.scale);

  /// What the size of every text is multiplied by.
  final double scale;
}

/// The names under which preferences are saved. Never rename one without a
/// migration.
abstract final class PreferenceKeys {
  static const theme = 'theme';
  static const language = 'language';
  static const defaultAccount = 'default_account';
  static const amountEntry = 'amount_entry';
  static const weekStart = 'week_start';
  static const funMode = 'fun_mode';
  static const funSounds = 'fun_sounds';
  static const budgetAlerts = 'budget_alerts';
  static const habitAlerts = 'habit_alerts';
  static const wrappedAlert = 'wrapped_alert';
  static const countReminder = 'count_reminder';
  static const dailyReminder = 'daily_reminder';
  static const dailyReminderMinutes = 'daily_reminder_minutes';
  static const budgetRollover = 'budget_rollover';
  static const textSize = 'text_size';
  static const hideBalances = 'hide_balances';
  static const hideIncome = 'hide_income';
  static const incomeLock = 'income_lock';
  static const appLock = 'app_lock';
  static const backupReminder = 'backup_reminder';
  static const autoBackup = 'auto_backup';
  static const homeMoreOpen = 'home_more_open';
  static const featureMode = 'feature_mode';
  static const featureOverrides = 'feature_overrides';
}

/// What the user chose in Settings.
class AppPreferences {
  const AppPreferences({
    this.theme = ThemePreference.system,
    this.language = AppLanguage.english,
    this.defaultAccountId,
    this.amountEntry = AmountEntry.calculator,
    this.weekStart = WeekStart.sunday,
    this.funMode = true,
    this.funSounds = true,
    this.budgetAlerts = true,
    this.habitAlerts = true,
    this.wrappedAlert = true,
    this.countReminder = false,
    this.dailyReminder = false,
    this.dailyReminderMinutes = 21 * 60,
    this.budgetRollover = false,
    this.textSize = TextSize.normal,
    this.hideBalances = false,
    this.hideIncome = false,
    this.incomeLock = false,
    this.appLock = false,
    this.backupReminder = true,
    this.autoBackup = true,
    this.homeMoreOpen = false,
    this.featureMode = FeatureMode.advanced,
    this.featureOverrides = const FeatureOverrides(),
  });

  static const defaults = AppPreferences();

  final ThemePreference theme;
  final AppLanguage language;

  /// The account a new transaction starts with. Null means the one used last.
  final int? defaultAccountId;
  final AmountEntry amountEntry;
  final WeekStart weekStart;

  /// Takka the coin, little jokes and celebrations. Off makes a plain app.
  final bool funMode;

  /// Notifications play their own funny sound. Off uses the phone's usual one.
  final bool funSounds;

  /// A notification when the month's budget is nearly used up or crossed.
  final bool budgetAlerts;

  /// A notification when the same kind of spending keeps coming back.
  final bool habitAlerts;

  /// A notification when the month's wrapped is ready.
  final bool wrappedAlert;

  /// A reminder on Fridays to count the money (balance audit).
  final bool countReminder;

  /// A reminder every evening to write the day's entries, unless they were
  /// already written.
  final bool dailyReminder;

  /// The time of that reminder, in minutes after midnight.
  final int dailyReminderMinutes;

  /// What is left of a budget at the end of a month is added to the same
  /// budget of the next month.
  final bool budgetRollover;

  /// The size of the letters, on top of the phone's own setting.
  final TextSize textSize;

  /// Home shows dots instead of the balances.
  final bool hideBalances;

  /// Income is shown as dots and a bar (how much of it is spent) instead of
  /// amounts, until it is tapped.
  final bool hideIncome;

  /// The phone's lock is asked before income is shown. It belongs to this
  /// phone: a restore leaves it alone.
  final bool incomeLock;

  /// Whether income is drawn as dots. The lock counts on its own, so restoring
  /// a backup made without Hide income does not uncover it.
  bool get incomeCovered => hideIncome || incomeLock;

  /// Asks for the phone's screen lock when the app opens, and hides it in the
  /// recent apps.
  final bool appLock;

  /// A card on Home asks for a backup when it has been two weeks.
  final bool backupReminder;

  /// A copy of the data is written to Downloads/Hishab whenever the app is
  /// left, so it is still there if the app is removed.
  final bool autoBackup;

  /// The part of Home with the streak, tips and the mascot is open. It is
  /// closed until the person opens it.
  final bool homeMoreOpen;

  /// How much of the app is offered (Simple, Medium or Advanced). A phone that
  /// never saved one had the app before modes, so it is Advanced: nothing that
  /// was there goes away.
  final FeatureMode featureMode;

  /// The features switched on or off by hand, on top of [featureMode].
  final FeatureOverrides featureOverrides;

  AppPreferences copyWith({
    ThemePreference? theme,
    AppLanguage? language,
    int? Function()? defaultAccountId,
    AmountEntry? amountEntry,
    WeekStart? weekStart,
    bool? funMode,
    bool? funSounds,
    bool? budgetAlerts,
    bool? habitAlerts,
    bool? wrappedAlert,
    bool? countReminder,
    bool? dailyReminder,
    int? dailyReminderMinutes,
    bool? budgetRollover,
    TextSize? textSize,
    bool? hideBalances,
    bool? hideIncome,
    bool? incomeLock,
    bool? appLock,
    bool? backupReminder,
    bool? autoBackup,
    bool? homeMoreOpen,
    FeatureMode? featureMode,
    FeatureOverrides? featureOverrides,
  }) => AppPreferences(
    theme: theme ?? this.theme,
    language: language ?? this.language,
    defaultAccountId: defaultAccountId == null
        ? this.defaultAccountId
        : defaultAccountId(),
    amountEntry: amountEntry ?? this.amountEntry,
    weekStart: weekStart ?? this.weekStart,
    funMode: funMode ?? this.funMode,
    funSounds: funSounds ?? this.funSounds,
    budgetAlerts: budgetAlerts ?? this.budgetAlerts,
    habitAlerts: habitAlerts ?? this.habitAlerts,
    wrappedAlert: wrappedAlert ?? this.wrappedAlert,
    countReminder: countReminder ?? this.countReminder,
    dailyReminder: dailyReminder ?? this.dailyReminder,
    dailyReminderMinutes: dailyReminderMinutes ?? this.dailyReminderMinutes,
    budgetRollover: budgetRollover ?? this.budgetRollover,
    textSize: textSize ?? this.textSize,
    hideBalances: hideBalances ?? this.hideBalances,
    hideIncome: hideIncome ?? this.hideIncome,
    incomeLock: incomeLock ?? this.incomeLock,
    appLock: appLock ?? this.appLock,
    backupReminder: backupReminder ?? this.backupReminder,
    autoBackup: autoBackup ?? this.autoBackup,
    homeMoreOpen: homeMoreOpen ?? this.homeMoreOpen,
    featureMode: featureMode ?? this.featureMode,
    featureOverrides: featureOverrides ?? this.featureOverrides,
  );

  /// Reads saved preferences. Anything missing or not understood (a value
  /// from a newer version of the app, say) falls back to its default.
  factory AppPreferences.fromMap(Map<String, String> saved) {
    T pick<T extends Enum>(List<T> values, String key, T fallback) {
      final name = saved[key];
      for (final value in values) {
        if (value.name == name) return value;
      }
      return fallback;
    }

    return AppPreferences(
      theme: pick(ThemePreference.values, PreferenceKeys.theme, defaults.theme),
      language: pick(
        AppLanguage.values,
        PreferenceKeys.language,
        defaults.language,
      ),
      defaultAccountId: int.tryParse(
        saved[PreferenceKeys.defaultAccount] ?? '',
      ),
      amountEntry: pick(
        AmountEntry.values,
        PreferenceKeys.amountEntry,
        defaults.amountEntry,
      ),
      weekStart: pick(
        WeekStart.values,
        PreferenceKeys.weekStart,
        defaults.weekStart,
      ),
      // Only an explicit "false" turns it off.
      funMode: saved[PreferenceKeys.funMode] != 'false',
      funSounds: saved[PreferenceKeys.funSounds] != 'false',
      budgetAlerts: saved[PreferenceKeys.budgetAlerts] != 'false',
      habitAlerts: saved[PreferenceKeys.habitAlerts] != 'false',
      wrappedAlert: saved[PreferenceKeys.wrappedAlert] != 'false',
      countReminder: saved[PreferenceKeys.countReminder] == 'true',
      // Off until the person turns it on.
      dailyReminder: saved[PreferenceKeys.dailyReminder] == 'true',
      dailyReminderMinutes: _minutesOfDay(
        saved[PreferenceKeys.dailyReminderMinutes],
        defaults.dailyReminderMinutes,
      ),
      // Off until the person turns it on.
      budgetRollover: saved[PreferenceKeys.budgetRollover] == 'true',
      textSize: pick(
        TextSize.values,
        PreferenceKeys.textSize,
        defaults.textSize,
      ),
      // Off until the person turns it on.
      hideBalances: saved[PreferenceKeys.hideBalances] == 'true',
      hideIncome: saved[PreferenceKeys.hideIncome] == 'true',
      incomeLock: saved[PreferenceKeys.incomeLock] == 'true',
      appLock: saved[PreferenceKeys.appLock] == 'true',
      // Only an explicit "false" turns it off.
      backupReminder: saved[PreferenceKeys.backupReminder] != 'false',
      autoBackup: saved[PreferenceKeys.autoBackup] != 'false',
      // Closed until the person opens it.
      homeMoreOpen: saved[PreferenceKeys.homeMoreOpen] == 'true',
      // Missing or not understood: the app was there before modes.
      featureMode: featureModeFromSaved(saved[PreferenceKeys.featureMode]),
      featureOverrides: FeatureOverrides.parse(
        saved[PreferenceKeys.featureOverrides],
      ),
    );
  }

  /// What to save: every preference by its key, with null for one that is
  /// not set (the default account), which means "remove it".
  Map<String, String?> toMap() => {
    PreferenceKeys.theme: theme.name,
    PreferenceKeys.language: language.name,
    PreferenceKeys.defaultAccount: defaultAccountId?.toString(),
    PreferenceKeys.amountEntry: amountEntry.name,
    PreferenceKeys.weekStart: weekStart.name,
    PreferenceKeys.funMode: funMode.toString(),
    PreferenceKeys.funSounds: funSounds.toString(),
    PreferenceKeys.budgetAlerts: budgetAlerts.toString(),
    PreferenceKeys.habitAlerts: habitAlerts.toString(),
    PreferenceKeys.wrappedAlert: wrappedAlert.toString(),
    PreferenceKeys.countReminder: countReminder.toString(),
    PreferenceKeys.dailyReminder: dailyReminder.toString(),
    PreferenceKeys.dailyReminderMinutes: dailyReminderMinutes.toString(),
    PreferenceKeys.budgetRollover: budgetRollover.toString(),
    PreferenceKeys.textSize: textSize.name,
    PreferenceKeys.hideBalances: hideBalances.toString(),
    PreferenceKeys.hideIncome: hideIncome.toString(),
    PreferenceKeys.incomeLock: incomeLock.toString(),
    PreferenceKeys.appLock: appLock.toString(),
    PreferenceKeys.backupReminder: backupReminder.toString(),
    PreferenceKeys.autoBackup: autoBackup.toString(),
    PreferenceKeys.homeMoreOpen: homeMoreOpen.toString(),
    PreferenceKeys.featureMode: featureMode.name,
    PreferenceKeys.featureOverrides: featureOverrides.isEmpty
        ? null
        : featureOverrides.encode(),
  };

  /// A saved time of day, or [fallback] when it is missing or not a time.
  static int _minutesOfDay(String? saved, int fallback) {
    final minutes = int.tryParse(saved ?? '');
    return minutes != null && minutes >= 0 && minutes < 24 * 60
        ? minutes
        : fallback;
  }

  @override
  bool operator ==(Object other) =>
      other is AppPreferences &&
      other.theme == theme &&
      other.language == language &&
      other.defaultAccountId == defaultAccountId &&
      other.amountEntry == amountEntry &&
      other.weekStart == weekStart &&
      other.funMode == funMode &&
      other.funSounds == funSounds &&
      other.budgetAlerts == budgetAlerts &&
      other.habitAlerts == habitAlerts &&
      other.wrappedAlert == wrappedAlert &&
      other.countReminder == countReminder &&
      other.dailyReminder == dailyReminder &&
      other.dailyReminderMinutes == dailyReminderMinutes &&
      other.budgetRollover == budgetRollover &&
      other.textSize == textSize &&
      other.hideBalances == hideBalances &&
      other.hideIncome == hideIncome &&
      other.incomeLock == incomeLock &&
      other.appLock == appLock &&
      other.backupReminder == backupReminder &&
      other.autoBackup == autoBackup &&
      other.homeMoreOpen == homeMoreOpen &&
      other.featureMode == featureMode &&
      other.featureOverrides == featureOverrides;

  @override
  int get hashCode => Object.hashAll([
    theme,
    language,
    defaultAccountId,
    amountEntry,
    weekStart,
    funMode,
    funSounds,
    budgetAlerts,
    habitAlerts,
    wrappedAlert,
    countReminder,
    dailyReminder,
    dailyReminderMinutes,
    budgetRollover,
    textSize,
    hideBalances,
    hideIncome,
    incomeLock,
    appLock,
    backupReminder,
    autoBackup,
    homeMoreOpen,
    featureMode,
    featureOverrides,
  ]);
}
