import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../data/starter_sprites.dart';
import '../models/desk_models.dart';
import '../models/pixel_sprite.dart';
import '../services/cloud_sync_service.dart';
import '../services/widget_sync_service.dart';

enum JoinRoomResult {
  joinedCloud,
  notFound,
  joinedLocalOffline,
  invalidCode,
}

class PartnerDropAlert {
  const PartnerDropAlert({
    required this.actorName,
    required this.spriteName,
    required this.spritePixels,
    required this.note,
    required this.slotIndex,
    required this.timestamp,
  });

  final String actorName;
  final String spriteName;
  final List<int> spritePixels;
  final String note;
  final int slotIndex;
  final DateTime timestamp;
}

class DeskController extends ChangeNotifier {
  DeskController({
    WidgetSyncService? widgetSync,
    CloudSyncService? cloudSync,
  })  : _widgetSync = widgetSync ?? WidgetSyncService(),
        _cloudSync = cloudSync ?? CloudSyncService();

  static const String _prefDeskStateKey = 'dotdesk_state_v1';
  static const String _prefCustomSpritesKey = 'dotdesk_custom_sprites_v1';
  static const String _prefHapticsKey = 'dotdesk_haptics_v1';

  final WidgetSyncService _widgetSync;
  final CloudSyncService _cloudSync;
  final Uuid _uuid = const Uuid();
  final Random _random = Random();

  late DeskRoomState _state;
  List<PixelSprite> _customSprites = [];
  bool _initialized = false;
  bool _hapticsEnabled = true;
  bool _isSyncing = false;
  int? _selectedSlotIndex;
  PartnerDropAlert? _pendingAlert;

  bool get initialized => _initialized;
  DeskRoomState get state => _state;
  List<PixelSprite> get customSprites => List.unmodifiable(_customSprites);
  List<PixelSprite> get allSprites => [..._customSprites, ...kStarterSprites];
  bool get hapticsEnabled => _hapticsEnabled;
  bool get isCloudLive => _cloudSync.isAvailable;
  bool get isSyncing => _isSyncing;
  int? get selectedSlotIndex => _selectedSlotIndex;
  PartnerDropAlert? get pendingAlert => _pendingAlert;

  void dismissPendingAlert() {
    if (_pendingAlert == null) return;
    _pendingAlert = null;
    notifyListeners();
  }

  Future<void> init() async {
    if (_initialized) return;

    final prefs = await SharedPreferences.getInstance();
    _hapticsEnabled = prefs.getBool(_prefHapticsKey) ?? true;

    // Load custom sprites
    final rawSprites = prefs.getString(_prefCustomSpritesKey);
    if (rawSprites != null) {
      try {
        final list = jsonDecode(rawSprites) as List<dynamic>;
        _customSprites = list
            .whereType<Map>()
            .map((e) => PixelSprite.fromJson(Map<String, dynamic>.from(e)))
            .toList();
      } catch (e) {
        debugPrint('Failed to load custom sprites: $e');
      }
    }

    // Load or bootstrap desk state
    final rawDesk = prefs.getString(_prefDeskStateKey);
    if (rawDesk != null) {
      try {
        _state = DeskRoomState.fromJson(
          Map<String, dynamic>.from(jsonDecode(rawDesk) as Map),
        );
      } catch (e) {
        debugPrint('Failed to decode desk state, creating fresh: $e');
        _state = _createDefaultDesk();
      }
    } else {
      _state = _createDefaultDesk();
    }

    _initialized = true;
    notifyListeners();

    // Sync to native home widget & cloud
    await _widgetSync.pushDeskToHomeWidget(_state);
    await _cloudSync.initialize();
    if (_cloudSync.isAvailable && _state.isPaired) {
      await _subscribeCurrentRoom();
    }
    notifyListeners();
  }

