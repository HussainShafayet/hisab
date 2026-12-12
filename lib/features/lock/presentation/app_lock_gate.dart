import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/features/lock/data/lock_gateway.dart';
import 'package:hishab/features/lock/presentation/app_lock_controller.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// Covers the whole app while it is locked. What is under it stays as it was,
/// but cannot be seen, touched or read out.
class AppLockGate extends ConsumerStatefulWidget {
  const AppLockGate({required this.child, super.key});

  final Widget child;

  @override
  ConsumerState<AppLockGate> createState() => _AppLockGateState();
}

class _AppLockGateState extends ConsumerState<AppLockGate>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    // Registered before the router below is built, so the back button reaches
    // here first.
    WidgetsBinding.instance.addObserver(this);
    ref
        .read(lockGatewayProvider)
        .setSecure(ref.read(preferencesProvider).appLock);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) ref.read(appLockedProvider.notifier).unlock();
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final lock = ref.read(appLockedProvider.notifier);
    switch (state) {
      case AppLifecycleState.hidden || AppLifecycleState.paused:
        lock.appLeft();
      case AppLifecycleState.resumed:
        lock.appReturned();
      case AppLifecycleState.inactive || AppLifecycleState.detached:
        break;
    }
  }

  /// Back on the lock screen leaves the app; it must not move the screens
  /// underneath.
  @override
  Future<bool> didPopRoute() async {
    if (!ref.read(appLockedProvider)) return false;
    await SystemNavigator.pop();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(preferencesProvider.select((p) => p.appLock), (_, on) {
      ref.read(lockGatewayProvider).setSecure(on);
      if (!on) ref.read(appLockedProvider.notifier).open();
    });
    final locked = ref.watch(appLockedProvider);
    // The keyboard of a field underneath must not stay up.
    if (locked) FocusManager.instance.primaryFocus?.unfocus();

    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(offstage: locked, child: widget.child),
        if (locked) const _LockScreen(),
      ],
    );
  }
}

/// Not a Scaffold, so no message of the app underneath shows on it.
class _LockScreen extends ConsumerWidget {
  const _LockScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Material(
      key: const ValueKey('lock-screen'),
      color: theme.colorScheme.surface,
      child: SafeArea(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.lock_outline,
                size: 64,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(height: 16),
              Text(
                tr('Taka Gelo Koi is locked'),
                textAlign: TextAlign.center,
                style: theme.textTheme.titleLarge,
              ),
              const SizedBox(height: 24),
              FilledButton.icon(
                key: const ValueKey('unlock'),
                onPressed: () => ref.read(appLockedProvider.notifier).unlock(),
                icon: const Icon(Icons.fingerprint),
                label: Text(tr('Unlock')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
