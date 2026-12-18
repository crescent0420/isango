import 'package:material_ui/material_ui.dart';

import 'category_style.dart';

/// The picture at the top of an event: its poster when it has one,
/// otherwise (or while loading, or if the link is broken) a tinted panel
/// with the category icon. A broken link never breaks the page.
class EventPoster extends StatelessWidget {
  const EventPoster({
    super.key,
    required this.posterUrl,
    required this.iconKey,
    this.height = 160,
    this.borderRadius = 16,
    this.decorative = false,
    this.aspectRatio,
    this.fit = BoxFit.cover,
  });

  final String? posterUrl;
  final String iconKey;
  final double height;
  final double borderRadius;

  /// When set and there is a poster, the picture is this shape
  /// (width / height) instead of [height] tall, so on a wide screen it
  /// grows with the width instead of showing a thin strip of it.
  final double? aspectRatio;

  /// How the poster fills its box: `cover` crops it (cards), `contain`
  /// shows all of it, for example a tall flyer (details page).
  final BoxFit fit;

  /// True on list cards: screen readers then skip the picture, so the whole
  /// card stays one button named by its text. (Found by the e2e test: with
  /// the picture inside, the card stopped being a button.)
  final bool decorative;

  @override
  Widget build(BuildContext context) {
    final url = posterUrl;
    final placeholder = _Placeholder(iconKey: iconKey, height: height);
    final poster = ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: _sized(
        url == null
            ? placeholder
            : Image.network(
                url,
                key: const Key('eventPosterImage'),
                fit: fit,
                semanticLabel: 'Event poster',
                // On the web, most image hosts don't allow other sites to
                // read the image bytes (CORS). `fallback` then shows the
                // image with a plain HTML <img> element instead.
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                loadingBuilder: (context, child, progress) =>
                    progress == null ? child : placeholder,
                errorBuilder: (context, error, stack) => placeholder,
              ),
      ),
    );
    return decorative ? ExcludeSemantics(child: poster) : poster;
  }

  Widget _sized(Widget child) {
    final ratio = aspectRatio;
    if (posterUrl != null && ratio != null) {
      return ColoredBox(
        color: CategoryStyle.of(iconKey).color.withValues(alpha: 0.08),
        child: AspectRatio(aspectRatio: ratio, child: child),
      );
    }
    return SizedBox(height: height, width: double.infinity, child: child);
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.iconKey, required this.height});

  final String iconKey;
  final double height;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      key: const Key('eventPosterPlaceholder'),
      color: CategoryStyle.of(iconKey).color.withValues(alpha: 0.08),
      child: Center(
        child: CategoryBadge(iconKey: iconKey, size: height / 2),
      ),
    );
  }
}
