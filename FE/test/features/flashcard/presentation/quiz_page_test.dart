import 'package:app_learning_language/features/flashcard/domain/study_repository.dart';
import 'package:app_learning_language/features/flashcard/presentation/pages/local_quiz_page.dart';
import 'package:app_learning_language/l10n/app_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  StudyQuestion question({bool answered = false}) => StudyQuestion(
    id: 'question',
    itemId: null,
    sequence: 1,
    front: 'Cup',
    revealed: answered,
    version: answered ? 2 : 1,
    status: answered ? 'ANSWERED' : 'FROZEN',
    direction: 'TERM_TO_MEANING',
    options: const [
      StudyOption(id: 'one', text: 'Cái cốc'),
      StudyOption(id: 'two', text: 'Cái bàn'),
    ],
    selectedOptionId: answered ? 'two' : null,
    correctOptionId: answered ? 'one' : null,
    correctAnswer: answered ? 'Cái cốc' : null,
    isCorrect: answered ? false : null,
  );

  testWidgets('Quiz options do not identify correct answer before S03', (
    tester,
  ) async {
    String? selected;
    await tester.pumpWidget(
      _frame(
        QuizQuestionContent(
          question: question(),
          busy: false,
          onSelect: (value) => selected = value,
        ),
      ),
    );
    expect(find.text('Cup'), findsOneWidget);
    expect(find.text('Cái cốc'), findsOneWidget);
    expect(find.textContaining('Đáp án đúng'), findsNothing);
    await tester.tap(find.text('Cái bàn'));
    expect(selected, 'two');
  });

  testWidgets('Quiz reveals only Backend accepted correct answer', (
    tester,
  ) async {
    await tester.pumpWidget(
      _frame(
        QuizQuestionContent(
          question: question(answered: true),
          busy: false,
          onSelect: (_) => fail('answered question cannot be selected'),
        ),
      ),
    );
    expect(find.textContaining('Đáp án đúng'), findsOneWidget);
    final choices = tester.widgetList<OutlinedButton>(
      find.byType(OutlinedButton),
    );
    expect(choices.every((choice) => choice.onPressed == null), true);
  });
}

Widget _frame(Widget child) => MaterialApp(
  locale: const Locale('vi'),
  supportedLocales: AppLocalizations.supportedLocales,
  localizationsDelegates: [
    AppLocalizations.delegate,
    ...GlobalMaterialLocalizations.delegates,
  ],
  home: Scaffold(body: child),
);
