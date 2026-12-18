import 'package:flutter/material.dart';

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
                borderRadius: 0,
                decorative: true,
              ),
            _body(),
          ],
        ),
      ),
    );
  }

  Widget _body() {
    return Padding(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              CategoryBadge(iconKey: catalog.iconKeyOf(event.categoryId)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      catalog.categoryName(event.categoryId).toUpperCase(),
                      style: AppTextStyles.label.copyWith(
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.6,
                      ),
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
