import 'package:flutter/material.dart';
import 'pixel_sprite.dart';

const int kDeskSlotCount = 6;

enum DeskThemeId {
  warmWood,
  creamMilk,
  midnightNeon,
  picnicGrass,
  cherryBlossom,
  retroGameboy,
}

class DeskThemeSpec {
  const DeskThemeSpec({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.wallTopColor,
    required this.wallBottomColor,
    required this.wallPatternColor,
    required this.deskTopColor,
    required this.deskEdgeColor,
    required this.deskShadowColor,
    required this.slotBorderColor,
    required this.accentColor,
    required this.textColor,
    required this.badgeBackgroundColor,
    required this.isDark,
  });

  final DeskThemeId id;
  final String name;
  final String subtitle;
  final Color wallTopColor;
  final Color wallBottomColor;
  final Color wallPatternColor;
  final Color deskTopColor;
  final Color deskEdgeColor;
  final Color deskShadowColor;
  final Color slotBorderColor;
  final Color accentColor;
  final Color textColor;
  final Color badgeBackgroundColor;
  final bool isDark;

  static String toHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  Map<String, String> toWidgetThemeJson() {
    return {
      'id': id.name,
      'name': name,
      'wallTop': toHex(wallTopColor),
      'wallBottom': toHex(wallBottomColor),
      'deskTop': toHex(deskTopColor),
      'deskEdge': toHex(deskEdgeColor),
      'accent': toHex(accentColor),
      'text': toHex(textColor),
      'badgeBg': toHex(badgeBackgroundColor),
    };
  }
}

