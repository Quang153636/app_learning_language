final class InvalidSavedVocabularyEdit implements Exception {
  const InvalidSavedVocabularyEdit();
}

/// A V07 edit can assert that no collision was reviewed. A colliding term is
/// rejected by Backend until its candidate IDs and versions are exposed.
Map<String, Object?>? buildSavedVocabularyEdit({
  required String currentTerm,
  required String currentMeaningVi,
  required String currentExampleTarget,
  required String currentExampleVi,
  required String term,
  required String meaningVi,
  required String exampleTarget,
  required String exampleVi,
}) {
  final fields = <String, (String, String, int)>{
    'term': (currentTerm, term, 200),
    'meaningVi': (currentMeaningVi, meaningVi, 1000),
    'exampleTarget': (currentExampleTarget, exampleTarget, 1000),
    'exampleVi': (currentExampleVi, exampleVi, 1000),
  };
  final changes = <String, Object?>{};
  for (final entry in fields.entries) {
    final current = entry.value.$1.trim();
    final value = entry.value.$2.trim();
    if (value.isEmpty || value.length > entry.value.$3) {
      throw const InvalidSavedVocabularyEdit();
    }
    if (current != value) changes[entry.key] = value;
  }
  if (changes.isEmpty) return null;
  changes['duplicateReview'] = {
    'decision': 'CREATE_NEW',
    'reviewedCandidates': <Object>[],
  };
  return changes;
}
