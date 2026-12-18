import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_routes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/event.dart';
import '../../services/app_services.dart';
import '../../widgets/catalog_builder.dart';
import '../../widgets/event_card.dart';
import '../../widgets/message_view.dart';
import '../../widgets/review_actions.dart';

/// Admin review queue: Pending events, oldest first (R1-R3).
/// The tab only exists for admins; the security rules refuse everyone else.
class ReviewScreen extends StatelessWidget {
  const ReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review queue')),
      body: CatalogBuilder(
        builder: (context, catalog) => StreamBuilder<List<Event>>(
          stream: context.services.events.watchReviewQueue(),
          builder: (context, snap) {
            if (snap.hasError) return MessageView.error(snap.error!);
            if (!snap.hasData) return const LoadingView();
            final events = snap.data!;
            if (events.isEmpty) {
              return const MessageView(
                icon: Icons.task_alt,
                title: 'All caught up',
                message: 'New submissions appear here, oldest first.',
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.all(AppSpacing.page),
              itemCount: events.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.sm),
              itemBuilder: (context, i) {
                final event = events[i];
                return EventCard(
                  event: event,
                  catalog: catalog,
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.eventDetail,
                    arguments: event.id,
                  ),
                  footer: Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.sm),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          'Submitted by ${event.submitterName}',
                          style: AppTextStyles.label,
                        ),
                        const SizedBox(height: AppSpacing.xs),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton(
                              key: Key('reject-${event.id}'),
                              onPressed: () =>
                                  ReviewActions.reject(context, event),
                              child: const Text('Reject'),
                            ),
                            const SizedBox(width: AppSpacing.xs),
                            FilledButton(
                              key: Key('approve-${event.id}'),
                              onPressed: () =>
                                  ReviewActions.approve(context, event),
                              child: const Text('Approve'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