  DeskRoomState _createDefaultDesk() {
    final now = DateTime.now();
    final deviceId = _uuid.v4();
    final roomCode = _generateRoomCode();

    final coffee = kStarterSprites[0]; // 따뜻한 커피
    final cat = kStarterSprites[4]; // 치즈 고양이
    final letter = kStarterSprites[1]; // 하트 편지

    final starterSlots = <int, DeskSlotItem>{
      0: DeskSlotItem(
        slotIndex: 0,
        sprite: coffee,
        note: '모닝 커피 놓고 갈게 ☕',
        placedById: 'partner_starter',
        placedByName: '짝꿍',
        placedAt: now.subtract(const Duration(minutes: 18)),
        reaction: '❤️',
      ),
      2: DeskSlotItem(
        slotIndex: 2,
        sprite: cat,
        note: '오늘도 화이팅 냥!',
        placedById: deviceId,
        placedByName: '나',
        placedAt: now.subtract(const Duration(minutes: 7)),
      ),
      4: DeskSlotItem(
        slotIndex: 4,
        sprite: letter,
        note: '위젯 추가하고 몰래 바꿔봐 💌',
        placedById: 'partner_starter',
        placedByName: '짝꿍',
        placedAt: now.subtract(const Duration(minutes: 2)),
      ),
    };

    final starterActivities = [
      DeskActivity(
        id: _uuid.v4(),
        actorName: '짝꿍',
        isMe: false,
        spriteName: letter.name,
        spritePixels: letter.pixels,
        actionText: '책상 5번 자리에 몰래 올려놓았어요',
        note: '위젯 추가하고 몰래 바꿔봐 💌',
        timestamp: now.subtract(const Duration(minutes: 2)),
      ),
      DeskActivity(
        id: _uuid.v4(),
        actorName: '나',
        isMe: true,
        spriteName: cat.name,
        spritePixels: cat.pixels,
        actionText: '책상 3번 자리에 올려놓았어요',
        note: '오늘도 화이팅 냥!',
        timestamp: now.subtract(const Duration(minutes: 7)),
      ),
      DeskActivity(
        id: _uuid.v4(),
        actorName: '짝꿍',
        isMe: false,
        spriteName: coffee.name,
        spritePixels: coffee.pixels,
        actionText: '책상 1번 자리에 몰래 올려놓았어요',
        note: '모닝 커피 놓고 갈게 ☕',
        timestamp: now.subtract(const Duration(minutes: 18)),
      ),
    ];

    return DeskRoomState(
      roomCode: roomCode,
      deviceId: deviceId,
      myName: '나',
      partnerName: '짝꿍',
      isPaired: false,
      themeId: DeskThemeId.warmWood,
      slots: starterSlots,
      activities: starterActivities,
      updatedAt: now,
      lastHeadlineNote: '짝꿍: 위젯 추가하고 몰래 바꿔봐 💌',
    );
  }

  String _generateRoomCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final code = List.generate(
      4,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
    return 'DOT-$code';
  }

  void selectSlot(int? slotIndex) {
    _selectedSlotIndex = slotIndex;
    _triggerSelectionHaptic();
    notifyListeners();
  }

  Future<void> placeSpriteOnSlot({
    required int slotIndex,
    required PixelSprite sprite,
    String note = '',
  }) async {
    final trimmedNote = note.trim().isNotEmpty ? note.trim() : sprite.defaultNote;
    final now = DateTime.now();

    final updatedSlots = Map<int, DeskSlotItem>.from(_state.slots);
    updatedSlots[slotIndex] = DeskSlotItem(
      slotIndex: slotIndex,
      sprite: sprite,
      note: trimmedNote,
      placedById: _state.deviceId,
      placedByName: _state.myName,
      placedAt: now,
    );
    final updatedTouched = Map<int, DateTime>.from(_state.slotTouchedAt)
      ..[slotIndex] = now;

    final activity = DeskActivity(
      id: _uuid.v4(),
      actorName: _state.myName,
      isMe: true,
      spriteName: sprite.name,
      spritePixels: sprite.pixels,
      actionText: '책상 ${slotIndex + 1}번 자리에 올려놓았어요',
      note: trimmedNote,
      timestamp: now,
    );

    final headline = trimmedNote.isNotEmpty
        ? '${_state.myName}: $trimmedNote'
        : '${_state.myName}님이 [${sprite.name}]을(를) 올려놓았어요';

    _state = _state.copyWith(
      slots: updatedSlots,
      slotTouchedAt: updatedTouched,
      activities: [activity, ..._state.activities].take(40).toList(),
      updatedAt: now,
      lastHeadlineNote: headline,
    );
    _selectedSlotIndex = slotIndex;

    _triggerImpactHaptic();
    notifyListeners();
    await _persistAndSync();
  }

