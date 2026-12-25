import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/router/app_routes.dart';
import 'package:hishab/core/theme/finance_colors.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/core/widgets/icon_badge.dart';
import 'package:hishab/core/widgets/motion.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/more_status.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/more_providers.dart';
import 'package:hishab/features/settings/presentation/widgets/change_mode_row.dart';

/// One place in the More list.
class _Entry {
  const _Entry(this.icon, this.title, this.subtitle, this.route, this.feature);

  final IconData icon;
  final String title;
  final String subtitle;
  final String route;

  /// The feature that has to be on for the entry to be listed.
  final AppFeature feature;

  /// The color of its group, so it is the same wherever the entry shows (the
  /// list, a search, what is turned off).
  BadgeTone get tone => switch (feature) {
    AppFeature.accounts ||
    AppFeature.loans ||
    AppFeature.investments ||
    AppFeature.metals => BadgeTone.teal,
    AppFeature.goals ||
    AppFeature.recurring ||
    AppFeature.bazar => BadgeTone.orange,
    AppFeature.trips || AppFeature.splitBill => BadgeTone.blue,
    AppFeature.zakat => BadgeTone.green,
    AppFeature.insights ||
    AppFeature.wrapped ||
    AppFeature.challenges ||
    AppFeature.badges => BadgeTone.purple,
    _ => BadgeTone.slate,
  };
}

/// The "More" tab: entry points to everything that is not a main tab, in
/// groups, each with a line saying what it is for. A search box at the top
/// finds one by what it is called or what it is for.
class MoreScreen extends ConsumerStatefulWidget {
  const MoreScreen({super.key});

