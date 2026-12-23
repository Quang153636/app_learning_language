import 'dart:async';

import 'package:app_learning_language/features/community/domain/community_read_repository.dart';
import 'package:app_learning_language/features/community/presentation/community_runtime_providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

final class _FakeRepository implements CommunityReadRepository {
  final requests = <String, Completer<CommunityPostPage>>{};
  @override
  Future<CommunityPostPage> feed(
    String environmentId,
    String contextVersion, {
    String? cursor,
    String sort = 'NEWEST',
  }) {
    final wait = Completer<CommunityPostPage>();
    requests[environmentId] = wait;
    return wait.future;
  }

  @override
  Future<CommunityPostView> detail(String postId, String contextVersion) =>
      throw UnimplementedError();
  @override
  Future<CommunityPostPage> comments(
    String postId,
    String contextVersion, {
    String? cursor,
  }) => throw UnimplementedError();
  @override
  Future<int> setInteraction(
    String postId,
    String contextVersion,
    String kind,
    int relationVersion,
    bool active,
  ) => throw UnimplementedError();
}

void main() {
  testWidgets(
    'late Feed response cannot overwrite another Account and Environment scope',
    (tester) async {
      final fake = _FakeRepository();
      final selected = ValueNotifier<CommunityScope>((
        accountId: 'D',
        environmentId: 'EN',
        contextVersion: '1',
      ));
      addTearDown(selected.dispose);
      final container = ProviderContainer(
        overrides: [communityReadRepositoryProvider.overrideWithValue(fake)],
      );
      addTearDown(container.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            home: ValueListenableBuilder<CommunityScope>(
              valueListenable: selected,
              builder: (context, scope, child) => Consumer(
                builder: (context, ref, child) {
                  final page = ref.watch(
                    communityFeedControllerProvider(scope),
                  );
                  return Scaffold(
                    body: Text(
                      page.asData?.value.items.single.title ?? 'loading',
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );
      expect(find.text('loading'), findsOneWidget);
      selected.value = (
        accountId: 'E',
        environmentId: 'ZH',
        contextVersion: '2',
      );
      await tester.pump();
      fake.requests['EN']!.complete(
        const CommunityPostPage([
          CommunityPostView(id: 'old', version: 1, title: 'old'),
        ], null),
      );
      await tester.pump();
      expect(find.text('old'), findsNothing);
      fake.requests['ZH']!.complete(
        const CommunityPostPage([
          CommunityPostView(id: 'new', version: 1, title: 'new'),
        ], null),
      );
      await tester.pump();
      expect(find.text('new'), findsOneWidget);
    },
  );
}
