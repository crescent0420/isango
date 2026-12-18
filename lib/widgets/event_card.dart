import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';
import '../core/theme/app_spacing.dart';
import '../core/theme/app_text_styles.dart';
import '../core/utils/kigali_time.dart';
import '../data/models/event.dart';
import '../services/app_services.dart';
import 'category_style.dart';
import 'event_poster.dart';
import 'status_chip.dart';

/// One event in a list: category icon, title, time and place.
class EventCard extends StatelessWidget {
  const EventCard({
    super.key,
    required this.event,
    required this.catalog,
    this.onTap,
    this.showStatus = false,
    this.footer,
  });

  final Event event;
  final Catalog catalog;
  final VoidCallback? onTap;
  final bool showStatus;

  /// Extra content under the card's text, e.g. buttons in My submissions.
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Events with a poster show it across the top of the card.
            if (event.posterUrl != null)
              EventPoster(
                posterUrl: event.posterUrl,
                iconKey: catalog.iconKeyOf(event.categoryId),
                height: 150,
                // A wide banner: the middle of the poster, about 160 px
                // tall on a phone and 300 px in the wide-screen column.
                aspectRatio: 2.4,
                borderRadius: 0,
                decorative: true,
              ),
            _body(),
          ],
        ),
      ),
    );
  }

  CategoryStyle get _style =>
      CategoryStyle.of(catalog.iconKeyOf(event.categoryId));

  Widget _body() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DateBadge(event: event, style: _style),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(_style.icon, size: 14, color: _style.color),
                        const SizedBox(width: AppSpacing.xxs),
                        Text(
                          catalog.categoryName(event.categoryId).toUpperCase(),
                          style: AppTextStyles.label.copyWith(
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.6,
                            color: _style.color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(event.title, style: AppTextStyles.title),
                    const SizedBox(height: AppSpacing.xxs),
                    _IconLine(
                      icon: Icons.schedule,
                      text: formatRange(event.startAt, event.endAt),
                    ),
                    _IconLine(
                      icon: Icons.place_outlined,
                      text:
                          '${catalog.campusName(event.campusId)} · ${event.venue}',
                    ),
                    if (showStatus) ...[
                      const SizedBox(height: AppSpacing.xs),
                      StatusChip(status: event.status),
                    ],
                  ],
                ),
              ),
            ],
          ),
          ?footer,
        ],
      ),
    );
  }
}

class _IconLine extends StatelessWidget {
  const _IconLine({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.mutedOperationalInk),
          const SizedBox(width: AppSpacing.xxs),
          Expanded(child: Text(text, style: AppTextStyles.bodyMuted)),
        ],
      ),
    );
  }
}

/// A small calendar page: day and month of the start, in the category's
/// colour. Screen readers skip it; the time line below says the full date.
class _DateBadge extends StatelessWidget {
  const _DateBadge({required this.event, required this.style});

  final Event event;
  final CategoryStyle style;

  @override
  Widget build(BuildContext context) {
    final date = dateBadge(event.startAt);
    return ExcludeSemantics(
      child: Container(
        width: 52,
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
        decoration: BoxDecoration(
          color: style.color.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              date.day,
              style: AppTextStyles.title.copyWith(
                fontSize: 20,
                height: 1.1,
                fontWeight: FontWeight.w700,
                color: style.color,
              ),
            ),
            Text(
              date.month,
              style: AppTextStyles.label.copyWith(
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8,
                color: style.color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