  @override
  ConsumerState<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends ConsumerState<MoreScreen> {
  final _search = TextEditingController();
  String _query = '';

  /// Whether something was typed since the page opened.
  bool _searched = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  /// The groups the mode offers: an entry whose feature is off is left out,
  /// and so is a group with nothing left. The search and the list of places
  /// opened lately use this too, so a feature that is off is found nowhere.
  List<(String, List<_Entry>)> _groups() {
    final on = ref.watch(featuresProvider);
    return [
      for (final (heading, entries) in _allGroups())
        if (entries.any((entry) => on.contains(entry.feature)))
          (
            heading,
            [
              for (final entry in entries)
                if (on.contains(entry.feature)) entry,
            ],
          ),
    ];
  }

  /// The entries of the features that are turned off, in list order: what the
  /// mode does not offer and what was switched off by hand.
  List<_Entry> _turnedOff() {
    final on = ref.watch(featuresProvider);
    return [
      for (final (_, entries) in _allGroups())
        for (final entry in entries)
          if (!on.contains(entry.feature)) entry,
    ];
  }

  /// Turns the feature of [entry] on, and says where to find it.
  Future<void> _turnOn(_Entry entry) async {
    final messenger = ScaffoldMessenger.of(context);
    await turnFeatureOn(ref, entry.feature);
    if (!mounted) return;
    messenger.showMessage(
      tr('{name} is on.', {'name': entry.title}),
      action: SnackBarAction(
        label: tr('Open'),
        onPressed: () => openMore(context, ref, entry.route),
      ),
    );
  }

  /// Every group, each with its heading, in the order they are listed.
  List<(String, List<_Entry>)> _allGroups() => [
    (
      tr('Money'),
      [
        _Entry(
          Icons.account_balance_wallet_outlined,
          tr('Accounts'),
          tr('Cash, bKash, bank and cards'),
          AppRoutes.accounts,
          AppFeature.accounts,
        ),
        _Entry(
          Icons.handshake_outlined,
          tr('Loans'),
          tr('Money you lent or borrowed'),
          AppRoutes.debts,
          AppFeature.loans,
        ),
        _Entry(
          Icons.storefront_outlined,
          tr('Investments'),
          tr('Money put into a business'),
          AppRoutes.investments,
          AppFeature.investments,
        ),
        _Entry(
          Icons.diamond_outlined,
          tr('Gold & silver'),
          tr('Your gold and silver, valued today'),
          AppRoutes.metals,
          AppFeature.metals,
        ),
      ],
    ),
    (
      tr('Plans and shopping'),
      [
        _Entry(
          Icons.flag_outlined,
          tr('Savings goals'),
          tr('Save up for Eid, a laptop or a trip'),
          AppRoutes.goals,
          AppFeature.goals,
        ),
        _Entry(
          Icons.repeat,
          tr('Recurring'),
          tr('Rent, bills and salary, entered once'),
          AppRoutes.recurring,
          AppFeature.recurring,
        ),
        _Entry(
          Icons.shopping_basket_outlined,
          tr('Bazar list'),
          tr('A shopping list with prices'),
          AppRoutes.bazar,
          AppFeature.bazar,
        ),
      ],
    ),
    (
      tr('Trips and sharing'),
      [
        _Entry(
          Icons.luggage_outlined,
          tr('Trips & events'),
          tr('What a trip or an occasion cost'),
          AppRoutes.tags,
          AppFeature.trips,
        ),
        _Entry(
          Icons.call_split,
          tr('Split a bill'),
          tr('Share a bill with friends'),
          AppRoutes.splitBill,
          AppFeature.splitBill,
        ),
      ],
    ),
    (
      tr('Faith'),
      [
        _Entry(
          Icons.volunteer_activism_outlined,
          tr('Zakat'),
          tr('How much zakat is due'),
          AppRoutes.zakat,
          AppFeature.zakat,
        ),
      ],
    ),
    (
      tr('For fun'),
      [
        _Entry(
          Icons.lightbulb_outline,
          tr('Insights & habits'),
          tr('What your spending says'),
          AppRoutes.insights,
          AppFeature.insights,
        ),
        _Entry(
          Icons.auto_awesome_outlined,
          tr('Month wrapped'),
          tr('Your month as a short story'),
          AppRoutes.wrapped(),
          AppFeature.wrapped,
        ),
        _Entry(
          Icons.timer_outlined,
          tr('Challenges'),
          tr('Dare yourself to spend less'),
          AppRoutes.challenges,
          AppFeature.challenges,
        ),
        _Entry(
          Icons.emoji_events_outlined,
          tr('Badges'),
          tr('Streaks and rewards'),
          AppRoutes.badges,
          AppFeature.badges,
        ),
      ],
    ),
    (
      tr('Setup'),
      [
        _Entry(
          Icons.category_outlined,
          tr('Categories'),
          tr('Food, transport and the rest'),
          AppRoutes.categories,
          AppFeature.categories,
        ),
        _Entry(
          Icons.cleaning_services_outlined,
          tr('Clean up'),
          tr('Find mistakes and put things in order'),
          AppRoutes.dataCheck,
          AppFeature.dataCheck,
        ),
        _Entry(
          Icons.backup_outlined,
          tr('Backup & export'),
          tr('Keep your data safe'),
          AppRoutes.backup,
          AppFeature.backup,
        ),
        _Entry(
          Icons.settings_outlined,
          tr('Settings'),
          tr('Language, look and alerts'),
          AppRoutes.settings,
          AppFeature.settings,
        ),
      ],
    ),
  ];

  _Entry get _help => _Entry(
    Icons.help_outline,
    tr('Help & guide'),
    tr('Start here, and a guide for every part'),
    AppRoutes.help,
    AppFeature.settings,
  );

  bool _matches(_Entry entry, String query) =>
      entry.title.toLowerCase().contains(query) ||
      entry.subtitle.toLowerCase().contains(query);

  @override
  Widget build(BuildContext context) {
    final query = _query.trim().toLowerCase();
    return Scaffold(
      appBar: AppBar(title: Text(tr('More'))),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: TextField(
              key: const ValueKey('more-search'),
              controller: _search,
              onChanged: (value) => setState(() {
                _query = value;
                _searched = true;
              }),
              decoration: InputDecoration(
                isDense: true,
                prefixIcon: const Icon(Icons.search),
                hintText: tr('Search: zakat, loans, backup'),
                suffixIcon: query.isEmpty
                    ? null
                    : IconButton(
                        key: const ValueKey('more-search-clear'),
                        tooltip: tr('Clear'),
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _search.clear();
                          setState(() => _query = '');
                        },
                      ),
              ),
            ),
          ),
          if (query.isEmpty) ..._everything() else ..._found(query),
        ],
      ),
    );
  }

  /// The whole list, in groups: the last places opened first, then each group
  /// in a card of its own.
  List<Widget> _everything() {
    final help = _help;
    final groups = _groups();
    final byRoute = {
      for (final (_, entries) in groups)
        for (final entry in entries) entry.route: entry,
    };
    final recent = [
      for (final route in ref.watch(moreRecentProvider).value ?? const [])
        ?byRoute[route],
    ];
    return [
      _MoreTile(
        key: const ValueKey('more-help'),
        entry: help,
        highlighted: true,
      ),
      if (recent.isNotEmpty) ...[
        _Heading(tr('Opened lately')),
        Padding(
          key: const ValueKey('more-recent'),
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              for (final entry in recent)
                ActionChip(
                  key: ValueKey('recent-${entry.route}'),
                  avatar: Icon(entry.icon, size: 18),
                  label: Text(entry.title),
                  onPressed: () => openMore(context, ref, entry.route),
                ),
            ],
          ),
        ),
      ],
      for (final (index, (heading, entries)) in groups.indexed)
        _arrive(
          index,
          // Keyed, so a group that is added moves in alone and the others stay.
          ValueKey('more-arrive-$heading'),
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _Heading(heading),
              Card(
                key: ValueKey('more-group-$heading'),
                margin: const EdgeInsets.symmetric(horizontal: 16),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    for (final (index, entry) in entries.indexed) ...[
                      if (index > 0) const Divider(height: 1, indent: 72),
                      _MoreTile(entry: entry),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ..._turnedOffSection(_turnedOff()),
      const ChangeModeRow(key: ValueKey('more-change-mode')),
    ];
  }

  /// A group arrives after the one above it, once: coming back from a search
  /// the list is simply there.
  Widget _arrive(int index, Key key, Widget child) => _searched
      ? KeyedSubtree(key: key, child: child)
      : FadeSlideIn(key: key, index: index, child: child);

  /// What is turned off, folded, each with a button that turns just that on.
  List<Widget> _turnedOffSection(List<_Entry> entries) {
    if (entries.isEmpty) return const [];
    final theme = Theme.of(context);
    return [
      // Keyed, so it stays open when a group is added above it (turning on a
      // feature can bring a new group to the list).
      Padding(
        key: const ValueKey('more-turned-off-section'),
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Card(
          margin: EdgeInsets.zero,
          clipBehavior: Clip.antiAlias,
          child: Theme(
            data: theme.copyWith(dividerColor: Colors.transparent),
            child: ExpansionTile(
              key: const ValueKey('more-turned-off'),
              leading: const IconBadge(
                Icons.visibility_off_outlined,
                tone: BadgeTone.slate,
              ),
              title: Text(tr('Turned off')),
              subtitle: Text(
                plural(
                  entries.length,
                  '1 feature you can turn on',
                  '{n} features you can turn on',
                ),
              ),
              children: [for (final entry in entries) _offTile(entry)],
            ),
          ),
        ),
      ),
    ];
  }

  Widget _offTile(_Entry entry) => ListTile(
    key: ValueKey('more-off-${entry.feature.name}'),
    leading: IconBadge(entry.icon, tone: entry.tone),
    title: Text(entry.title),
    subtitle: Text(entry.subtitle),
    trailing: TextButton(
      key: ValueKey('turn-on-${entry.feature.name}'),
      onPressed: () => _turnOn(entry),
      child: Text(tr('Turn on')),
    ),
  );

  /// Only the places that match what was typed.
  List<Widget> _found(String query) {
    final found = [
      if (_matches(_help, query)) _help,
      for (final (_, entries) in _groups())
        for (final entry in entries)
          if (_matches(entry, query)) entry,
    ];
    final off = [
      for (final entry in _turnedOff())
        if (_matches(entry, query)) entry,
    ];
    if (found.isEmpty && off.isEmpty) {
      return [
        Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            tr('Nothing matches "{query}".', {'query': _query.trim()}),
            key: const ValueKey('more-search-empty'),
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const ChangeModeRow(key: ValueKey('more-change-mode')),
      ];
    }
    return [
      const SizedBox(height: 8),
      for (final entry in found) _MoreTile(entry: entry),
      if (off.isNotEmpty) ...[
        _Heading(tr('Turned off')),
        for (final entry in off) _offTile(entry),
      ],
      const ChangeModeRow(key: ValueKey('more-change-mode')),
    ];
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 4),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
        ),
      ),
    );
  }
}

