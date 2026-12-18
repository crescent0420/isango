import 'package:material_ui/material_ui.dart';

import '../core/theme/app_colors.dart';

/// Keeps the whole app in a centred column on wide screens (a laptop
/// browser), instead of stretching cards and text from edge to edge.
///
/// On phones the screen is narrower than [maxWidth], so nothing changes.
/// It is used once, in `MaterialApp.builder`, so every screen, dialog and
/// snackbar gets it.
class AppFrame extends StatelessWidget {
  const AppFrame({super.key, required this.child, this.maxWidth = 760});

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= maxWidth) return child;
    return ColoredBox(
      key: const Key('appFrame'),
      color: AppColors.paleSignalBlue.withValues(alpha: 0.35),
      child: Center(
        child: Container(
          width: maxWidth,
          // Drawn on top, so the border takes no space from the column.
          foregroundDecoration: const BoxDecoration(
            border: Border.symmetric(
              vertical: BorderSide(color: AppColors.softBorder),
            ),
          ),
          // Screens that ask MediaQuery for the width get the column's
          // width, not the browser window's.
          child: MediaQuery(
            data: media.copyWith(size: Size(maxWidth, media.size.height)),
            child: child,
          ),
        ),
      ),
    );
  }
}
