import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/core/widgets/press_sink.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/features/debts/presentation/providers/debts_providers.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';

/// A row of big buttons on Home for the things used most that live under More:
/// Loans (with a red dot when one is late), the bazar list, splitting a bill
/// and savings goals.
class HomeShortcuts extends ConsumerWidget {
  const HomeShortcuts({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items = ref.watch(debtsProvider).value ?? const <DebtItem>[];
    // A button for a feature that is off is not shown.
    final features = ref.watch(featuresProvider);
    final today = ref.watchNow();
    final late = debtTotals(items, today).overdueCount > 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Row(
        children: [
          if (features.contains(AppFeature.loans))
            _Shortcut(
              key: const ValueKey('shortcut-loans'),
              icon: Icons.handshake_outlined,
              tone: BadgeTone.teal,
              label: tr('Loans'),
              route: AppRoutes.debts,
              alert: late,
            ),
          if (features.contains(AppFeature.bazar))
            _Shortcut(
              key: const ValueKey('shortcut-bazar'),
              icon: Icons.shopping_basket_outlined,
              tone: BadgeTone.orange,
              label: tr('Bazar list'),
              route: AppRoutes.bazar,
            ),
          if (features.contains(AppFeature.splitBill))
            _Shortcut(
              key: const ValueKey('shortcut-split'),
              icon: Icons.call_split,
              tone: BadgeTone.blue,
              label: tr('Split a bill'),
              route: AppRoutes.splitBill,
            ),
          if (features.contains(AppFeature.goals))
            _Shortcut(
              key: const ValueKey('shortcut-goals'),
              icon: Icons.flag_outlined,
              tone: BadgeTone.purple,
              label: tr('Savings goals'),
              route: AppRoutes.goals,
            ),
        ],
      ),
    );
  }
}

class _Shortcut extends StatelessWidget {
  const _Shortcut({
    required this.icon,
    required this.tone,
    required this.label,
    required this.route,
    this.alert = false,
    super.key,
  });

  final IconData icon;
  final BadgeTone tone;
  final String label;
  final String route;

  /// A red dot on the icon.
  final bool alert;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Expanded(
      child: PressSink(
        child: InkWell(
          borderRadius: Corners.card,
          onTap: () => context.push(route),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
            child: Column(
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    GlossBadge(
                      color: tone.color,
                      radius: 24,
                      square: true,
                      ink: Colors.white,
                      child: Icon(icon),
                    ),
                    if (alert)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: DecoratedBox(
                          key: const ValueKey('shortcut-alert'),
                          decoration: BoxDecoration(
                            color: context.financeColors.expense,
                            shape: BoxShape.circle,
                          ),
                          child: const SizedBox(width: 10, height: 10),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
