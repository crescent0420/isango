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

  Map<String, dynamic> toMap() => {
    'name': name,
    'iconKey': iconKey,
    'active': active,
    'sortOrder': sortOrder,
  };
}
