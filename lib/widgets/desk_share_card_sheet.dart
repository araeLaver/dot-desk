import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/desk_models.dart';
import 'desk_scene_card.dart';

/// Generates a high-DPI shareable poster card of the current pixel desk for
/// Instagram Stories, KakaoTalk, and iMessage.
class DeskShareCardSheet extends StatefulWidget {
  const DeskShareCardSheet({super.key, required this.state});

  final DeskRoomState state;

  @override
  State<DeskShareCardSheet> createState() => _DeskShareCardSheetState();
}

class _DeskShareCardSheetState extends State<DeskShareCardSheet> {
  final GlobalKey _posterKey = GlobalKey();
  bool _sharing = false;

  Future<void> _sharePoster() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    try {
      final boundary =
          _posterKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;

      final dir = await getTemporaryDirectory();
      final file = File(
        '${dir.path}/dotdesk_card_${DateTime.now().millisecondsSinceEpoch}.png',
      );
      await file.writeAsBytes(byteData.buffer.asUint8List());

      final shareText =
          '우리 둘만의 16×16 도트책상 💌\n초대 코드: ${widget.state.roomCode}\n#도트책상 #DotDesk';
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: shareText,
          subject: '도트책상 (DotDesk)',
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('공유 준비 중 오류가 발생했어요: $e')),
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final dateLabel =
        '${now.year}.${now.month.toString().padLeft(2, '0')}.${now.day.toString().padLeft(2, '0')}';

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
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
              const SizedBox(height: 14),
              const Text(
                '도트책상 카드 공유',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 4),
              Text(
                '지금 꾸민 책상을 예쁜 카드 이미지로 인스타 스토리·카톡에 공유해 보세요.',
                style: TextStyle(fontSize: 12.5, color: Colors.brown.shade700),
              ),
              const SizedBox(height: 16),

              // Captured high-DPI poster card
              RepaintBoundary(
                key: _posterKey,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF4E4),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: const Color(0xFF3E2723),
                      width: 2.5,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF3E2723),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: const Text(
                              'DOTDESK · 16×16',
                              style: TextStyle(
                                color: Color(0xFFFFF7EB),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            dateLabel,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.brown.shade600,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      IgnorePointer(
                        child: DeskSceneCard(
                          state: widget.state,
                          selectedSlotIndex: null,
                          onSlotTap: (_) {},
                          onSlotLongPress: (_) {},
                        ),
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(
                            Icons.favorite_rounded,
                            size: 14,
                            color: Color(0xFFE06D53),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            '초대 코드 ${widget.state.roomCode}',
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF3E2723),
                            ),
                          ),
                          const Spacer(),
                          Text(
                            '도트책상 위젯',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: Colors.brown.shade500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              FilledButton.icon(
                onPressed: _sharing ? null : _sharePoster,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                icon: Icon(
                  _sharing ? Icons.hourglass_top_rounded : Icons.ios_share_rounded,
                ),
                label: Text(
                  _sharing ? '카드 이미지 생성 중...' : '인스타·카톡으로 카드 이미지 공유',
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
