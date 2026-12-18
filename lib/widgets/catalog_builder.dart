import 'package:material_ui/material_ui.dart';

import '../services/app_services.dart';
import 'message_view.dart';

/// Loads categories and campuses once, then builds [builder] with them.
class CatalogBuilder extends StatefulWidget {
  const CatalogBuilder({super.key, required this.builder});

  final Widget Function(BuildContext context, Catalog catalog) builder;

  @override
  State<CatalogBuilder> createState() => _CatalogBuilderState();
}

class _CatalogBuilderState extends State<CatalogBuilder> {
  late Future<Catalog> _future;
  ValueNotifier<int>? _version;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future = context.services.catalog();
    final version = context.services.catalogVersion;
    if (version != _version) {
      _version?.removeListener(_reload);
      _version = version..addListener(_reload);
    }
  }

  /// An admin changed a category: load the catalog again.
  void _reload() => setState(() {
    _future = context.services.catalog();
  });

  @override
  void dispose() {
    _version?.removeListener(_reload);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Catalog>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return MessageView.error(snap.error!, onRetry: _reload);
        }
        if (!snap.hasData) return const LoadingView();
        return widget.builder(context, snap.data!);
      },
    );
  }
}
