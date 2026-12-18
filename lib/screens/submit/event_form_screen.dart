import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/kigali_time.dart';
import '../../data/models/event.dart';
import '../../data/models/event_draft.dart';
import '../../data/models/event_rules.dart';
import '../../services/app_services.dart';
import '../../widgets/catalog_builder.dart';
import '../../widgets/event_poster.dart';
import '../../widgets/member_gate.dart';
import '../../widgets/message_view.dart';

/// The submit form (U1). With [existing] it edits a Pending event (U3).
class EventFormScreen extends StatelessWidget {
  const EventFormScreen({super.key, this.existing});

  final Event? existing;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(existing == null ? 'Submit an event' : 'Edit event'),
      ),
      body: MemberGate(
        icon: Icons.add_circle_outline,
        guestTitle: 'Sign in first',
        guestMessage: 'Only signed-in students can submit events.',
        child: CatalogBuilder(
          builder: (context, catalog) =>
              _EventForm(catalog: catalog, existing: existing),
        ),
      ),
    );
  }
}

class _EventForm extends StatefulWidget {
  const _EventForm({required this.catalog, this.existing});

  final Catalog catalog;
  final Event? existing;

  @override
  State<_EventForm> createState() => _EventFormState();
}

class _EventFormState extends State<_EventForm> {
  final _formKey = GlobalKey<FormState>();
  late final _title = TextEditingController(text: widget.existing?.title);
  late final _description = TextEditingController(
    text: widget.existing?.description,
  );
  late final _venue = TextEditingController(text: widget.existing?.venue);
  late final _organizer = TextEditingController(
    text: widget.existing?.organizerName,
  );
  late final _link = TextEditingController(
    text: widget.existing?.registrationUrl,
  );
  late final _poster = TextEditingController(text: widget.existing?.posterUrl);
  late String? _categoryId = widget.existing?.categoryId;
  late String? _campusId = widget.existing?.campusId;
  late DateTime? _startAt = widget.existing?.startAt;
  late DateTime? _endAt = widget.existing?.endAt;
  bool _saving = false;
  bool _triedSubmit = false;
  String? _error;

  @override
  void dispose() {
    for (final c in [
      _title,
      _description,
      _venue,
      _organizer,
      _link,
      _poster,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  /// The poster link to preview: only once it passes the link rule.
  String? get _posterPreviewUrl {
    final url = _poster.text.trim();
    return url.isEmpty || EventRules.posterUrl(url) != null ? null : url;
  }

  /// Date picker, then time picker, both on the Kigali clock.
  Future<DateTime?> _pickDateTime(DateTime? current, DateTime fallback) async {
    final now = context.services.now();
    final initial = toKigali(current ?? fallback);
    final first = toKigali(now);
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: DateTime(first.year, first.month, first.day),
      lastDate: DateTime(first.year + 2),
    );
    if (date == null || !mounted) return null;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: initial.hour, minute: initial.minute),
    );
    if (time == null) return null;
    return fromKigali(date.year, date.month, date.day, time.hour, time.minute);
  }

  String? get _timeProblem {
    if (_startAt == null) return 'Pick when the event starts';
    if (_endAt == null) return 'Pick when the event ends';
    return EventRules.times(_startAt!, _endAt!, context.services.now());
  }