  Future<void> updateSlotNote(int slotIndex, String newNote) async {
    final existing = _state.slots[slotIndex];
    if (existing == null) return;

    final trimmed = newNote.trim();
    final now = DateTime.now();
    final updatedItem = existing.copyWith(note: trimmed);
    final updatedSlots = Map<int, DeskSlotItem>.from(_state.slots)
      ..[slotIndex] = updatedItem;
    final updatedTouched = Map<int, DateTime>.from(_state.slotTouchedAt)
      ..[slotIndex] = now;

    final headline = trimmed.isNotEmpty
        ? '${_state.myName}: $trimmed'
        : _state.lastHeadlineNote;

    _state = _state.copyWith(
      slots: updatedSlots,
      slotTouchedAt: updatedTouched,
      updatedAt: now,
      lastHeadlineNote: headline,
    );

    _triggerSelectionHaptic();
    notifyListeners();
    await _persistAndSync();
  }

  Future<void> removeSlotItem(int slotIndex) async {
    final existing = _state.slots[slotIndex];
    if (existing == null) return;

    final now = DateTime.now();
    final updatedSlots = Map<int, DeskSlotItem>.from(_state.slots)
      ..remove(slotIndex);
    final updatedTouched = Map<int, DateTime>.from(_state.slotTouchedAt)
      ..[slotIndex] = now;

    final activity = DeskActivity(
      id: _uuid.v4(),
      actorName: _state.myName,
      isMe: true,
      spriteName: existing.sprite.name,
      spritePixels: existing.sprite.pixels,
      actionText: '책상 ${slotIndex + 1}번 자리를 비웠어요',
      note: '',
      timestamp: now,
    );

    _state = _state.copyWith(
      slots: updatedSlots,
      slotTouchedAt: updatedTouched,
      activities: [activity, ..._state.activities].take(40).toList(),
      updatedAt: now,
    );

    _triggerSelectionHaptic();
    notifyListeners();
    await _persistAndSync();
  }

  Future<void> swapSlots(int fromIndex, int toIndex) async {
    if (fromIndex == toIndex) return;
    final updatedSlots = Map<int, DeskSlotItem>.from(_state.slots);
    final a = updatedSlots[fromIndex];
    final b = updatedSlots[toIndex];
    if (a == null && b == null) return;

    if (a != null) {
      updatedSlots[toIndex] = a.copyWith(slotIndex: toIndex);
    } else {
      updatedSlots.remove(toIndex);
    }
    if (b != null) {
      updatedSlots[fromIndex] = b.copyWith(slotIndex: fromIndex);
    } else {
      updatedSlots.remove(fromIndex);
    }

    final now = DateTime.now();
    final updatedTouched = Map<int, DateTime>.from(_state.slotTouchedAt)
      ..[fromIndex] = now
      ..[toIndex] = now;

    _state = _state.copyWith(
      slots: updatedSlots,
      slotTouchedAt: updatedTouched,
      updatedAt: now,
    );
    _selectedSlotIndex = toIndex;
    _triggerSelectionHaptic();
    notifyListeners();
    await _persistAndSync();
  }

  Future<void> reactToSlot(int slotIndex, String emoji) async {
    final existing = _state.slots[slotIndex];
    if (existing == null) return;

    final now = DateTime.now();
    final toggleOff = existing.reaction == emoji;
    final updatedItem = existing.copyWith(
      reaction: toggleOff ? null : emoji,
      clearReaction: toggleOff,
    );
    final updatedSlots = Map<int, DeskSlotItem>.from(_state.slots)
      ..[slotIndex] = updatedItem;

    final activities = List<DeskActivity>.from(_state.activities);
    if (!toggleOff) {
      activities.insert(
        0,
        DeskActivity(
          id: _uuid.v4(),
          actorName: _state.myName,
          isMe: true,
          spriteName: existing.sprite.name,
          spritePixels: existing.sprite.pixels,
          actionText: '${existing.sprite.name}에 $emoji 반응을 남겼어요',
          note: existing.note,
          timestamp: now,
        ),
      );
    }

    final updatedTouched = Map<int, DateTime>.from(_state.slotTouchedAt)
      ..[slotIndex] = now;

    _state = _state.copyWith(
      slots: updatedSlots,
      slotTouchedAt: updatedTouched,
      activities: activities.take(40).toList(),
      updatedAt: now,
    );

    _triggerSelectionHaptic();
    notifyListeners();
    await _persistAndSync();
  }

