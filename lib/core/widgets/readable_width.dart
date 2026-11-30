import 'package:flutter/material.dart';

/// Screens wider than this are wide: a tablet held sideways.
const wideScreen = 900.0;

/// The width a page of one column keeps to on a wide screen.
const readableWidth = 840.0;

/// On a wide screen the page keeps to a column in the middle, so rows and
/// cards stay readable.
class ReadableWidth extends StatelessWidget {
  const ReadableWidth({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final wide = media.size.width > wideScreen;
    // The same widgets either way, so turning the tablet keeps what was typed.
    return ColoredBox(
      color: wide
          ? Theme.of(context).colorScheme.surfaceContainerHighest
          : Colors.transparent,
      child: Center(
        child: SizedBox(
          width: wide ? readableWidth : double.infinity,
          height: double.infinity,
          // The screens measure themselves by the column, not the whole glass.
          child: MediaQuery(
            data: wide
                ? media.copyWith(size: Size(readableWidth, media.size.height))
                : media,
            child: ClipRect(
              clipBehavior: wide ? Clip.hardEdge : Clip.none,
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

/// A page that takes the whole width of a wide screen and lays itself out in
/// two columns (see `WideColumns`).
class WidePage<T> extends MaterialPage<T> {
  const WidePage({
    required super.child,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });
}

/// Moves between pages like [inner], and keeps every page that is not a
/// [WidePage] in [ReadableWidth].
class ReadablePageTransitions extends PageTransitionsBuilder {
  const ReadablePageTransitions(this.inner);

  final PageTransitionsBuilder inner;

  @override
  DelegatedTransitionBuilder? get delegatedTransition =>
      inner.delegatedTransition;

  @override
  Duration get transitionDuration => inner.transitionDuration;

  @override
  Duration get reverseTransitionDuration => inner.reverseTransitionDuration;

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => inner.buildTransitions(
    route,
    context,
    animation,
    secondaryAnimation,
    route.settings is WidePage ? child : ReadableWidth(child: child),
  );
}
