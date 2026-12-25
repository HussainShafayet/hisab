import 'package:flutter/material.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/widgets/form_preview.dart';
import 'package:hishab/core/widgets/gloss_badge.dart';
import 'package:intl/intl.dart';

/// The top of the challenge form: its name, its days as empty circles to fill
/// one by one, and the flag at the end.
class ChallengeDays extends StatelessWidget {
  const ChallengeDays({
    required this.title,
    required this.start,
    required this.end,
    required this.days,
    required this.icon,
    super.key,
  });

  final String title;
  final DateTime start;
  final DateTime end;
  final int days;
  final IconData icon;

  /// More days than this are said in words after the circles.
  static const _most = 31;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final day = DateFormat('d MMM');
    final shown = days.clamp(1, _most);
    return FormPreview(
      color: scheme.tertiary,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              GlossBadge(color: scheme.tertiary, child: Icon(icon)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.trim().isEmpty ? tr('Your challenge') : title,
                      key: const ValueKey('challenge-scene-title'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium,
                    ),
                    Text(
                      '${day.format(start)} – ${day.format(end)}',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ExcludeSemantics(
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                for (var i = 0; i < shown; i++)
                  Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: scheme.tertiary, width: 2),
                    ),
                  ),
                if (days > _most)
                  Text('+${days - _most}', style: theme.textTheme.labelMedium),
                Icon(Icons.flag, size: 20, color: scheme.tertiary),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