  Future<void> changeTheme(DeskThemeId themeId) async {
    if (_state.themeId == themeId) return;
    _state = _state.copyWith(
      themeId: themeId,
      updatedAt: DateTime.now(),
    );
    _triggerSelectionHaptic();
    notifyListeners();
    await _persistAndSync();
  }

  Future<PixelSprite> saveCustomSprite({
    String? existingId,
    required String name,
    required List<int> pixels,
    required String defaultNote,
  }) async {
    final cleanName = name.trim().isEmpty ? '나만의 도트' : name.trim();
    final cleanNote = defaultNote.trim();
    final sprite = PixelSprite(
      id: existingId ?? 'custom_${_uuid.v4()}',
      name: cleanName,
      pixels: List<int>.from(pixels),
      category: SpriteCategory.custom,
      isBuiltIn: false,
      defaultNote: cleanNote,
      createdAt: DateTime.now(),
    );

    final idx = _customSprites.indexWhere((s) => s.id == sprite.id);
    if (idx >= 0) {
      _customSprites[idx] = sprite;
    } else {
      _customSprites.insert(0, sprite);
    }

    await _saveCustomSprites();
    _triggerImpactHaptic();
    notifyListeners();
    return sprite;
  }

  Future<void> deleteCustomSprite(String spriteId) async {
    _customSprites.removeWhere((s) => s.id == spriteId);
    await _saveCustomSprites();
    notifyListeners();
  }

  /// Saves a desk sprite (e.g., drawn by the partner) into the user's own catalog.
  /// Returns true if newly saved, or false if an identical sprite already exists.
  Future<bool> saveSpriteToMyCatalog(PixelSprite sprite) async {
    final alreadyExists = _customSprites.any(
      (existing) =>
          existing.name == sprite.name &&
          listEquals(existing.pixels, sprite.pixels),
    );
    if (alreadyExists) return false;

    final copy = PixelSprite(
      id: 'saved_${_uuid.v4()}',
      name: sprite.name,
      pixels: List<int>.from(sprite.pixels),
      category: SpriteCategory.custom,
      isBuiltIn: false,
      defaultNote: sprite.defaultNote,
      createdAt: DateTime.now(),
    );
    _customSprites.insert(0, copy);
    await _saveCustomSprites();
    _triggerImpactHaptic();
    notifyListeners();
    return true;
  }

