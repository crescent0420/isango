import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/data/models/category.dart';

import 'test_app.dart';

/// R5: admins add, rename and hide categories inside the app.
void main() {
  group('CategoryRules', () {
    test('name is 2 to 40 characters', () {
      expect(CategoryRules.name(' A '), isNotNull);
      expect(CategoryRules.name('Health'), isNull);
      expect(CategoryRules.name('x' * 41), isNotNull);
    });

    test('new ids are slugs, unique among existing ones', () {
      expect(CategoryRules.newId('Health & Wellness', []), 'health-wellness');
      expect(CategoryRules.newId('Tech', ['tech']), 'tech-2');
      expect(CategoryRules.newId('Tech', ['tech', 'tech-2']), 'tech-3');
      expect(CategoryRules.newId('!!!', []), 'category');
    });
  });

  Future<void> openCategories(WidgetTester tester) async {
    await openTab(tester, 'Settings');
    await tester.tap(find.byKey(const Key('manageCategories')));
    await tester.pumpAndSettle();
  }

  Future<void> fillDialog(WidgetTester tester, String name) async {
    await tester.enterText(find.byKey(const Key('categoryName')), name);
    await tester.tap(find.byKey(const Key('icon-sports')));
    await tester.tap(find.byKey(const Key('saveCategory')));
    await tester.pumpAndSettle();
  }

  testWidgets('students do not see "Manage categories"', (tester) async {
    await TestApp.start(tester, as: As.student);
    await openTab(tester, 'Settings');
    expect(find.byKey(const Key('manageCategories')), findsNothing);
  });

  testWidgets('admin adds a category; it reaches the feed filters', (
    tester,
  ) async {
    final app = await TestApp.start(tester, as: As.admin);
    await openCategories(tester);

    await tester.tap(find.byKey(const Key('addCategory')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('categoryName')), 'X');
    await tester.tap(find.byKey(const Key('saveCategory')));
    await tester.pumpAndSettle();
    expect(find.text('Name must be at least 2 characters'), findsOneWidget);

    await fillDialog(tester, 'Health & Wellness');
    expect(find.text('Health & Wellness'), findsOneWidget);
    final doc = await app.db
        .collection('categories')
        .doc('health-wellness')
        .get();
    expect(doc.data(), {
      'name': 'Health & Wellness',
      'iconKey': 'sports',
      'active': true,
      'sortOrder': 8,
    });

    // The Home screen was open the whole time and shows the new chip.
    await tester.pageBack();
    await tester.pumpAndSettle();
    await openTab(tester, 'Home');
    await tester.scrollUntilVisible(
      find.widgetWithText(FilterChip, 'Health & Wellness'),
      200,
      scrollable: find
          .descendant(
            of: find.byKey(const Key('categoryChips')),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(
      find.widgetWithText(FilterChip, 'Health & Wellness'),
      findsOneWidget,
    );
  });

  testWidgets('admin renames and hides a category', (tester) async {
    final app = await TestApp.start(tester, as: As.admin);
    await openCategories(tester);

    await tester.tap(find.text('Sports'));
    await tester.pumpAndSettle();
    await fillDialog(tester, 'Sports & Games');
    expect(find.text('Sports & Games'), findsOneWidget);

    await tester.tap(find.byKey(const Key('categoryActive-sports')));
    await tester.pumpAndSettle();
    final doc = await app.db.collection('categories').doc('sports').get();
    expect(doc.data()!['name'], 'Sports & Games');
    expect(doc.data()!['active'], false);
    expect(
      find.descendant(
        of: find.byKey(const Key('category-sports')),
        matching: find.text('Hidden'),
      ),
      findsOneWidget,
    );
  });
}
