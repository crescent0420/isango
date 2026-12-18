import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/constants/app_routes.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/kigali_time.dart';
import '../../data/models/event.dart';
import '../../services/app_services.dart';
import '../../widgets/catalog_builder.dart';
import '../../widgets/event_card.dart';
import '../../widgets/message_view.dart';

/// The date filter on the feed (requirement E2).
enum DateRange { upcoming, today, week }

/// Home: upcoming published events with search and filters (E1-E3, E5).
/// Guests can use it without signing in.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        centerTitle: false,
        toolbarHeight: 64,
        title: const _Brand(),
      ),
      body: CatalogBuilder(builder: (context, catalog) => _Feed(catalog)),
    );
  }
}

class _Feed extends StatefulWidget {
  const _Feed(this.catalog);

  final Catalog catalog;

  @override
  State<_Feed> createState() => _FeedState();
}

class _FeedState extends State<_Feed> {
  final _search = TextEditingController();
  Timer? _debounce;
  String _word = '';
  String? _categoryId;
  DateRange _range = DateRange.upcoming;
  late Stream<List<Event>> _stream;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _stream = _query();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _search.dispose();
    super.dispose();
  }

  Stream<List<Event>> _query() {
    final services = context.services;
    final now = services.now();
    final until = switch (_range) {
      DateRange.upcoming => null,
      DateRange.today => endOfKigaliDay(now),
      DateRange.week => now.add(const Duration(days: 7)),
    };
    return services.events.watchFeed(
      categoryId: _categoryId,
      word: _word.isEmpty ? null : _word,
      until: until,
    );
  }

  void _update(VoidCallback change) => setState(() {
    change();
    _stream = _query();
  });

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) _update(() => _word = value.trim());
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered =
        _word.isNotEmpty || _categoryId != null || _range != DateRange.upcoming;
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.page,
            AppSpacing.sm,
            AppSpacing.page,
            0,
          ),
          child: TextField(
            key: const Key('feedSearch'),
            controller: _search,
            onChanged: _onSearchChanged,
            textInputAction: TextInputAction.search,
            decoration: const InputDecoration(
              hintText: 'Search event titles',
              prefixIcon: Icon(Icons.search),
            ),
          ),
        ),
        // Tall enough for 48-pixel tap targets around each chip.
        SizedBox(
          height: 64,
          child: ListView(
            key: const Key('categoryChips'),
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.page,
              vertical: AppSpacing.xs,
            ),
            children: [
              for (final (range, label) in const [
                (DateRange.upcoming, 'All upcoming'),
                (DateRange.today, 'Today'),
                (DateRange.week, 'This week'),
              ])
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: ChoiceChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: Text(label),
                    selected: _range == range,
                    onSelected: (_) => _update(() => _range = range),
                  ),
                ),
              const VerticalDivider(),
              for (final category in widget.catalog.activeCategories)
                Padding(
                  padding: const EdgeInsets.only(right: AppSpacing.xs),
                  child: FilterChip(
                    materialTapTargetSize: MaterialTapTargetSize.padded,
                    label: Text(category.name),
                    selected: _categoryId == category.id,
                    onSelected: (on) =>
                        _update(() => _categoryId = on ? category.id : null),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: StreamBuilder<List<Event>>(
            stream: _stream,
            builder: (context, snap) {
              if (snap.hasError) {
                return MessageView.error(
                  snap.error!,
                  onRetry: () => _update(() {}),
                );
              }
              if (!snap.hasData) return const LoadingView();
              final events = snap.data!;
              if (events.isEmpty) {
                return MessageView(
                  icon: Icons.event_busy_outlined,
                  title: filtered ? 'No matching events' : 'No upcoming events',
                  message: filtered
                      ? 'Try another word, category or date.'
                      : 'New events appear here once an admin approves them.',
                  actionLabel: filtered ? 'Clear filters' : null,
                  onAction: filtered
                      ? () => _update(() {
                          _search.clear();
                          _word = '';
                          _categoryId = null;
                          _range = DateRange.upcoming;
                        })
                      : null,
                );
              }
              return ListView.separated(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.page,
                  AppSpacing.xs,
                  AppSpacing.page,
                  AppSpacing.lg,
                ),
                itemCount: events.length,
                separatorBuilder: (_, _) =>
                    const SizedBox(height: AppSpacing.sm),
                itemBuilder: (context, i) => EventCard(
                  event: events[i],
                  catalog: widget.catalog,
                  onTap: () => Navigator.pushNamed(
                    context,
                    AppRoutes.eventDetail,
                    arguments: events[i].id,
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// The app bar title on Home: the doorway mark and the name.
/// ("Isango" is Kinyarwanda for gate or doorway.)
class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      header: true,
      label: 'Isango, campus events',
      child: ExcludeSemantics(
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.asset(
                'assets/brand/mark.png',
                width: 36,
                height: 36,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Isango',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.headline.copyWith(
                      fontSize: 20,
                      height: 1.2,
                    ),
                  ),
                  const Text(
                    'Campus events · University of Rwanda',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.label,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
