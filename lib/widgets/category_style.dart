import 'package:material_ui/material_ui.dart';

/// Each category gets an icon and colour instead of a poster image
/// (no Cloud Storage on the free plan, requirement 5).
class CategoryStyle {
  const CategoryStyle(this.icon, this.color);

  final IconData icon;
  final Color color;

  static const _styles = {
    'academic': CategoryStyle(Icons.school_outlined, Color(0xFF1E3A8A)),
    'career': CategoryStyle(Icons.work_outline, Color(0xFF00696B)),
    'clubs': CategoryStyle(Icons.groups_outlined, Color(0xFF6A3FA0)),
    'culture': CategoryStyle(Icons.theater_comedy_outlined, Color(0xFFA33E00)),
    'religious': CategoryStyle(Icons.church_outlined, Color(0xFF5C5F00)),
    'sports': CategoryStyle(Icons.sports_soccer_outlined, Color(0xFF1B6D24)),
    'tech': CategoryStyle(Icons.memory_outlined, Color(0xFF00467F)),
  };

  /// The icons an admin can pick for a category (R5).
  static List<String> get iconKeys => _styles.keys.toList();

  static CategoryStyle of(String iconKey) =>
      _styles[iconKey] ??
      const CategoryStyle(Icons.event_outlined, Color(0xFF00236F));
}

/// The square icon shown on event cards and the detail page.
class CategoryBadge extends StatelessWidget {
  const CategoryBadge({super.key, required this.iconKey, this.size = 48});

  final String iconKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final style = CategoryStyle.of(iconKey);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size / 4),
      ),
      child: Icon(style.icon, color: style.color, size: size / 2),
    );
  }
}
