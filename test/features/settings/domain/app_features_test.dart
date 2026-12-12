import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/features/settings/domain/app_features.dart';

Set<AppFeature> on(
  FeatureMode mode, {
  String overrides = '',
  Set<AppFeature> inUse = const {},
}) => featuresOf(
  mode: mode,
  overrides: FeatureOverrides.parse(overrides),
  inUse: inUse,
);

void main() {
  group('FeatureMode', () {
    test('each mode holds the one before it', () {
      expect(FeatureMode.simple.offers(FeatureMode.simple), isTrue);
      expect(FeatureMode.simple.offers(FeatureMode.medium), isFalse);
      expect(FeatureMode.medium.offers(FeatureMode.simple), isTrue);
      expect(FeatureMode.medium.offers(FeatureMode.advanced), isFalse);
      expect(FeatureMode.advanced.offers(FeatureMode.medium), isTrue);
    });

    test('a missing or unknown saved mode is Advanced', () {
      expect(featureModeFromSaved(null), FeatureMode.advanced);
      expect(featureModeFromSaved(''), FeatureMode.advanced);
      expect(featureModeFromSaved('expert'), FeatureMode.advanced);
      expect(featureModeFromSaved('simple'), FeatureMode.simple);
      expect(featureModeFromSaved('medium'), FeatureMode.medium);
    });
  });

  group('the registry', () {
    test('what is always there starts in Simple and has no switch', () {
      for (final feature in AppFeature.values) {
        if (feature.group == FeatureGroup.core) {
          expect(feature.switchable, isFalse, reason: feature.name);
          expect(feature.startsIn, FeatureMode.simple, reason: feature.name);
        } else {
          expect(feature.switchable, isTrue, reason: feature.name);
        }
      }
    });

    test('a feature never needs one that comes later', () {
      for (final feature in AppFeature.values) {
        for (final needed in feature.requires) {
          expect(
            needed.startsIn.index <= feature.startsIn.index,
            isTrue,
            reason: '${feature.name} needs ${needed.name}',
          );
        }
      }
    });

    test('every mode adds something', () {
      final simple = on(FeatureMode.simple);
      final medium = on(FeatureMode.medium);
      final advanced = on(FeatureMode.advanced);
      expect(medium.length, greaterThan(simple.length));
      expect(advanced.length, greaterThan(medium.length));
      expect(advanced, containsAll(AppFeature.values));
    });
  });

  group('featuresOf', () {
    test('Simple has the basics and not the rest', () {
      final simple = on(FeatureMode.simple);
      expect(simple, contains(AppFeature.addBasics));
      expect(simple, contains(AppFeature.accounts));
      expect(simple, contains(AppFeature.backup));
      expect(simple, isNot(contains(AppFeature.loans)));
      expect(simple, isNot(contains(AppFeature.investments)));
    });

    test('Medium adds loans and recurring, Advanced adds investments', () {
      final medium = on(FeatureMode.medium);
      expect(medium, containsAll([AppFeature.loans, AppFeature.recurring]));
      expect(medium, isNot(contains(AppFeature.investments)));
      expect(on(FeatureMode.advanced), contains(AppFeature.investments));
    });

    test('one mode holds the features of the mode before it', () {
      expect(on(FeatureMode.medium), containsAll(on(FeatureMode.simple)));
      expect(on(FeatureMode.advanced), containsAll(on(FeatureMode.medium)));
    });

    test('a feature with data stays on in Simple', () {
      final simple = on(
        FeatureMode.simple,
        inUse: {AppFeature.loans, AppFeature.recurring},
      );
      expect(simple, containsAll([AppFeature.loans, AppFeature.recurring]));
      expect(simple, isNot(contains(AppFeature.goals)));
    });

    test('a choice by hand adds and removes', () {
      final custom = on(FeatureMode.simple, overrides: '+zakat,-addSeveral');
      expect(custom, contains(AppFeature.zakat));
      final medium = on(FeatureMode.medium, overrides: '-zakat');
      expect(medium, isNot(contains(AppFeature.zakat)));
      expect(medium, contains(AppFeature.loans));
    });

    test('a choice to switch something off beats data in it', () {
      final custom = on(
        FeatureMode.simple,
        overrides: '-loans',
        inUse: {AppFeature.loans},
      );
      expect(custom, isNot(contains(AppFeature.loans)));
    });

    test('what is always there cannot be switched off', () {
      final custom = on(FeatureMode.simple, overrides: '-accounts,-backup');
      expect(custom, containsAll([AppFeature.accounts, AppFeature.backup]));
    });

    test('splitting a bill brings loans with it', () {
      final custom = on(FeatureMode.simple, overrides: '+splitBill');
      expect(custom, containsAll([AppFeature.splitBill, AppFeature.loans]));
    });

    test('loans cannot be switched off while a split bill is on', () {
      final custom = on(FeatureMode.advanced, overrides: '-loans');
      expect(custom, contains(AppFeature.loans));
      expect(custom, contains(AppFeature.splitBill));
    });

    test('CSV tools bring CSV import', () {
      final custom = on(FeatureMode.simple, overrides: '+csvTools');
      expect(custom, containsAll([AppFeature.csvTools, AppFeature.csvImport]));
    });

    test('dollars stand alone: a debit card has them too', () {
      final custom = on(FeatureMode.simple, overrides: '+dollars');
      expect(custom, contains(AppFeature.dollars));
      expect(custom, isNot(contains(AppFeature.creditCards)));
    });
  });

  group('FeatureOverrides', () {
    test('saves sorted, and reads back the same', () {
      const overrides = FeatureOverrides({
        AppFeature.zakat: true,
        AppFeature.bazar: false,
      });
      expect(overrides.encode(), '-bazar,+zakat');
      expect(FeatureOverrides.parse('-bazar,+zakat'), overrides);
      expect(FeatureOverrides.parse('+zakat,-bazar'), overrides);
    });

    test('leaves out names it does not know and what is not understood', () {
      final overrides = FeatureOverrides.parse(
        '+zakat, ,x,+,+flying,loans,-bazar,*goals',
      );
      expect(overrides.encode(), '-bazar,+zakat');
    });

    test('leaves out what is always there', () {
      expect(FeatureOverrides.parse('-accounts,+zakat').encode(), '+zakat');
    });

    test('no choice is empty', () {
      expect(const FeatureOverrides().isEmpty, isTrue);
      expect(const FeatureOverrides().encode(), '');
      expect(FeatureOverrides.parse(null).isEmpty, isTrue);
      expect(FeatureOverrides.parse('').isEmpty, isTrue);
    });

    test('choosing what the mode gives anyway takes the choice away', () {
      var overrides = const FeatureOverrides();
      overrides = overrides.set(AppFeature.zakat, true, FeatureMode.simple);
      expect(overrides.encode(), '+zakat');
      overrides = overrides.set(AppFeature.zakat, true, FeatureMode.medium);
      expect(overrides.isEmpty, isTrue);
      overrides = overrides.set(AppFeature.zakat, false, FeatureMode.medium);
      expect(overrides.encode(), '-zakat');
      overrides = overrides.set(AppFeature.zakat, false, FeatureMode.simple);
      expect(overrides.isEmpty, isTrue);
    });

    test('are equal when the choices are', () {
      expect(
        FeatureOverrides.parse('+zakat'),
        FeatureOverrides.parse('+zakat'),
      );
      expect(
        FeatureOverrides.parse('+zakat'),
        isNot(FeatureOverrides.parse('-zakat')),
      );
      expect(
        FeatureOverrides.parse('+zakat').hashCode,
        FeatureOverrides.parse('+zakat').hashCode,
      );
    });
  });
}