const Map<DeskThemeId, DeskThemeSpec> kDeskThemes = {
  DeskThemeId.warmWood: DeskThemeSpec(
    id: DeskThemeId.warmWood,
    name: '따뜻한 원목',
    subtitle: '포근한 카페 창가 책상',
    wallTopColor: Color(0xFFFFF4E0),
    wallBottomColor: Color(0xFFFCE7C6),
    wallPatternColor: Color(0xFFF3D5A8),
    deskTopColor: Color(0xFFD99B66),
    deskEdgeColor: Color(0xFFB37442),
    deskShadowColor: Color(0xFF7D4B26),
    slotBorderColor: Color(0xFFA86A3B),
    accentColor: Color(0xFFE06D53),
    textColor: Color(0xFF3E2723),
    badgeBackgroundColor: Color(0xFFFFFAF0),
    isDark: false,
  ),
  DeskThemeId.creamMilk: DeskThemeSpec(
    id: DeskThemeId.creamMilk,
    name: '몽글 크림',
    subtitle: '딸기우유 감성 파스텔 방',
    wallTopColor: Color(0xFFFFF0F5),
    wallBottomColor: Color(0xFFFFE4EE),
    wallPatternColor: Color(0xFFF9C8DA),
    deskTopColor: Color(0xFFFFFBF4),
    deskEdgeColor: Color(0xFFEBD9C5),
    deskShadowColor: Color(0xFFCBB19A),
    slotBorderColor: Color(0xFFE5A4BC),
    accentColor: Color(0xFFEC5B8A),
    textColor: Color(0xFF4A2C3A),
    badgeBackgroundColor: Color(0xFFFFFFFF),
    isDark: false,
  ),
  DeskThemeId.midnightNeon: DeskThemeSpec(
    id: DeskThemeId.midnightNeon,
    name: '새벽 네온',
    subtitle: '별빛이 비치는 심야 작업실',
    wallTopColor: Color(0xFF1A1B3A),
    wallBottomColor: Color(0xFF282452),
    wallPatternColor: Color(0xFF3A3570),
    deskTopColor: Color(0xFF37325E),
    deskEdgeColor: Color(0xFF231F42),
    deskShadowColor: Color(0xFF120F26),
    slotBorderColor: Color(0xFF7C6CF0),
    accentColor: Color(0xFF4BE8C8),
    textColor: Color(0xFFF5F3FF),
    badgeBackgroundColor: Color(0xFF2B2754),
    isDark: true,
  ),
  DeskThemeId.picnicGrass: DeskThemeSpec(
    id: DeskThemeId.picnicGrass,
    name: '초록 피크닉',
    subtitle: '햇살 좋은 공원 돗자리',
    wallTopColor: Color(0xFFDFF4FF),
    wallBottomColor: Color(0xFFC7ECFF),
    wallPatternColor: Color(0xFFFFFFFF),
    deskTopColor: Color(0xFF91D18B),
    deskEdgeColor: Color(0xFF69AE64),
    deskShadowColor: Color(0xFF477D43),
    slotBorderColor: Color(0xFF5C9A57),
    accentColor: Color(0xFFF28B30),
    textColor: Color(0xFF234022),
    badgeBackgroundColor: Color(0xFFF7FFF5),
    isDark: false,
  ),
  DeskThemeId.cherryBlossom: DeskThemeSpec(
    id: DeskThemeId.cherryBlossom,
    name: '벚꽃 봄날',
    subtitle: '꽃잎이 흩날리는 창가 책상',
    wallTopColor: Color(0xFFFFE5EE),
    wallBottomColor: Color(0xFFFFD1E1),
    wallPatternColor: Color(0xFFFFB3CC),
    deskTopColor: Color(0xFFF5DFC8),
    deskEdgeColor: Color(0xFFD9B89A),
    deskShadowColor: Color(0xFFB38F70),
    slotBorderColor: Color(0xFFE07A9F),
    accentColor: Color(0xFFE84A7F),
    textColor: Color(0xFF4A2535),
    badgeBackgroundColor: Color(0xFFFFF8FA),
    isDark: false,
  ),
  DeskThemeId.retroGameboy: DeskThemeSpec(
    id: DeskThemeId.retroGameboy,
    name: '레트로 게임보이',
    subtitle: '90년대 올리브 LCD 감성',
    wallTopColor: Color(0xFFCADC9F),
    wallBottomColor: Color(0xFFBACF8A),
    wallPatternColor: Color(0xFF9BBC0F),
    deskTopColor: Color(0xFF8BAC0F),
    deskEdgeColor: Color(0xFF306230),
    deskShadowColor: Color(0xFF0F380F),
    slotBorderColor: Color(0xFF0F380F),
    accentColor: Color(0xFF0F380F),
    textColor: Color(0xFF0F380F),
    badgeBackgroundColor: Color(0xFFD9E6B8),
    isDark: false,
  ),
};

class DeskSlotItem {
  const DeskSlotItem({
    required this.slotIndex,
    required this.sprite,
    required this.note,
    required this.placedById,
    required this.placedByName,
    required this.placedAt,
    this.reaction,
  });

  final int slotIndex;
  final PixelSprite sprite;
  final String note;
  final String placedById;
  final String placedByName;
  final DateTime placedAt;
  final String? reaction;

  DeskSlotItem copyWith({
    int? slotIndex,
    PixelSprite? sprite,
    String? note,
    String? placedById,
    String? placedByName,
    DateTime? placedAt,
    String? reaction,
    bool clearReaction = false,
  }) {
    return DeskSlotItem(
      slotIndex: slotIndex ?? this.slotIndex,
      sprite: sprite ?? this.sprite,
      note: note ?? this.note,
      placedById: placedById ?? this.placedById,
      placedByName: placedByName ?? this.placedByName,
      placedAt: placedAt ?? this.placedAt,
      reaction: clearReaction ? null : (reaction ?? this.reaction),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'slotIndex': slotIndex,
      'sprite': sprite.toJson(),
      'note': note,
      'placedById': placedById,
      'placedByName': placedByName,
      'placedAt': placedAt.toIso8601String(),
      'reaction': reaction,
    };
  }

