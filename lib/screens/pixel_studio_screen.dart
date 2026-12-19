import 'dart:collection';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../data/starter_sprites.dart';
import '../models/pixel_sprite.dart';
import '../widgets/pixel_sprite_view.dart';

enum StudioTool {
  pencil('연필', Icons.edit_rounded),
  eraser('지우개', Icons.cleaning_services_rounded),
  fill('채우기', Icons.format_color_fill_rounded),
  eyedropper('스포이드', Icons.colorize_rounded);

  const StudioTool(this.label, this.icon);
  final String label;
  final IconData icon;
}

class StudioResult {
  const StudioResult({
    required this.name,
    required this.pixels,
    required this.note,
    required this.placeImmediately,
    this.existingSpriteId,
  });

  final String name;
  final List<int> pixels;
  final String note;
  final bool placeImmediately;
  final String? existingSpriteId;
}

/// Interactive 16x16 Pixel Art Studio for creating custom items for the desk.
class PixelStudioScreen extends StatefulWidget {
  const PixelStudioScreen({
    super.key,
    this.initialSprite,
    this.targetSlotIndex,
  });

  final PixelSprite? initialSprite;
  final int? targetSlotIndex;

  @override
  State<PixelStudioScreen> createState() => _PixelStudioScreenState();
}

class _PixelStudioScreenState extends State<PixelStudioScreen> {
  static const int _maxHistory = 30;

  late List<int> _pixels;
  final List<List<int>> _undoStack = [];
  final List<List<int>> _redoStack = [];

  StudioTool _tool = StudioTool.pencil;
  int _paletteIndex = 0;
  Color _activeColor = kPixelPalettes.first.colors.first;
  bool _showGrid = true;
  bool _mirrorMode = false;
  bool _strokeStarted = false;
  (int, int)? _lastDrawCell;

