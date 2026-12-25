import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/features/categories/domain/category_label.dart';
import 'package:hishab/features/categories/domain/system_categories.dart';

typedef _NoteText = ({RegExp saved, String Function(RegExpMatch match) shown});

/// Notes the app writes itself on any entry.
final _always = <_NoteText>[
  (
    saved: RegExp('^${RegExp.escape(transferFeeNote)}\$'),
    shown: (_) => tr('Transfer fee'),
  ),
  (
    saved: RegExp(r'^Bazar: (.+)$', dotAll: true),
    shown: (m) => tr('Bazar: {items}', {'items': m[1]}),
  ),
  (
    saved: RegExp(r'^(.+) \(my part of (৳[\d,.]+)\)$'),
    shown: (m) =>
        tr('{label} (my part of {amount})', {'label': m[1], 'amount': m[2]}),
  ),
  (
    saved: RegExp(r'^Transfer charge paying (.+)$'),
    shown: (m) => tr('Transfer charge paying {name}', {'name': m[1]}),
  ),
  (
    saved: RegExp(r'^(.+) on loan from (.+)$'),
    shown: (m) => tr('{charge} on loan from {name}', {
      'charge': categoryLabel(m[1]!),
      'name': m[2],
    }),
  ),
];

/// Notes on the entries that move a loan's money. Only looked for there: the
/// same words typed on an entry of one's own ("Paid to Karim for the chair")
/// stay as they are.
final _ofLoans = <_NoteText>[
  (
    saved: RegExp(r'^Lent to (.+)$'),
    shown: (m) => tr('Lent to {name}', {'name': m[1]}),
  ),
  (
    saved: RegExp(r'^Borrowed from (.+)$'),
    shown: (m) => tr('Borrowed from {name}', {'name': m[1]}),
  ),
  (
    saved: RegExp(r'^Received from (.+)$'),
    shown: (m) => tr('Received from {name}', {'name': m[1]}),
  ),
  (
    saved: RegExp(r'^Paid to (.+)$'),
    shown: (m) => tr('Paid to {name}', {'name': m[1]}),
  ),
  (
    saved: RegExp(r'^Set off with (.+)$'),
    shown: (m) => tr('Set off with {name}', {'name': m[1]}),
  ),
  (
    saved: RegExp(r'^(.+) added by (.+)$'),
    shown: (m) => tr('{charge} added by {name}', {
      'charge': categoryLabel(m[1]!),
      'name': m[2],
    }),
  ),
];

/// [note] as it is shown. The app saves the notes it writes itself in English,
/// like the names of its categories, and shows them in the language of the
/// app; what a person typed is shown as it is. [ofLoan]: the note is on an
/// entry or a payment of a loan.
String noteLabel(String note, {bool ofLoan = false}) {
  if (!isBangla) return note;
  for (final text in [..._always, if (ofLoan) ..._ofLoans]) {
    if (text.saved.firstMatch(note) case final match?) return text.shown(match);
  }
  return note;
}