  Future<void> updateProfile({
    required String myName,
    required String partnerName,
  }) async {
    _state = _state.copyWith(
      myName: myName.trim().isEmpty ? '나' : myName.trim(),
      partnerName: partnerName.trim().isEmpty ? '짝꿍' : partnerName.trim(),
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    await _persistAndSync();
  }

  /// Ensures the current desk room is published to Supabase so a partner
  /// entering the displayed invite code can always find and join it.
  Future<void> publishCurrentRoomIfNeeded() async {
    if (!_cloudSync.isAvailable) return;
    if (!_state.isPaired) {
      _state = _state.copyWith(
        isPaired: true,
        updatedAt: DateTime.now(),
      );
      notifyListeners();
    }
    await _persistAndSync();
    await _subscribeCurrentRoom();
  }

  /// Creates a fresh pairable room code and publishes it to cloud if configured.
  Future<String> createNewPairRoom() async {
    _isSyncing = true;
    notifyListeners();

    final newCode = _generateRoomCode();
    _state = _state.copyWith(
      roomCode: newCode,
      isPaired: true,
      updatedAt: DateTime.now(),
    );

    await _persistAndSync();
    await _subscribeCurrentRoom();

    _isSyncing = false;
    notifyListeners();
    return newCode;
  }

  /// Joins an existing room by code. Validates code existence when cloud is live
  /// so typos never silently drop the user into an isolated empty room.
  Future<JoinRoomResult> joinRoomByCode(String rawCode) async {
    final normalized = rawCode.trim().toUpperCase();
    final stripped = normalized.startsWith('DOT-')
        ? normalized.substring(4)
        : normalized;
    if (stripped.length < 4) return JoinRoomResult.invalidCode;

    final formatted = 'DOT-$stripped';

    _isSyncing = true;
    notifyListeners();

    if (_cloudSync.isAvailable) {
      final remote = await _cloudSync.fetchRoomState(formatted);
      if (remote == null) {
        _isSyncing = false;
        notifyListeners();
        return JoinRoomResult.notFound;
      }
      _state = remote.copyWith(
        roomCode: formatted,
        deviceId: _state.deviceId,
        myName: _state.myName,
        partnerName: remote.myName == _state.myName
            ? _state.partnerName
            : remote.myName,
        isPaired: true,
      );
      await _persistLocal();
      await _widgetSync.pushDeskToHomeWidget(_state);
      await _subscribeCurrentRoom();

      _isSyncing = false;
      notifyListeners();
      return JoinRoomResult.joinedCloud;
    }

    _state = _state.copyWith(
      roomCode: formatted,
      isPaired: true,
      updatedAt: DateTime.now(),
    );
    await _persistAndSync();

    _isSyncing = false;
    notifyListeners();
    return JoinRoomResult.joinedLocalOffline;
  }

  Future<void> reportAndRemoveSlot(int slotIndex, {required String reason}) async {
    final existing = _state.slots[slotIndex];
    if (existing == null) return;

    final now = DateTime.now();
    final updatedSlots = Map<int, DeskSlotItem>.from(_state.slots)
      ..remove(slotIndex);

    final activity = DeskActivity(
      id: _uuid.v4(),
      actorName: _state.myName,
      isMe: true,
      spriteName: existing.sprite.name,
      spritePixels: existing.sprite.pixels,
      actionText: '부적절한 항목을 신고하고 숨겼어요 ($reason)',
      note: '',
      timestamp: now,
    );

    final updatedTouched = Map<int, DateTime>.from(_state.slotTouchedAt)
      ..[slotIndex] = now;

    _state = _state.copyWith(
      slots: updatedSlots,
      slotTouchedAt: updatedTouched,
      activities: [activity, ..._state.activities].take(40).toList(),
      updatedAt: now,
      lastHeadlineNote: '신고된 도트를 책상에서 숨겼어요.',
    );
    _selectedSlotIndex = null;
    _pendingAlert = null;
    _triggerImpactHaptic();
    notifyListeners();
    await _persistAndSync();
  }

  Future<void> blockPartnerAndDisconnect() async {
    await _cloudSync.unsubscribe();
    final mySlots = <int, DeskSlotItem>{};
    _state.slots.forEach((key, value) {
      if (value.placedById == _state.deviceId) {
        mySlots[key] = value;
      }
    });
    _state = _state.copyWith(
      roomCode: _generateRoomCode(),
      partnerName: '짝꿍',
      isPaired: false,
      slots: mySlots,
      updatedAt: DateTime.now(),
      lastHeadlineNote: '상대방을 차단하고 새 책상으로 이동했어요.',
    );
    _selectedSlotIndex = null;
    _pendingAlert = null;
    _triggerImpactHaptic();
    notifyListeners();
    await _persistLocal();
    await _widgetSync.pushDeskToHomeWidget(_state);
  }

  Future<void> leavePairRoom() async {
    await _cloudSync.unsubscribe();
    _state = _state.copyWith(
      roomCode: _generateRoomCode(),
      isPaired: false,
      updatedAt: DateTime.now(),
    );
    notifyListeners();
    await _persistLocal();
    await _widgetSync.pushDeskToHomeWidget(_state);
  }

  /// Lets users or store reviewers test receiving a surprise pixel drop from
  /// their partner even before connecting a second phone.
  Future<void> simulatePartnerDrop() async {
    final surprisePool = [
      (kStarterSprites[3], '답장 늦으면 먹구름 띄운다 ⚡'),
      (kStarterSprites[7], '집 갈 때 붕어빵 사갈까? 🐟'),
      (kStarterSprites[13], '까꿍! 몰래 책상 구경 왔어 👻'),
      (kStarterSprites[6], '당 떨어질 시간! 케이크 놓고 감 🍰'),
      (kStarterSprites[2], '오늘 면접·발표 행운 빌어줄게 🍀'),
      (kStarterSprites[8], '10분 안에 전화 안 하면 펑! 💣'),
    ];
    final pick = surprisePool[_random.nextInt(surprisePool.length)];
    final sprite = pick.$1;
    final note = pick.$2;

    // Prefer an empty slot, otherwise replace a random slot
    final emptySlots = List.generate(kDeskSlotCount, (i) => i)
        .where((i) => !_state.slots.containsKey(i))
        .toList();
    final targetSlot = emptySlots.isNotEmpty
        ? emptySlots[_random.nextInt(emptySlots.length)]
        : _random.nextInt(kDeskSlotCount);

    final now = DateTime.now();
    final updatedSlots = Map<int, DeskSlotItem>.from(_state.slots);
    updatedSlots[targetSlot] = DeskSlotItem(
      slotIndex: targetSlot,
      sprite: sprite,
      note: note,
      placedById: 'partner_demo',
      placedByName: _state.partnerName,
      placedAt: now,
    );

    final activity = DeskActivity(
      id: _uuid.v4(),
      actorName: _state.partnerName,
      isMe: false,
      spriteName: sprite.name,
      spritePixels: sprite.pixels,
      actionText: '책상 ${targetSlot + 1}번 자리에 몰래 올려놓았어요',
      note: note,
      timestamp: now,
    );

    final updatedTouched = Map<int, DateTime>.from(_state.slotTouchedAt)
      ..[targetSlot] = now;

    _state = _state.copyWith(
      slots: updatedSlots,
      slotTouchedAt: updatedTouched,
      activities: [activity, ..._state.activities].take(40).toList(),
      updatedAt: now,
      lastHeadlineNote: '${_state.partnerName}: $note',
    );
    _selectedSlotIndex = targetSlot;
    _pendingAlert = PartnerDropAlert(
      actorName: _state.partnerName,
      spriteName: sprite.name,
      spritePixels: sprite.pixels,
      note: note,
      slotIndex: targetSlot,
      timestamp: now,
    );

    _triggerImpactHaptic();
    SystemSound.play(SystemSoundType.alert);
    notifyListeners();
    await _persistAndSync();
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    _hapticsEnabled = enabled;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_prefHapticsKey, enabled);
    notifyListeners();
  }

