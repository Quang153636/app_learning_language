import 'package:material_ui/material_ui.dart';

class LibraryCollectionPreview {
  const LibraryCollectionPreview(this.name, this.count, this.icon);
  final String name;
  final int count;
  final IconData icon;
}

class LibraryPreviewData {
  const LibraryPreviewData(
    this.total,
    this.review,
    this.learned,
    this.collectionCount,
    this.collections,
  );
  final int total, review, learned, collectionCount;
  final List<LibraryCollectionPreview> collections;
}

abstract final class LibraryPreviewFixtures {
  static const english = LibraryPreviewData(142, 12, 98, 4, [
    LibraryCollectionPreview('Bàn học', 24, Icons.desk_outlined),
    LibraryCollectionPreview('Nhà bếp', 18, Icons.kitchen_outlined),
  ]);
  static const chinese = LibraryPreviewData(38, 5, 20, 2, [
    LibraryCollectionPreview('Bàn học', 8, Icons.desk_outlined),
    LibraryCollectionPreview('Nhà bếp', 6, Icons.kitchen_outlined),
  ]);
}
