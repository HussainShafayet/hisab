import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/feature_choices.dart';
import 'package:hishab/features/settings/domain/mode_ask.dart';

void main() {
  group('neededBy', () {
    test('names the features that would bring one back', () {
      final on = featuresOf(mode: FeatureMode.advanced);
      expect(neededBy(AppFeature.loans, on), {AppFeature.splitBill});
      expect(neededBy(AppFeature.creditCards, on), isEmpty);
      expect(neededBy(AppFeature.csvImport, on), {AppFeature.csvTools});
      expect(neededBy(AppFeature.zakat, on), isEmpty);
    });

    test('only counts what is on', () {
      final on = featuresOf(mode: FeatureMode.medium);
      expect(neededBy(AppFeature.loans, on), isEmpty);
    });
  });

  group('turnedOn and turnedOff', () {
    test('switching on a feature the mode lacks is a choice by hand', () {
      final next = turnedOn(
        const FeatureOverrides(),
        AppFeature.zakat,
        FeatureMode.simple,
      );
      expect(next.encode(), '+zakat');
      expect(
        featuresOf(mode: FeatureMode.simple, overrides: next),
        contains(AppFeature.zakat),
      );
    });

    test('switching on what the mode has anyway is no choice', () {
      final next = turnedOn(
        const FeatureOverrides(),
        AppFeature.zakat,
        FeatureMode.medium,
      );
      expect(next.isEmpty, isTrue);
    });

    test('switching off Loans takes Split a bill with it', () {
      final mode = FeatureMode.advanced;
      final on = featuresOf(mode: mode);
      final next = turnedOff(
        const FeatureOverrides(),
        AppFeature.loans,
        mode,
        on,
      );
      final after = featuresOf(mode: mode, overrides: next);
      expect(after, isNot(contains(AppFeature.loans)));
      expect(after, isNot(contains(AppFeature.splitBill)));
      expect(next.encode(), '-loans,-splitBill');
    });

    test('a feature with data is on in Simple', () {
      final after = featuresOf(
        mode: FeatureMode.simple,
        inUse: {AppFeature.loans},
      );
      expect(after, contains(AppFeature.loans));
    });
  });

  group('a feature that has data', () {
    const inUse = {AppFeature.loans};

    test('hiding it in Simple is a choice by hand', () {
      final on = featuresOf(mode: FeatureMode.simple, inUse: inUse);
      expect(on, contains(AppFeature.loans));

      final next = turnedOff(
        const FeatureOverrides(),
        AppFeature.loans,
        FeatureMode.simple,
        on,
        inUse: inUse,
      );

      expect(next.encode(), '-loans');
      expect(
        featuresOf(mode: FeatureMode.simple, overrides: next, inUse: inUse),
        isNot(contains(AppFeature.loans)),
      );
    });

    test('showing it again takes the choice away', () {
      const hidden = FeatureOverrides({AppFeature.loans: false});

      final next = turnedOn(
        hidden,
        AppFeature.loans,
        FeatureMode.simple,
        inUse: inUse,
      );

      expect(next.isEmpty, isTrue);
    });

    test('hiding it takes Split a bill with it', () {
      final on = featuresOf(mode: FeatureMode.advanced, inUse: inUse);

      final next = turnedOff(
        const FeatureOverrides(),
        AppFeature.loans,
        FeatureMode.advanced,
        on,
        inUse: inUse,
      );

      expect(next.encode(), '-loans,-splitBill');
    });

    test('without data the same switch is no choice in Simple', () {
      final next = turnedOff(
        const FeatureOverrides(),
        AppFeature.loans,
        FeatureMode.simple,
        featuresOf(mode: FeatureMode.simple),
      );

      expect(next.isEmpty, isTrue);
    });
  });

  group('switchesByGroup', () {
    test('has a switch for every feature that can be switched, once', () {
      final groups = switchesByGroup();
      final all = [for (final list in groups.values) ...list];
      expect(all.toSet().length, all.length);
      expect(all.toSet(), {
        for (final feature in AppFeature.values)
          if (feature.switchable) feature,
      });
    });

    test('leaves out what is always there and keeps the group order', () {
      final groups = switchesByGroup();
      expect(groups.containsKey(FeatureGroup.core), isFalse);
      final order = groups.keys.toList();
      expect(order, [
        for (final group in FeatureGroup.values)
          if (order.contains(group)) group,
      ]);
    });
  });

  group('modeAskDue', () {
    bool due({
      FeatureMode mode = FeatureMode.simple,
      FeatureOverrides overrides = const FeatureOverrides(),
      int entries = modeAskEntries,
      bool asked = false,
    }) => modeAskDue(
      mode: mode,
      overrides: overrides,
      entryCount: entries,
      asked: asked,
    );

    test('is due in Simple after enough entries', () {
      expect(due(), isTrue);
    });

    test('waits for the twentieth entry', () {
      expect(due(entries: modeAskEntries - 1), isFalse);
    });

    test('is not asked twice', () {
      expect(due(asked: true), isFalse);
    });

    test('is not asked outside Simple', () {
      expect(due(mode: FeatureMode.medium), isFalse);
      expect(due(mode: FeatureMode.advanced), isFalse);
    });

    test('is not asked of someone who picked a feature by hand', () {
      final picked = turnedOn(
        const FeatureOverrides(),
        AppFeature.zakat,
        FeatureMode.simple,
      );
      expect(due(overrides: picked), isFalse);
    });
  });
}
