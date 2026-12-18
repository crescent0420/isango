import 'package:material_ui/material_ui.dart';

import '../data/models/event_status.dart';

/// A coloured label for an event's status, as the author sees it.
class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status});

  final EventStatus status;

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      EventStatus.pending => ('Pending review', const Color(0xFF8A5100)),
      EventStatus.approved => ('Published', const Color(0xFF1B6D24)),
      EventStatus.rejected => ('Rejected', const Color(0xFFBA1A1A)),
      EventStatus.withdrawn => ('Withdrawn', const Color(0xFF444651)),
      EventStatus.unpublished => ('Unpublished', const Color(0xFF444651)),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
