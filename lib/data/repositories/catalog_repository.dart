import 'package:cloud_firestore/cloud_firestore.dart';

import '../data_failure.dart';
import '../models/campus.dart';
import '../models/category.dart';

/// Categories and campuses (docs/api.md operations 6 and 17).
class CatalogRepository {
  CatalogRepository(this._db);

  final FirebaseFirestore _db;

  /// All categories in display order. Pass [activeOnly] for pickers.
  Future<List<Category>> categories({bool activeOnly = false}) =>
      guard(() async {
        final snap = await _db.collection('categories').get();
        final list = [
          for (final doc in snap.docs) Category.fromMap(doc.id, doc.data()),
        ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
        return activeOnly ? list.where((c) => c.active).toList() : list;
      });

  Future<List<Campus>> campuses({bool activeOnly = false}) => guard(() async {
    final snap = await _db.collection('campuses').get();
    final list = [
      for (final doc in snap.docs) Campus.fromMap(doc.id, doc.data()),
    ]..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
    return activeOnly ? list.where((c) => c.active).toList() : list;
  });

  /// Operation 17 (admin): add or change a category.
  Future<void> saveCategory(Category category) => guard(
    () => _db.collection('categories').doc(category.id).set(category.toMap()),
  );

  Future<void> saveCampus(Campus campus) => guard(
    () => _db.collection('campuses').doc(campus.id).set(campus.toMap()),
  );
}