  Future<void> resetDesk() async {
    await _cloudSync.unsubscribe();
    _state = _createDefaultDesk();
    _selectedSlotIndex = null;
    notifyListeners();
    await _persistLocal();
    await _widgetSync.pushDeskToHomeWidget(_state);
  }

  Future<bool> forceRefreshWidget() {
    return _widgetSync.pushDeskToHomeWidget(_state);
  }

  /// Pulls the latest shared room state from Supabase when returning to the app
  /// from background or tapping the Home Screen Widget.
  Future<void> syncFromCloudIfPaired() async {
    if (!_initialized || !_cloudSync.isAvailable || !_state.isPaired) return;
    final remote = await _cloudSync.fetchRoomState(_state.roomCode);
    if (remote == null) return;
    if (remote.updatedAt.isAfter(_state.updatedAt)) {
      await applyRemoteState(remote);
    }
    await _subscribeCurrentRoom();
  }

  @visibleForTesting
  Future<void> applyRemoteState(DeskRoomState remoteState) async {
    final prevState = _state;
    final resolvedPartnerName =
        (prevState.partnerName == '짝꿍' &&
                remoteState.myName.isNotEmpty &&
                remoteState.myName != prevState.myName)
            ? remoteState.myName
            : prevState.partnerName;

    // Conflict-free per-slot merge using slotTouchedAt timestamps so concurrent
    // edits on different slots never overwrite each other.
    final mergedSlots = <int, DeskSlotItem>{};
    final mergedTouched = <int, DateTime>{};
    bool localHadNewerSlot = false;
    int? detectedPartnerSlot;
    DateTime? detectedPartnerSlotTime;

    for (var i = 0; i < kDeskSlotCount; i++) {
      final localSlot = prevState.slots[i];
      final remoteSlot = remoteState.slots[i];
      final localTime = prevState.touchedAtForSlot(i);
      final remoteTime = remoteState.touchedAtForSlot(i);

      final keepLocal = localTime != null &&
          (remoteTime == null || localTime.isAfter(remoteTime)) &&
          prevState.slotTouchedAt.containsKey(i);

      if (keepLocal) {
        if (localSlot != null) mergedSlots[i] = localSlot;
        mergedTouched[i] = localTime;
        localHadNewerSlot = true;
      } else {
        if (remoteSlot != null) {
          mergedSlots[i] = remoteSlot;
          final changedFromLocal = localSlot == null ||
              localSlot.sprite.id != remoteSlot.sprite.id ||
              localSlot.note != remoteSlot.note ||
              localSlot.reaction != remoteSlot.reaction ||
              remoteSlot.placedAt.isAfter(localSlot.placedAt);
          if (changedFromLocal && remoteSlot.placedById != prevState.deviceId) {
            if (detectedPartnerSlotTime == null ||
                remoteSlot.placedAt.isAfter(detectedPartnerSlotTime)) {
              detectedPartnerSlot = i;
              detectedPartnerSlotTime = remoteSlot.placedAt;
            }
          }
        }
        if (remoteTime != null) {
          mergedTouched[i] = remoteTime;
        }
      }
    }

    // Merge activities by id (newest first) without losing either partner's log.
    final activityMap = <String, DeskActivity>{};
    for (final a in prevState.activities) {
      activityMap[a.id] = a;
    }
    for (final a in remoteState.activities) {
      activityMap.putIfAbsent(
        a.id,
        () => DeskActivity(
          id: a.id,
          actorName: a.actorName,
          isMe: a.actorName == prevState.myName &&
              remoteState.deviceId == prevState.deviceId,
          spriteName: a.spriteName,
          spritePixels: a.spritePixels,
          actionText: a.actionText,
          note: a.note,
          timestamp: a.timestamp,
        ),
      );
    }
    final mergedActivities = activityMap.values.toList()
      ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    final cappedActivities = mergedActivities.take(40).toList();

    final mergedUpdatedAt = remoteState.updatedAt.isAfter(prevState.updatedAt)
        ? remoteState.updatedAt
        : DateTime.now();

    _state = remoteState.copyWith(
      deviceId: prevState.deviceId,
      myName: prevState.myName,
      partnerName: resolvedPartnerName,
      slots: mergedSlots,
      slotTouchedAt: mergedTouched,
      activities: cappedActivities,
      updatedAt: mergedUpdatedAt,
      isPaired: true,
    );

    if (cappedActivities.isNotEmpty && !cappedActivities.first.isMe) {
      final latest = cappedActivities.first;
      int targetSlot = detectedPartnerSlot ??
          _extractSlotIndexFromAction(latest.actionText) ??
          (mergedSlots.keys.isNotEmpty ? mergedSlots.keys.first : 0);
      if (targetSlot < 0 || targetSlot >= kDeskSlotCount) {
        targetSlot = 0;
      }
      _pendingAlert = PartnerDropAlert(
        actorName: resolvedPartnerName,
        spriteName: latest.spriteName,
        spritePixels: latest.spritePixels,
        note: latest.note,
        slotIndex: targetSlot,
        timestamp: latest.timestamp,
      );
    }

    _triggerImpactHaptic();
    SystemSound.play(SystemSoundType.alert);
    notifyListeners();
    await _persistLocal();
    await _widgetSync.pushDeskToHomeWidget(_state);
    if (localHadNewerSlot && _cloudSync.isAvailable && _state.isPaired) {
      await _cloudSync.pushRoomState(_state);
    }
  }

