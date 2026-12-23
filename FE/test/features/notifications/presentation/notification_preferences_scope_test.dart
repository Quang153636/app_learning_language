import 'dart:async';

import 'package:app_learning_language/features/notifications/domain/notification_preferences_repository.dart';
import 'package:app_learning_language/features/notifications/presentation/notification_preferences_providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
    'late N01 result for old session cannot populate new Account scope',
    () async {
      const oldScope = NotificationPreferencesScope(
        'old-account',
        'old-session',
      );
      const nextScope = NotificationPreferencesScope(
        'new-account',
        'new-session',
      );
      final fake = _DelayedRepository();
      final container = ProviderContainer(
        overrides: [
          notificationPreferencesRepositoryProvider.overrideWithValue(fake),
        ],
      );
      addTearDown(container.dispose);
      final oldListener = container.listen(
        notificationPreferencesProvider(oldScope),
        (_, _) {},
      );
      final nextListener = container.listen(
        notificationPreferencesProvider(nextScope),
        (_, _) {},
      );
      addTearDown(oldListener.close);
      addTearDown(nextListener.close);

      final old = container.read(
        notificationPreferencesProvider(oldScope).future,
      );
      final next = container.read(
        notificationPreferencesProvider(nextScope).future,
      );
      fake.completeAt(1, 2);
      expect((await next).version, 2);
      fake.completeAt(0, 1);
      expect((await old).version, 1);
      expect(
        container
            .read(notificationPreferencesProvider(nextScope))
            .asData
            ?.value
            .version,
        2,
      );
    },
  );
}

class _DelayedRepository implements NotificationPreferencesRepository {
  final queue = <Completer<NotificationPreferences>>[];

  void completeAt(int index, int version) => queue[index].complete(
    NotificationPreferences(
      learningEnabled: false,
      communityEnabled: false,
      version: version,
    ),
  );

  @override
  Future<NotificationPreferences> read() {
    final completer = Completer<NotificationPreferences>();
    queue.add(completer);
    return completer.future;
  }

  @override
  Future<NotificationPreferences> update({
    required int expectedVersion,
    bool? learningEnabled,
    bool? communityEnabled,
  }) => throw UnimplementedError();
}
