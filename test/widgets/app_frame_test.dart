import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/widgets/app_frame.dart';

/// An app whose page reports the width it is given and the width
/// MediaQuery tells it.
Widget _app() => MaterialApp(
  builder: (context, child) => AppFrame(child: child!),
  home: Scaffold(
    body: Builder(
      builder: (context) =>
          Text('media ${MediaQuery.sizeOf(context).width.round()}'),
    ),
  ),
);

void main() {
  Future<void> setWidth(WidgetTester tester, double width) async {
    tester.view.physicalSize = Size(width, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('wide screen: the app is a centred 760 px column', (
    tester,
  ) async {
    await setWidth(tester, 1280);
    await tester.pumpWidget(_app());

    expect(find.byKey(const Key('appFrame')), findsOneWidget);
    expect(tester.getSize(find.byType(Scaffold)).width, 760);
    expect(tester.getTopLeft(find.byType(Scaffold)).dx, (1280 - 760) / 2);
    expect(find.text('media 760'), findsOneWidget);
  });

  testWidgets('phone: nothing changes', (tester) async {
    await setWidth(tester, 400);
    await tester.pumpWidget(_app());

    expect(find.byKey(const Key('appFrame')), findsNothing);
    expect(tester.getSize(find.byType(Scaffold)).width, 400);
    expect(find.text('media 400'), findsOneWidget);
  });
}
