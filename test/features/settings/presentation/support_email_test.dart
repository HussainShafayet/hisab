import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/app_info.dart';
import 'package:hishab/core/net/open_link.dart';

import '../../../helpers/pump_app.dart';

void main() {
  final opened = <String>[];
  String? copied;

  void phone(WidgetTester tester, {required bool hasEmailApp}) {
    opened.clear();
    copied = null;
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(linksChannel, (call) async {
      opened.add((call.arguments as Map)['url'] as String);
      return hasEmailApp;
    });
    messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
      if (call.method == 'Clipboard.setData') {
        copied = (call.arguments as Map)['text'] as String;
      }
      return null;
    });
    addTearDown(() {
      messenger.setMockMethodCallHandler(linksChannel, null);
      messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    });
  }

  Future<void> openAbout(WidgetTester tester) async {
    await openFromMore(tester, 'Settings');
    await openSettingsPage(tester, 'about');
  }

  testWithDatabase('a tap writes an email, with only app and version in it', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    phone(tester, hasEmailApp: true);
    await pumpAppWithDatabase(tester, db);
    await openAbout(tester);
    await tester.tap(find.byKey(const ValueKey('feedback')));
    await tester.pumpAndSettle();

    final uri = Uri.parse(opened.single);
    expect(uri.scheme, 'mailto');
    expect(uri.path, supportEmail);
    expect(uri.queryParameters, {'subject': 'Taka Gelo Koi $appVersion'});
    expect(copied, isNull);
  });

  testWithDatabase('without an email app the address is copied', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    phone(tester, hasEmailApp: false);
    await pumpAppWithDatabase(tester, db);
    await openAbout(tester);
    await tester.tap(find.byKey(const ValueKey('feedback')));
    await tester.pumpAndSettle();
    expect(copied, supportEmail);
    expect(find.text('Email address copied.'), findsOneWidget);
  });

  testWithDatabase('the copy button copies and opens nothing', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    phone(tester, hasEmailApp: true);
    await pumpAppWithDatabase(tester, db);
    await openAbout(tester);
    await tester.tap(find.byKey(const ValueKey('feedback-copy')));
    await tester.pumpAndSettle();
    expect(copied, supportEmail);
    expect(opened, isEmpty);
  });

  testWithDatabase('the privacy policy has the same way to write', (
    tester,
    db,
  ) async {
    useTallScreen(tester);
    phone(tester, hasEmailApp: true);
    await pumpAppWithDatabase(tester, db);
    await openAbout(tester);
    await tester.tap(find.byKey(const ValueKey('privacy-policy')));
    await tester.pumpAndSettle();
    final button = find.byKey(const ValueKey('policy-write'));
    await tester.scrollUntilVisible(
      button,
      300,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(opened.single, startsWith('mailto:$supportEmail'));
  });

  test('Google Play and the app give the same address', () {
    expect(
      File('docs/play-store/store-listing.md').readAsStringSync(),
      contains(supportEmail),
    );
  });
}
