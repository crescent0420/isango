import 'package:material_ui/material_ui.dart';

import '../core/constants/app_routes.dart';
import '../services/app_services.dart';
import 'message_view.dart';

/// Shows [child] only to members (signed in, verified, with a profile).
/// Guests see why they need to sign in, instead of an empty screen.
class MemberGate extends StatelessWidget {
  const MemberGate({
    super.key,
    required this.icon,
    required this.guestTitle,
    required this.guestMessage,
    required this.child,
  });

  final IconData icon;
  final String guestTitle;
  final String guestMessage;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final session = context.session;
    if (!session.isSignedIn) {
      return MessageView(
        icon: icon,
        title: guestTitle,
        message: guestMessage,
        actionLabel: 'Sign in',
        onAction: () => Navigator.pushNamed(context, AppRoutes.login),
      );
    }
    if (session.needsVerification) {
      return MessageView(
        icon: Icons.mark_email_unread_outlined,
        title: 'Verify your email first',
        message:
            'Open the link we sent to ${session.user!.email}, then come back.',
        actionLabel: 'Verify email',
        onAction: () => Navigator.pushNamed(context, AppRoutes.verifyEmail),
      );
    }
    if (!session.isReady) return const LoadingView();
    if (session.profile == null) return const _CreateProfile();
    return child;
  }
}

/// An account made in the Firebase console (the demo account) has no
/// profile yet. This creates it, the same way sign-up does.
class _CreateProfile extends StatefulWidget {
  const _CreateProfile();

  @override
  State<_CreateProfile> createState() => _CreateProfileState();
}

class _CreateProfileState extends State<_CreateProfile> {
  bool _busy = false;
  String? _error;

  Future<void> _create() async {
    final user = context.session.user!;
    final email = user.email ?? '';
    final name = (user.displayName?.trim().isNotEmpty ?? false)
        ? user.displayName!.trim()
        : email.split('@').first;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await context.services.users.createProfile(
        uid: user.uid,
        fullName: name.length < 2 ? 'Isango user' : name,
        email: email.toLowerCase(),
      );
    } catch (e) {
      if (mounted) setState(() => _error = MessageView.messageOf(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return MessageView(
      icon: Icons.person_add_alt_outlined,
      title: 'Finish setting up',
      message:
          _error ?? 'Your account has no profile yet. Create it to continue.',
      actionLabel: _busy ? null : 'Create my profile',
      onAction: _busy ? null : _create,
    );
  }
}
