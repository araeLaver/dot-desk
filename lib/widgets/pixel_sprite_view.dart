import 'package:flutter/material.dart';
import '../models/pixel_sprite.dart';

/// Crisp nearest-neighbor 16x16 pixel art renderer with zero anti-alias blur.
class PixelSpriteView extends StatelessWidget {
  const PixelSpriteView({
    super.key,
    required this.pixels,
    this.size = 64,
    this.showCheckerboard = false,
    this.showGrid = false,
    this.showDropShadow = false,
  });

  final List<int> pixels;
  final double size;
  final bool showCheckerboard;
  final bool showGrid;
  final bool showDropShadow;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _PixelSpritePainter(
          pixels: pixels,
          showCheckerboard: showCheckerboard,
          showGrid: showGrid,
          showDropShadow: showDropShadow,
        ),
      ),
    );
  }
}

class _PixelSpritePainter extends CustomPainter {
  const _PixelSpritePainter({
    required this.pixels,
    required this.showCheckerboard,
    required this.showGrid,
    required this.showDropShadow,
  });

  final List<int> pixels;
  final bool showCheckerboard;
  final bool showGrid;
  final bool showDropShadow;

  @override
  void paint(Canvas canvas, Size size) {
    final cellW = size.width / kSpriteSize;
    final cellH = size.height / kSpriteSize;

    if (showCheckerboard) {
      final light = Paint()
        ..color = const Color(0xFFFFFCF7)
        ..isAntiAlias = false;
      final dark = Paint()
        ..color = const Color(0xFFF0E7DA)
        ..isAntiAlias = false;
      for (var y = 0; y < kSpriteSize; y++) {
        for (var x = 0; x < kSpriteSize; x++) {
          final isEven = (x + y).isEven;
          canvas.drawRect(
            Rect.fromLTWH(x * cellW, y * cellH, cellW + 0.4, cellH + 0.4),
            isEven ? light : dark,
          );
        }
      }
    }

    if (showDropShadow) {
      final shadowPaint = Paint()
        ..color = const Color(0x33000000)
        ..isAntiAlias = false;
      final shadowOffset = (cellH * 0.65).clamp(1.0, 4.0);
      for (var i = 0; i < pixels.length && i < kSpritePixelCount; i++) {
        final argb = pixels[i];
        if (argb == 0) continue;
        final x = i % kSpriteSize;
        final y = i ~/ kSpriteSize;
        canvas.drawRect(
          Rect.fromLTWH(
            x * cellW,
            y * cellH + shadowOffset,
            cellW + 0.35,
            cellH + 0.35,
          ),
          shadowPaint,
        );
      }
    }

    final pixelPaint = Paint()..isAntiAlias = false;
    for (var i = 0; i < pixels.length && i < kSpritePixelCount; i++) {
      final argb = pixels[i];
      if (argb == 0) continue;
      final x = i % kSpriteSize;
      final y = i ~/ kSpriteSize;
      pixelPaint.color = Color(argb);
      canvas.drawRect(
        Rect.fromLTWH(
          x * cellW,
          y * cellH,
          cellW + 0.35,
          cellH + 0.35,
        ),
        pixelPaint,
      );
    }

    if (showGrid) {
      final gridPaint = Paint()
        ..color = const Color(0x22000000)
        ..strokeWidth = 0.7;
      for (var i = 1; i < kSpriteSize; i++) {
        final dx = i * cellW;
        final dy = i * cellH;
        canvas.drawLine(Offset(dx, 0), Offset(dx, size.height), gridPaint);
        canvas.drawLine(Offset(0, dy), Offset(size.width, dy), gridPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PixelSpritePainter oldDelegate) {
    return oldDelegate.pixels != pixels ||
        oldDelegate.showCheckerboard != showCheckerboard ||
        oldDelegate.showGrid != showGrid ||
        oldDelegate.showDropShadow != showDropShadow;
  }
}

/// Tactile retro-craft container with chunky outline and hard offset shadow.
class PixelCardFrame extends StatelessWidget {
  const PixelCardFrame({
    super.key,
    required this.child,
    this.backgroundColor = const Color(0xFFFFFDF8),
    this.borderColor = const Color(0xFF3E2723),
    this.padding = const EdgeInsets.all(14),
    this.radius = 16,
    this.shadowOffset = 3,
  });

  final Widget child;
  final Color backgroundColor;
  final Color borderColor;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double shadowOffset;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: borderColor, width: 2),
        boxShadow: [
          BoxShadow(
            color: borderColor.withValues(alpha: 0.2),
            offset: Offset(0, shadowOffset),
            blurRadius: 0,
          ),
        ],
      ),
      child: child,
    );
  }
}
