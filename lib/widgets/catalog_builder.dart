import 'package:flutter/material.dart';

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

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future = context.services.catalog();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Catalog>(
      future: _future,
      builder: (context, snap) {
        if (snap.hasError) {
          return MessageView.error(
            snap.error!,
            onRetry: () => setState(() => _future = context.services.catalog()),
          );
        }
        if (!snap.hasData) return const LoadingView();
        return widget.builder(context, snap.data!);
      },
    );
  }
}
