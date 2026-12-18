import 'package:material_ui/material_ui.dart';

import '../data/models/event.dart';
import '../data/models/event_rules.dart';
import '../services/app_services.dart';
import 'message_view.dart';

/// Admin decisions (R2-R4), shared by the review queue and event details.
/// Each returns true when the change was saved.
class ReviewActions {
  const ReviewActions._();

  static Future<bool> approve(BuildContext context, Event event) => _run(
    context,
    () => context.services.events.approve(
      event,
      adminUid: context.services.session.user!.uid,
    ),
    'Event approved and published.',
  );

  static Future<bool> reject(BuildContext context, Event event) async {
    final reason = await showDialog<String>(
      context: context,
      builder: (_) => const _RejectDialog(),
    );
    if (reason == null || !context.mounted) return false;
    return _run(
      context,
      () => context.services.events.reject(
        event,
        adminUid: context.services.session.user!.uid,
        reason: reason,
      ),
      'Event rejected. The student will see your reason.',
    );
  }

  static Future<bool> unpublish(BuildContext context, Event event) async {
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Unpublish this event?'),
        content: const Text(
          'It disappears from the feed but stays in the database.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Unpublish'),
          ),
        ],
      ),
    );
    if (sure != true || !context.mounted) return false;
    return _run(
      context,
      () => context.services.events.unpublish(
        event,
        adminUid: context.services.session.user!.uid,
      ),
      'Event unpublished.',
    );
  }

  static Future<bool> _run(
    BuildContext context,
    Future<void> Function() action,
    String done,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await action();
      messenger.showSnackBar(SnackBar(content: Text(done)));
      return true;
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(MessageView.messageOf(e))));
      return false;
    }
  }
}

class _RejectDialog extends StatefulWidget {
  const _RejectDialog();

  @override
  State<_RejectDialog> createState() => _RejectDialogState();
}

class _RejectDialogState extends State<_RejectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Reject this event'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('rejectReason'),
          controller: _reason,
          autofocus: true,
          minLines: 2,
          maxLines: 5,
          maxLength: EventRules.rejectionReasonMax,
          decoration: const InputDecoration(
            labelText: 'Reason (the student sees this)',
          ),
          validator: (value) => EventRules.rejectionReason(value ?? ''),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('confirmReject'),
          onPressed: () {
            if (_formKey.currentState!.validate()) {
              Navigator.pop(context, _reason.text.trim());
            }
          },
          child: const Text('Reject'),
        ),
      ],
    );
  }
}
