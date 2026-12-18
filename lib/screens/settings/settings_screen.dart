import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_info.dart';
import '../../core/constants/app_routes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../services/app_services.dart';
import '../../widgets/message_view.dart';

/// Profile and settings (P1, P2, A6).
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final session = context.session;
    final profile = session.profile;
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          Card(
            margin: EdgeInsets.zero,
            child: !session.isSignedIn
                ? ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: const Text('You are browsing as a guest'),
                    subtitle: const Text('Sign in to save and submit events.'),
                    trailing: FilledButton(
                      key: const Key('settingsSignIn'),
                      onPressed: () =>
                          Navigator.pushNamed(context, AppRoutes.login),
                      child: const Text('Sign in'),
                    ),
                  )
                : ListTile(
                    leading: const Icon(Icons.person),
                    title: Text(
                      profile?.fullName ?? session.user!.displayName ?? '',
                    ),
                    subtitle: Text(
                      [
                        session.user!.email ?? '',
                        if (session.isAdmin) 'Admin',
                        if (session.needsVerification) 'Email not verified',
                      ].join(' · '),
                    ),
                    trailing: profile == null
                        ? null
                        : IconButton(
                            tooltip: 'Change name',
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _editName(context),
                          ),
                  ),
          ),
          if (profile != null) ...[
            const SizedBox(height: AppSpacing.md),
            Card(
              margin: EdgeInsets.zero,
              child: SwitchListTile(
                key: const Key('remindersSwitch'),
                title: const Text('Event reminders'),
                subtitle: const Text(
                  'A notification 1 hour before events you saved '
                  '(Android and iPhone app).',
                ),
                value: profile.remindersOn,
                onChanged: (on) => _setReminders(context, profile.uid, on),
              ),
            ),
          ],
          if (session.isAdmin) ...[
            const SizedBox(height: AppSpacing.md),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                key: const Key('manageCategories'),
                leading: const Icon(Icons.category_outlined),
                title: const Text('Manage categories'),
                subtitle: const Text('Add, rename or hide (admins only)'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.pushNamed(context, AppRoutes.categories),
              ),
            ),
          ],
          if (session.isSignedIn) ...[
            const SizedBox(height: AppSpacing.md),
            Card(
              margin: EdgeInsets.zero,
              child: ListTile(
                key: const Key('signOut'),
                leading: const Icon(Icons.logout),
                title: const Text('Sign out'),
                onTap: () => _run(context, context.services.auth.signOut),
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          Text('About', style: AppTextStyles.title),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Isango ${AppInfo.version}. Campus events for the University of '
            'Rwanda community.\n\nBuilt by Ishimwe Crescent. The project '
            'started from the course starter iPelino/isango_app by Pelin '
            'Mutanguha (app shell and theme).',
            style: AppTextStyles.bodyMuted,
          ),
        ],
      ),
    );
  }

  Future<void> _run(
    BuildContext context,
    Future<void> Function() action,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(MessageView.messageOf(e))));
    }
  }

  /// Saves the switch; turning it on also asks for notification
  /// permission, and explains if the phone blocks it.
  Future<void> _setReminders(BuildContext context, String uid, bool on) async {
    final services = context.services;
    final messenger = ScaffoldMessenger.of(context);
    await _run(
      context,
      () => services.users.updateProfile(uid, remindersOn: on),
    );
    if (!on) return;
    if (!await services.reminders.requestPermission()) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Notifications are blocked for Isango. Allow them in your '
            'phone settings to get reminders.',
          ),
        ),
      );
    }
  }

  Future<void> _editName(BuildContext context) async {
    final profile = context.session.profile!;
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(initial: profile.fullName),
    );
    if (name == null || !context.mounted) return;
    await _run(
      context,
      () => context.services.users.updateProfile(profile.uid, fullName: name),
    );
  }
}

/// Asks for a new name. It owns its text controller, so the controller is
/// disposed only after the dialog's closing animation has finished (P1).
class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _controller = TextEditingController(text: widget.initial);
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Your name'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _controller,
          autofocus: true,
          maxLength: 80,
          decoration: const InputDecoration(labelText: 'Full name'),
          validator: (v) => (v ?? '').trim().length < 2
              ? 'Name must be at least 2 characters'
              : null,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _controller.text.trim());
            }
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