  Future<void> _save() async {
    setState(() => _triedSubmit = true);
    final formOk = _formKey.currentState!.validate();
    if (!formOk || _timeProblem != null) return;
    final draft = EventDraft(
      title: _title.text,
      description: _description.text,
      categoryId: _categoryId!,
      campusId: _campusId!,
      venue: _venue.text,
      startAt: _startAt!,
      endAt: _endAt!,
      organizerName: _organizer.text,
      registrationUrl: _link.text,
      posterUrl: _poster.text,
    );
    setState(() {
      _saving = true;
      _error = null;
    });
    final services = context.services;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (widget.existing == null) {
        await services.events.submit(services.session.profile!, draft);
      } else {
        await services.events.editPending(widget.existing!.id, draft);
      }
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            widget.existing == null
                ? 'Submitted. An admin will review it soon.'
                : 'Changes saved.',
          ),
        ),
      );
      navigator.pop();
    } catch (e) {
      if (mounted) setState(() => _error = MessageView.messageOf(e));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final gap = const SizedBox(height: AppSpacing.md);
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.all(AppSpacing.page),
        children: [
          if (_error != null) ...[
            Text(
              _error!,
              key: const Key('formError'),
              style: AppTextStyles.body.copyWith(
                color: Theme.of(context).colorScheme.error,
              ),
            ),
            gap,
          ],
          TextFormField(
            key: const Key('fieldTitle'),
            controller: _title,
            maxLength: EventRules.titleMax,
            decoration: const InputDecoration(labelText: 'Title'),
            validator: (v) => EventRules.title(v ?? ''),
          ),
          gap,
          DropdownButtonFormField<String>(
            key: const Key('fieldCategory'),
            initialValue: _categoryId,
            decoration: const InputDecoration(labelText: 'Category'),
            items: [
              for (final c in widget.catalog.activeCategories)
                DropdownMenuItem(value: c.id, child: Text(c.name)),
            ],
            onChanged: (v) => setState(() => _categoryId = v),
            validator: (v) => v == null ? 'Pick a category' : null,
          ),
          gap,
          DropdownButtonFormField<String>(
            key: const Key('fieldCampus'),
            initialValue: _campusId,
            decoration: const InputDecoration(labelText: 'Campus'),
            items: [
              for (final c in widget.catalog.activeCampuses)
                DropdownMenuItem(value: c.id, child: Text(c.name)),
            ],
            onChanged: (v) => setState(() => _campusId = v),
            validator: (v) => v == null ? 'Pick a campus' : null,
          ),
          gap,
          TextFormField(
            key: const Key('fieldVenue'),
            controller: _venue,
            maxLength: EventRules.venueMax,
            decoration: const InputDecoration(
              labelText: 'Venue',
              hintText: 'e.g. Muhabura Hall',
            ),
            validator: (v) => EventRules.venue(v ?? ''),
          ),
          gap,
          _DateTimeField(
            key: const Key('fieldStart'),
            label: 'Starts',
            value: _startAt,
            onTap: () async {
              // Suggest tomorrow at 10:00 (Kigali) instead of an odd time.
              final today = toKigali(context.services.now());
              final picked = await _pickDateTime(
                _startAt,
                fromKigali(today.year, today.month, today.day + 1, 10),
              );
              if (picked != null) setState(() => _startAt = picked);
            },
          ),
          const SizedBox(height: AppSpacing.sm),
          _DateTimeField(
            key: const Key('fieldEnd'),
            label: 'Ends',
            value: _endAt,
            onTap: () async {
              final picked = await _pickDateTime(
                _endAt,
                (_startAt ?? context.services.now()).add(
                  const Duration(hours: 2),
                ),
              );
              if (picked != null) setState(() => _endAt = picked);
            },
          ),
          if (_triedSubmit && _timeProblem != null)
            Padding(
              padding: const EdgeInsets.only(top: AppSpacing.xxs, left: 12),
              child: Text(
                _timeProblem!,
                style: TextStyle(
                  color: Theme.of(context).colorScheme.error,
                  fontSize: 12,
                ),
              ),
            ),
          gap,
          TextFormField(
            key: const Key('fieldOrganizer'),
            controller: _organizer,
            maxLength: EventRules.organizerMax,
            decoration: const InputDecoration(
              labelText: 'Organizer',
              hintText: 'e.g. UR Tech Club',
            ),
            validator: (v) => EventRules.organizerName(v ?? ''),
          ),
          gap,
          TextFormField(
            key: const Key('fieldDescription'),
            controller: _description,
            minLines: 4,
            maxLines: 10,
            maxLength: EventRules.descriptionMax,
            decoration: const InputDecoration(
              labelText: 'Description',
              alignLabelWithHint: true,
            ),
            validator: (v) => EventRules.description(v ?? ''),
          ),
          gap,
          TextFormField(
            key: const Key('fieldLink'),
            controller: _link,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Registration link (optional)',
              hintText: 'https://',
            ),
            validator: EventRules.registrationUrl,
          ),
          gap,
          TextFormField(
            key: const Key('fieldPoster'),
            controller: _poster,
            keyboardType: TextInputType.url,
            decoration: const InputDecoration(
              labelText: 'Poster image link (optional)',
              hintText: 'https://',
              helperText: 'A public link to a JPG or PNG image',
            ),
            validator: EventRules.posterUrl,
            onChanged: (_) => setState(() {}),
          ),
          // Preview, so the author sees whether the link really is an image.
          if (_posterPreviewUrl != null) ...[
            const SizedBox(height: AppSpacing.xs),
            EventPoster(
              key: const Key('posterPreview'),
              posterUrl: _posterPreviewUrl,
              iconKey: '',
              height: 140,
            ),
          ],
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            key: const Key('saveEventForm'),
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
            ),
            child: _saving
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.4),
                  )
                : Text(
                    widget.existing == null
                        ? 'Submit for review'
                        : 'Save changes',
                  ),
          ),
        ],
      ),
    );
  }
}

class _DateTimeField extends StatelessWidget {
  const _DateTimeField({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final DateTime? value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: '$label (Kigali time)',
          suffixIcon: const Icon(Icons.calendar_month_outlined),
        ),
        child: Text(
          value == null
              ? 'Pick date and time'
              : '${formatDate(value!)}, ${formatTime(value!)}',
        ),
      ),
    );
  }
}
