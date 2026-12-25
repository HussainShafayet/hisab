import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hishab/core/app_info.dart';
import 'package:hishab/core/l10n/translator.dart';
import 'package:hishab/core/widgets/app_snack_bar.dart';

/// See MainActivity: opens an https address in the browser, and a mailto one in
/// the phone's email app.
const linksChannel = MethodChannel('hishab/links');

/// Opens [url] outside the app; false when the phone has nothing for it.
Future<bool> openLink(String url) async {
  try {
    return await linksChannel.invokeMethod<bool>('open', {'url': url}) ?? false;
  } on Object {
    return false;
  }
}

/// A new email to the developer in the phone's email app, with the app and its
/// version as the subject. Without an email app the address is copied.
Future<void> writeToSupport(BuildContext context) async {
  final messenger = ScaffoldMessenger.of(context);
  final subject = Uri.encodeComponent('Taka Gelo Koi $appVersion');
  if (await openLink('mailto:$supportEmail?subject=$subject')) return;
  await _copyAddress(messenger);
}

/// Puts the developer's address on the clipboard and says so.
Future<void> copySupportEmail(BuildContext context) =>
    _copyAddress(ScaffoldMessenger.of(context));

Future<void> _copyAddress(ScaffoldMessengerState messenger) async {
  await Clipboard.setData(const ClipboardData(text: supportEmail));
  messenger.showMessage(tr('Email address copied.'));
}
