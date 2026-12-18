import 'package:material_ui/material_ui.dart';

import '../../services/app_services.dart';
import '../../widgets/isango_bottom_navigation.dart';
import '../home/home_screen.dart';
import '../review/review_screen.dart';
import '../saved/saved_screen.dart';
import '../settings/settings_screen.dart';
import '../submit/submit_screen.dart';

/// The app's first screen. Everyone, guests included, starts on Home.
/// Sign-in screens are pushed on top, so Back always returns here.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.session.isAdmin;
    final tabs = <Widget>[
      const HomeScreen(),
      const SavedScreen(),
      const SubmitScreen(),
      if (isAdmin) const ReviewScreen(),
      const SettingsScreen(),
    ];
    // If the Review tab disappears (sign out), stay on a valid tab.
    final index = _index.clamp(0, tabs.length - 1);
    return Scaffold(
      body: IndexedStack(index: index, children: tabs),
      bottomNavigationBar: IsangoBottomNavigation(
        currentIndex: index,
        showReview: isAdmin,
        onSelected: (i) => setState(() => _index = i),
      ),
    );
  }
}
