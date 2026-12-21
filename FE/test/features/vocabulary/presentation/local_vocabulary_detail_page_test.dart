import 'package:app_learning_language/features/vocabulary/domain/library_repository.dart';
import 'package:app_learning_language/features/vocabulary/presentation/pages/local_vocabulary_detail_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('V06 detail shows exact backend content and collection actions', (
    tester,
  ) async {
    final detail = VocabularyDetail(
      item: LibraryItem(
        id: 'item',
        environmentId: 'env',
        term: 'Cup',
        meaningVi: 'Cái cốc',
        exampleTarget: 'A cup.',
        exampleVi: 'Một cái cốc.',
        status: LibraryStatus.learning,
        reviewDue: false,
        contentVersion: 2,
        materialVersion: 1,
        savedAt: DateTime.utc(2026),
      ),
      language: 'EN',
      etag: '"vocabulary-2"',
    );
    var added = 0;
    var edited = 0;
    var deleted = 0;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: LocalVocabularyDetailContent(
            detail: detail,
            collections: const [
              LibraryCollection(
                id: 'group',
                name: 'Kitchen',
                version: 1,
                itemCount: 2,
              ),
            ],
            busy: false,
            onEdit: () => edited++,
            onDelete: () => deleted++,
            onAdd: (_) => added++,
            onRemove: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('Cup'), findsOneWidget);
    expect(find.text('A cup.'), findsOneWidget);
    expect(find.text('Kitchen'), findsOneWidget);
    await tester.tap(find.text('Thêm vào bộ'));
    expect(added, 1);
    await tester.tap(find.text('Chỉnh sửa từ vựng'));
    expect(edited, 1);
    await tester.tap(find.byIcon(Icons.delete_outline));
    expect(deleted, 1);
  });

  testWidgets('V07 edit Dialog returns an explicit change only on save', (
    tester,
  ) async {
    final detail = VocabularyDetail(
      item: LibraryItem(
        id: 'item',
        environmentId: 'env',
        term: 'Cup',
        meaningVi: 'Cái cốc',
        exampleTarget: 'A cup.',
        exampleVi: 'Một cái cốc.',
        status: LibraryStatus.learning,
        reviewDue: false,
        contentVersion: 2,
        materialVersion: 1,
        savedAt: DateTime.utc(2026),
      ),
      language: 'EN',
      etag: '"vocabulary-2"',
    );
    Map<String, Object?>? submitted;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                submitted = await showDialog<Map<String, Object?>>(
                  context: context,
                  builder: (_) => SavedVocabularyEditDialog(detail: detail),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const ValueKey('saved-edit-term')),
      'Mug',
    );
    await tester.tap(find.text('Lưu'));
    await tester.pumpAndSettle();
    expect(submitted?['term'], 'Mug');
    expect(submitted?['duplicateReview'], {
      'decision': 'CREATE_NEW',
      'reviewedCandidates': <Object>[],
    });
  });
}
