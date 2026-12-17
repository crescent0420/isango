/// A document in `campuses/{id}`. The id is a short slug such as `huye`.
class Campus {
  const Campus({
    required this.id,
    required this.name,
    required this.active,
    required this.sortOrder,
  });

  final String id;
  final String name;
  final bool active;
  final int sortOrder;

  factory Campus.fromMap(String id, Map<String, dynamic> map) {
    return Campus(
      id: id,
      name: map['name'] as String,
      active: map['active'] as bool,
      sortOrder: map['sortOrder'] as int,
    );
  }

  Map<String, dynamic> toMap() => {
    'name': name,
    'active': active,
    'sortOrder': sortOrder,
  };
}
