import 'package:flutter/material.dart';

/// Standard grid dimension for all DotDesk pixel art items (16x16).
const int kSpriteSize = 16;
const int kSpritePixelCount = kSpriteSize * kSpriteSize;

enum SpriteCategory {
  cafe('카페·간식'),
  emotion('기분·장난'),
  cute('동물·캐릭터'),
  nature('식물·소품'),
  custom('내 도트');

  const SpriteCategory(this.label);
  final String label;
}

class PixelSprite {
  const PixelSprite({
    required this.id,
    required this.name,
    required this.pixels,
    required this.category,
    this.isBuiltIn = false,
    this.defaultNote = '',
    this.createdAt,
  }) : assert(pixels.length == kSpritePixelCount);

  final String id;
  final String name;

  /// 256 ARGB integer colors (0 = transparent).
  final List<int> pixels;
  final SpriteCategory category;
  final bool isBuiltIn;
  final String defaultNote;
  final DateTime? createdAt;

  PixelSprite copyWith({
    String? id,
    String? name,
    List<int>? pixels,
    SpriteCategory? category,
    bool? isBuiltIn,
    String? defaultNote,
    DateTime? createdAt,
  }) {
    return PixelSprite(
      id: id ?? this.id,
      name: name ?? this.name,
      pixels: pixels ?? List<int>.from(this.pixels),
      category: category ?? this.category,
      isBuiltIn: isBuiltIn ?? this.isBuiltIn,
      defaultNote: defaultNote ?? this.defaultNote,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Compact hex encoding ("#RRGGBB" or "") for cross-platform native widgets
  /// (Android Kotlin AppWidget & iOS SwiftUI WidgetKit).
  List<String> toHexPixels() {
    return pixels.map((argb) {
      if (argb == 0) return '';
      final rgb = argb & 0x00FFFFFF;
      return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
    }).toList(growable: false);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'pixels': pixels,
      'category': category.name,
      'isBuiltIn': isBuiltIn,
      'defaultNote': defaultNote,
      'createdAt': createdAt?.toIso8601String(),
    };
  }

  factory PixelSprite.fromJson(Map<String, dynamic> json) {
    final rawPixels = (json['pixels'] as List<dynamic>? ?? const [])
        .map((e) => (e as num).toInt())
        .toList();
    final normalized = List<int>.filled(kSpritePixelCount, 0);
    for (var i = 0; i < rawPixels.length && i < kSpritePixelCount; i++) {
      normalized[i] = rawPixels[i];
    }

    final catName = json['category'] as String? ?? SpriteCategory.custom.name;
    final category = SpriteCategory.values.firstWhere(
      (c) => c.name == catName,
      orElse: () => SpriteCategory.custom,
    );

    return PixelSprite(
      id: json['id'] as String? ?? 'sprite_unknown',
      name: json['name'] as String? ?? '이름 없는 도트',
      pixels: normalized,
      category: category,
      isBuiltIn: json['isBuiltIn'] as bool? ?? false,
      defaultNote: json['defaultNote'] as String? ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'] as String)
          : null,
    );
  }

  /// Helper to construct a crisp 16x16 sprite from 16 lines of 16-char ASCII art.
  factory PixelSprite.fromAscii({
    required String id,
    required String name,
    required SpriteCategory category,
    required List<String> rows,
    required Map<String, int> palette,
    String defaultNote = '',
    bool isBuiltIn = true,
  }) {
    assert(rows.length == kSpriteSize, 'Sprite "$name" must have 16 rows');
    final pixels = List<int>.filled(kSpritePixelCount, 0);
    for (var y = 0; y < kSpriteSize; y++) {
      final row = rows[y];
      assert(
        row.length == kSpriteSize,
        'Sprite "$name" row $y must be 16 chars (got ${row.length})',
      );
      for (var x = 0; x < kSpriteSize; x++) {
        final ch = row[x];
        if (ch == '.' || ch == ' ') {
          pixels[y * kSpriteSize + x] = 0;
        } else {
          pixels[y * kSpriteSize + x] = palette[ch] ?? 0;
        }
      }
    }
    return PixelSprite(
      id: id,
      name: name,
      pixels: pixels,
      category: category,
      isBuiltIn: isBuiltIn,
      defaultNote: defaultNote,
    );
  }

  bool get isEmpty => pixels.every((p) => p == 0);
}

class PixelPalettePreset {
  const PixelPalettePreset({
    required this.id,
    required this.name,
    required this.colors,
  });

  final String id;
  final String name;
  final List<Color> colors;
}
