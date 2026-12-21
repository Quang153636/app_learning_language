import 'dart:async';

import 'package:app_learning_language/features/profile/domain/profile_repository.dart';
import 'package:app_learning_language/features/profile/presentation/profile_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'late M01 response for old Account cannot populate new Account',
    () async {
      const oldScope = ProfileScope('account-old', 'session-old');
      const newScope = ProfileScope('account-new', 'session-new');
      final fake = _ProfileRepository();
      final container = ProviderContainer(
        overrides: [profileRepositoryProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);
      final oldListener = container.listen(
        privateProfileProvider(oldScope),
        (_, _) {},
      );
      final newListener = container.listen(
        privateProfileProvider(newScope),
        (_, _) {},
      );
      addTearDown(oldListener.close);
      addTearDown(newListener.close);
      final old = container.read(privateProfileProvider(oldScope).future);
      final current = container.read(privateProfileProvider(newScope).future);
      fake.completeAt(1, 'account-new');
      expect((await current).accountId, 'account-new');
      fake.completeAt(0, 'account-old');
      expect((await old).accountId, 'account-old');
      expect(
        container
            .read(privateProfileProvider(newScope))
            .asData
            ?.value
            .accountId,
        'account-new',
      );
    },
  );

  test('M01 response with foreign account ID is rejected', () async {
    const scope = ProfileScope('account-expected', 'session');
    final fake = _ProfileRepository();
    final container = ProviderContainer(
      overrides: [profileRepositoryProvider.overrideWithValue(fake)],
    );
    addTearDown(container.dispose);
    final listener = container.listen(privateProfileProvider(scope), (_, _) {});
    addTearDown(listener.close);
    final read = container.read(privateProfileProvider(scope).future);
    fake.completeAt(0, 'account-foreign');
    await expectLater(read, throwsA(isA<ProfileScopeException>()));
  });
}

class _ProfileRepository implements ProfileRepository {
  final queue = <Completer<PrivateProfile>>[];
  void completeAt(int index, String accountId) {
    final completer = queue[index];
    completer.complete(
      PrivateProfile(
        accountId: accountId,
        displayName: 'Synthetic',
        contactEmail: 'synthetic@example.test',
        version: 1,
        ageEligibility: 'UNKNOWN',
        ageDeclaredAt: null,
        communityEligible: false,
        pendingName: null,
        totalXp: 0,
        totalSavedWords: 0,
        environments: const [],
      ),
    );
  }

  @override
  Future<PrivateProfile> read() {
    final completer = Completer<PrivateProfile>();
    queue.add(completer);
    return completer.future;
  }

  @override
  Future<AgeDeclarationResult> declareAge(
    int expectedVersion,
    String declaration,
  ) => throw UnimplementedError();
}
