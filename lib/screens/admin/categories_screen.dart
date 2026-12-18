import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../data/models/category.dart';
import '../../services/app_services.dart';
import '../../widgets/category_style.dart';
import '../../widgets/message_view.dart';

/// Admin: add, rename and hide categories (R5).
///
/// Categories are never deleted: old events still point at them. Hiding
/// one (active = false) keeps it on those events but removes it from the
/// submit form and the feed filters.
class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  late Future<List<Category>> _future;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _future = context.services.catalogRepository.categories();
  }

  // A block body, not `=>`: setState must not get a Future back.
  void _reload() => setState(() {
    _future = context.services.catalogRepository.categories();
  });

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.session.isAdmin;
    return Scaffold(
      appBar: AppBar(title: const Text('Categories')),
      floatingActionButton: isAdmin
          ? FutureBuilder<List<Category>>(
              future: _future,
              builder: (context, snap) => FloatingActionButton.extended(
                key: const Key('addCategory'),
                onPressed: snap.hasData ? () => _edit(snap.data!, null) : null,
                icon: const Icon(Icons.add),
                label: const Text('Add category'),
              ),
            )
          : null,
      body: !isAdmin
          ? const MessageView(
              icon: Icons.lock_outline,
              title: 'Admins only',
              message: 'Only admins can change categories.',
            )
          : FutureBuilder<List<Category>>(
              future: _future,
              builder: (context, snap) {
                if (snap.hasError) {
                  return MessageView.error(snap.error!, onRetry: _reload);
                }
                if (!snap.hasData) return const LoadingView();
                final list = snap.data!;
                return ListView(
                  padding: const EdgeInsets.fromLTRB(
                    AppSpacing.page,
                    AppSpacing.page,
                    AppSpacing.page,
                    96, // room for the Add button
                  ),
                  children: [
                    Text(
                      'Hidden categories stay on old events but can\'t be '
                      'picked for new ones.',
                      style: AppTextStyles.bodyMuted,
                    ),
                    const SizedBox(height: AppSpacing.md),
                    for (final category in list)
                      Card(
                        margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                        child: ListTile(
                          key: Key('category-${category.id}'),
                          leading: CategoryBadge(
                            iconKey: category.iconKey,
                            size: 40,
                          ),
                          title: Text(category.name),
                          subtitle: Text(category.active ? 'Shown' : 'Hidden'),
                          onTap: () => _edit(list, category),
                          trailing: Switch(
                            key: Key('categoryActive-${category.id}'),
                            value: category.active,
                            onChanged: (on) =>
                                _save(category.copyWith(active: on)),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }

  /// Opens the add/rename dialog; [existing] is null for a new category.
  Future<void> _edit(List<Category> all, Category? existing) async {
    final result = await showDialog<({String name, String iconKey})>(
      context: context,
      builder: (context) => _CategoryDialog(existing: existing),
    );
    if (result == null || !mounted) return;
    final category = existing != null
        ? existing.copyWith(name: result.name, iconKey: result.iconKey)
        : Category(
            id: CategoryRules.newId(result.name, all.map((c) => c.id)),
            name: result.name,
            iconKey: result.iconKey,
            active: true,
            sortOrder:
                all.fold(0, (max, c) => c.sortOrder > max ? c.sortOrder : max) +
                1,
          );
    await _save(category);
  }

  Future<void> _save(Category category) async {
    final services = context.services;
    final messenger = ScaffoldMessenger.of(context);
    try {
      await services.catalogRepository.saveCategory(category);
      // Other screens read the catalog once; make them read it again.
      services.refreshCatalog();
      _reload();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(MessageView.messageOf(e))));
    }
  }
}

/// Name and icon for a category. Owns its text controller (see
/// `_NameDialog` in Settings for why).
class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog({this.existing});

  final Category? existing;

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  late final _name = TextEditingController(text: widget.existing?.name);
  late String _iconKey =
      widget.existing?.iconKey ?? CategoryStyle.iconKeys.first;
  final _formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.existing == null ? 'New category' : 'Edit category'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextFormField(
              key: const Key('categoryName'),
              controller: _name,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Name'),
              validator: (v) => CategoryRules.name(v ?? ''),
            ),
            const SizedBox(height: AppSpacing.md),
            Text('Icon', style: AppTextStyles.label),
            const SizedBox(height: AppSpacing.xs),
            Wrap(
              spacing: AppSpacing.xs,
              runSpacing: AppSpacing.xs,
              children: [
                for (final key in CategoryStyle.iconKeys)
                  ChoiceChip(
                    key: Key('icon-$key'),
                    selected: key == _iconKey,
                    onSelected: (_) => setState(() => _iconKey = key),
                    avatar: Icon(CategoryStyle.of(key).icon, size: 18),
                    label: Text(key),
                    showCheckmark: false,
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('saveCategory'),
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, (
              name: _name.text.trim(),
              iconKey: _iconKey,
            ));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