  late final TextEditingController _nameController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _pixels = widget.initialSprite != null
        ? List<int>.from(widget.initialSprite!.pixels)
        : List<int>.filled(kSpritePixelCount, 0);
    _nameController = TextEditingController(
      text: widget.initialSprite?.name ?? '',
    );
    _noteController = TextEditingController(
      text: widget.initialSprite?.defaultNote ?? '',
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _pushUndoSnapshot() {
    _undoStack.add(List<int>.from(_pixels));
    if (_undoStack.length > _maxHistory) {
      _undoStack.removeAt(0);
    }
    _redoStack.clear();
  }

  void _undo() {
    if (_undoStack.isEmpty) return;
    _redoStack.add(List<int>.from(_pixels));
    setState(() {
      _pixels = _undoStack.removeLast();
    });
    HapticFeedback.selectionClick();
  }

  void _redo() {
    if (_redoStack.isEmpty) return;
    _undoStack.add(List<int>.from(_pixels));
    setState(() {
      _pixels = _redoStack.removeLast();
    });
    HapticFeedback.selectionClick();
  }

  void _flipHorizontal() {
    _pushUndoSnapshot();
    final flipped = List<int>.filled(kSpritePixelCount, 0);
    for (var y = 0; y < kSpriteSize; y++) {
      for (var x = 0; x < kSpriteSize; x++) {
        flipped[y * kSpriteSize + (kSpriteSize - 1 - x)] =
            _pixels[y * kSpriteSize + x];
      }
    }
    setState(() => _pixels = flipped);
    HapticFeedback.selectionClick();
  }

  void _shiftCanvas(int dx, int dy) {
    if (_pixels.every((p) => p == 0)) return;
    _pushUndoSnapshot();
    final shifted = List<int>.filled(kSpritePixelCount, 0);
    for (var y = 0; y < kSpriteSize; y++) {
      for (var x = 0; x < kSpriteSize; x++) {
        final nx = x + dx;
        final ny = y + dy;
        if (nx >= 0 && nx < kSpriteSize && ny >= 0 && ny < kSpriteSize) {
          shifted[ny * kSpriteSize + nx] = _pixels[y * kSpriteSize + x];
        }
      }
    }
    setState(() => _pixels = shifted);
    HapticFeedback.selectionClick();
  }

  void _clearCanvas() {
    if (_pixels.every((p) => p == 0)) return;
    _pushUndoSnapshot();
    setState(() {
      _pixels = List<int>.filled(kSpritePixelCount, 0);
    });
    HapticFeedback.mediumImpact();
  }

  void _applyAtPosition(Offset localPosition, double canvasSize, bool isStart) {
    final x = (localPosition.dx / canvasSize * kSpriteSize).floor();
    final y = (localPosition.dy / canvasSize * kSpriteSize).floor();
    if (x < 0 || x >= kSpriteSize || y < 0 || y >= kSpriteSize) return;

    final idx = y * kSpriteSize + x;

    if (_tool == StudioTool.eyedropper) {
      final sampled = _pixels[idx];
      if (sampled != 0) {
        setState(() {
          _activeColor = Color(sampled);
          _tool = StudioTool.pencil;
        });
        HapticFeedback.selectionClick();
      }
      return;
    }

    if (_tool == StudioTool.fill) {
      if (!isStart) return;
      final targetColor = _pixels[idx];
      final fillColor = _activeColor.toARGB32();
      if (targetColor == fillColor) return;
      _pushUndoSnapshot();
      _floodFill(x, y, targetColor, fillColor);
      setState(() {});
      HapticFeedback.selectionClick();
      return;
    }

    final newValue = _tool == StudioTool.eraser ? 0 : _activeColor.toARGB32();
    final points = (isStart || _lastDrawCell == null)
        ? [(x, y)]
        : _bresenhamLine(_lastDrawCell!.$1, _lastDrawCell!.$2, x, y);
    _lastDrawCell = (x, y);

    bool changed = false;
    for (final (px, py) in points) {
      if (px < 0 || px >= kSpriteSize || py < 0 || py >= kSpriteSize) continue;
      final pIdx = py * kSpriteSize + px;
      if (_pixels[pIdx] != newValue) {
        if (!_strokeStarted) {
          _pushUndoSnapshot();
          _strokeStarted = true;
        }
        _pixels[pIdx] = newValue;
        changed = true;
      }
      if (_mirrorMode) {
        final mx = kSpriteSize - 1 - px;
        final mIdx = py * kSpriteSize + mx;
        if (_pixels[mIdx] != newValue) {
          if (!_strokeStarted) {
            _pushUndoSnapshot();
            _strokeStarted = true;
          }
          _pixels[mIdx] = newValue;
          changed = true;
        }
      }
    }

    if (changed) {
      setState(() {});
    }
  }

  List<(int, int)> _bresenhamLine(int x0, int y0, int x1, int y1) {
    final result = <(int, int)>[];
    var cx = x0;
    var cy = y0;
    final dx = (x1 - x0).abs();
    final dy = -(y1 - y0).abs();
    final sx = x0 < x1 ? 1 : -1;
    final sy = y0 < y1 ? 1 : -1;
    var err = dx + dy;

    while (true) {
      result.add((cx, cy));
      if (cx == x1 && cy == y1) break;
      final e2 = 2 * err;
      if (e2 >= dy) {
        err += dy;
        cx += sx;
      }
      if (e2 <= dx) {
        err += dx;
        cy += sy;
      }
    }
    return result;
  }

  void _floodFill(int startX, int startY, int targetColor, int fillColor) {
    final queue = Queue<(int, int)>()..add((startX, startY));
    final visited = <int>{};

    while (queue.isNotEmpty) {
      final (cx, cy) = queue.removeFirst();
      if (cx < 0 || cx >= kSpriteSize || cy < 0 || cy >= kSpriteSize) continue;
      final index = cy * kSpriteSize + cx;
      if (visited.contains(index)) continue;
      if (_pixels[index] != targetColor) continue;

      visited.add(index);
      _pixels[index] = fillColor;

      queue.add((cx + 1, cy));
      queue.add((cx - 1, cy));
      queue.add((cx, cy + 1));
      queue.add((cx, cy - 1));
    }
  }

  void _submit({required bool placeImmediately}) {
    if (_pixels.every((p) => p == 0)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('도트를 1개 이상 찍어주세요!')),
      );
      return;
    }
    Navigator.of(context).pop(
      StudioResult(
        name: _nameController.text.trim().isEmpty
            ? '나만의 도트'
            : _nameController.text.trim(),
        pixels: List<int>.from(_pixels),
        note: _noteController.text.trim(),
        placeImmediately: placeImmediately,
        existingSpriteId:
            widget.initialSprite?.isBuiltIn == false ? widget.initialSprite?.id : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = kPixelPalettes[_paletteIndex];

    return Scaffold(
      backgroundColor: const Color(0xFFFFF7EB),
      appBar: AppBar(
        backgroundColor: const Color(0xFFFFF7EB),
        elevation: 0,
        titleSpacing: 0,
        title: const Text(
          '도트 스튜디오',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
        ),
        actions: [
          IconButton(
            tooltip: '실행 취소',
            onPressed: _undoStack.isEmpty ? null : _undo,
            icon: const Icon(Icons.undo_rounded),
          ),
          IconButton(
            tooltip: '다시 실행',
            onPressed: _redoStack.isEmpty ? null : _redo,
            icon: const Icon(Icons.redo_rounded),
          ),
          IconButton(
            tooltip: '좌우 반전',
            onPressed: _flipHorizontal,
            icon: const Icon(Icons.flip_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Live preview + canvas controls row
              Row(
                children: [
                  PixelCardFrame(
                    padding: const EdgeInsets.all(6),
                    radius: 12,
                    shadowOffset: 2,
                    child: PixelSpriteView(
                      pixels: _pixels,
                      size: 44,
                      showDropShadow: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.targetSlotIndex != null
                              ? '책상 ${widget.targetSlotIndex! + 1}번 자리에 올릴 도트'
                              : '나만의 16×16 도트 아이템',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '손가락으로 드래그해서 슥슥 그려보세요',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: Colors.brown.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton.filledTonal(
                    tooltip: _mirrorMode ? '좌우 대칭 켜짐' : '좌우 대칭 그리기',
                    onPressed: () {
                      setState(() => _mirrorMode = !_mirrorMode);
                      HapticFeedback.selectionClick();
                    },
                    style: _mirrorMode
                        ? IconButton.styleFrom(
                            backgroundColor: const Color(0xFFE06D53),
                            foregroundColor: Colors.white,
                          )
                        : null,
                    icon: const Icon(Icons.compare_rounded, size: 20),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    tooltip: '격자 켜기/끄기',
                    onPressed: () => setState(() => _showGrid = !_showGrid),
                    icon: Icon(
                      _showGrid ? Icons.grid_on_rounded : Icons.grid_off_rounded,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton.filledTonal(
                    tooltip: '전체 지우기',
                    onPressed: _clearCanvas,
                    icon: const Icon(Icons.delete_sweep_rounded, size: 20),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // 16x16 Touch Drawing Canvas
              LayoutBuilder(
                builder: (context, constraints) {
                  final canvasSize =
                      constraints.maxWidth.clamp(240.0, 360.0);
                  return Center(
                    child: PixelCardFrame(
                      padding: EdgeInsets.zero,
                      radius: 14,
                      shadowOffset: 4,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: GestureDetector(
                          key: const ValueKey('pixel_studio_canvas'),
                          onPanStart: (details) {
                            _strokeStarted = false;
                            _lastDrawCell = null;
                            _applyAtPosition(
                              details.localPosition,
                              canvasSize,
                              true,
                            );
                          },
                          onPanUpdate: (details) {
                            _applyAtPosition(
                              details.localPosition,
                              canvasSize,
                              false,
                            );
                          },
                          onPanEnd: (_) {
                            _strokeStarted = false;
                            _lastDrawCell = null;
                          },
                          onTapDown: (details) {
                            _strokeStarted = false;
                            _lastDrawCell = null;
                            _applyAtPosition(
                              details.localPosition,
                              canvasSize,
                              true,
                            );
                            _strokeStarted = false;
                            _lastDrawCell = null;
                          },
                          child: Stack(
                            children: [
                              PixelSpriteView(
                                pixels: _pixels,
                                size: canvasSize,
                                showCheckerboard: true,
                                showGrid: _showGrid,
                              ),
                              if (_mirrorMode)
                                IgnorePointer(
                                  child: Positioned(
                                    left: canvasSize / 2 - 1,
                                    top: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 2,
                                      color: const Color(0xFFE06D53)
                                          .withValues(alpha: 0.7),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),

              // Tool selector bar
              Row(
                children: [
                  for (final tool in StudioTool.values) ...[
                    if (tool != StudioTool.values.first)
                      const SizedBox(width: 8),
                    Expanded(
                      child: _ToolButton(
                        tool: tool,
                        selected: _tool == tool,
                        onTap: () {
                          setState(() => _tool = tool);
                          HapticFeedback.selectionClick();
                        },
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),

              // Quick 1-pixel nudge bar + Mirror indicator
              Row(
                children: [
                  Text(
                    _mirrorMode ? '대칭 ON · 위치 이동' : '위치 1칸 이동',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: _mirrorMode
                          ? const Color(0xFFE06D53)
                          : Colors.brown.shade700,
                    ),
                  ),
                  const Spacer(),
                  _NudgeButton(
                    icon: Icons.keyboard_arrow_left_rounded,
                    tooltip: '왼쪽으로 1칸',
                    onTap: () => _shiftCanvas(-1, 0),
                  ),
                  const SizedBox(width: 4),
                  _NudgeButton(
                    icon: Icons.keyboard_arrow_up_rounded,
                    tooltip: '위로 1칸',
                    onTap: () => _shiftCanvas(0, -1),
                  ),
                  const SizedBox(width: 4),
                  _NudgeButton(
                    icon: Icons.keyboard_arrow_down_rounded,
                    tooltip: '아래로 1칸',
                    onTap: () => _shiftCanvas(0, 1),
                  ),
                  const SizedBox(width: 4),
                  _NudgeButton(
                    icon: Icons.keyboard_arrow_right_rounded,
                    tooltip: '오른쪽으로 1칸',
                    onTap: () => _shiftCanvas(1, 0),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Palette switcher + 16 color swatches
              PixelCardFrame(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        for (var i = 0; i < kPixelPalettes.length; i++) ...[
                          if (i > 0) const SizedBox(width: 6),
                          ChoiceChip(
                            label: Text(
                              kPixelPalettes[i].name,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            selected: _paletteIndex == i,
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) {
                              setState(() => _paletteIndex = i);
                            },
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 10),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: palette.colors.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 8,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemBuilder: (context, index) {
                        final color = palette.colors[index];
                        final isSelected =
                            _activeColor.toARGB32() == color.toARGB32() &&
                                _tool != StudioTool.eraser;
                        return GestureDetector(
                          onTap: () {
                            setState(() {
                              _activeColor = color;
                              if (_tool == StudioTool.eraser) {
                                _tool = StudioTool.pencil;
                              }
                            });
                            HapticFeedback.selectionClick();
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 120),
                            decoration: BoxDecoration(
                              color: color,
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFF3E2723)
                                    : Colors.black26,
                                width: isSelected ? 3 : 1.2,
                              ),
                            ),
                            child: isSelected
                                ? Icon(
                                    Icons.check_rounded,
                                    size: 16,
                                    color: color.computeLuminance() > 0.5
                                        ? Colors.black87
                                        : Colors.white,
                                  )
                                : null,
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Name & secret 1-line note fields
              PixelCardFrame(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    TextField(
                      controller: _nameController,
                      maxLength: 14,
                      decoration: const InputDecoration(
                        labelText: '도트 이름',
                        hintText: '예: 몰래 두고 가는 라떼',
                        counterText: '',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _noteController,
                      maxLength: 28,
                      decoration: const InputDecoration(
                        labelText: '상대방 위젯에 뜰 한 줄 쪽지 (선택)',
                        hintText: '예: 오늘도 힘내! ☕',
                        counterText: '',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _submit(placeImmediately: false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: const Text(
                        '도감에 저장',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: FilledButton.icon(
                      onPressed: () => _submit(placeImmediately: true),
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      icon: const Icon(Icons.auto_fix_high_rounded),
                      label: const Text(
                        '저장하고 책상에 올리기',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NudgeButton extends StatelessWidget {
  const _NudgeButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          width: 32,
          height: 30,
          decoration: BoxDecoration(
            color: const Color(0xFFFFFDF8),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF3E2723), width: 1.4),
          ),
          child: Icon(icon, size: 18, color: const Color(0xFF3E2723)),
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.tool,
    required this.selected,
    required this.onTap,
  });

  final StudioTool tool;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF3E2723) : const Color(0xFFFFFDF8),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFF3E2723), width: 1.8),
        ),
        child: Column(
          children: [
            Icon(
              tool.icon,
              size: 18,
              color: selected ? const Color(0xFFFFF7EB) : const Color(0xFF3E2723),
            ),
            const SizedBox(height: 3),
            Text(
              tool.label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: selected
                    ? const Color(0xFFFFF7EB)
                    : const Color(0xFF3E2723),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