  Map<String, dynamic> toWidgetJson() {
    return {
      'slotIndex': slotIndex,
      'name': sprite.name,
      'note': note,
      'placedByName': placedByName,
      'reaction': reaction ?? '',
      'pixels': sprite.toHexPixels(),
    };
  }

  factory DeskSlotItem.fromJson(Map<String, dynamic> json) {
    return DeskSlotItem(
      slotIndex: (json['slotIndex'] as num).toInt(),
      sprite: PixelSprite.fromJson(
        Map<String, dynamic>.from(json['sprite'] as Map),
      ),
      note: json['note'] as String? ?? '',
      placedById: json['placedById'] as String? ?? 'me',
      placedByName: json['placedByName'] as String? ?? '나',
      placedAt: DateTime.tryParse(json['placedAt'] as String? ?? '') ??
          DateTime.now(),
      reaction: json['reaction'] as String?,
    );
  }
}

class DeskActivity {
  const DeskActivity({
    required this.id,
    required this.actorName,
    required this.isMe,
    required this.spriteName,
    required this.spritePixels,
    required this.actionText,
    required this.note,
    required this.timestamp,
  });

  final String id;
  final String actorName;
  final bool isMe;
  final String spriteName;
  final List<int> spritePixels;
  final String actionText;
  final String note;
  final DateTime timestamp;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'actorName': actorName,
      'isMe': isMe,
      'spriteName': spriteName,
      'spritePixels': spritePixels,
      'actionText': actionText,
      'note': note,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory DeskActivity.fromJson(Map<String, dynamic> json) {
    final rawPixels = (json['spritePixels'] as List<dynamic>? ?? const [])
        .map((e) => (e as num).toInt())
        .toList();
    final normalized = List<int>.filled(kSpritePixelCount, 0);
    for (var i = 0; i < rawPixels.length && i < kSpritePixelCount; i++) {
      normalized[i] = rawPixels[i];
    }
    return DeskActivity(
      id: json['id'] as String? ?? '',
      actorName: json['actorName'] as String? ?? '',
      isMe: json['isMe'] as bool? ?? true,
      spriteName: json['spriteName'] as String? ?? '',
      spritePixels: normalized,
      actionText: json['actionText'] as String? ?? '',
      note: json['note'] as String? ?? '',
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

class DeskRoomState {
  const DeskRoomState({
    required this.roomCode,
    required this.deviceId,
    required this.myName,
    required this.partnerName,
    required this.isPaired,
    required this.themeId,
    required this.slots,
    required this.activities,
    required this.updatedAt,
    this.lastHeadlineNote = '도트 책상을 눌러 물건을 올려봐요!',
    this.slotTouchedAt = const {},
  });

  final String roomCode;
  final String deviceId;
  final String myName;
  final String partnerName;
  final bool isPaired;
  final DeskThemeId themeId;
  final Map<int, DeskSlotItem> slots;
  final List<DeskActivity> activities;
  final DateTime updatedAt;
  final String lastHeadlineNote;

  /// Per-slot modification/deletion timestamps for conflict-free merging
  /// when both partners edit different slots concurrently.
  final Map<int, DateTime> slotTouchedAt;

  DeskThemeSpec get theme => kDeskThemes[themeId] ?? kDeskThemes[DeskThemeId.warmWood]!;

  DateTime? touchedAtForSlot(int slotIndex) =>
      slotTouchedAt[slotIndex] ?? slots[slotIndex]?.placedAt;

  DeskRoomState copyWith({
    String? roomCode,
    String? deviceId,
    String? myName,
    String? partnerName,
    bool? isPaired,
    DeskThemeId? themeId,
    Map<int, DeskSlotItem>? slots,
    List<DeskActivity>? activities,
    DateTime? updatedAt,
    String? lastHeadlineNote,
    Map<int, DateTime>? slotTouchedAt,
  }) {
    return DeskRoomState(
      roomCode: roomCode ?? this.roomCode,
      deviceId: deviceId ?? this.deviceId,
      myName: myName ?? this.myName,
      partnerName: partnerName ?? this.partnerName,
      isPaired: isPaired ?? this.isPaired,
      themeId: themeId ?? this.themeId,
      slots: slots ?? Map<int, DeskSlotItem>.from(this.slots),
      activities: activities ?? List<DeskActivity>.from(this.activities),
      updatedAt: updatedAt ?? this.updatedAt,
      lastHeadlineNote: lastHeadlineNote ?? this.lastHeadlineNote,
      slotTouchedAt: slotTouchedAt ?? Map<int, DateTime>.from(this.slotTouchedAt),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'roomCode': roomCode,
      'deviceId': deviceId,
      'myName': myName,
      'partnerName': partnerName,
      'isPaired': isPaired,
      'themeId': themeId.name,
      'slots': slots.map((k, v) => MapEntry(k.toString(), v.toJson())),
      'activities': activities.map((a) => a.toJson()).toList(),
      'updatedAt': updatedAt.toIso8601String(),
      'lastHeadlineNote': lastHeadlineNote,
      'slotTouchedAt': slotTouchedAt.map(
        (k, v) => MapEntry(k.toString(), v.toIso8601String()),
      ),
    };
  }

  /// Compact payload written to SharedPreferences / App Group for native
  /// Android AppWidget & iOS WidgetKit rendering.
  Map<String, dynamic> toWidgetPayloadJson() {
    final slotList = <Map<String, dynamic>>[];
    for (var i = 0; i < kDeskSlotCount; i++) {
      final item = slots[i];
      if (item != null) {
        slotList.add(item.toWidgetJson());
      }
    }
    return {
      'version': 1,
      'roomCode': roomCode,
      'deskTitle': isPaired ? '$myName ♥ $partnerName' : '$myName의 도트책상',
      'headlineNote': lastHeadlineNote,
      'updatedAt': updatedAt.toIso8601String(),
      'theme': theme.toWidgetThemeJson(),
      'slots': slotList,
    };
  }

  factory DeskRoomState.fromJson(Map<String, dynamic> json) {
    final themeName = json['themeId'] as String? ?? DeskThemeId.warmWood.name;
    final themeId = DeskThemeId.values.firstWhere(
      (t) => t.name == themeName,
      orElse: () => DeskThemeId.warmWood,
    );

    final rawSlots = json['slots'] as Map<String, dynamic>? ?? const {};
    final slots = <int, DeskSlotItem>{};
    rawSlots.forEach((key, value) {
      final idx = int.tryParse(key);
      if (idx != null && idx >= 0 && idx < kDeskSlotCount && value is Map) {
        slots[idx] = DeskSlotItem.fromJson(Map<String, dynamic>.from(value));
      }
    });

    final rawActivities = json['activities'] as List<dynamic>? ?? const [];
    final activities = rawActivities
        .whereType<Map>()
        .map((e) => DeskActivity.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final rawTouched = json['slotTouchedAt'] as Map<String, dynamic>? ?? const {};
    final slotTouchedAt = <int, DateTime>{};
    rawTouched.forEach((key, value) {
      final idx = int.tryParse(key);
      final parsed = value is String ? DateTime.tryParse(value) : null;
      if (idx != null && idx >= 0 && idx < kDeskSlotCount && parsed != null) {
        slotTouchedAt[idx] = parsed;
      }
    });

    return DeskRoomState(
      roomCode: json['roomCode'] as String? ?? 'DOT-0000',
      deviceId: json['deviceId'] as String? ?? 'local-device',
      myName: json['myName'] as String? ?? '나',
      partnerName: json['partnerName'] as String? ?? '상대방',
      isPaired: json['isPaired'] as bool? ?? false,
      themeId: themeId,
      slots: slots,
      activities: activities,
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
      lastHeadlineNote:
          json['lastHeadlineNote'] as String? ?? '도트 책상을 눌러 물건을 올려봐요!',
      slotTouchedAt: slotTouchedAt,
    );
  }
}
