/// A document in `categories/{id}`. The id is a short slug such as `sports`.
class Category {
  const Category({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.active,
    required this.sortOrder,
  });

  final String id;
  final String name;

  /// Which bundled illustration and icon the app shows for this category.
  final String iconKey;

  /// Hidden categories stay on old events but can't be picked for new ones.
  final bool active;
  final int sortOrder;

  factory Category.fromMap(String id, Map<String, dynamic> map) {
    return Category(
      id: id,
      name: map['name'] as String,
      iconKey: map['iconKey'] as String,
      active: map['active'] as bool,
      sortOrder: map['sortOrder'] as int,
    );
  }

  Category copyWith({String? name, String? iconKey, bool? active}) => Category(
    id: id,
    name: name ?? this.name,
    iconKey: iconKey ?? this.iconKey,
    active: active ?? this.active,
    sortOrder: sortOrder,
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'iconKey': iconKey,
    'active': active,
    'sortOrder': sortOrder,
  };
}

/// Limits for a category name, mirrored in `firestore.rules` (R5).
class CategoryRules {
  const CategoryRules._();

  static const nameMin = 2, nameMax = 40;

  static String? name(String value) {
    final length = value.trim().length;
    if (length < nameMin) return 'Name must be at least $nameMin characters';
    if (length > nameMax) return 'Name must be at most $nameMax characters';
    return null;
  }

  /// The id for a new category: its name as a lowercase slug
  /// ("Health & Wellness" -> "health-wellness"), made unique among [taken].
  /// Ids never change, so renaming a category keeps its events.
  static String newId(String name, Iterable<String> taken) {
    final slug = name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final base = slug.isEmpty ? 'category' : slug;
    final used = taken.toSet();
    var id = base;
    for (var n = 2; used.contains(id); n++) {
      id = '$base-$n';
    }
    return id;
  }
}
