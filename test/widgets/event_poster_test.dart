import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isango_app/widgets/event_poster.dart';

Widget _wrap(Widget child) => MaterialApp(
  home: Scaffold(body: SizedBox(width: 400, child: child)),
);

void main() {
  testWidgets('no poster: shows the category panel', (tester) async {
    await tester.pumpWidget(
      _wrap(const EventPoster(posterUrl: null, iconKey: 'tech')),
    );
    expect(find.byKey(const Key('eventPosterPlaceholder')), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('poster link: loads the image, falls back when it fails', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(
        const EventPoster(
          posterUrl: 'https://example.com/poster.jpg',
          iconKey: 'tech',
        ),
      ),
    );
    final image = tester.widget<Image>(
      find.byKey(const Key('eventPosterImage')),
    );
    expect((image.image as NetworkImage).url, 'https://example.com/poster.jpg');
    expect(image.semanticLabel, 'Event poster');

    // Tests have no network: the request fails (HTTP 400), and the card
    // shows the category panel instead of an error.
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('eventPosterPlaceholder')), findsOneWidget);
  });
}
