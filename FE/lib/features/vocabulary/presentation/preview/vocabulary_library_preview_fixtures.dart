enum LibraryPreviewStatus { review, learned, learning }

abstract final class VocabularyLibraryPreviewFixtures {
  static LibraryPreviewStatus statusFor(String objectId) => switch (objectId) {
    'cup' => LibraryPreviewStatus.review,
    'laptop' => LibraryPreviewStatus.learned,
    _ => LibraryPreviewStatus.learning,
  };
}
