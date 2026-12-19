import 'package:flutter/material.dart';
import '../models/desk_models.dart';
import '../models/pixel_sprite.dart';
import '../state/desk_controller.dart';
import '../widgets/desk_scene_card.dart';
import '../widgets/desk_share_card_sheet.dart';
import '../widgets/pixel_sprite_view.dart';
import '../widgets/widget_preview_sheet.dart';
import 'pairing_and_settings_sheets.dart';
import 'pixel_studio_screen.dart';

class DeskHomeScreen extends StatefulWidget {
  const DeskHomeScreen({super.key, required this.controller});

  final DeskController controller;

  @override
  State<DeskHomeScreen> createState() => _DeskHomeScreenState();
}

class _DeskHomeScreenState extends State<DeskHomeScreen>
    with WidgetsBindingObserver {
  int _tabIndex = 0;
  SpriteCategory? _selectedCategory;

  DeskController get _ctrl => widget.controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _ctrl.syncFromCloudIfPaired();
    }
  }

  Future<void> _openStudio({
    PixelSprite? initialSprite,
    int? targetSlotIndex,
  }) async {
    final result = await Navigator.of(context).push<StudioResult>(
      MaterialPageRoute(
        builder: (_) => PixelStudioScreen(
          initialSprite: initialSprite,
          targetSlotIndex: targetSlotIndex,
        ),
      ),
    );
    if (result == null) return;

    final saved = await _ctrl.saveCustomSprite(
      existingId: result.existingSpriteId,
      name: result.name,
      pixels: result.pixels,
      defaultNote: result.note,
    );

    if (result.placeImmediately) {
      final slot = targetSlotIndex ?? _findBestTargetSlot();
      await _ctrl.placeSpriteOnSlot(
        slotIndex: slot,
        sprite: saved,
        note: result.note,
      );
      if (!mounted) return;
      setState(() => _tabIndex = 0);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('[${saved.name}]을(를) 책상 ${slot + 1}번 자리에 올렸어요!'),
        ),
      );
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('[${saved.name}]을(를) 도감에 저장했어요!')),
      );
    }
  }

  int _findBestTargetSlot() {
    if (_ctrl.selectedSlotIndex != null) return _ctrl.selectedSlotIndex!;
    for (var i = 0; i < kDeskSlotCount; i++) {
      if (!_ctrl.state.slots.containsKey(i)) return i;
    }
    return 0;
  }

  Future<void> _openPlacePickerForSlot(int slotIndex) async {
    final picked = await showModalBottomSheet<(PixelSprite, String)?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFF8EE),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => _SlotPickerSheet(
        slotIndex: slotIndex,
        sprites: _ctrl.allSprites,
        onCreateNew: () {
          Navigator.of(ctx).pop();
          _openStudio(targetSlotIndex: slotIndex);
        },
      ),
    );

    if (picked == null) return;
    await _ctrl.placeSpriteOnSlot(
      slotIndex: slotIndex,
      sprite: picked.$1,
      note: picked.$2,
    );
  }

  Future<void> _openPlaceDialogForSprite(PixelSprite sprite) async {
    final noteCtrl = TextEditingController(text: sprite.defaultNote);
    int chosenSlot = _findBestTargetSlot();

    final confirmed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFF8EE),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              24 + MediaQuery.of(ctx).viewInsets.bottom,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    PixelCardFrame(
                      padding: const EdgeInsets.all(6),
                      radius: 12,
                      shadowOffset: 2,
                      child: PixelSpriteView(
                        pixels: sprite.pixels,
                        size: 48,
                        showDropShadow: true,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sprite.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Text(
                            '어느 자리에 몰래 올려둘까요?',
                            style: TextStyle(fontSize: 12.5),
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () {
                        Navigator.of(ctx).pop(false);
                        _openStudio(
                          initialSprite: sprite,
                          targetSlotIndex: chosenSlot,
                        );
                      },
                      icon: const Icon(Icons.auto_fix_high_rounded, size: 16),
                      label: const Text('꾸미기'),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: List.generate(kDeskSlotCount, (i) {
                    final occupied = _ctrl.state.slots[i];
                    return ChoiceChip(
                      label: Text(
                        occupied == null ? '${i + 1}번 (비어있음)' : '${i + 1}번 (교체)',
                      ),
                      selected: chosenSlot == i,
                      onSelected: (_) => setModalState(() => chosenSlot = i),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: noteCtrl,
                  maxLength: 28,
                  decoration: const InputDecoration(
                    labelText: '함께 남길 한 줄 쪽지',
                    hintText: '예: 몰래 두고 갈게!',
                    counterText: '',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () => Navigator.of(ctx).pop(true),
                    icon: const Icon(Icons.send_rounded),
                    label: Text('책상 ${chosenSlot + 1}번 자리에 올리기'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    final noteText = noteCtrl.text;
    noteCtrl.dispose();

    if (confirmed == true) {
      await _ctrl.placeSpriteOnSlot(
        slotIndex: chosenSlot,
        sprite: sprite,
        note: noteText,
      );
      if (!mounted) return;
      setState(() => _tabIndex = 0);
    }
  }

  void _openWidgetPreview() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFF8EE),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => WidgetPreviewSheet(
        state: _ctrl.state,
        onRefreshWidget: _ctrl.forceRefreshWidget,
      ),
    );
  }

  void _openShareCardSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFF8EE),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => DeskShareCardSheet(state: _ctrl.state),
    );
  }

  void _openPairingSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFF8EE),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PairingSheet(controller: _ctrl),
    );
  }

  void _openSettingsSheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFFFFF8EE),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => SettingsSheet(controller: _ctrl),
    );
  }

  Future<void> _openEditNoteDialog(DeskSlotItem item) async {
    final ctrl = TextEditingController(text: item.note);
    final updated = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('[${item.sprite.name}] 쪽지 수정'),
        content: TextField(
          controller: ctrl,
          maxLength: 28,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: '상대방 홈 위젯에 띄울 한 줄 쪽지',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
            child: const Text('저장'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (updated != null) {
      await _ctrl.updateSlotNote(item.slotIndex, updated);
    }
  }

  Future<void> _openReportOrBlockDialog(DeskSlotItem item) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: const Color(0xFFFFF8EE),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '[${item.sprite.name}] 신고 및 차단',
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '불쾌하거나 부적절한 도트·쪽지는 즉시 숨기거나 상대방을 차단해 연결을 끊을 수 있습니다.',
                style: TextStyle(fontSize: 12.5, color: Colors.brown.shade700),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.flag_outlined,
                  color: Colors.orange,
                ),
                title: const Text(
                  '부적절한 도트/쪽지 신고 후 즉시 숨기기',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                onTap: () => Navigator.of(ctx).pop('report'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(
                  Icons.block_rounded,
                  color: Colors.redAccent,
                ),
                title: const Text(
                  '상대방 차단 및 공유 책상 연결 끊기',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: Colors.redAccent,
                  ),
                ),
                onTap: () => Navigator.of(ctx).pop('block'),
              ),
            ],
          ),
        ),
      ),
    );

    if (action == null) return;
    if (action == 'report') {
      await _ctrl.reportAndRemoveSlot(item.slotIndex, reason: '부적절한 콘텐츠');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('신고가 접수되어 해당 도트를 즉시 숨겼어요.')),
      );
    } else if (action == 'block') {
      await _ctrl.blockPartnerAndDisconnect();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('상대방을 차단하고 새 비공개 책상으로 전환했어요.')),
      );
    }
  }

  void _showSlotSwapMenu(int fromSlot) {
    if (_ctrl.state.slots[fromSlot] == null) {
      _openPlacePickerForSlot(fromSlot);
      return;
    }
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFF8EE),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${fromSlot + 1}번 자리 물건 이동하기',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(kDeskSlotCount, (toIdx) {
                  if (toIdx == fromSlot) return const SizedBox.shrink();
                  return ActionChip(
                    label: Text('${toIdx + 1}번 자리로 이동'),
                    onPressed: () {
                      Navigator.of(ctx).pop();
                      _ctrl.swapSlots(fromSlot, toIdx);
                    },
                  );
                }),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, _) {
        final state = _ctrl.state;
        return Scaffold(
          backgroundColor: const Color(0xFFFFF7EB),
          appBar: AppBar(
            backgroundColor: const Color(0xFFFFF7EB),
            elevation: 0,
            titleSpacing: 16,
            title: Row(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE06D53),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: const Color(0xFF3E2723),
                      width: 1.8,
                    ),
                  ),
                  child: const Icon(
                    Icons.grid_view_rounded,
                    color: Colors.white,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 7),
                const Flexible(
                  child: Text(
                    '도트책상',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 18,
                      color: Color(0xFF3E2723),
                    ),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton.icon(
                onPressed: _openPairingSheet,
                style: TextButton.styleFrom(
                  backgroundColor: state.isPaired
                      ? const Color(0xFFFFE4EC)
                      : const Color(0xFFFFEDD5),
                  foregroundColor: const Color(0xFF3E2723),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(99),
                    side: const BorderSide(
                      color: Color(0xFF3E2723),
                      width: 1.4,
                    ),
                  ),
                ),
                icon: Icon(
                  state.isPaired ? Icons.favorite_rounded : Icons.link_rounded,
                  size: 15,
                  color: state.isPaired
                      ? const Color(0xFFE63946)
                      : const Color(0xFFE06D53),
                ),
                label: Text(
                  state.roomCode,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              IconButton(
                tooltip: '책상 카드 공유',
                visualDensity: VisualDensity.compact,
                onPressed: _openShareCardSheet,
                icon: const Icon(Icons.ios_share_rounded, size: 21),
              ),
              IconButton(
                tooltip: '위젯 미리보기',
                visualDensity: VisualDensity.compact,
                onPressed: _openWidgetPreview,
                icon: const Icon(Icons.widgets_rounded, size: 21),
              ),
              IconButton(
                tooltip: '설정',
                visualDensity: VisualDensity.compact,
                onPressed: _openSettingsSheet,
                icon: const Icon(Icons.tune_rounded, size: 21),
              ),
            ],
          ),
          body: IndexedStack(
            index: _tabIndex,
            children: [
              _buildDeskTab(state),
              _buildCatalogTab(),
              _buildActivityTab(state),
            ],
          ),
          floatingActionButton: _tabIndex == 2
              ? null
              : FloatingActionButton.extended(
                  onPressed: () => _openStudio(),
                  backgroundColor: const Color(0xFF3E2723),
                  foregroundColor: const Color(0xFFFFF7EB),
                  icon: const Icon(Icons.brush_rounded),
                  label: const Text(
                    '16×16 그리기',
                    style: TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tabIndex,
            backgroundColor: const Color(0xFFFFFDF8),
            indicatorColor: const Color(0xFFFFE2C2),
            onDestinationSelected: (i) => setState(() => _tabIndex = i),
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.desk_outlined),
                selectedIcon: Icon(Icons.desk_rounded),
                label: '책상',
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_mosaic_outlined),
                selectedIcon: Icon(Icons.auto_awesome_mosaic_rounded),
                label: '도트 도감',
              ),
              NavigationDestination(
                icon: Icon(Icons.history_rounded),
                selectedIcon: Icon(Icons.history_rounded),
                label: '기록',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDeskTab(DeskRoomState state) {
    final selectedIdx = _ctrl.selectedSlotIndex;
    final selectedItem = selectedIdx != null ? state.slots[selectedIdx] : null;
    final alert = _ctrl.pendingAlert;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (alert != null) ...[
            GestureDetector(
              onTap: () {
                _ctrl.selectSlot(alert.slotIndex);
                _ctrl.dismissPendingAlert();
              },
              child: PixelCardFrame(
                backgroundColor: const Color(0xFFFFF0E0),
                borderColor: const Color(0xFFE06D53),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                radius: 16,
                shadowOffset: 3,
                child: Row(
                  children: [
                    PixelSpriteView(pixels: alert.spritePixels, size: 38),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${alert.actorName}님이 [${alert.spriteName}]을(를) 몰래 놓고 갔어요!',
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF3E2723),
                            ),
                          ),
                          if (alert.note.isNotEmpty)
                            Text(
                              '"${alert.note}"',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: Colors.brown.shade700,
                              ),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: _ctrl.dismissPendingAlert,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          DeskSceneCard(
            state: state,
            selectedSlotIndex: selectedIdx,
            onSlotTap: (slotIndex) {
              if (state.slots[slotIndex] == null) {
                _openPlacePickerForSlot(slotIndex);
              } else {
                _ctrl.selectSlot(
                  selectedIdx == slotIndex ? null : slotIndex,
                );
              }
            },
            onSlotLongPress: _showSlotSwapMenu,
          ),
          const SizedBox(height: 14),

          // Selected slot inspector or quick hint
          if (selectedItem != null)
            _SelectedSlotInspector(
              item: selectedItem,
              onReact: (emoji) => _ctrl.reactToSlot(selectedItem.slotIndex, emoji),
              onEditNote: () => _openEditNoteDialog(selectedItem),
              onReplace: () => _openPlacePickerForSlot(selectedItem.slotIndex),
              onMove: () => _showSlotSwapMenu(selectedItem.slotIndex),
              onRemove: () => _ctrl.removeSlotItem(selectedItem.slotIndex),
              onReportOrBlock: () => _openReportOrBlockDialog(selectedItem),
              onSaveToCatalog: () async {
                final messenger = ScaffoldMessenger.of(context);
                final saved = await _ctrl.saveSpriteToMyCatalog(selectedItem.sprite);
                if (!mounted) return;
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      saved
                          ? '[${selectedItem.sprite.name}] 도트를 내 도감에 저장했어요!'
                          : '[${selectedItem.sprite.name}]은(는) 이미 내 도감에 있어요.',
                    ),
                  ),
                );
              },
            )
          else
            PixelCardFrame(
              backgroundColor: const Color(0xFFFFFDF8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  const Icon(
                    Icons.touch_app_rounded,
                    color: Color(0xFFE06D53),
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      '빈 칸을 누르면 도트를 올리고, 놓인 물건을 누르면 쪽지·반응을 남길 수 있어요.',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.brown.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),

          const SizedBox(height: 16),

          // Theme selector
          const Text(
            '책상 테마',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 62,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: DeskThemeId.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final themeId = DeskThemeId.values[index];
                final spec = kDeskThemes[themeId]!;
                final isSelected = state.themeId == themeId;
                return GestureDetector(
                  onTap: () => _ctrl.changeTheme(themeId),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: spec.wallTopColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF3E2723)
                            : Colors.black26,
                        width: isSelected ? 2.5 : 1.4,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: spec.deskTopColor,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: spec.deskEdgeColor,
                              width: 2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              spec.name,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                                color: spec.textColor,
                              ),
                            ),
                            Text(
                              isSelected ? '적용 중' : '선택',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                                color: spec.textColor.withValues(alpha: 0.7),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),

          const SizedBox(height: 16),

          // Fun utility actions row
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await _ctrl.simulatePartnerDrop();
                    if (!mounted) return;
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          '${_ctrl.state.partnerName}님이 책상에 깜짝 선물을 놓고 갔어요!',
                        ),
                      ),
                    );
                  },
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFFDF8),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.card_giftcard_rounded, size: 18),
                  label: const Text(
                    '깜짝 방문 체험',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _openWidgetPreview,
                  style: OutlinedButton.styleFrom(
                    backgroundColor: const Color(0xFFFFFDF8),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                  icon: const Icon(Icons.smartphone_rounded, size: 18),
                  label: const Text(
                    '홈 위젯 보기',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildCatalogTab() {
    final sprites = _ctrl.allSprites.where((s) {
      if (_selectedCategory == null) return true;
      return s.category == _selectedCategory;
    }).toList();

    return Column(
      children: [
        SizedBox(
          height: 46,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            children: [
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('전체 (${_ctrl.allSprites.length})'),
                  selected: _selectedCategory == null,
                  onSelected: (_) => setState(() => _selectedCategory = null),
                ),
              ),
              for (final cat in SpriteCategory.values)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat.label),
                    selected: _selectedCategory == cat,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: sprites.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        '아직 직접 그린 도트가 없어요!',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      FilledButton.icon(
                        onPressed: () => _openStudio(),
                        icon: const Icon(Icons.brush_rounded),
                        label: const Text('첫 16×16 도트 그리기'),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
                  itemCount: sprites.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.86,
                  ),
                  itemBuilder: (context, index) {
                    final sprite = sprites[index];
                    return GestureDetector(
                      onTap: () => _openPlaceDialogForSprite(sprite),
                      onLongPress: sprite.isBuiltIn
                          ? () => _openStudio(initialSprite: sprite)
                          : () => _showCustomSpriteMenu(sprite),
                      child: PixelCardFrame(
                        padding: const EdgeInsets.all(8),
                        radius: 14,
                        shadowOffset: 2,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            PixelSpriteView(
                              pixels: sprite.pixels,
                              size: 56,
                              showDropShadow: true,
                            ),
                            const SizedBox(height: 6),
                            Text(
                              sprite.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (!sprite.isBuiltIn)
                              const Text(
                                '내 작품',
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFE06D53),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  void _showCustomSpriteMenu(PixelSprite sprite) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFFFFF8EE),
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit_rounded),
              title: const Text('도트 수정하기'),
              onTap: () {
                Navigator.of(ctx).pop();
                _openStudio(initialSprite: sprite);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: const Text(
                '도감에서 삭제',
                style: TextStyle(color: Colors.redAccent),
              ),
              onTap: () {
                Navigator.of(ctx).pop();
                _ctrl.deleteCustomSprite(sprite.id);
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActivityTab(DeskRoomState state) {
    if (state.activities.isEmpty) {
      return const Center(
        child: Text(
          '아직 책상 기록이 없어요.',
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      itemCount: state.activities.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final act = state.activities[index];
        return PixelCardFrame(
          padding: const EdgeInsets.all(12),
          radius: 14,
          shadowOffset: 2,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF4E0),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: PixelSpriteView(
                  pixels: act.spritePixels,
                  size: 38,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          act.actorName,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                            color: act.isMe
                                ? const Color(0xFF3E2723)
                                : const Color(0xFFE06D53),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _formatRelativeTime(act.timestamp),
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.brown.shade400,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '[${act.spriteName}] ${act.actionText}',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (act.note.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        '"${act.note}"',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.brown.shade700,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  String _formatRelativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return '방금 전';
    if (diff.inHours < 1) return '${diff.inMinutes}분 전';
    if (diff.inDays < 1) return '${diff.inHours}시간 전';
    return '${diff.inDays}일 전';
  }
}

class _SelectedSlotInspector extends StatelessWidget {
  const _SelectedSlotInspector({
    required this.item,
    required this.onReact,
    required this.onEditNote,
    required this.onReplace,
    required this.onMove,
    required this.onRemove,
    required this.onReportOrBlock,
    required this.onSaveToCatalog,
  });

  final DeskSlotItem item;
  final void Function(String emoji) onReact;
  final VoidCallback onEditNote;
  final VoidCallback onReplace;
  final VoidCallback onMove;
  final VoidCallback onRemove;
  final VoidCallback onReportOrBlock;
  final VoidCallback onSaveToCatalog;

  static const _reactions = ['❤️', '😂', '😮', '🔥'];

  @override
  Widget build(BuildContext context) {
    return PixelCardFrame(
      backgroundColor: const Color(0xFFFFFDF8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              PixelSpriteView(
                pixels: item.sprite.pixels,
                size: 46,
                showDropShadow: true,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          item.sprite.name,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFEDD5),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            'by ${item.placedByName}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.note.isNotEmpty ? item.note : '남겨진 쪽지가 없어요',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.brown.shade800,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              for (final emoji in _reactions) ...[
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(99),
                    onTap: () => onReact(emoji),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: item.reaction == emoji
                            ? const Color(0xFFFFE2C2)
                            : const Color(0xFFF6EFE6),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                          color: item.reaction == emoji
                              ? const Color(0xFF3E2723)
                              : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Text(emoji, style: const TextStyle(fontSize: 15)),
                    ),
                  ),
                ),
              ],
              const Spacer(),
              TextButton.icon(
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                ),
                onPressed: onSaveToCatalog,
                icon: const Icon(Icons.bookmark_add_outlined, size: 17),
                label: const Text(
                  '도감 저장',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                tooltip: '쪽지 수정',
                visualDensity: VisualDensity.compact,
                onPressed: onEditNote,
                icon: const Icon(Icons.edit_note_rounded, size: 20),
              ),
              IconButton(
                tooltip: '자리 이동',
                visualDensity: VisualDensity.compact,
                onPressed: onMove,
                icon: const Icon(Icons.swap_horiz_rounded, size: 20),
              ),
              IconButton(
                tooltip: '교체하기',
                visualDensity: VisualDensity.compact,
                onPressed: onReplace,
                icon: const Icon(Icons.auto_awesome_rounded, size: 20),
              ),
              IconButton(
                tooltip: '신고 및 차단',
                visualDensity: VisualDensity.compact,
                onPressed: onReportOrBlock,
                icon: const Icon(
                  Icons.flag_outlined,
                  size: 19,
                  color: Colors.orange,
                ),
              ),
              IconButton(
                tooltip: '치우기',
                visualDensity: VisualDensity.compact,
                onPressed: onRemove,
                icon: const Icon(
                  Icons.delete_outline_rounded,
                  size: 20,
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SlotPickerSheet extends StatefulWidget {
  const _SlotPickerSheet({
    required this.slotIndex,
    required this.sprites,
    required this.onCreateNew,
  });

  final int slotIndex;
  final List<PixelSprite> sprites;
  final VoidCallback onCreateNew;

  @override
  State<_SlotPickerSheet> createState() => _SlotPickerSheetState();
}

class _SlotPickerSheetState extends State<_SlotPickerSheet> {
  final TextEditingController _noteCtrl = TextEditingController();
  late PixelSprite _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.sprites.first;
    _noteCtrl.text = _selected.defaultNote;
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          14,
          16,
          20 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    '책상 ${widget.slotIndex + 1}번 자리에 놓기',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const Spacer(),
                  TextButton.icon(
                    onPressed: widget.onCreateNew,
                    icon: const Icon(Icons.brush_rounded, size: 17),
                    label: const Text('직접 그리기'),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 210,
                child: GridView.builder(
                  itemCount: widget.sprites.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 8,
                    mainAxisSpacing: 8,
                    childAspectRatio: 0.85,
                  ),
                  itemBuilder: (context, index) {
                    final sprite = widget.sprites[index];
                    final active = sprite.id == _selected.id;
                    return GestureDetector(
                      onTap: () {
                        setState(() {
                          _selected = sprite;
                          _noteCtrl.text = sprite.defaultNote;
                        });
                      },
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: active
                              ? const Color(0xFFFFE2C2)
                              : const Color(0xFFFFFDF8),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: active
                                ? const Color(0xFF3E2723)
                                : Colors.black12,
                            width: active ? 2.2 : 1.2,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            PixelSpriteView(pixels: sprite.pixels, size: 40),
                            const SizedBox(height: 4),
                            Text(
                              sprite.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                maxLength: 28,
                decoration: const InputDecoration(
                  labelText: '상대방 위젯에 띄울 한 줄 쪽지',
                  counterText: '',
                  border: OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () {
                    Navigator.of(context).pop((_selected, _noteCtrl.text));
                  },
                  icon: const Icon(Icons.check_rounded),
                  label: Text('[${_selected.name}] 책상에 올려두기'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
