import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import '../config/app_config.dart';
import '../state/desk_controller.dart';
import '../widgets/pixel_sprite_view.dart';

/// Bottom sheet for creating or joining a 6-char shared couple/friend desk room.
class PairingSheet extends StatefulWidget {
  const PairingSheet({super.key, required this.controller});

  final DeskController controller;

  @override
  State<PairingSheet> createState() => _PairingSheetState();
}

class _PairingSheetState extends State<PairingSheet> {
  final TextEditingController _codeController = TextEditingController();
  bool _busy = false;
  String? _feedback;

  @override
  void dispose() {
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _copyCode(String code) async {
    await widget.controller.publishCurrentRoomIfNeeded();
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    setState(() => _feedback = '초대 코드 [$code]를 복사했어요! 상대방이 입력하면 바로 연결됩니다.');
  }

  Future<void> _shareInviteMessage(String code) async {
    await widget.controller.publishCurrentRoomIfNeeded();
    final msg =
        '도트책상에서 우리 둘만의 16×16 홈 화면 책상 꾸미자! ✨\n'
        '초대 코드: $code\n'
        '앱 다운로드: https://apps.apple.com/kr/app/id6844024267';
    try {
      await SharePlus.instance.share(
        ShareParams(text: msg, subject: '도트책상 초대 코드'),
      );
      if (!mounted) return;
      setState(() => _feedback = '초대 메시지를 공유했어요! (코드: $code)');
    } catch (_) {
      await Clipboard.setData(ClipboardData(text: msg));
      if (!mounted) return;
      setState(() => _feedback = '카카오톡·문자용 초대 메시지를 복사했어요!');
    }
  }

  Future<void> _createRoom() async {
    setState(() {
      _busy = true;
      _feedback = null;
    });
    final code = await widget.controller.createNewPairRoom();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _feedback = '새 공유 책상 [$code]이(가) 열렸어요!';
    });
  }

  Future<void> _joinRoom() async {
    final raw = _codeController.text.trim();
    if (raw.length < 4) {
      setState(() => _feedback = '초대 코드 4자리 이상을 입력해주세요 (예: DOT-4829)');
      return;
    }
    setState(() {
      _busy = true;
      _feedback = null;
    });
    final result = await widget.controller.joinRoomByCode(raw);
    if (!mounted) return;
    setState(() {
      _busy = false;
      switch (result) {
        case JoinRoomResult.joinedCloud:
          _feedback = '상대방 책상과 실시간 연결되었어요!';
        case JoinRoomResult.notFound:
          _feedback = '존재하지 않는 초대 코드예요. 오타가 없는지, 상대방이 코드를 복사·공유했는지 확인해 주세요.';
        case JoinRoomResult.joinedLocalOffline:
          _feedback = '로컬 모드로 코드 [${widget.controller.state.roomCode}]에 연결되었어요.';
        case JoinRoomResult.invalidCode:
          _feedback = '초대 코드 4자리 이상을 입력해주세요 (예: DOT-4829)';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        final cloudLive = widget.controller.isCloudLive;

        return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          24 + MediaQuery.of(context).viewInsets.bottom,
        ),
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
              Row(
                children: [
                  const Text(
                    '둘만의 책상 연결',
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: cloudLive
                          ? const Color(0xFFD8F5E3)
                          : const Color(0xFFFFEDD5),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      cloudLive ? '실시간 클라우드 ON' : '로컬 체험 모드',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: cloudLive
                            ? const Color(0xFF1B5E20)
                            : const Color(0xFF9A3412),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                cloudLive
                    ? '초대 코드를 공유하면 서로의 홈 화면 위젯이 실시간으로 동기화됩니다.'
                    : '지금은 서버 키 없이 바로 체험 중이에요. Supabase 키를 넣으면 두 폰이 실시간으로 연동됩니다.',
                style: TextStyle(fontSize: 12.5, color: Colors.brown.shade700),
              ),
              const SizedBox(height: 16),

              // My Invite Code card
              PixelCardFrame(
                backgroundColor: const Color(0xFFFFF8EE),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '내 책상 초대 코드',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          state.roomCode,
                          style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const Spacer(),
                        FilledButton.tonalIcon(
                          onPressed: () => _copyCode(state.roomCode),
                          icon: const Icon(Icons.copy_rounded, size: 17),
                          label: const Text('복사'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: () => _shareInviteMessage(state.roomCode),
                        icon: const Icon(Icons.share_rounded, size: 16),
                        label: const Text('카카오톡·메시지로 초대장 공유'),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        TextButton.icon(
                          onPressed: _busy ? null : _createRoom,
                          icon: const Icon(Icons.refresh_rounded, size: 17),
                          label: const Text('새 공유 방 만들기'),
                        ),
                        if (state.isPaired) ...[
                          const Spacer(),
                          TextButton(
                            onPressed: _busy
                                ? null
                                : () async {
                                    await widget.controller.leavePairRoom();
                                    if (!mounted) return;
                                    setState(() => _feedback = '공유 연결을 해제했어요.');
                                  },
                            child: const Text(
                              '연결 해제',
                              style: TextStyle(color: Colors.redAccent),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),

              // Enter Partner Code
              PixelCardFrame(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '상대방 코드로 들어가기',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _codeController,
                            textCapitalization: TextCapitalization.characters,
                            decoration: const InputDecoration(
                              hintText: '예: DOT-4829',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          onPressed: _busy ? null : _joinRoom,
                          child: const Text('연결'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              if (_feedback != null) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF3CD),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    _feedback!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
      },
    );
  }
}

/// Settings, profile customization, and App Store / Play Store Privacy Policy.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({super.key, required this.controller});

  final DeskController controller;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  late final TextEditingController _myNameCtrl;
  late final TextEditingController _partnerNameCtrl;

  @override
  void initState() {
    super.initState();
    _myNameCtrl = TextEditingController(text: widget.controller.state.myName);
    _partnerNameCtrl =
        TextEditingController(text: widget.controller.state.partnerName);
  }

  @override
  void dispose() {
    _myNameCtrl.dispose();
    _partnerNameCtrl.dispose();
    super.dispose();
  }

  void _showPrivacyPolicy() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('개인정보처리방침'),
        content: const SingleChildScrollView(
          child: Text(
            '도트책상(DotDesk)은 회원가입 없이 익명 기기 ID와 초대 코드만으로 동작합니다.\n\n'
            '1. 수집 항목: 닉네임(사용자 직접 입력), 도트 이미지 데이터, 짧은 쪽지, 선택한 테마.\n'
            '2. 이용 목적: 연결된 상대방과 도트 책상 및 홈 화면 위젯 동기화.\n'
            '3. 보관 및 파기: 로컬 기기에 저장되며, 클라우드 동기화 사용 시 방 연결 해제 또는 앱 삭제 시 기기 내 데이터가 즉시 삭제됩니다.\n'
            '4. 제3자 제공: 사용자의 데이터를 광고 네트워크나 제3자에게 판매·제공하지 않습니다.\n'
            '5. 문의: support@dotdesk.app',
            style: TextStyle(fontSize: 13, height: 1.5),
          ),
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('확인'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          14,
          20,
          24 + MediaQuery.of(context).viewInsets.bottom,
        ),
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
                '설정',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 14),

              PixelCardFrame(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '닉네임 설정',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _myNameCtrl,
                            maxLength: 10,
                            decoration: const InputDecoration(
                              labelText: '내 이름',
                              counterText: '',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _partnerNameCtrl,
                            maxLength: 10,
                            decoration: const InputDecoration(
                              labelText: '상대방 애칭',
                              counterText: '',
                              border: OutlineInputBorder(),
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonal(
                        onPressed: () async {
                          await widget.controller.updateProfile(
                            myName: _myNameCtrl.text,
                            partnerName: _partnerNameCtrl.text,
                          );
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('닉네임을 저장했어요!')),
                          );
                        },
                        child: const Text('닉네임 저장'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              SwitchListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                title: const Text(
                  '도트 터치 진동(햅틱)',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                subtitle: const Text('도트를 찍거나 책상에 놓을 때 손맛 진동'),
                value: widget.controller.hapticsEnabled,
                onChanged: (v) async {
                  await widget.controller.setHapticsEnabled(v);
                  if (mounted) setState(() {});
                },
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: const Icon(Icons.privacy_tip_outlined),
                title: const Text('개인정보처리방침'),
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: _showPrivacyPolicy,
              ),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                leading: const Icon(
                  Icons.restart_alt_rounded,
                  color: Colors.redAccent,
                ),
                title: const Text(
                  '책상 초기화',
                  style: TextStyle(color: Colors.redAccent),
                ),
                onTap: () async {
                  await widget.controller.resetDesk();
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('책상을 기본 상태로 초기화했어요.')),
                  );
                },
              ),
              const SizedBox(height: 6),
              Center(
                child: Text(
                  '${AppConfig.appName} (${AppConfig.appEnglishName}) v${AppConfig.appVersion}',
                  style: TextStyle(fontSize: 11.5, color: Colors.brown.shade400),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
