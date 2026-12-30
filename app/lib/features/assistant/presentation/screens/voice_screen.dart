import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qingtu_app/core/network/asr_ws_client.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/features/assistant/domain/intent_models.dart';
import 'package:qingtu_app/features/assistant/presentation/providers/assistant_providers.dart';
import 'package:record/record.dart';

const _voicePresets = <({String label, String text})>[
  (
    label: '冲绳 4天海岛慢游',
    text: '下个月想和对象去冲绳玩 4 天，预算 8000 左右，不想早起，想看果冻海、喝海边咖啡，吃地道阿古猪。',
  ),
  (
    label: '阿勒泰 5天看雪山',
    text: '想和朋友去阿勒泰玩 5 天，预算 9000，节奏张弛有度，想看禾木晨雾和喀纳斯蓝水，顺便拍好看的照片。',
  ),
  (
    label: '泉州 3天古早味',
    text: '周末一个人去泉州慢游 3 天，预算 3000，喜欢人文历史和地道美食，避开排长队的网红店。',
  ),
];

/// Page 04: AI Streaming Voice Listening Screen (/assistant/voice).
/// Streams PCM 16kHz/16bit/mono purely in memory (max 60s), with animated 13-bar glacier wave
/// and pulsing mic orb ring matching prototype CSS animations 1:1.
class VoiceScreen extends ConsumerStatefulWidget {
  const VoiceScreen({super.key});

  @override
  ConsumerState<VoiceScreen> createState() => _VoiceScreenState();
}

class _VoiceScreenState extends ConsumerState<VoiceScreen> with TickerProviderStateMixin {
  final _recorder = AudioRecorder();
  final _transcriptController = TextEditingController();
  final _asrClient = AsrWsClient(baseHttpUrl: kApiBaseUrl);

  late final AnimationController _waveCtrl;
  late final AnimationController _pulseCtrl;

  StreamSubscription<List<int>>? _audioSub;
  StreamSubscription<Amplitude>? _ampSub;
  StreamSubscription<AsrServerFrame>? _wsSub;
  Timer? _capTimer;

  bool _listening = false;
  bool _parsing = false;
  String? _errorHint;
  double _micBoost = 1;

  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat();

