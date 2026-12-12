import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hishab/core/database/database_provider.dart';
import 'package:hishab/features/debts/domain/debt.dart';
import 'package:hishab/core/database/app_database.dart';
import 'package:hishab/features/settings/domain/app_features.dart';
import 'package:hishab/features/settings/domain/app_preferences.dart';
import 'package:hishab/features/settings/presentation/providers/feature_providers.dart';
import 'package:hishab/features/settings/presentation/providers/settings_providers.dart';

import '../../../helpers/test_database.dart';

void main() {
  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    db = createTestDatabase();
    container = ProviderContainer(
      overrides: [appDatabaseProvider.overrideWithValue(db)],
    );
    // A screen listens in the app; here the test does, or the providers that
    // go away when nobody listens would be gone before they have a value.
    container.listen(featuresProvider, (_, _) {});
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  /// Waits until the database has been read for what is in use, and until the
  /// saved preferences have arrived.
  Future<void> settle() async {
    await container.read(featuresInUseProvider.future);
    await container.read(preferencesStreamProvider.future);
  }

  test('a phone that never chose a mode has every feature', () async {
    await settle();

    expect(container.read(featuresProvider), containsAll(AppFeature.values));
    expect(container.read(featureOnProvider(AppFeature.loans)), isTrue);
  });

  test('every feature counts as on until it is known what is in use', () async {
    await db.settingsDao.put(PreferenceKeys.featureMode, 'simple');
    // Nothing has been awaited since: the database was not read yet.
    expect(container.read(featuresProvider), containsAll(AppFeature.values));

    // Once it is read, Simple puts away what is not used.
    await settle();
    expect(container.read(featureOnProvider(AppFeature.loans)), isFalse);
  });

  test('Simple puts away what is not used', () async {
    await db.settingsDao.put(PreferenceKeys.featureMode, 'simple');
    await settle();

    expect(container.read(featureOnProvider(AppFeature.addBasics)), isTrue);
    expect(container.read(featureOnProvider(AppFeature.loans)), isFalse);
    expect(container.read(featureOnProvider(AppFeature.investments)), isFalse);
  });

  test('Simple keeps what has data, and follows a new loan', () async {
    await db.settingsDao.put(PreferenceKeys.featureMode, 'simple');
    await settle();
    expect(container.read(featureOnProvider(AppFeature.loans)), isFalse);

    final changes = <bool>[];
    container.listen(
      featureOnProvider(AppFeature.loans),
      (_, now) => changes.add(now),
    );
    await db
        .into(db.debts)
        .insert(
          DebtsCompanion.insert(
            person: 'Rahim',
            direction: DebtDirection.lent,
            amount: 5000,
            openedOn: DateTime(2026, 10, 1),
          ),
        );
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(container.read(featureOnProvider(AppFeature.loans)), isTrue);
    expect(changes, [true]);
  });

  test('a choice by hand and a change of mode show at once', () async {
    await db.settingsDao.put(PreferenceKeys.featureMode, 'simple');
    await db.settingsDao.put(PreferenceKeys.featureOverrides, '+zakat');
    await settle();
    expect(container.read(featureOnProvider(AppFeature.zakat)), isTrue);
    expect(container.read(featureOnProvider(AppFeature.goals)), isFalse);

    await db.settingsDao.put(PreferenceKeys.featureMode, 'medium');
    await Future<void>.delayed(const Duration(milliseconds: 100));

    expect(container.read(featureOnProvider(AppFeature.goals)), isTrue);
    expect(container.read(featureOnProvider(AppFeature.zakat)), isTrue);
  });
}
