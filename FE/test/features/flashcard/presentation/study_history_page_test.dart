import 'package:app_learning_language/features/flashcard/domain/study_repository.dart';
import 'package:app_learning_language/features/flashcard/presentation/pages/local_study_history_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('S07 hides deleted vocabulary content in History', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('vi'),
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        home: Scaffold(
          body: StudyHistoryContent(
            entries: [
              StudyHistoryEntry(
                assessmentId: 'assessment',
                sessionId: 'session',
                originalOrder: '1',
                effectiveResult: 'POSITIVE',
                mode: 'FLASHCARD',
                acceptedAt: DateTime.utc(2026, 12, 20),
                redacted: true,
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Nội dung đã xóa'), findsOneWidget);
    expect(find.text('assessment'), findsNothing);
    expect(find.text('session'), findsNothing);
  });
}
