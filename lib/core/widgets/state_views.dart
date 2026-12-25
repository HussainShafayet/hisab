import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/widgets/empty_picture.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/core/widgets/skeleton.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

/// Shown when a list or screen has no data yet.
class EmptyState extends ConsumerWidget {
  const EmptyState({
    required this.icon,
    required this.title,
    this.message,
    this.action,
    this.tone = BadgeTone.teal,
    super.key,
  });

  final IconData icon;
  final String title;
  final String? message;

  /// Optional call to action, e.g. a `FilledButton`.
  final Widget? action;

  /// The color of the picture.
  final BadgeTone tone;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final fun = ref.watch(preferencesProvider).funMode;
    // Scrolls when the screen is too small for it (large text, small phone).
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            EmptyPicture(icon: icon, tone: tone, withTakka: fun),
            const SizedBox(height: 16),
            Text(
              title,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(
                message!,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
            ],
            if (action != null) ...[const SizedBox(height: 24), action!],
          ],
        ),
      ),
    );
  }
}

/// Shown while data is being loaded: the shape of the page to come.
class LoadingView extends StatelessWidget {
  const LoadingView({super.key}) : _page = true;

  /// A spinner, for a small place such as a sheet.
  const LoadingView.small({super.key}) : _page = false;

  final bool _page;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: tr('Loading'),
      child: _page
          ? const PageSkeleton()
          : const Center(child: CircularProgressIndicator()),
    );
  }
}

/// Shown when loading failed. Pass [onRetry] to show a retry button.
class ErrorView extends StatelessWidget {
  const ErrorView({required this.message, this.onRetry, super.key});

  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.error_outline,
      title: tr('Something went wrong'),
      message: message,
      action: onRetry == null
          ? null
          : FilledButton.tonal(onPressed: onRetry, child: Text(tr('Retry'))),
    );
  }
}