    final draft = ref.read(draftIntentProvider);
    if (draft.rawInput != null && draft.rawInput!.isNotEmpty) {
      _transcriptController.text = draft.rawInput!;
    }
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    _pulseCtrl.dispose();
    unawaited(_stopListening(updateState: false));
    unawaited(_recorder.dispose());
    _transcriptController.dispose();
    super.dispose();
  }

  /// Phase offset per bar matching prototype CSS:
  /// nth-child(2n): 0.2s, nth-child(3n): 0.4s, nth-child(5n): 0.6s over 1.2s period.
  double _barPhaseOffset(int index) {
    final n = index + 1;
    if (n % 5 == 0) return 0.6 / 1.2;
    if (n % 3 == 0) return 0.4 / 1.2;
    if (n.isEven) return 0.2 / 1.2;
    return 0;
  }

  void _setTranscript(String text) {
    _transcriptController
      ..text = text
      ..selection = TextSelection.collapsed(offset: text.length);
  }

  Future<void> _startListening() async {
    try {
      final perm = await Permission.microphone.request();
      if (!perm.isGranted) {
        if (mounted) {
          setState(() => _errorHint = '需要麦克风权限才能语音定制，可先点下方「试说」或切到文字输入');
        }
        return;
      }
    } on Object {
      // On platforms where permission_handler is unsupported (e.g., Web desktop), try recorder directly.
    }

    final storage = ref.read(tokenStorageProvider);
    await ensureAuthenticated(storage);
    final token = await storage.readAccessToken();
    if (token == null || token.isEmpty) {
      if (mounted) setState(() => _errorHint = '网络暂不可用，请切换到文字输入');
      return;
    }

    setState(() {
      _listening = true;
      _errorHint = null;
      _transcriptController.clear();
    });

    try {
      _wsSub = _asrClient.connect(accessToken: token).listen(
        (frame) {
          if (!mounted) return;
          switch (frame) {
            case AsrPartialFrame(:final text):
              if (text.isNotEmpty) setState(() => _setTranscript(text));
            case AsrFinalFrame(:final text):
              if (text.isNotEmpty) setState(() => _setTranscript(text));
            case AsrErrorFrame(:final message):
              setState(() => _errorHint = message ?? '语音服务暂不可用，可点「试说」或切到文字输入');
          }
        },
        onError: (_) {
          if (mounted) setState(() => _errorHint = '语音连接中断，可点「试说」或切到文字输入');
        },
      );

      final stream = await _recorder.startStream(
        const RecordConfig(
          encoder: AudioEncoder.pcm16bits,
          sampleRate: 16000,
          numChannels: 1,
        ),
      );
      _audioSub = stream.listen(_asrClient.sendPcmChunk);
      _ampSub = _recorder.onAmplitudeChanged(const Duration(milliseconds: 90)).listen((amp) {
        if (!mounted) return;
        final norm = ((amp.current + 55) / 55).clamp(0.45, 1.25);
        setState(() => _micBoost = norm);
      });

      // Enforce 60s max recording duration (TECH_SPEC.md 6.1)
      _capTimer = Timer(const Duration(seconds: 60), _stopListening);
    } on Object {
      await _stopListening();
      if (mounted) {
        setState(() => _errorHint = '当前环境未检测到麦克风，可直接点下方「试说」示例或切到文字输入');
      }
    }
  }

  Future<void> _stopListening({bool updateState = true}) async {
    _capTimer?.cancel();
    await _audioSub?.cancel();
    _audioSub = null;
    await _ampSub?.cancel();
    _ampSub = null;
    try {
      if (await _recorder.isRecording()) {
        await _recorder.stop();
      }
    } on Object {
      // Ignore recorder stop errors on platforms without audio input.
    }
    await _asrClient.stopAndClose(waitForFinal: updateState);
    await _wsSub?.cancel();
    _wsSub = null;
    if (updateState && mounted) {
      setState(() {
        _listening = false;
        _micBoost = 1;
      });
    }
  }

  Future<void> _confirmAndParse() async {
    final text = _transcriptController.text.trim();
    if (text.isEmpty) {
      setState(() => _errorHint = '请先说出你的旅行想法，或点下方「试说」快速体验');
      return;
    }
    if (_parsing) return;
    setState(() {
      _parsing = true;
      _errorHint = null;
    });
    await _stopListening();

    try {
      await ensureAuthenticated(ref.read(tokenStorageProvider));
      final result = await ref.read(assistantRepositoryProvider).parseIntent(
            messages: [ChatTurn(role: 'user', content: text)],
            inputSource: 'voice',
          );
      ref.read(draftIntentProvider.notifier).applyIntent(
            result.intent.copyWith(rawInput: text, inputSource: 'voice'),
          );
      if (mounted) unawaited(context.push('/assistant/confirm'));
    } on Object {
      final preview = _extractPreview(text);
      ref.read(draftIntentProvider.notifier).applyIntent(
            TravelIntent(
              destination: preview.destination,
              daysCount: preview.daysCount,
              companions: preview.companions,
              budget: preview.budget,
              rhythm: preview.rhythm,
              inputSource: 'voice',
              rawInput: text,
            ),
          );
      if (mounted) unawaited(context.push('/assistant/confirm'));
    } finally {
      if (mounted) setState(() => _parsing = false);
    }
  }

  void _applyPreset(String text) {
    setState(() {
      _transcriptController.text = text;
      _errorHint = null;
    });
  }

  /// Lightweight client-side preview tags while speaking/editing;
  /// real intent parsing still runs via FastAPI Qwen on confirm.
  _VoicePreview _extractPreview(String raw) {
    final text = raw.trim();
    const cities = <(String, String)>[
      ('京都', '日本 · 京都'),
      ('冲绳', '日本 · 冲绳'),
      ('东京', '日本 · 东京'),
      ('大理', '云南 · 大理'),
      ('丽江', '云南 · 丽江'),
      ('阿勒泰', '新疆 · 阿勒泰'),
      ('泉州', '福建 · 泉州'),
      ('冰岛', '冰岛 · 南岸'),
      ('成都', '四川 · 成都'),
      ('厦门', '福建 · 厦门'),
      ('青岛', '山东 · 青岛'),
      ('杭州', '浙江 · 杭州'),
      ('西安', '陕西 · 西安'),
    ];
    String? destination;
    for (final (key, full) in cities) {
      if (text.contains(key)) {
        destination = full;
        break;
      }
    }

    int? days;
    final dayMatch = RegExp(r'(\d+)\s*[天日]').firstMatch(text);
    if (dayMatch != null) {
      days = int.tryParse(dayMatch.group(1)!)?.clamp(1, 10);
    }

    int? budget;
    final budgetMatch = RegExp(r'(?:预算|大概|大约)?\s*(\d{4,5})').firstMatch(text);
    if (budgetMatch != null) {
      budget = int.tryParse(budgetMatch.group(1)!);
    }

    String? companions;
    if (RegExp('独自|一个人|独行').hasMatch(text)) {
      companions = '独自出发';
    } else if (RegExp('朋友|闺蜜|好友|结伴').hasMatch(text)) {
      companions = '好友结伴';
    } else if (RegExp('父母|爸妈|亲子|家庭|一家').hasMatch(text)) {
      companions = '家庭亲子';
    } else if (RegExp('对象|情侣|老婆|老公|男友|女友').hasMatch(text)) {
      companions = '情侣双人';
    }

    String? rhythm;
    if (RegExp('特种兵|打卡|紧凑|高效').hasMatch(text)) {
      rhythm = '高效打卡';
    } else if (RegExp('张弛|适中|均衡').hasMatch(text)) {
      rhythm = '张弛有度';
    } else if (RegExp('慢游|松弛|不早起|不想早起|轻松').hasMatch(text)) {
      rhythm = '松弛慢游';
    }

    return _VoicePreview(
      destination: destination,
      daysCount: days,
      companions: companions,
      budget: budget,
      rhythm: rhythm,
    );
  }

  @override
  Widget build(BuildContext context) {
    final transcript = _transcriptController.text.trim();
    final preview = transcript.isEmpty ? null : _extractPreview(transcript);
    final previewTags = <String>[
      if (preview?.destination != null) preview!.destination!,
      if (preview?.daysCount != null) '${preview!.daysCount} 天',
      if (preview?.companions != null) preview!.companions!,
      if (preview?.budget != null) '¥${formatYen(preview!.budget!)}',
      if (preview?.rhythm != null) preview!.rhythm!,
    ];

    final statusText = _listening
        ? '晴羽正在聆听，说走就走…'
        : transcript.isNotEmpty
            ? '语音识别已完成 · 可继续补充'
            : '点击麦克风，直接说出你的旅行想法';

    return Scaffold(
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment(0, -0.16),
            radius: 0.95,
            stops: [0.0, 0.48, 1.0],
            colors: [
              Color(0xFFDDF1FF),
              Color(0xFFF2F9FF),
              Color(0xFFFFFFFF),
            ],
          ),
        ),
        child: Column(
          children: [
            QtAppNav(
              title: 'AI 语音定制',
              leading: QtNavIconButton(
                icon: QtIcon.back,
                semanticLabel: '返回',
                onTap: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go('/');
                  }
                },
              ),
              trailing: QtNavTextButton(
                label: '切到文字',
                onTap: () => context.pushReplacement('/assistant/chat'),
              ),
            ),
            Expanded(
              child: SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
                  child: Column(
                    children: [
                      // Status pill with pulsing live dot
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6.5),
                        decoration: BoxDecoration(
                          color: const Color(0xE0FFFFFF),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: QtColors.blue200),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedBuilder(
                              animation: _waveCtrl,
                              builder: (_, _) {
                                final blink = 0.5 + 0.5 * cos(_waveCtrl.value * 2 * pi);
                                final opacity = 0.35 + 0.65 * blink;
                                final scale = 0.75 + 0.25 * blink;
                                return Opacity(
                                  opacity: opacity,
                                  child: Transform.scale(
                                    scale: scale,
                                    child: Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: _listening ? QtColors.danger : QtColors.blue500,
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                            const SizedBox(width: 7),
                            const QtSvgIcon(QtIcon.birdSm, size: 17, color: QtColors.blue500),
                            const SizedBox(width: 6),
                            Text(
                              statusText,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: QtColors.blue700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Frosted live transcript card
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(18, 17, 18, 17),
                        decoration: BoxDecoration(
                          color: const Color(0xE6FFFFFF),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: const Color(0x2E38A3F1)),
                          boxShadow: const [
                            BoxShadow(
                              color: Color(0x381F87D8),
                              blurRadius: 30,
                              spreadRadius: -14,
                              offset: Offset(0, 12),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '实时语音转写',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: QtColors.blue600,
                                  ),
                                ),
                                Text(
                                  '普通话 · 自动断句',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: QtColors.blue600,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 9),
                            TextField(
                              controller: _transcriptController,
                              minLines: 3,
                              maxLines: 4,
                              onChanged: (_) => setState(() => _errorHint = null),
                              style: const TextStyle(
                                fontSize: 17.5,
                                fontWeight: FontWeight.w600,
                                height: 1.55,
                                color: QtColors.ink,
                              ),
                              decoration: const InputDecoration.collapsed(
                                hintText: '直接说出目的地、天数、预算和偏好，也可以点击下方「试说」快速体验…',
                                hintStyle: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w500,
                                  height: 1.55,
                                  color: QtColors.inkTertiary,
                                ),
                              ),
                            ),
                            if (previewTags.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              Wrap(
                                spacing: 6,
                                runSpacing: 6,
                                children: [
                                  for (final tag in previewTags)
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: QtColors.blue50,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: QtColors.blue200),
                                      ),
                                      child: Text(
                                        '✓ $tag',
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w600,
                                          color: QtColors.blue700,
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),

                      if (_errorHint != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: QtColors.dangerBg,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _errorHint!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                              color: QtColors.danger,
                            ),
                          ),
                        ),
                      ],

                      const Spacer(),

                      // 13-bar live glacier wave matching CSS @keyframes waveBar (1.2s ease-in-out)
                      SizedBox(
                        height: 36,
                        child: AnimatedBuilder(
                          animation: _waveCtrl,
                          builder: (_, _) {
                            return Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                for (var i = 0; i < 13; i++)
                                  Builder(
                                    builder: (_) {
                                      final phase = (_waveCtrl.value + _barPhaseOffset(i)) % 1.0;
                                      final wave = 0.5 - 0.5 * cos(phase * 2 * pi);
                                      final height = (10.0 + wave * 22.0 * _micBoost).clamp(
                                        10.0,
                                        36.0,
                                      );
                                      final opacity = 0.55 + wave * 0.45;
                                      return Opacity(
                                        opacity: opacity,
                                        child: Container(
                                          width: 4,
                                          height: height,
                                          margin: const EdgeInsets.symmetric(horizontal: 2.5),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(99),
                                            gradient: const LinearGradient(
                                              begin: Alignment.topCenter,
                                              end: Alignment.bottomCenter,
                                              colors: [Color(0xFF62C0FA), Color(0xFF2E99EC)],
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                              ],
                            );
                          },
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Try-saying preset chips
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final preset in _voicePresets)
                            Material(
                              color: const Color(0xD9FFFFFF),
                              borderRadius: BorderRadius.circular(999),
                              child: InkWell(
                                onTap: () => _applyPreset(preset.text),
                                borderRadius: BorderRadius.circular(999),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: QtColors.blue100),
                                  ),
                                  child: Text(
                                    '试说：${preset.label}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: QtColors.inkSub,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // 3-button voice control bar with animated pulseRing around center orb
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            _VoiceSideButton(
                              icon: QtIcon.keyboard,
                              semanticLabel: '切回文字',
                              onTap: () => context.pushReplacement('/assistant/chat'),
                            ),
                            Semantics(
                              button: true,
                              label: _listening ? '停止录音' : '开始录音',
                              child: GestureDetector(
                                onTap: _listening ? _stopListening : _startListening,
                                child: SizedBox(
                                  width: 104,
                                  height: 104,
                                  child: Stack(
                                    alignment: Alignment.center,
                                    children: [
                                      // Pulsing outer ring matching CSS .voice-main-orb::before (2.2s pulseRing)
                                      AnimatedBuilder(
                                        animation: _pulseCtrl,
                                        builder: (_, _) {
                                          final raw = _pulseCtrl.value;
                                          final eased = Curves.easeOut.transform(raw);
                                          final scale = 0.92 + (1.24 - 0.92) * eased;
                                          final opacity = raw <= 0.7
                                              ? 0.9 - (0.75 * (raw / 0.7))
                                              : 0.15 * (1.0 - (raw - 0.7) / 0.3);
                                          return Opacity(
                                            opacity: opacity.clamp(0.0, 1.0),
                                            child: Transform.scale(
                                              scale: scale,
                                              child: Container(
                                                width: 98,
                                                height: 98,
                                                decoration: BoxDecoration(
                                                  shape: BoxShape.circle,
                                                  border: Border.all(
                                                    color: _listening
                                                        ? const Color(0x4DE55B65)
                                                        : const Color(0x4738A3F1),
                                                    width: 2,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                      Container(
                                        width: 78,
                                        height: 78,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          gradient: _listening
                                              ? const LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [Color(0xFFF06B74), Color(0xFFD94A54)],
                                                )
                                              : QtColors.orbGradient,
                                          boxShadow: const [
                                            BoxShadow(
                                              color: Color(0x8F38A3F1),
                                              blurRadius: 34,
                                              spreadRadius: -8,
                                              offset: Offset(0, 16),
                                            ),
                                          ],
                                        ),
                                        alignment: Alignment.center,
                                        child: _listening
                                            ? const Icon(
                                                Icons.stop_rounded,
                                                size: 36,
                                                color: Colors.white,
                                              )
                                            : const QtSvgIcon(
                                                QtIcon.mic,
                                                size: 32,
                                                color: Colors.white,
                                              ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            _VoiceSideButton(
                              icon: QtIcon.check,
                              semanticLabel: '进入需求确认',
                              highlighted: true,
                              loading: _parsing,
                              onTap: _confirmAndParse,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        _listening
                            ? '再次点击麦克风停止，或点右侧 ✓ 进入 AI 需求确认'
                            : '点击中间麦克风开始说话，或点右侧 ✓ 进入需求确认',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: QtColors.inkSub,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VoiceSideButton extends StatelessWidget {
  const _VoiceSideButton({
    required this.icon,
    required this.semanticLabel,
    required this.onTap,
    this.highlighted = false,
    this.loading = false,
  });

  final QtIcon icon;
  final String semanticLabel;
  final VoidCallback onTap;
  final bool highlighted;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: highlighted ? QtColors.blue50 : QtColors.surface,
          border: Border.all(
            color: highlighted ? QtColors.blue200 : QtColors.border,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x0F152C42),
              blurRadius: 12,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          shape: const CircleBorder(),
          child: InkWell(
            onTap: loading ? null : onTap,
            customBorder: const CircleBorder(),
            child: SizedBox(
              width: 50,
              height: 50,
              child: Center(
                child: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: QtColors.blue600,
                        ),
                      )
                    : QtSvgIcon(
                        icon,
                        size: 20,
                        color: highlighted ? QtColors.blue600 : QtColors.inkSub,
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _VoicePreview {
  const _VoicePreview({
    this.destination,
    this.daysCount,
    this.companions,
    this.budget,
    this.rhythm,
  });

  final String? destination;
  final int? daysCount;
  final String? companions;
  final int? budget;
  final String? rhythm;
}
