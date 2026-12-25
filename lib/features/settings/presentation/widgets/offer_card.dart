import 'package:flutter/material.dart';
import 'package:hishab/core/widgets/art_card.dart';

/// A card on Home that offers something once: a title and a line, with a
/// quiet button to put it away and a filled one to say yes. Both offers of the
/// modes (the general one and the one for a single feature) look like this.
class OfferCard extends StatelessWidget {
  const OfferCard({
    required this.icon,
    required this.title,
    required this.body,
    required this.noLabel,
    required this.yesLabel,
    required this.onNo,
    required this.onYes,
    this.titleIcon,
    this.noKey,
    this.yesKey,
    super.key,
  });

  final IconData icon;

  /// The icon beside the title, when it is not [icon].
  final IconData? titleIcon;
  final String title;
  final String body;
  final String noLabel;
  final String yesLabel;
  final VoidCallback onNo;
  final VoidCallback onYes;
  final Key? noKey;
  final Key? yesKey;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSecondaryContainer;
    return ArtCard(
      icon: icon,
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      color: theme.colorScheme.secondaryContainer,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(titleIcon ?? icon, color: color),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        body,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Wrap(
                spacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  TextButton(key: noKey, onPressed: onNo, child: Text(noLabel)),
                  FilledButton(
                    key: yesKey,
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: onYes,
                    child: Text(yesLabel),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
