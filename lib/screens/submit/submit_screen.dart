import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/app_user.dart';
import '../../data/models/event.dart';
import '../../data/models/event_status.dart';
import '../../services/app_services.dart';
import '../../widgets/catalog_builder.dart';
import '../../widgets/event_card.dart';
import '../../widgets/member_gate.dart';
import '../../widgets/message_view.dart';

/// Submit tab: a button to submit a new event, and My submissions with
/// their status (U1-U4).
class SubmitScreen extends StatelessWidget {
  const SubmitScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Submit')),
      body: MemberGate(
        icon: Icons.add_circle_outline,
        guestTitle: 'Share your event',
        guestMessage:
            'Sign in with your UR email to submit events. An admin checks '
            'each one before it is published.',
        child: CatalogBuilder(
          builder: (context, catalog) => _MySubmissions(catalog: catalog),
        ),
      ),
    );
  }
}

class _MySubmissions extends StatelessWidget {
  const _MySubmissions({required this.catalog});

  final Catalog catalog;

  @override
  Widget build(BuildContext context) {
    final profile = context.session.profile!;
    return StreamBuilder<List<Event>>(
      stream: context.services.events.watchMySubmissions(profile.uid),
      builder: (context, snap) {
        if (snap.hasError) return MessageView.error(snap.error!);
        if (!snap.hasData) return const LoadingView();
        final events = snap.data!;
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [
            _NewEventCard(profile: profile),
            const SizedBox(height: AppSpacing.lg),
            Text('My submissions', style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.sm),
            if (events.isEmpty)
              Text(
                'Events you submit appear here with their status.',
                style: AppTextStyles.bodyMuted,
              ),
            for (final event in events) ...[
              EventCard(
                event: event,
                catalog: catalog,
                showStatus: true,
                onTap: () => Navigator.pushNamed(
                  context,
                  AppRoutes.eventDetail,
                  arguments: event.id,
                ),
                footer: _footer(context, event),
              ),
              const SizedBox(height: AppSpacing.sm),
            ],
          ],
        );
      },
    );
  }

  Widget? _footer(BuildContext context, Event event) {
    if (event.status == EventStatus.rejected) {
      return Padding(
        padding: const EdgeInsets.only(top: AppSpacing.sm),
        child: Text(
          'Reason: ${event.rejectionReason ?? '-'}',
          style: AppTextStyles.bodyMuted.copyWith(color: AppColors.criticalRed),
        ),
      );
    }
    if (event.status != EventStatus.pending) return null;
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.sm),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          TextButton(
            onPressed: () => _withdraw(context, event),
            child: const Text('Withdraw'),
          ),
          const SizedBox(width: AppSpacing.xs),
          OutlinedButton(
            onPressed: () => Navigator.pushNamed(
              context,
              AppRoutes.eventForm,
              arguments: event,
            ),
            child: const Text('Edit'),
          ),
        ],
      ),
    );
  }

  Future<void> _withdraw(BuildContext context, Event event) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Withdraw this event?'),
        content: const Text(
          'It will not be reviewed or published. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Withdraw'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await context.services.events.withdraw(event);
      messenger.showSnackBar(
        const SnackBar(content: Text('Submission withdrawn.')),
      );
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(MessageView.messageOf(e))));
    }
  }
}

class _NewEventCard extends StatelessWidget {
  const _NewEventCard({required this.profile});

  final AppUser profile;

  @override
  Widget build(BuildContext context) {
    final canSubmit = profile.canSubmitMore;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Have an event to share?', style: AppTextStyles.title),
            const SizedBox(height: AppSpacing.xxs),
            Text(
              canSubmit
                  ? 'An admin reviews it before it appears in the feed. '
                        '${profile.pendingCount} of ${AppUser.maxPending} '
                        'waiting for review.'
                  : 'You have ${AppUser.maxPending} events waiting for '
                        'review. Wait for a decision or withdraw one.',
              style: AppTextStyles.bodyMuted,
            ),
            const SizedBox(height: AppSpacing.sm),
            FilledButton.icon(
              key: const Key('newEvent'),
              onPressed: canSubmit
                  ? () => Navigator.pushNamed(context, AppRoutes.eventForm)
                  : null,
              icon: const Icon(Icons.add),
              label: const Text('Submit a new event'),
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(48),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