  int? _extractSlotIndexFromAction(String actionText) {
    final match = RegExp(r'책상\s*(\d+)번\s*자리').firstMatch(actionText);
    if (match == null) return null;
    final parsed = int.tryParse(match.group(1) ?? '');
    if (parsed == null || parsed < 1 || parsed > kDeskSlotCount) return null;
    return parsed - 1;
  }

  Future<void> _subscribeCurrentRoom() async {
    if (!_cloudSync.isAvailable) return;
    await _cloudSync.subscribeRoom(
      roomCode: _state.roomCode,
      localDeviceId: _state.deviceId,
      onRemoteUpdate: applyRemoteState,
    );
  }

  Future<void> _persistAndSync() async {
    await _persistLocal();
    await _widgetSync.pushDeskToHomeWidget(_state);
    if (_cloudSync.isAvailable && _state.isPaired) {
      await _cloudSync.pushRoomState(_state);
    }
  }

  Future<void> _persistLocal() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefDeskStateKey, jsonEncode(_state.toJson()));
  }

  Future<void> _saveCustomSprites() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefCustomSpritesKey,
      jsonEncode(_customSprites.map((s) => s.toJson()).toList()),
    );
  }

  void _triggerImpactHaptic() {
    if (_hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
  }

  void _triggerSelectionHaptic() {
    if (_hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  @override
  void dispose() {
    _cloudSync.unsubscribe();
    super.dispose();
  }
}
