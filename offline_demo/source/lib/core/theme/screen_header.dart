import 'package:remind/offline.dart';
import 'package:flutter/material.dart';

/// Premium reusable screen header with an image background.
///
/// Usage:
/// ```dart
/// ScreenHeader(
///   imagePath: 'assets/images/headers/home_header.png',
///   child: Column(...), // your header content
/// )
/// ```
///
/// Performance: The image is loaded once via [AssetImage] and cached by the
/// framework. [RepaintBoundary] isolates the header from the scrollable body.
class ScreenHeader extends StatelessWidget {
  /// Asset path for the background image. Optional.
  final String? imagePath;

  /// Content stacked on top of the image.
  final Widget child;

  /// Optional gradient tint (defaults to a blue → transparent overlay).
  final Gradient? overlayGradient;

  /// Border radius for the bottom corners. Default 28.
  final double bottomRadius;

  const ScreenHeader({
    super.key,
    required this.imagePath,
    required this.child,
    this.overlayGradient,
    this.bottomRadius = 28,
  });

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.vertical(
      bottom: Radius.circular(bottomRadius),
    );

    return RepaintBoundary(
      child: ClipRRect(
        borderRadius: radius,
        child: Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: const Color(0xFF3A6EA5), // fallback color if image loads late
          ),
          child: Stack(
            fit: StackFit.passthrough,
            children: [
              // ── Background image ──────────────────────────────────────
              if (imagePath != null)
                Positioned.fill(
                  child: Image.asset(
                    imagePath!,
                    fit: BoxFit.cover,
                  ),
                ),

              // ── Gradient overlay for text legibility ──────────────────
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: overlayGradient ??
                        LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.black.withOpacity( 0.50),
                            Colors.black.withOpacity( 0.25),
                          ],
                        ),
                  ),
                ),
              ),

              // ── Content ───────────────────────────────────────────────
              DefaultTextStyle.merge(
                style: TextStyle(
                  shadows: [
                    Shadow(
                      color: Colors.black.withOpacity( 0.6),
                      offset: const Offset(0, 1.5),
                      blurRadius: 4,
                    ),
                    Shadow(
                      color: Colors.black.withOpacity( 0.4),
                      offset: const Offset(0, 2),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: child,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
