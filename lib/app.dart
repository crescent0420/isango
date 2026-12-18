import 'package:material_ui/material_ui.dart';

import 'core/constants/app_routes.dart';
import 'core/theme/app_theme.dart';
import 'data/models/event.dart';
import 'screens/admin/categories_screen.dart';
import 'screens/auth/sign_in_screen.dart';
import 'screens/auth/sign_up_screen.dart';
import 'screens/auth/verify_email_screen.dart';
import 'screens/event/event_detail_screen.dart';
import 'screens/shell/main_shell.dart';
import 'screens/submit/event_form_screen.dart';
import 'services/app_services.dart';
import 'widgets/app_frame.dart';

class IsangoApp extends StatelessWidget {
  const IsangoApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      services: services,
      child: MaterialApp(
        title: 'Isango',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        // Start on Home for everyone. Before, the app opened on Sign In with
        // Home underneath, so Back skipped sign-in; now guests may browse
        // on purpose and sign-in is pushed on top only when needed.
        initialRoute: AppRoutes.home,
        onGenerateRoute: _route,
        // A centred column on wide screens (see AppFrame).
        builder: (context, child) => AppFrame(child: child!),
      ),
    );
  }

  static Route<void>? _route(RouteSettings settings) {
    final Widget page = switch (settings.name) {
      AppRoutes.home => const MainShell(),
      AppRoutes.login => const SignInScreen(),
      AppRoutes.signUp => const SignUpScreen(),
      AppRoutes.verifyEmail => const VerifyEmailScreen(),
      AppRoutes.eventDetail => EventDetailScreen(
        eventId: settings.arguments! as String,
      ),
      AppRoutes.eventForm => EventFormScreen(
        existing: settings.arguments as Event?,
      ),
      AppRoutes.categories => const CategoriesScreen(),
      _ => const MainShell(),
    };
    return MaterialPageRoute(builder: (_) => page, settings: settings);
  }
}
