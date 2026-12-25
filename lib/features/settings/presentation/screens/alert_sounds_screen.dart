import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/notifications/alert_kind.dart';
import 'package:hishab/core/notifications/alert_sound_mode.dart';
import 'package:hishab/core/notifications/phone_sound.dart';
import 'package:hishab/core/notifications/reminder_scheduler.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/features/help/presentation/widgets/help_button.dart';
import 'package:hishab/features/settings/presentation/providers/alert_sound_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// The sound of each alert, with a button to hear it, and whether the phone
/// lets Taka Gelo Koi show notifications at all and plays them loud enough.
class AlertSoundsScreen extends ConsumerStatefulWidget {
  const AlertSoundsScreen({super.key});

  @override
  ConsumerState<AlertSoundsScreen> createState() => _AlertSoundsScreenState();
}

class _AlertSoundsScreenState extends ConsumerState<AlertSoundsScreen> {
  bool? _allowed;
  PhoneSoundState? _sound;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _checkAllowed();
    _checkSound();
    // Back from the phone's settings: what was wrong may be right now.
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _checkAllowed();
        _checkSound();
      },
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _checkSound() async {
    final sound = await ref.read(phoneSoundProvider).read();
    if (mounted) setState(() => _sound = sound);
  }

  /// What keeps an alert from being heard, in words.
  static String _troubleText(PhoneSoundState sound, SoundTrouble trouble) =>
      switch (trouble) {
        SoundTrouble.doNotDisturb => tr(
          'Do not disturb is on, so you may not hear the alerts.',
        ),
        SoundTrouble.silent => tr(
          'The phone is on silent or vibrate, so alerts make no sound.',
        ),
        SoundTrouble.zero => tr(
          "The phone's notification volume is at zero, so alerts make no "
          'sound.',
        ),
        SoundTrouble.low => tr(
          "The phone's notification volume is low ({volume} of {max}). You may "
          'not hear the alerts.',
          {'volume': '${sound.volume}', 'max': '${sound.max}'},
        ),
      };

  Future<void> _checkAllowed() async {
    final allowed = await ref
        .read(reminderSchedulerProvider)
        .notificationsAllowed();
    if (mounted) setState(() => _allowed = allowed);
  }

  Future<void> _allow() async {
    final allowed = await ref
        .read(reminderSchedulerProvider)
        .requestPermission();
    if (mounted) setState(() => _allowed = allowed);
  }

  /// Shows the alert right now with the sound chosen for it.
  Future<void> _test(AlertKind kind) async {
    final messenger = ScaffoldMessenger.of(context);
    final scheduler = ref.read(reminderSchedulerProvider);
    if (!await scheduler.notificationsAllowed() &&
        !await scheduler.requestPermission()) {
      if (!mounted) return;
      setState(() => _allowed = false);
      messenger.showError(
        tr(
          'Notifications are off for Taka Gelo Koi. Turn them on in the phone '
          'settings, under Apps > Taka Gelo Koi > Notifications.',
        ),
      );
      return;
    }
    if (mounted) setState(() => _allowed = true);
    await scheduler.showNow(
      Reminder(
        id: 800000000 + kind.index,
        kind: kind,
        title: tr('Test: {name}', {'name': kind.label}),
        body: tr('This is how this alert sounds.'),
        when: ref.read(clockProvider)(),
      ),
      funSounds: ref.read(preferencesProvider).funSounds,
      overrides: ref.read(alertSoundOverridesProvider).value ?? const {},
    );
    await _checkSound();
    final sound = _sound;
    final trouble = sound?.trouble;
    if (sound != null && trouble != null) {
      messenger.showMessage(_troubleText(sound, trouble));
      return;
    }
    messenger.showMessage(
      tr('Sent. If you hear nothing, check the phone is not on silent.'),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.financeColors;
    final funSounds = ref.watch(preferencesProvider.select((p) => p.funSounds));
    final overrides = ref.watch(alertSoundOverridesProvider).value ?? const {};
    final sound = _sound;
    final trouble = sound?.trouble;

    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Alert sounds')),
        actions: const [HelpButton('alerts')],
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: [
          Card(
            key: const ValueKey('alerts-status'),
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    _allowed == false
                        ? Icons.notifications_off_outlined
                        : Icons.notifications_active_outlined,
                    color: _allowed == false
                        ? colors.warning
                        : theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      _allowed == null
                          ? tr('Checking notifications...')
                          : _allowed!
                          ? tr('Notifications are allowed.')
                          : tr('Notifications are off for Taka Gelo Koi.'),
                      key: const ValueKey('alerts-status-text'),
                    ),
                  ),
                  if (_allowed == false)
                    FilledButton.tonal(
                      key: const ValueKey('alerts-allow'),
                      onPressed: _allow,
                      child: Text(tr('Allow')),
                    ),
                ],
              ),
            ),
          ),
          if (sound != null && trouble != null)
            Card(
              key: const ValueKey('alerts-volume'),
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          trouble == SoundTrouble.low
                              ? Icons.volume_down_outlined
                              : Icons.volume_off_outlined,
                          color: colors.warning,
                        ),
                        const SizedBox(width: 12),
                        Expanded(child: Text(_troubleText(sound, trouble))),
                      ],
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        key: const ValueKey('alerts-sound-settings'),
                        onPressed: ref.read(phoneSoundProvider).openSettings,
                        child: Text(tr("Phone's sound settings")),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
            child: Text(
              tr(
                'Choose what each alert plays. Funny is its own silly sound, '
                "Phone's is your usual notification sound, and Silent only "
                'shows it in the notification shade.',
              ),
              style: theme.textTheme.bodySmall,
            ),
          ),
          for (final kind in AlertKind.values)
            _KindRow(
              kind: kind,
              mode: effectiveSound(
                kind,
                funSounds: funSounds,
                overrides: overrides,
              ),
              chosen: overrides.containsKey(kind),
              onMode: (mode) =>
                  setAlertSound(ProviderScope.containerOf(context), kind, mode),
              onTest: () => _test(kind),
            ),
          if (overrides.isNotEmpty)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                key: const ValueKey('alerts-reset'),
                onPressed: () async {
                  final container = ProviderScope.containerOf(context);
                  for (final kind in overrides.keys) {
                    await setAlertSound(container, kind, null);
                  }
                },
                icon: const Icon(Icons.restart_alt),
                label: Text(tr('Use the general choice for all')),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              tr(
                'No sound at all? Check that the phone is not on silent or '
                'Do not disturb, and that Taka Gelo Koi is not muted under Apps > '
                'Taka Gelo Koi > Notifications in the phone settings.',
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _KindRow extends StatelessWidget {
  const _KindRow({
    required this.kind,
    required this.mode,
    required this.chosen,
    required this.onMode,
    required this.onTest,
  });

  final AlertKind kind;
  final AlertSoundMode mode;

  /// The person chose this one, rather than the general choice counting.
  final bool chosen;
  final ValueChanged<AlertSoundMode> onMode;
  final VoidCallback onTest;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(kind.label, style: theme.textTheme.titleSmall),
              ),
              IconButton(
                key: ValueKey('alert-test-${kind.channelId}'),
                tooltip: tr('Hear it'),
                icon: const Icon(Icons.play_circle_outline),
                onPressed: onTest,
              ),
            ],
          ),
          SegmentedButton<AlertSoundMode>(
            key: ValueKey('alert-mode-${kind.channelId}'),
            showSelectedIcon: false,
            style: const ButtonStyle(visualDensity: VisualDensity.compact),
            segments: [
              ButtonSegment(
                value: AlertSoundMode.funny,
                label: Text(tr('Funny')),
              ),
              ButtonSegment(
                value: AlertSoundMode.phone,
                label: Text(tr("Phone's")),
              ),
              ButtonSegment(
                value: AlertSoundMode.silent,
                label: Text(tr('Silent')),
              ),
            ],
            selected: {mode},
            onSelectionChanged: (selection) => onMode(selection.first),
          ),
        ],
      ),
    );
  }
}
