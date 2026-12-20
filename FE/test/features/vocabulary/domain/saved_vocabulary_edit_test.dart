import 'package:app_learning_language/features/vocabulary/domain/saved_vocabulary_edit.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('V07 builds only changed fields with a safe no-collision review', () {
    final changes = buildSavedVocabularyEdit(
      currentTerm: 'Cup',
      currentMeaningVi: 'Cái cốc',
      currentExampleTarget: 'A cup.',
      currentExampleVi: 'Một cái cốc.',
      term: ' Mug ',
      meaningVi: 'Cái cốc',
      exampleTarget: 'A mug.',
      exampleVi: 'Một cái cốc.',
    );
    expect(changes, {
      'term': 'Mug',
      'exampleTarget': 'A mug.',
      'duplicateReview': {
        'decision': 'CREATE_NEW',
        'reviewedCandidates': <Object>[],
      },
    });
  });

  test('V07 ignores unchanged input and rejects blank required content', () {
    final unchanged = buildSavedVocabularyEdit(
      currentTerm: 'Cup',
      currentMeaningVi: 'Cái cốc',
      currentExampleTarget: 'A cup.',
      currentExampleVi: 'Một cái cốc.',
      term: ' Cup ',
      meaningVi: 'Cái cốc',
      exampleTarget: 'A cup.',
      exampleVi: 'Một cái cốc.',
    );
    expect(unchanged, isNull);
    expect(
      () => buildSavedVocabularyEdit(
        currentTerm: 'Cup',
        currentMeaningVi: 'Cái cốc',
        currentExampleTarget: 'A cup.',
        currentExampleVi: 'Một cái cốc.',
        term: ' ',
        meaningVi: 'Cái cốc',
        exampleTarget: 'A cup.',
        exampleVi: 'Một cái cốc.',
      ),
      throwsA(isA<InvalidSavedVocabularyEdit>()),
    );
  });
}
