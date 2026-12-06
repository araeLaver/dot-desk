import 'package:flutter/material.dart';
import '../models/desk_models.dart';
import 'pixel_sprite_view.dart';

/// Live mockup of how the DotDesk widget appears on iOS & Android home screens,
/// plus a clear setup checklist and manual widget refresh trigger.
class WidgetPreviewSheet extends StatefulWidget {
  const WidgetPreviewSheet({
    super.key,
    required this.state,
    required this.onRefreshWidget,
  });

  final DeskRoomState state;
  final Future<bool> Function() onRefreshWidget;

  @override
  State<WidgetPreviewSheet> createState() => _WidgetPreviewSheetState();
}

class _WidgetPreviewSheetState extends State<WidgetPreviewSheet> {
  bool _refreshing = false;
  bool _refreshed = false;

  @override
  Widget build(BuildContext context) {
    final theme = widget.state.theme;
    final items = widget.state.slots.values.toList()
      ..sort((a, b) => a.slotIndex.compareTo(b.slotIndex));

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.black26,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '홈 화면 위젯 미리보기',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                '상대방이 물건을 올려놓으면 아래 모습 그대로 바탕화면 위젯이 바뀝니다.',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.brown.shade700,
                ),
              ),
              const SizedBox(height: 16),

              // Mock Phone Home Screen Wallpaper backdrop
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF2E335A), Color(0xFF1C1B33)],
                  ),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Column(
                  children: [
                    // 4x2 Medium Widget Mockup
                    Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: theme.wallTopColor,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Colors.black38,
                            blurRadius: 12,
                            offset: Offset(0, 6),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.favorite_rounded,
                                  size: 13,
                                  color: theme.accentColor,
                                ),
                                const SizedBox(width: 5),
                                Expanded(
                                  child: Text(
                                    widget.state.lastHeadlineNote,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: theme.textColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: double.infinity,
                            color: theme.deskTopColor,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 12,
                            ),
                            child: items.isEmpty
                                ? Center(
                                    child: Text(
                                      '책상이 비어있어요 ✨',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: theme.textColor,
                                      ),
                                    ),
                                  )
                                : Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceEvenly,
                                    children: [
                                      for (final item in items.take(4))
                                        Column(
                                          children: [
                                            PixelSpriteView(
                                              pixels: item.sprite.pixels,
                                              size: 46,
                                              showDropShadow: true,
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              item.sprite.name,
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                fontWeight: FontWeight.w700,
                                                color: theme.textColor,
                                              ),
                                            ),
                                          ],
                                        ),
                                    ],
                                  ),
                          ),
                          Container(height: 8, color: theme.deskEdgeColor),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      '도트책상 · 4×2 홈 위젯',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Add guide
              PixelCardFrame(
                backgroundColor: const Color(0xFFFFF8EE),
                padding: const EdgeInsets.all(14),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '위젯 추가 방법',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '• iOS: 홈 화면 빈 곳 길게 누르기 → 왼쪽 위 [+] → "도트책상" 검색 후 추가\n'
                      '• Android: 홈 화면 빈 곳 길게 누르기 → [위젯] → "도트책상" 4×2 위젯 끌어다 놓기',
                      style: TextStyle(fontSize: 12.5, height: 1.5),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _refreshing
                      ? null
                      : () async {
                          setState(() => _refreshing = true);
                          await widget.onRefreshWidget();
                          if (!mounted) return;
                          setState(() {
                            _refreshing = false;
                            _refreshed = true;
                          });
                        },
                  icon: Icon(
                    _refreshed ? Icons.check_circle_rounded : Icons.sync_rounded,
                  ),
                  label: Text(
                    _refreshing
                        ? '위젯 동기화 중...'
                        : _refreshed
                            ? '홈 화면 위젯에 방금 반영했어요!'
                            : '지금 홈 화면 위젯 새로고침',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
