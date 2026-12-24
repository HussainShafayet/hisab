import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/utils/clock.dart';
import 'package:hishab/features/settings/data/feature_offer_data.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/presentation/feature_texts.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/offer_card.dart';

/// On Home, when the entries suggest a feature the mode does not show (a few
/// notes about dhar, the same bill every month...): *Turn on* switches on just
/// that feature and opens it, *Not now* puts the offer away for 30 days. After
/// a second *Not now* it does not come again. See `feature_offer.dart`.
class FeatureOfferCard extends ConsumerWidget {
  const FeatureOfferCard({required this.feature, super.key});

  final AppFeature feature;

  /// Where the feature is, to open it after *Turn on*.
  static String? _route(AppFeature feature) => switch (feature) {
    AppFeature.loans => AppRoutes.debts,
    AppFeature.recurring => AppRoutes.recurring,
    AppFeature.zakat => AppRoutes.zakat,
    AppFeature.investments => AppRoutes.investments,
    AppFeature.metals => AppRoutes.metals,
    _ => null,
  };

  static IconData _icon(AppFeature feature) => switch (feature) {
    AppFeature.loans => Icons.handshake_outlined,
    AppFeature.recurring => Icons.event_repeat,
    AppFeature.zakat => Icons.volunteer_activism_outlined,
    AppFeature.investments => Icons.trending_up,
    AppFeature.metals => Icons.diamond_outlined,
    _ => Icons.lightbulb_outline,
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return OfferCard(
      key: ValueKey('feature-offer-${feature.name}'),
      icon: _icon(feature),
      title: offerTitle(feature),
      body: offerBody(feature),
      noKey: const ValueKey('offer-no'),
      yesKey: const ValueKey('offer-yes'),
      noLabel: tr('Not now'),
      yesLabel: tr('Turn on'),
      onNo: () async {
        await FeatureOfferData(ref.read(appDatabaseProvider))
            .dismiss(feature, ref.read(clockProvider)());
      },
      onYes: () async {
        final router = GoRouter.of(context);
        final route = _route(feature);
        await turnFeatureOn(ref, feature);
        if (route != null) unawaited(router.push(route));
      },
    );
  }
}
