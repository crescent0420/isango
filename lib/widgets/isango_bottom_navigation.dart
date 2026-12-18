import 'package:material_ui/material_ui.dart';

/// The tabs at the bottom of the main shell. Admins get a Review tab.
class IsangoBottomNavigation extends StatelessWidget {
  const IsangoBottomNavigation({
    super.key,
    required this.currentIndex,
    required this.onSelected,
    this.showReview = false,
  });

  final int currentIndex;
  final ValueChanged<int> onSelected;
  final bool showReview;

  @override
  Widget build(BuildContext context) {
    return NavigationBar(
      selectedIndex: currentIndex,
      onDestinationSelected: onSelected,
      destinations: [
        const NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'Home',
        ),
        const NavigationDestination(
          icon: Icon(Icons.bookmark_outline),
          selectedIcon: Icon(Icons.bookmark),
          label: 'Saved',
        ),
        const NavigationDestination(
          icon: Icon(Icons.add_circle_outline),
          selectedIcon: Icon(Icons.add_circle),
          label: 'Submit',
        ),
        if (showReview)
          const NavigationDestination(
            icon: Icon(Icons.fact_check_outlined),
            selectedIcon: Icon(Icons.fact_check),
            label: 'Review',
          ),
        const NavigationDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: 'Settings',
        ),
      ],
    );
  }
}
