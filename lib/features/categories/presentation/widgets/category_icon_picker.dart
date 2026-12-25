import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/files/file_gateway.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/features/categories/presentation/category_style.dart';
import 'package:hishab/features/categories/presentation/icon_photo.dart';
import 'package:hishab/features/categories/presentation/providers/categories_providers.dart';
import 'package:hishab/features/categories/presentation/widgets/category_mark.dart';

enum _Kind { icons, emoji, photo }

/// Chooses a category's icon: one of the icons (with a search), any emoji, or
/// a photo from the phone. [value] is the icon key; [onChanged] gets the new
/// one.
class CategoryIconPicker extends ConsumerStatefulWidget {
  const CategoryIconPicker({
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String value;
  final ValueChanged<String> onChanged;

  @override
  ConsumerState<CategoryIconPicker> createState() => _CategoryIconPickerState();
}

class _CategoryIconPickerState extends ConsumerState<CategoryIconPicker> {
  late _Kind _kind = emojiOfIcon(widget.value) != null
      ? _Kind.emoji
      : imageOfIcon(widget.value) != null
      ? _Kind.photo
      : _Kind.icons;
  final _search = TextEditingController();
  final _emoji = TextEditingController();
  String? _photoError;
  bool _picking = false;

  @override
  void dispose() {
    _search.dispose();
    _emoji.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    setState(() {
      _picking = true;
      _photoError = null;
    });
    try {
      final picked = await ref
          .read(fileGatewayProvider)
          .pick(extensions: iconPhotoExtensions, maxBytes: iconPhotoMaxBytes);
      if (picked == null) return;
      final small = await ref.read(iconPhotoShrinkerProvider)(picked.bytes);
      if (small == null) {
        if (mounted) {
          setState(() => _photoError = tr('That photo could not be read.'));
        }
        return;
      }
      final id = await ref
          .read(categoriesRepositoryProvider)
          .saveIconPhoto(small);
      widget.onChanged(imageIconKey(id));
    } on FileTooBigException {
      if (mounted) {
        setState(
          () => _photoError = tr(
            'That photo is too big. Choose one under {mb} MB.',
            {'mb': iconPhotoMaxBytes ~/ (1024 * 1024)},
          ),
        );
      }
    } on Object {
      if (mounted) {
        setState(() => _photoError = tr('That photo could not be read.'));
      }
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _typedEmoji(String text) {
    final typed = text.trim().characters;
    if (typed.isEmpty) return;
    widget.onChanged(emojiIconKey(typed.last));
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SegmentedButton<_Kind>(
          segments: [
            ButtonSegment(
              value: _Kind.icons,
              icon: const Icon(Icons.category_outlined),
              label: Text(tr('Icons'), key: const ValueKey('icon-tab-icons')),
            ),
            ButtonSegment(
              value: _Kind.emoji,
              icon: const Icon(Icons.emoji_emotions_outlined),
              label: Text(tr('Emoji'), key: const ValueKey('icon-tab-emoji')),
            ),
            ButtonSegment(
              value: _Kind.photo,
              icon: const Icon(Icons.photo_outlined),
              label: Text(tr('Photo'), key: const ValueKey('icon-tab-photo')),
            ),
          ],
          selected: {_kind},
          showSelectedIcon: false,
          onSelectionChanged: (chosen) => setState(() => _kind = chosen.first),
        ),
        const SizedBox(height: 12),
        switch (_kind) {
          _Kind.icons => _icons(context),
          _Kind.emoji => _emojis(context),
          _Kind.photo => _photo(context),
        },
      ],
    );
  }

  Widget _icons(BuildContext context) {
    final query = _search.text.trim().toLowerCase();
    final shown = [
      for (final entry in categoryIcons.entries)
        if (query.isEmpty || entry.key.replaceAll('_', ' ').contains(query))
          entry,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('icon-search'),
          controller: _search,
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: tr('Search icons'),
            isDense: true,
          ),
          onChanged: (_) => setState(() {}),
        ),
        const SizedBox(height: 8),
        if (shown.isEmpty)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(tr('No icon has that name.')),
          )
        else
          // A box of its own, so the colors below stay in reach.
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 232),
            child: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final entry in shown)
                    _Cell(
                      key: ValueKey('icon-${entry.key}'),
                      label: entry.key.replaceAll('_', ' '),
                      selected: widget.value == entry.key,
                      onTap: () => widget.onChanged(entry.key),
                      child: CategoryMark(entry.key),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _emojis(BuildContext context) {
    final current = emojiOfIcon(widget.value);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextField(
          key: const ValueKey('emoji-input'),
          controller: _emoji,
          decoration: InputDecoration(
            hintText: tr('Type or paste an emoji'),
            isDense: true,
          ),
          onChanged: _typedEmoji,
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final emoji in commonEmoji)
              _Cell(
                key: ValueKey('emoji-$emoji'),
                label: emoji,
                selected: current == emoji,
                onTap: () => widget.onChanged(emojiIconKey(emoji)),
                child: Text(emoji, style: const TextStyle(fontSize: 22)),
              ),
          ],
        ),
      ],
    );
  }

  Widget _photo(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FilledButton.tonalIcon(
          key: const ValueKey('pick-photo'),
          onPressed: _picking ? null : _pickPhoto,
          icon: const Icon(Icons.photo_library_outlined),
          label: Text(
            imageOfIcon(widget.value) == null
                ? tr('Choose a photo')
                : tr('Change photo'),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          tr('A photo from your phone, made small. Backups keep it.'),
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        if (_photoError != null) ...[
          const SizedBox(height: 8),
          Text(
            _photoError!,
            key: const ValueKey('photo-error'),
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.error,
            ),
          ),
        ],
      ],
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
    super.key,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: Corners.small,
        child: Container(
          width: 48,
          height: 48,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: Corners.small,
            color: selected ? scheme.primaryContainer : null,
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2 : 1,
            ),
          ),
          child: child,
        ),
      ),
    );
  }
}
