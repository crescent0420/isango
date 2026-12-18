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

  testWidgets('aspect ratio: a poster grows with the width', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const EventPoster(
          posterUrl: 'https://example.com/poster.jpg',
          iconKey: 'tech',
          aspectRatio: 2,
          fit: BoxFit.contain,
        ),
      ),
    );
    // 400 px wide (see _wrap), so 200 px tall instead of the 160 default.
    expect(tester.getSize(find.byType(EventPoster)).height, 200);
    final image = tester.widget<Image>(
      find.byKey(const Key('eventPosterImage')),
    );
    expect(image.fit, BoxFit.contain);
    await tester.pumpAndSettle();
  });

  testWidgets('aspect ratio is ignored without a poster', (tester) async {
    await tester.pumpWidget(
      _wrap(
        const EventPoster(
          posterUrl: null,
          iconKey: 'tech',
          height: 140,
          aspectRatio: 2,
        ),
      ),
    );
    expect(tester.getSize(find.byType(EventPoster)).height, 140);
  });
}
