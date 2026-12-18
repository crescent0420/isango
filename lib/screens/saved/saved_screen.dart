import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_routes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/kigali_time.dart';
import '../../data/models/saved_event.dart';
import '../../services/app_services.dart';
import '../../widgets/member_gate.dart';
import '../../widgets/message_view.dart';

/// Saved events, upcoming first, then past (requirement S1).
class SavedScreen extends StatelessWidget {
  const SavedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Saved')),
      body: const MemberGate(
        icon: Icons.bookmark_outline,
        guestTitle: 'Save events you care about',
        guestMessage: 'Sign in with your UR email to keep a list of events.',
        child: _SavedList(),
      ),
    );
  }
}

class _SavedList extends StatelessWidget {
  const _SavedList();

  @override
  Widget build(BuildContext context) {
    final uid = context.session.user!.uid;
    final services = context.services;
    return StreamBuilder<List<SavedEvent>>(
      stream: services.saved.watchSaved(uid),
      builder: (context, snap) {
        if (snap.hasError) return MessageView.error(snap.error!);
        if (!snap.hasData) return const LoadingView();
        final now = services.now();
        final upcoming = snap.data!.where((s) => !s.isPast(now)).toList();
        final past = snap.data!.where((s) => s.isPast(now)).toList();
        if (upcoming.isEmpty && past.isEmpty) {
          return const MessageView(
            icon: Icons.bookmark_outline,
            title: 'Nothing saved yet',
            message: 'Tap "Save event" on any event to keep it here.',
          );
        }
        return ListView(
          padding: const EdgeInsets.all(AppSpacing.page),
          children: [
            if (upcoming.isNotEmpty) ...[
              Text('Upcoming', style: AppTextStyles.title),
              for (final item in upcoming) _SavedTile(uid: uid, item: item),
            ],
            if (past.isNotEmpty) ...[
              const SizedBox(height: AppSpacing.md),
              Text('Past', style: AppTextStyles.title),
              for (final item in past.reversed)
                _SavedTile(uid: uid, item: item, past: true),
            ],
          ],
        );
      },
    );
  }
}

class _SavedTile extends StatelessWidget {
  const _SavedTile({required this.uid, required this.item, this.past = false});

  final String uid;
  final SavedEvent item;
  final bool past;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(top: AppSpacing.sm),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.xxs,
        ),
        leading: Icon(past ? Icons.history : Icons.event_available),
        title: Text(item.eventTitle),
        subtitle: Text(
          '${formatDate(item.eventStartAt)}, ${formatTime(item.eventStartAt)}',
        ),
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.eventDetail,
          arguments: item.eventId,
        ),
        trailing: IconButton(
          tooltip: 'Remove from saved',
          icon: const Icon(Icons.bookmark_remove_outlined),
          onPressed: () => context.services.saved.unsave(uid, item.eventId),
        ),
      ),
    );
  }
}
