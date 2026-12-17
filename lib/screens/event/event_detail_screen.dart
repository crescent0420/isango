import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/kigali_time.dart';
import '../../data/models/event.dart';
import '../../data/models/event_status.dart';
import '../../services/app_services.dart';
import '../../services/calendar.dart';
import '../../widgets/catalog_builder.dart';
import '../../widgets/category_style.dart';
import '../../widgets/message_view.dart';
import '../../widgets/review_actions.dart';
import '../../widgets/status_chip.dart';

/// Event details (E4) with Save (S1) and, for admins, review buttons.
class EventDetailScreen extends StatefulWidget {
  const EventDetailScreen({super.key, required this.eventId});

  final String eventId;

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late Future<Event?> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future = context.services.events.getEvent(widget.eventId);
  }

  // A block body: setState must not return the Future (it asserts in debug).
  void _reload() {
    setState(() {
      _future = context.services.events.getEvent(widget.eventId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Event details')),
      body: CatalogBuilder(
        builder: (context, catalog) => FutureBuilder<Event?>(
          future: _future,
          builder: (context, snap) {
            if (snap.hasError) {
              return MessageView.error(snap.error!, onRetry: _reload);
            }
            if (snap.connectionState != ConnectionState.done) {
              return const LoadingView();
            }
            final event = snap.data;
            if (event == null) {
              return const MessageView(
                icon: Icons.event_busy_outlined,
                title: 'Event not found',
                message: 'It may have been removed.',
              );
            }
            return _Details(event: event, catalog: catalog, onChanged: _reload);
          },
        ),
      ),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({
    required this.event,
    required this.catalog,
    required this.onChanged,
  });

  final Event event;
  final Catalog catalog;
  final VoidCallback onChanged;

  @override
  Widget build(BuildContext context) {
    final session = context.session;
    final iconKey = catalog.iconKeyOf(event.categoryId);
    final link = event.registrationUrl;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.page),
      children: [
        Container(
          height: 140,
          decoration: BoxDecoration(
            color: CategoryStyle.of(iconKey).color.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Center(child: CategoryBadge(iconKey: iconKey, size: 80)),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          catalog.categoryName(event.categoryId).toUpperCase(),
          style: AppTextStyles.label.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.6,
          ),
        ),
        const SizedBox(height: AppSpacing.xxs),
        Text(event.title, style: AppTextStyles.headline),
        if (event.status != EventStatus.approved) ...[
          const SizedBox(height: AppSpacing.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: StatusChip(status: event.status),
          ),
        ],
        if (event.rejectionReason != null) ...[
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Reason: ${event.rejectionReason}',
            style: AppTextStyles.body.copyWith(color: AppColors.criticalRed),
          ),
        ],
        const SizedBox(height: AppSpacing.md),
        _Fact(
          icon: Icons.schedule,
          label: 'When (Kigali time)',
          value: formatRange(event.startAt, event.endAt),
        ),
        _Fact(
          icon: Icons.place_outlined,
          label: 'Where',
          value:
              '${catalog.campusName(event.campusId)} campus · ${event.venue}',
        ),
        _Fact(
          icon: Icons.groups_outlined,
          label: 'Organizer',
          value: event.organizerName,
        ),
        const SizedBox(height: AppSpacing.md),
        Text('About this event', style: AppTextStyles.title),
        const SizedBox(height: AppSpacing.xs),
        Text(event.description, style: AppTextStyles.body),
        const SizedBox(height: AppSpacing.lg),
        if (event.status == EventStatus.approved) ...[
          _SaveButton(event: event),
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            key: const Key('addToCalendar'),
            onPressed: () => _addToCalendar(context),
            icon: const Icon(Icons.edit_calendar_outlined),
            label: const Text('Add to calendar'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
        if (link != null) ...[
          const SizedBox(height: AppSpacing.sm),
          OutlinedButton.icon(
            key: const Key('openRegistration'),
            onPressed: () => launchUrl(
              Uri.parse(link),
              mode: LaunchMode.externalApplication,
            ),
            icon: const Icon(Icons.open_in_new),
            label: const Text('Open registration link'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
            ),
          ),
        ],
        if (session.isAdmin) ..._adminButtons(context),
      ],
    );
  }

  /// Opens the phone's calendar app (or Google Calendar on the web) with
  /// the event filled in; the user confirms there.
  Future<void> _addToCalendar(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final opened = await context.services.calendar.add(
        CalendarEntry.fromEvent(
          event,
          campusName: catalog.campusName(event.campusId),
        ),
      );
      if (!opened) throw StateError('not opened');
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Could not open your calendar.')),
      );
    }
  }

  List<Widget> _adminButtons(BuildContext context) {
    Future<void> run(Future<bool> Function() action) async {
      if (await action()) onChanged();
    }

    return [
      const SizedBox(height: AppSpacing.lg),
      const Divider(),
      Text('Admin', style: AppTextStyles.title),
      const SizedBox(height: AppSpacing.xs),
      if (event.status == EventStatus.pending)
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () =>
                    run(() => ReviewActions.reject(context, event)),
                child: const Text('Reject'),
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: FilledButton(
                onPressed: () =>
                    run(() => ReviewActions.approve(context, event)),
                child: const Text('Approve'),
              ),
            ),
          ],
        ),
      if (event.status == EventStatus.approved)
        OutlinedButton.icon(
          key: const Key('unpublish'),
          onPressed: () => run(() => ReviewActions.unpublish(context, event)),
          icon: const Icon(Icons.visibility_off_outlined),
          label: const Text('Unpublish'),
        ),
    ];
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.commandBlue),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: AppTextStyles.label),
                Text(value, style: AppTextStyles.body),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Save / Saved. Guests are sent to sign in instead.
class _SaveButton extends StatelessWidget {
  const _SaveButton({required this.event});

  final Event event;

  @override
  Widget build(BuildContext context) {
    final session = context.session;
    if (!session.isMember) {
      return FilledButton.icon(
        key: const Key('saveEvent'),
        onPressed: () => Navigator.pushNamed(
          context,
          session.needsVerification ? AppRoutes.verifyEmail : AppRoutes.login,
        ),
        icon: const Icon(Icons.bookmark_add_outlined),
        label: Text(
          session.isSignedIn ? 'Verify your email to save' : 'Sign in to save',
        ),
        style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
      );
    }
    final uid = session.user!.uid;
    final saved = context.services.saved;
    final reminders = context.services.reminders;
    return StreamBuilder<bool>(
      stream: saved.watchIsSaved(uid, event.id),
      builder: (context, snap) {
        final isSaved = snap.data ?? false;
        return FilledButton.icon(
          key: const Key('saveEvent'),
          onPressed: !snap.hasData
              ? null
              : () async {
                  final messenger = ScaffoldMessenger.of(context);
                  try {
                    if (isSaved) {
                      await saved.unsave(uid, event.id);
                    } else {
                      await saved.save(uid, event);
                      // After a save, ask once to allow reminder
                      // notifications (Android 13+ and iPhone ask; older
                      // Android allows them already).
                      if (session.profile?.remindersOn ?? false) {
                        await reminders.requestPermission();
                      }
                    }
                  } catch (e) {
                    messenger.showSnackBar(
                      SnackBar(content: Text(MessageView.messageOf(e))),
                    );
                  }
                },
          icon: Icon(isSaved ? Icons.bookmark : Icons.bookmark_add_outlined),
          label: Text(isSaved ? 'Saved' : 'Save event'),
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
        );
      },
    );
  }
}
