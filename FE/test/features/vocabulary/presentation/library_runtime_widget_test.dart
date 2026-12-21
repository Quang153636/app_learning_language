import 'package:app_learning_language/features/vocabulary/presentation/pages/vocabulary_library_page.dart';
import 'package:app_learning_language/features/vocabulary/domain/pronunciation_repository.dart';
import 'package:app_learning_language/features/notifications/presentation/widgets/notification_bell.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('runtime audio action follows actual V09 availability', (
    tester,
  ) async {
    final tapped = <String>[];
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('vi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: VocabularyLibraryPage(
            languageCode: 'EN',
            onFlashcard: () {},
            onHome: () {},
            onCommunity: () {},
            onCamera: () {},
            onLanguageSelect: (_) {},
            onProfile: () {},
            onNotifications: () {},
            runtime: LibraryRuntimeView(
              total: 3,
              review: 0,
              learned: 0,
              collections: const [],
              words: const [
                LibraryDisplayWord(
                  'one',
                  'One',
                  'Một',
                  null,
                  null,
                  LibraryWordStatus.learning,
                  audioStatus: AudioStatus.unavailable,
                ),
                LibraryDisplayWord(
                  'two',
                  'Two',
                  'Hai',
                  null,
                  null,
                  LibraryWordStatus.learning,
                  audioStatus: AudioStatus.available,
                ),
                LibraryDisplayWord(
                  'three',
                  'Three',
                  'Ba',
                  null,
                  null,
                  LibraryWordStatus.learning,
                  audioStatus: AudioStatus.failed,
                ),
              ],
              onAudio: tapped.add,
              onSearch: (_) {},
              onFilter: (_) {},
              onSort: (_) {},
              onWord: (_) {},
              onCollection: (_) {},
              onCreateCollection: () {},
              onRetry: () {},
              onNextPage: () {},
            ),
          ),
        ),
      ),
    );
    final buttons = tester
        .widgetList<IconButton>(
          find.widgetWithIcon(IconButton, Icons.volume_up_outlined),
        )
        .toList();
    expect(buttons.length, 3);
    expect(buttons[0].onPressed, isNotNull);
    expect(buttons[1].onPressed, isNotNull);
    expect(buttons[2].onPressed, isNull);
    buttons[0].onPressed!();
    buttons[1].onPressed!();
    expect(tapped, ['one', 'two']);
  });
  testWidgets(
    'runtime collection controls remain usable at 320 and 200% text',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(320, 640));
      tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(() {
        tester.binding.setSurfaceSize(null);
        tester.platformDispatcher.clearTextScaleFactorTestValue();
      });
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('vi'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: VocabularyLibraryPage(
              languageCode: 'EN',
              onFlashcard: () {},
              onHome: () {},
              onCommunity: () {},
              onCamera: () {},
              onLanguageSelect: (_) {},
              onProfile: () {},
              onNotifications: () {},
              runtime: LibraryRuntimeView(
                total: 0,
                review: 0,
                learned: 0,
                collections: const [
                  LibraryDisplayCollection('a', 'Một bộ sưu tập tên dài', 3),
                  LibraryDisplayCollection('b', 'Bộ thứ hai', 2),
                ],
                words: const [],
                onSearch: (_) {},
                onFilter: (_) {},
                onSort: (_) {},
                onWord: (_) {},
                onCollection: (_) {},
                onCreateCollection: () {},
                onRenameCollection: (_) {},
                onRetry: () {},
                onNextPage: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('runtime JA header uses the active learning language', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('vi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: VocabularyLibraryPage(
            languageCode: 'JA',
            onFlashcard: () {},
            onHome: () {},
            onCommunity: () {},
            onCamera: () {},
            onLanguageSelect: (_) {},
            onProfile: () {},
            onNotifications: () {},
            runtime: LibraryRuntimeView(
              total: 0,
              review: 0,
              learned: 0,
              collections: const [],
              words: const [],
              onSearch: (_) {},
              onFilter: (_) {},
              onSort: (_) {},
              onWord: (_) {},
              onCollection: (_) {},
              onCreateCollection: () {},
              onRetry: () {},
              onNextPage: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('JA Tiếng Nhật'), findsOneWidget);
  });

  testWidgets('runtime Quiz shortcut calls its approved local action', (
    tester,
  ) async {
    var opened = 0;
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          locale: const Locale('vi'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: VocabularyLibraryPage(
            languageCode: 'EN',
            onFlashcard: () {},
            onQuiz: () => opened++,
            onHome: () {},
            onCommunity: () {},
            onCamera: () {},
            onLanguageSelect: (_) {},
            onProfile: () {},
            onNotifications: () {},
            runtime: LibraryRuntimeView(
              total: 2,
              review: 0,
              learned: 0,
              collections: const [],
              words: const [],
              onSearch: (_) {},
              onFilter: (_) {},
              onSort: (_) {},
              onWord: (_) {},
              onCollection: (_) {},
              onCreateCollection: () {},
              onRetry: () {},
              onNextPage: () {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Trắc nghiệm'));
    expect(opened, 1);
  });
  testWidgets(
    'runtime Library shows backend words, neutral image and disabled audio',
    (tester) async {
      await tester.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            locale: const Locale('vi'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            home: VocabularyLibraryPage(
              languageCode: 'EN',
              onFlashcard: () {},
              onHome: () {},
              onCommunity: () {},
              onCamera: () {},
              onLanguageSelect: (_) {},
              onProfile: () {},
              onNotifications: () {},
              runtime: LibraryRuntimeView(
                total: 1,
                review: 0,
                learned: 0,
                collections: const [],
                words: const [
                  LibraryDisplayWord(
                    'item-1',
                    'Backend cup',
                    'Cái cốc',
                    null,
                    null,
                    LibraryWordStatus.learning,
                  ),
                ],
                onSearch: (_) {},
                onFilter: (_) {},
                onSort: (_) {},
                onWord: (_) {},
                onCollection: (_) {},
                onCreateCollection: () {},
                onRetry: () {},
                onNextPage: () {},
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.text('Backend cup'), findsOneWidget);
      expect(find.byType(NotificationBell), findsNothing);
      expect(find.text('10 câu'), findsNothing);
      expect(find.byIcon(Icons.image_outlined), findsOneWidget);
      final audio = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.volume_up_outlined),
      );
      expect(audio.onPressed, isNull);
      expect(tester.takeException(), isNull);
    },
  );
}
