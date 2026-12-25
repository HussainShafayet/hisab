import 'package:flutter/material.dart';
import 'package:hishab/core/theme/hero_gradient.dart';
import 'package:hishab/core/theme/palette.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/card_art.dart';

/// Text and marks on the brand teal of the top cards, the same in both themes.
const heroSoft = Palette.heroSoft;
const heroIncome = Palette.heroIncome;
const heroExpense = Palette.heroExpense;
const heroAmber = Palette.gold;
const heroLow = Palette.heroLow;
const heroTile = Palette.heroTile;

/// The teal card at the top of a screen, with white text on it.
class HeroPanel extends StatelessWidget {
  const HeroPanel({
    required this.child,
    this.art = CardArt.coin,
    this.onTap,
    this.margin = const EdgeInsets.fromLTRB(16, 8, 16, 0),
    this.padding = const EdgeInsets.fromLTRB(20, 16, 20, 16),
    super.key,
  });

  final Widget child;

  /// The drawing in the top corner.
  final CardArt art;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry margin;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final radius = Corners.hero;
    final theme = Theme.of(context);
    return Container(
      margin: margin,
      decoration: heroDecoration(theme),
      clipBehavior: Clip.antiAlias,
      child: ArtBackdrop(
        art: art,
        atTop: true,
        sheen: true,
        quiet: true,
        child: Material(
          color: Colors.transparent,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: Padding(
              padding: padding,
              // Text on the card is white unless it says otherwise.
              child: DefaultTextStyle.merge(
                style: const TextStyle(color: Colors.white),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A short word on a [HeroPanel], like "A bit fast".
class HeroChip extends StatelessWidget {
  const HeroChip(
    this.child, {
    this.background = heroAmber,
    this.foreground = Palette.onPill,
    super.key,
  });

  final Widget child;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(color: background, borderRadius: Corners.small),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        child: DefaultTextStyle.merge(
          style: TextStyle(color: foreground, fontWeight: FontWeight.w700),
          child: child,
        ),
      ),
    );
  }
}

/// A small figure with its name, on the teal card. [note] is a word under it.
class HeroTile extends StatelessWidget {
  const HeroTile({
    required this.label,
    required this.value,
    this.note,
    this.onTap,
    super.key,
  });

  final String label;
  final Widget value;
  final String? note;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final small = theme.textTheme.labelSmall?.copyWith(color: heroSoft);
    return MergeSemantics(
      child: Material(
        color: heroTile,
        borderRadius: Corners.card,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          // A tap target is at least 48 dp high.
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: small),
                  value,
                  if (note != null) Text(note!, style: small),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The figure of a [HeroTile]; a long amount shrinks instead of running off.
class HeroFigure extends StatelessWidget {
  const HeroFigure(this.text, {this.color = Colors.white, super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleMedium?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
