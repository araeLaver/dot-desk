import 'package:dot_desk/data/starter_sprites.dart';
import 'package:dot_desk/main.dart';
import 'package:dot_desk/models/desk_models.dart';
import 'package:dot_desk/models/pixel_sprite.dart';
import 'package:dot_desk/services/cloud_sync_service.dart';
import 'package:dot_desk/services/widget_sync_service.dart';
import 'package:dot_desk/state/desk_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeWidgetSyncService extends WidgetSyncService {
  DeskRoomState? lastPushedState;
  int pushCount = 0;

  @override
  Future<void> initialize() async {}

  @override
  Future<bool> pushDeskToHomeWidget(DeskRoomState state) async {
    lastPushedState = state;
    pushCount++;
    return true;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Starter sprites & models', () {
    test('all 24 built-in starter sprites are valid 16x16 grids', () {
      expect(kStarterSprites.length, 24);
      for (final sprite in kStarterSprites) {
        expect(sprite.pixels.length, kSpritePixelCount);
        expect(sprite.isEmpty, isFalse, reason: '${sprite.name} should not be empty');
        final hex = sprite.toHexPixels();
        expect(hex.length, kSpritePixelCount);
        for (final cell in hex) {
          expect(
            cell.isEmpty || RegExp(r'^#[0-9A-F]{6}$').hasMatch(cell),
            isTrue,
            reason: 'Invalid hex pixel "$cell" in ${sprite.name}',
          );
        }
      }
    });

    test('DeskRoomState serializes cleanly for local persistence & native widgets', () async {
      final fakeWidget = _FakeWidgetSyncService();
      final controller = DeskController(
        widgetSync: fakeWidget,
        cloudSync: CloudSyncService(),
      );
      await controller.init();

      final restored = DeskRoomState.fromJson(controller.state.toJson());
      expect(restored.roomCode, controller.state.roomCode);
      expect(restored.slots.length, controller.state.slots.length);
      expect(restored.themeId, controller.state.themeId);

      final widgetPayload = controller.state.toWidgetPayloadJson();
      expect(widgetPayload['version'], 1);
      expect(widgetPayload['deskTitle'], isA<String>());
      expect(widgetPayload['headlineNote'], isA<String>());
      expect(widgetPayload['theme'], isA<Map<String, String>>());
      expect((widgetPayload['slots'] as List).length, controller.state.slots.length);
    });
  });

  group('DeskController behavior', () {
    test('places, reacts, swaps, removes items and pushes to home widget', () async {
      final fakeWidget = _FakeWidgetSyncService();
      final controller = DeskController(
        widgetSync: fakeWidget,
        cloudSync: CloudSyncService(),
      );
      await controller.init();

      final initialPushes = fakeWidget.pushCount;
      expect(initialPushes, greaterThanOrEqualTo(1));

      // Place item on slot 1
      await controller.placeSpriteOnSlot(
        slotIndex: 1,
        sprite: kStarterSprites[3], // 번개 먹구름
        note: '오늘 살짝 삐짐 ⚡',
      );
      expect(controller.state.slots[1]?.sprite.id, 'builtin_storm');
      expect(controller.state.slots[1]?.note, '오늘 살짝 삐짐 ⚡');
      expect(fakeWidget.pushCount, initialPushes + 1);

      // Update inline note
      await controller.updateSlotNote(1, '화 풀렸어 ☀️');
      expect(controller.state.slots[1]?.note, '화 풀렸어 ☀️');
      expect(controller.state.lastHeadlineNote, contains('화 풀렸어'));

      // React & toggle off
      await controller.reactToSlot(1, '❤️');
      expect(controller.state.slots[1]?.reaction, '❤️');
      await controller.reactToSlot(1, '❤️');
      expect(controller.state.slots[1]?.reaction, isNull);

      // Swap slot 1 -> slot 5
      await controller.swapSlots(1, 5);
      expect(controller.state.slots[5]?.sprite.id, 'builtin_storm');
      expect(controller.state.slots[1], isNull);

      // Remove slot 5
      await controller.removeSlotItem(5);
      expect(controller.state.slots[5], isNull);

      // Save & delete custom sprite
      final customPixels = List<int>.filled(kSpritePixelCount, 0);
      customPixels[0] = 0xFFFF0000;
      final saved = await controller.saveCustomSprite(
        name: '테스트 도트',
        pixels: customPixels,
        defaultNote: '안녕!',
      );
      expect(controller.customSprites.any((s) => s.id == saved.id), isTrue);
      await controller.deleteCustomSprite(saved.id);
      expect(controller.customSprites.any((s) => s.id == saved.id), isFalse);

      // Change theme (including new v1.0.2 themes) & simulate partner surprise drop
      await controller.changeTheme(DeskThemeId.cherryBlossom);
      expect(controller.state.themeId, DeskThemeId.cherryBlossom);
      await controller.changeTheme(DeskThemeId.retroGameboy);
      expect(controller.state.themeId, DeskThemeId.retroGameboy);
      await controller.changeTheme(DeskThemeId.midnightNeon);
      expect(controller.state.themeId, DeskThemeId.midnightNeon);

      final beforeCount = controller.state.activities.length;
      await controller.simulatePartnerDrop();
      expect(controller.state.activities.length, beforeCount + 1);
      expect(controller.pendingAlert, isNotNull);
      controller.dismissPendingAlert();
      expect(controller.pendingAlert, isNull);

      // Report & hide slot, then block partner
      final occupiedSlot = controller.state.slots.keys.first;
      await controller.reportAndRemoveSlot(occupiedSlot, reason: '테스트');
      expect(controller.state.slots[occupiedSlot], isNull);

      await controller.createNewPairRoom();
      expect(controller.state.isPaired, isTrue);
      await controller.blockPartnerAndDisconnect();
      expect(controller.state.isPaired, isFalse);
    });
  });

  group('DotDesk UI widget tests', () {
    testWidgets('renders DotDesk home, switches tabs, and opens 16x16 studio', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final fakeWidget = _FakeWidgetSyncService();
      final controller = DeskController(
        widgetSync: fakeWidget,
        cloudSync: CloudSyncService(),
      );

      await tester.pumpWidget(DotDeskApp(controller: controller));
      await tester.pumpAndSettle();

      // Main desk title & starter items visible
      expect(find.text('도트책상'), findsOneWidget);
      expect(find.text('따뜻한 커피'), findsOneWidget);

      // Open Share Card sheet from AppBar
      await tester.tap(find.byTooltip('책상 카드 공유'));
      await tester.pumpAndSettle();
      expect(find.text('도트책상 카드 공유'), findsOneWidget);
      expect(find.text('인스타·카톡으로 카드 이미지 공유'), findsOneWidget);
      Navigator.of(tester.element(find.text('도트책상 카드 공유'))).pop();
      await tester.pumpAndSettle();

      // Switch to Catalog tab
      await tester.tap(find.text('도트 도감'));
      await tester.pumpAndSettle();
      expect(find.text('전체 (24)'), findsOneWidget);
      expect(find.text('붕어빵'), findsOneWidget);

      // Switch to Activity tab
      await tester.tap(find.text('기록'));
      await tester.pumpAndSettle();
      expect(find.textContaining('올려놓았어요'), findsWidgets);

      // Back to Desk tab & open 16x16 Pixel Studio
      await tester.tap(find.text('책상'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('16×16 그리기'));
      await tester.pumpAndSettle();

      expect(find.text('도트 스튜디오'), findsOneWidget);
      expect(find.byKey(const ValueKey('pixel_studio_canvas')), findsOneWidget);
    });
  });
}