/// Opens a place of the More list and remembers it for "Opened lately".
Future<void> openMore(BuildContext context, WidgetRef ref, String route) {
  rememberMoreVisit(ProviderScope.containerOf(context), route);
  return context.push(route);
}

/// What a status says, in words.
String moreStatusText(MoreStatus status) {
  final days = status.args['days'];
  return switch (status.kind) {
    MoreStatusKind.loansLate => plural(
      status.args['count']! as int,
      '1 late',
      '{n} late',
    ),
    MoreStatusKind.backupNever => tr('No backup yet'),
    MoreStatusKind.backupOld || MoreStatusKind.backupFresh =>
      (days! as int) == 0
          ? tr('Backed up today')
          : plural(days as int, 'Backup 1 day old', 'Backup {n} days old'),
    MoreStatusKind.recurringSoon => switch (days! as int) {
      0 => tr('Due today'),
      1 => tr('Due tomorrow'),
      final n => tr('Due in {n} days', {'n': n}),
    },
  };
}

class _MoreTile extends ConsumerWidget {
  const _MoreTile({required this.entry, this.highlighted = false, super.key});

  final _Entry entry;

  /// The Help tile stands out, so a new person finds it first.
  final bool highlighted;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = Theme.of(context).colorScheme;
    final status = ref.watch(moreStatusProvider)[entry.route];
    final tile = ListTile(
      leading: IconBadge(
        entry.icon,
        tone: highlighted ? BadgeTone.teal : entry.tone,
      ),
      title: Text(entry.title),
      subtitle: Text(entry.subtitle),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (status != null)
            Text(
              moreStatusText(status),
              key: ValueKey('more-status-${entry.route}'),
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: status.warning
                    ? context.financeColors.warning
                    : colors.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
          const Icon(Icons.chevron_right),
        ],
      ),
      onTap: () => openMore(context, ref, entry.route),
    );
    if (!highlighted) return tile;
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      child: Material(
        color: colors.primaryContainer.withValues(alpha: 0.5),
        borderRadius: Corners.card,
        clipBehavior: Clip.antiAlias,
        child: tile,
      ),
    );
  }
}
