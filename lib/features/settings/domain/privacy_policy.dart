import 'package:hishab/core/l10n/translator.dart';

/// A part of the privacy policy: a heading and its paragraphs.
typedef PolicySection = ({String title, List<String> paragraphs});

/// When the text below last changed.
final privacyPolicyDate = DateTime(2026, 12, 25);

/// The privacy policy, in the chosen language. The same English text is in
/// docs/play-store/privacy-policy.md, which Google Play links to; a test keeps
/// the two the same.
List<PolicySection> privacyPolicy() => [
  (
    title: tr('In short'),
    paragraphs: [
      tr(
        'Taka Gelo Koi keeps your records on your phone. The developer does not '
        'receive them and cannot see them. There is no account to create, '
        'no advertising and no analytics or tracking.',
      ),
    ],
  ),
  (
    title: tr('What stays on your phone'),
    paragraphs: [
      tr(
        'Everything you write in Taka Gelo Koi (accounts, entries, categories, '
        'budgets, loans, goals, notes and settings) is stored on your '
        'phone, in a database that other apps cannot read.',
      ),
    ],
  ),
  (
    title: tr('Copies of your data'),
    paragraphs: [
      tr(
        'Automatic backup is on at the start: when you leave the app after '
        'something changed, it saves a copy of your data to '
        'Downloads/Hishab on your phone. That file is not locked, so '
        'someone who can read your files can read it, and it stays when the'
        ' app is removed. You can switch it off in Settings.',
      ),
      tr(
        'Backups, exports and pictures you make are yours: you decide where '
        'to keep or send them. By itself, the app sends your records off '
        'your phone in one case only: Google Drive backup, if you switch it '
        'on.',
      ),
    ],
  ),
  (
    title: tr('When the app uses the internet'),
    paragraphs: [
      tr(
        'Prices: when you ask for the dollar rate or the price of gold and '
        'silver, the app asks open.er-api.com, api.gold-api.com or '
        'cdn.jsdelivr.net. Nothing from your records is sent. Like any '
        'request on the internet, it shows your IP address to that service.',
      ),
      tr(
        'Google Drive backup, only if you switch it on: you sign in with '
        'your Google account and let the app keep its own files in your '
        'Drive (the permission drive.file). The app writes one backup file,'
        ' Hishab-backup.json, to your Drive and reads it back when you '
        'restore. Once it is on, the app also writes that file again by '
        'itself when you leave the app, until you switch Drive backup off. '
        'It keeps the email address of that account on your phone '
        'to show it. The file goes straight between your phone and Google, '
        "and the developer cannot see it. Google's privacy policy applies "
        'to your account and your Drive.',
      ),
      tr(
        'Google Form for the bazar list, only if you link one: the app '
        'reads the published answers sheet of your form from Google when '
        'you open the bazar list. Nothing from your records is sent to the '
        'form.',
      ),
      tr('All of these connections are encrypted on the way (HTTPS).'),
    ],
  ),
  (
    title: tr('Text messages'),
    paragraphs: [
      tr(
        'If you paste the text of a bank or bKash message, the app reads '
        'only what you pasted, on your phone. It cannot read your messages.',
      ),
    ],
  ),
  (
    title: tr('Photos of receipts'),
    paragraphs: [
      tr(
        'A photo you add to an entry or a category is saved in the app on '
        'your phone, and goes into your backups. The app sees only the photo '
        'you take or choose, not your other photos.',
      ),
    ],
  ),
  (
    title: tr('App lock'),
    paragraphs: [
      tr(
        'If you switch on App lock, your phone asks for your fingerprint, '
        'face, PIN or pattern. Android does the check. The app only learns '
        'whether it passed, and never sees your fingerprint, face or PIN.',
      ),
    ],
  ),
  (
    title: tr('Permissions'),
    paragraphs: [
      tr(
        'Internet is for the things above. Notifications, vibration and '
        'starting after a restart are for the reminders you set. Biometric '
        'is for App lock.',
      ),
    ],
  ),
  (
    title: tr('Deleting your data'),
    paragraphs: [
      tr(
        'Your records stay until you delete them. The developer has no copy '
        'of them.',
      ),
      tr(
        'Delete entries in the app, or use Delete all data in Settings. '
        'Removing the app removes its data from your phone, but not the '
        'copies: the files in Downloads/Hishab, files you shared and the '
        'backup in your Google Drive. Delete those yourself.',
      ),
    ],
  ),
  (
    title: tr('Children'),
    paragraphs: [tr('Taka Gelo Koi is not made for children.')],
  ),
  (
    title: tr('Changes and contact'),
    paragraphs: [
      tr(
        'If this policy changes, the new text appears in the app and at its'
        ' web address, with a new date.',
      ),
      tr(
        'Taka Gelo Koi is made by Shafayet Hussain, an independent developer.',
      ),
      tr(
        'Privacy questions and any other message: '
        'support.takagelokoi@gmail.com',
      ),
    ],
  ),
];
