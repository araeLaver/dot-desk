import 'package:flutter/material.dart';
import '../models/desk_models.dart';
import 'pixel_sprite_view.dart';

/// Main interactive illustrated pixel desk showing up to 6 placed 16x16 items.
class DeskSceneCard extends StatelessWidget {
  const DeskSceneCard({
    super.key,
    required this.state,
    required this.selectedSlotIndex,
    required this.onSlotTap,
    required this.onSlotLongPress,
  });

  final DeskRoomState state;
  final int? selectedSlotIndex;
  final void Function(int slotIndex) onSlotTap;
  final void Function(int slotIndex) onSlotLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = state.theme;
    final borderColor = theme.isDark
        ? const Color(0xFF7C6CF0)
        : const Color(0xFF3E2723);

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderColor, width: 2.5),
        boxShadow: [
          BoxShadow(
            color: borderColor.withValues(alpha: 0.25),
            offset: const Offset(0, 5),
            blurRadius: 0,
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Wall backdrop + header note bubble
          Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [theme.wallTopColor, theme.wallBottomColor],
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: _WallBackdropPainter(theme: theme),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top status badge row
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: theme.badgeBackgroundColor,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: borderColor.withValues(alpha: 0.7),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  state.isPaired
                                      ? Icons.favorite_rounded
                                      : Icons.auto_awesome_rounded,
                                  size: 14,
                                  color: theme.accentColor,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  state.isPaired
                                      ? '${state.myName} ♥ ${state.partnerName}'
                                      : '${state.myName}의 도트책상',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w800,
                                    color: theme.textColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.badgeBackgroundColor
                                  .withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${state.slots.length}/$kDeskSlotCount 놓임',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: theme.textColor.withValues(alpha: 0.8),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      // Latest note speech bubble
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: theme.badgeBackgroundColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: borderColor.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.chat_bubble_outline_rounded,
                              size: 15,
                              color: theme.accentColor,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                state.lastHeadlineNote,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: theme.textColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Desk top surface with 6 interactive slots (2 rows x 3 cols)
          Container(
            width: double.infinity,
            color: theme.deskTopColor,
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 16),
            child: Column(
              children: [
                _DeskSlotRow(
                  indices: const [0, 1, 2],
                  state: state,
                  selectedSlotIndex: selectedSlotIndex,
                  onSlotTap: onSlotTap,
                  onSlotLongPress: onSlotLongPress,
                ),
                const SizedBox(height: 10),
                _DeskSlotRow(
                  indices: const [3, 4, 5],
                  state: state,
                  selectedSlotIndex: selectedSlotIndex,
                  onSlotTap: onSlotTap,
                  onSlotLongPress: onSlotLongPress,
                ),
              ],
            ),
          ),

          // 3D Desk front edge lip
          Container(
            height: 14,
            width: double.infinity,
            decoration: BoxDecoration(
              color: theme.deskEdgeColor,
              border: Border(
                top: BorderSide(
                  color: Colors.white.withValues(alpha: 0.2),
                  width: 2,
                ),
                bottom: BorderSide(
                  color: theme.deskShadowColor,
                  width: 4,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DeskSlotRow extends StatelessWidget {
  const _DeskSlotRow({
    required this.indices,
    required this.state,
    required this.selectedSlotIndex,
    required this.onSlotTap,
    required this.onSlotLongPress,
  });

  final List<int> indices;
  final DeskRoomState state;
  final int? selectedSlotIndex;
  final void Function(int) onSlotTap;
  final void Function(int) onSlotLongPress;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (var i = 0; i < indices.length; i++) ...[
          if (i > 0) const SizedBox(width: 10),
          Expanded(
            child: _DeskSlotTile(
              slotIndex: indices[i],
              item: state.slots[indices[i]],
              theme: state.theme,
              isSelected: selectedSlotIndex == indices[i],
              onTap: () => onSlotTap(indices[i]),
              onLongPress: () => onSlotLongPress(indices[i]),
            ),
          ),
        ],
      ],
    );
  }
}

class _DeskSlotTile extends StatelessWidget {
  const _DeskSlotTile({
    required this.slotIndex,
    required this.item,
    required this.theme,
    required this.isSelected,
    required this.onTap,
    required this.onLongPress,
  });

  final int slotIndex;
  final DeskSlotItem? item;
  final DeskThemeSpec theme;
  final bool isSelected;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final hasItem = item != null;

    return GestureDetector(
      key: ValueKey('desk_slot_$slotIndex'),
      onTap: onTap,
      onLongPress: onLongPress,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        height: 104,
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? theme.badgeBackgroundColor.withValues(alpha: 0.92)
              : hasItem
                  ? theme.badgeBackgroundColor.withValues(alpha: 0.32)
                  : Colors.black.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? theme.accentColor
                : theme.slotBorderColor.withValues(alpha: hasItem ? 0.55 : 0.3),
            width: isSelected ? 2.5 : 1.5,
          ),
        ),
        child: hasItem
            ? Stack(
                clipBehavior: Clip.none,
                alignment: Alignment.center,
                children: [
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      PixelSpriteView(
                        pixels: item!.sprite.pixels,
                        size: 62,
                        showDropShadow: true,
                      ),
                      const SizedBox(height: 3),
                      Text(
                        item!.sprite.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: theme.textColor,
                        ),
                      ),
                    ],
                  ),
                  if (item!.reaction != null && item!.reaction!.isNotEmpty)
                    Positioned(
                      top: -2,
                      right: -2,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(
                          color: theme.badgeBackgroundColor,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: theme.slotBorderColor.withValues(alpha: 0.5),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          item!.reaction!,
                          style: const TextStyle(fontSize: 11),
                        ),
                      ),
                    ),
                ],
              )
            : Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_rounded,
                    size: 22,
                    color: theme.textColor.withValues(alpha: 0.35),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '놓기',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: theme.textColor.withValues(alpha: 0.4),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _WallBackdropPainter extends CustomPainter {
  const _WallBackdropPainter({required this.theme});

  final DeskThemeSpec theme;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = theme.wallPatternColor.withValues(alpha: 0.45);
    if (theme.id == DeskThemeId.midnightNeon) {
      // Twinkling pixel stars
      const starCoords = [
        Offset(0.12, 0.25),
        Offset(0.28, 0.18),
        Offset(0.46, 0.35),
        Offset(0.68, 0.22),
        Offset(0.84, 0.32),
        Offset(0.92, 0.16),
      ];
      final starPaint = Paint()..color = const Color(0xAAFFE885);
      for (final pos in starCoords) {
        canvas.drawRect(
          Rect.fromLTWH(pos.dx * size.width, pos.dy * size.height, 4, 4),
          starPaint,
        );
      }
    } else if (theme.id == DeskThemeId.picnicGrass) {
      // Soft pixel clouds
      final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.7);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width * 0.68, 12, 48, 16),
          const Radius.circular(8),
        ),
        cloudPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(size.width * 0.72, 6, 26, 12),
          const Radius.circular(6),
        ),
        cloudPaint,
      );
    } else if (theme.id == DeskThemeId.cherryBlossom) {
      // Drifting pixel cherry blossom petals
      const petalCoords = [
        Offset(0.14, 0.22),
        Offset(0.32, 0.45),
        Offset(0.55, 0.18),
        Offset(0.74, 0.38),
        Offset(0.88, 0.24),
        Offset(0.42, 0.65),
      ];
      final petalPaint = Paint()..color = const Color(0xCCFF85B3);
      for (final pos in petalCoords) {
        canvas.drawRect(
          Rect.fromLTWH(pos.dx * size.width, pos.dy * size.height, 6, 4),
          petalPaint,
        );
      }
    } else if (theme.id == DeskThemeId.retroGameboy) {
      // Subtle retro LCD pixel dot-matrix grid
      final dotPaint = Paint()..color = const Color(0x220F380F);
      for (double y = 6; y < size.height; y += 10) {
        for (double x = 6; x < size.width; x += 10) {
          canvas.drawRect(Rect.fromLTWH(x, y, 2, 2), dotPaint);
        }
      }
    } else {
      // Subtle cozy wallpaper vertical stripes
      const stripeW = 14.0;
      for (double x = 0; x < size.width; x += stripeW * 2) {
        canvas.drawRect(Rect.fromLTWH(x, 0, stripeW, size.height), paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _WallBackdropPainter oldDelegate) {
    return oldDelegate.theme.id != theme.id;
  }
}
