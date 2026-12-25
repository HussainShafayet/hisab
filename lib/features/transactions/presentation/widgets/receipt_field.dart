import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hishab/core/files/file_gateway.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/theme/tokens.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';
import 'package:hishab/features/transactions/data/form_draft_store.dart';
import 'package:hishab/features/transactions/data/receipt_picker.dart';
import 'package:hishab/features/transactions/domain/form_draft.dart';

/// On the form: a button to add the photo of the receipt, or the photo small
/// with a tap to see it big and a cross to take it off.
class ReceiptField extends ConsumerWidget {
  const ReceiptField({
    required this.bytes,
    required this.onChanged,
    this.draft,
    super.key,
  });

  final Uint8List? bytes;

  /// Gets the new photo, or null when it was taken off.
  final ValueChanged<Uint8List?> onChanged;

  /// The form as it is now, kept while another app takes the photo.
  final FormDraft Function()? draft;

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    final camera = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              key: const ValueKey('receipt-camera'),
              leading: const Icon(Icons.photo_camera_outlined),
              title: Text(tr('Take a photo')),
              onTap: () => Navigator.of(context).pop(true),
            ),
            ListTile(
              key: const ValueKey('receipt-gallery'),
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(tr('Choose from your photos')),
              onTap: () => Navigator.of(context).pop(false),
            ),
          ],
        ),
      ),
    );
    if (camera == null) return;
    final store = ref.read(formDraftStoreProvider);
    final draft = this.draft?.call();
    try {
      if (draft != null) await store.keep(draft);
      final photo = await ref.read(receiptPickerProvider).pick(camera: camera);
      if (photo != null && context.mounted) onChanged(photo);
    } on Object {
      messenger.showError(tr('The photo could not be opened. Try again.'));
    } finally {
      if (draft != null) await store.forget();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = bytes;
    if (photo == null) {
      return Align(
        alignment: AlignmentDirectional.centerStart,
        child: OutlinedButton.icon(
          key: const ValueKey('receipt-add'),
          onPressed: () => _add(context, ref),
          icon: const Icon(Icons.receipt_long_outlined, size: 18),
          label: Text(tr('Add a photo of the receipt')),
        ),
      );
    }
    final theme = Theme.of(context);
    return Material(
      color: theme.colorScheme.surfaceContainerHigh,
      borderRadius: Corners.card,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        key: const ValueKey('receipt-open'),
        onTap: () => Navigator.of(context, rootNavigator: true).push(
          MaterialPageRoute<void>(
            fullscreenDialog: true,
            builder: (context) => ReceiptScreen(bytes: photo),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: Corners.tiny,
                child: Image.memory(
                  photo,
                  width: 48,
                  height: 64,
                  fit: BoxFit.cover,
                  cacheWidth: 200,
                  gaplessPlayback: true,
                  errorBuilder: (context, _, _) => const SizedBox(
                    width: 48,
                    height: 64,
                    child: Icon(Icons.broken_image_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(child: Text(tr('Receipt'))),
              IconButton(
                key: const ValueKey('receipt-remove'),
                tooltip: tr('Take the photo off'),
                icon: const Icon(Icons.close),
                onPressed: () => onChanged(null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The receipt over the whole screen; two fingers make it bigger.
class ReceiptScreen extends ConsumerWidget {
  const ReceiptScreen({required this.bytes, super.key});

  final Uint8List bytes;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: Text(tr('Receipt')),
        actions: [
          IconButton(
            key: const ValueKey('receipt-share'),
            tooltip: tr('Share'),
            icon: const Icon(Icons.share_outlined),
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              try {
                await ref
                    .read(fileGatewayProvider)
                    .share(
                      fileName: 'receipt.jpg',
                      bytes: bytes,
                      mimeType: 'image/jpeg',
                    );
              } on Object {
                messenger.showError(
                  tr('The photo could not be opened. Try again.'),
                );
              }
            },
          ),
        ],
      ),
      body: SafeArea(
        child: InteractiveViewer(
          maxScale: 6,
          child: Center(
            child: Image.memory(
              bytes,
              semanticLabel: tr('Receipt'),
              errorBuilder: (context, _, _) =>
                  const Icon(Icons.broken_image_outlined, size: 48),
            ),
          ),
        ),
      ),
    );
  }
}
