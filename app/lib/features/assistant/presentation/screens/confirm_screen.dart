import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:qingtu_app/core/network/app_error.dart';
import 'package:qingtu_app/core/network/dio_client.dart';
import 'package:qingtu_app/core/theme/qt_colors.dart';
import 'package:qingtu_app/core/widgets/qt_common_widgets.dart';
import 'package:qingtu_app/core/widgets/qt_destination_cover.dart';
import 'package:qingtu_app/core/widgets/qt_icons.dart';
import 'package:qingtu_app/features/assistant/domain/assistant_repository.dart';
import 'package:qingtu_app/features/assistant/presentation/providers/assistant_providers.dart';

const _quickDestinations = <String>[
  '日本 · 冲绳',
  '日本 · 京都',
  '云南 · 大理',
  '新疆 · 阿勒泰',
  '福建 · 泉州',
];

const _companionOptions = <String>['独自出发', '情侣双人', '好友结伴', '家庭亲子'];
const _rhythmOptions = <String>['松弛慢游', '张弛有度', '高效打卡'];
const _styleOptions = <String>[
  '地道美食',
  '自然风光',
  '人文历史',
  '咖啡逛店',
  '小众秘境',
  '摄影出片',
  '温泉疗愈',
];

/// Page 05: AI Parsed Intent Confirmation Screen (/assistant/confirm).
class ConfirmScreen extends ConsumerStatefulWidget {
  const ConfirmScreen({super.key});

  @override
  ConsumerState<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends ConsumerState<ConfirmScreen> {
  late final TextEditingController _destCtrl;
  late String _startDate;
  late int _daysCount;
  late String _companions;
  late int _budget;
  late String _rhythm;
  late List<String> _styles;
  bool _submitting = false;
  Timer? _coverDebounce;
  DestinationCoverPreview? _coverPreview;
  String _lastCoverQuery = '';
  bool _loadingCover = false;
  int _coverRequestSeq = 0;

  @override
  void initState() {
    super.initState();
    final draft = ref.read(draftIntentProvider);
    _destCtrl = TextEditingController(text: draft.destination ?? '');
    _startDate = (draft.startDate != null && draft.startDate!.isNotEmpty)
        ? draft.startDate!
        : _defaultStartDate();
    _daysCount = (draft.daysCount ?? 4).clamp(1, 10);
    _companions = draft.companions ?? '情侣双人';
    _budget = (draft.budget ?? 8000).clamp(1500, 20000);
    _rhythm = draft.rhythm ?? '松弛慢游';
    _styles = draft.styles.isNotEmpty
        ? List<String>.of(draft.styles)
        : <String>['自然风光', '地道美食', '咖啡逛店'];

    final initialDest = _destCtrl.text.trim();
    if (initialDest.isNotEmpty) {
      unawaited(
        Future<void>.microtask(() async {
          if (mounted) await _loadDestinationCover(initialDest);
        }),
      );
    }
  }

  String _defaultStartDate() {
    final target = DateTime.now().add(const Duration(days: 14));
    final y = target.year.toString().padLeft(4, '0');
    final m = target.month.toString().padLeft(2, '0');
    final d = target.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  @override
  void dispose() {
    _coverDebounce?.cancel();
    _destCtrl.dispose();
    super.dispose();
  }

  void _onDestinationChanged(String value) {
    final trimmed = value.trim();
    setState(() {
      if (trimmed.isEmpty) {
        _coverPreview = null;
        _lastCoverQuery = '';
        _loadingCover = false;
      }
    });
    _coverDebounce?.cancel();
    if (trimmed.isEmpty) return;
    _coverDebounce = Timer(const Duration(milliseconds: 380), () {
      if (mounted) unawaited(_loadDestinationCover(trimmed));
    });
  }

  void _selectQuickDestination(String city) {
    _coverDebounce?.cancel();
    setState(() => _destCtrl.text = city);
    unawaited(_loadDestinationCover(city));
  }

  Future<void> _loadDestinationCover(String rawDest) async {
    final dest = rawDest.trim();
    if (dest.isEmpty || dest == _lastCoverQuery) return;
    final reqSeq = ++_coverRequestSeq;
    setState(() => _loadingCover = true);
    final preview = await ref.read(assistantRepositoryProvider).fetchDestinationCover(dest);
    if (!mounted || reqSeq != _coverRequestSeq) return;
    setState(() {
      _coverPreview = preview;
      _lastCoverQuery = dest;
      _loadingCover = false;
    });
  }

  Future<void> _pickDate() async {
    final initial = DateTime.tryParse(_startDate) ?? DateTime.now().add(const Duration(days: 14));
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 730)),
    );
    if (picked != null && mounted) {
      final y = picked.year.toString().padLeft(4, '0');
      final m = picked.month.toString().padLeft(2, '0');
      final d = picked.day.toString().padLeft(2, '0');
      setState(() => _startDate = '$y-$m-$d');
    }
  }

  void _toggleStyle(String tag) {
    setState(() {
      if (_styles.contains(tag)) {
        _styles.remove(tag);
      } else {
        _styles.add(tag);
      }
    });
  }

  String _generateIdempotencyKey() {
    final r = Random.secure();
    final hex = List<int>.generate(12, (_) => r.nextInt(256))
        .map((b) => b.toRadixString(16).padLeft(2, '0'))
        .join();
    return 'qt-gen-$hex';
  }

  Future<void> _submitGenerate() async {
    if (_destCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先填写目的地')),
      );
      return;
    }

    setState(() => _submitting = true);
    final updated = ref.read(draftIntentProvider).copyWith(
          destination: _destCtrl.text.trim(),
          startDate: _startDate,
          daysCount: _daysCount,
          budget: _budget,
          companions: _companions,
          rhythm: _rhythm,
          styles: List<String>.unmodifiable(_styles),
        );
    ref.read(draftIntentProvider.notifier).applyIntent(updated);

    try {
      await ensureAuthenticated(ref.read(tokenStorageProvider));
      final job = await ref.read(assistantRepositoryProvider).submitGeneration(
            intent: updated,
            idempotencyKey: _generateIdempotencyKey(),
          );
      if (mounted) {
        context.go('/generate/${job.jobId}?tripId=${job.tripId}');
      }
    } on AppError catch (err) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(err.message)));
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final draft = ref.watch(draftIntentProvider);
    final isVoice = draft.inputSource == 'voice';
    final rawNote = (draft.rawInput != null && draft.rawInput!.trim().isNotEmpty)
        ? draft.rawInput!.trim()
        : '帮我定制一份轻松顺路的旅行计划';
    final displayNote = rawNote.length > 62 ? '${rawNote.substring(0, 62)}…' : rawNote;

    final destText = _destCtrl.text.trim();
    final summary =
        '${destText.isEmpty ? '待填目的地' : destText} · $_daysCount天 · $_companions · ¥${formatYen(_budget)}';

    return Scaffold(
      backgroundColor: QtColors.canvas,
      body: Stack(
        children: [
          Column(
            children: [
              QtAppNav(
                title: 'AI 需求解析确认',
                leading: QtNavIconButton(
                  icon: QtIcon.back,
                  semanticLabel: '返回',
                  onTap: () {
                    if (context.canPop()) {
                      context.pop();
                    } else {
                      context.go(isVoice ? '/assistant/voice' : '/assistant/chat');
                    }
                  },
                ),
                trailing: QtNavTextButton(
                  label: '重说',
                  onTap: () => context.pushReplacement('/assistant/voice'),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 132),
                  children: [
                    // Source quote banner
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFEAF6FF), Color(0xFFF4FAFF)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: QtColors.blue200),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color: QtColors.blue500,
                              borderRadius: BorderRadius.circular(9),
                            ),
                            alignment: Alignment.center,
                            child: QtSvgIcon(
                              isVoice ? QtIcon.mic : QtIcon.keyboard,
                              size: 15,
                              color: Colors.white,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '来自你的${isVoice ? '语音输入' : '文字对话'} · AI 已自动填好以下参数',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: QtColors.blue700,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '“$displayNote”',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    height: 1.45,
                                    color: QtColors.ink,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Card 1: Destination
                    QtCard(
                      padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
                      radius: 18,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FormCardHeader(
                            icon: QtIcon.pin,
                            label: '目的地',
                            hint: '可手动修改',
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 2),
                            decoration: BoxDecoration(
                              color: QtColors.surfaceSoft,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(color: QtColors.border, width: 1.5),
                            ),
                            child: Row(
                              children: [
                                const QtSvgIcon(QtIcon.pin, size: 15, color: QtColors.blue500),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: TextField(
                                    controller: _destCtrl,
                                    onChanged: _onDestinationChanged,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                      color: QtColors.ink,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText: '输入城市或地区',
                                      hintStyle: TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w400,
                                        color: QtColors.inkTertiary,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding: EdgeInsets.symmetric(vertical: 10),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 9),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final city in _quickDestinations)
                                QtChip(
                                  label: city.split('·').last.trim(),
                                  selected: destText == city || destText == city.split('·').last.trim(),
                                  onTap: () => _selectQuickDestination(city),
                                ),
                            ],
                          ),
                          if (destText.isNotEmpty) ...[
                            const SizedBox(height: 11),
                            _DestinationCoverPreviewCard(
                              destination: destText,
                              preview: _coverPreview,
                              loading: _loadingCover,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Card 2: Start Date & Days Stepper
                    QtCard(
                      padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
                      radius: 18,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _FormCardHeader(
                            icon: QtIcon.calendar,
                            label: '出发日期与天数',
                            hint: formatDateRange(_startDate, _daysCount),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: Semantics(
                                  button: true,
                                  label: '选择出发日期',
                                  child: InkWell(
                                    onTap: _pickDate,
                                    borderRadius: BorderRadius.circular(14),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 11,
                                        vertical: 9,
                                      ),
                                      decoration: BoxDecoration(
                                        color: QtColors.surfaceSoft,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(color: QtColors.border),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          const Text(
                                            '出发日期',
                                            style: TextStyle(
                                              fontSize: 10.5,
                                              color: QtColors.inkTertiary,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Row(
                                            children: [
                                              Expanded(
                                                child: Text(
                                                  _startDate,
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w600,
                                                    color: QtColors.ink,
                                                  ),
                                                ),
                                              ),
                                              const QtSvgIcon(
                                                QtIcon.calendar,
                                                size: 13,
                                                color: QtColors.blue500,
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 9),
                              SizedBox(
                                width: 124,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: QtColors.surfaceSoft,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(color: QtColors.border),
                                  ),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        '天数',
                                        style: TextStyle(
                                          fontSize: 10.5,
                                          color: QtColors.inkTertiary,
                                        ),
                                      ),
                                      const SizedBox(height: 3),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                        children: [
                                          _StepperButton(
                                            label: '−',
                                            semanticLabel: '减少天数',
                                            enabled: _daysCount > 1,
                                            onTap: () => setState(() => _daysCount--),
                                          ),
                                          Text(
                                            '$_daysCount 天',
                                            style: const TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w700,
                                              color: QtColors.ink,
                                            ),
                                          ),
                                          _StepperButton(
                                            label: '+',
                                            semanticLabel: '增加天数',
                                            enabled: _daysCount < 10,
                                            onTap: () => setState(() => _daysCount++),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Card 3: Companions & Budget Slider
                    QtCard(
                      padding: const EdgeInsets.fromLTRB(15, 14, 15, 12),
                      radius: 18,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FormCardHeader(
                            icon: QtIcon.users,
                            label: '同行人与预算',
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final item in _companionOptions)
                                QtChip(
                                  label: item,
                                  selected: _companions == item,
                                  onTap: () => setState(() => _companions = item),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                '人均预算',
                                style: TextStyle(fontSize: 12.5, color: QtColors.inkSub),
                              ),
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 9,
                                      vertical: 2.5,
                                    ),
                                    decoration: BoxDecoration(
                                      color: QtColors.blue50,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                    child: Text(
                                      getBudgetTier(_budget),
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: QtColors.blue700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Text(
                                    '¥${formatYen(_budget)}',
                                    style: const TextStyle(
                                      fontSize: 17,
                                      fontWeight: FontWeight.w700,
                                      color: QtColors.blue600,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          Slider(
                            value: _budget.clamp(1500, 20000).toDouble(),
                            min: 1500,
                            max: 20000,
                            divisions: 37,
                            onChanged: (v) {
                              setState(() => _budget = (v / 500).round() * 500);
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Card 4: Rhythm Segmented Bar & Style Multi-select
                    QtCard(
                      padding: const EdgeInsets.fromLTRB(15, 14, 15, 14),
                      radius: 18,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const _FormCardHeader(
                            icon: QtIcon.sparkle,
                            label: '节奏与兴趣标签',
                          ),
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: QtColors.surfaceSoft,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: QtColors.border),
                            ),
                            child: Row(
                              children: [
                                for (final r in _rhythmOptions)
                                  Expanded(
                                    child: GestureDetector(
                                      onTap: () => setState(() => _rhythm = r),
                                      child: AnimatedContainer(
                                        duration: const Duration(milliseconds: 160),
                                        padding: const EdgeInsets.symmetric(vertical: 8),
                                        decoration: BoxDecoration(
                                          color: _rhythm == r
                                              ? QtColors.surface
                                              : Colors.transparent,
                                          borderRadius: BorderRadius.circular(9),
                                          boxShadow: _rhythm == r
                                              ? const [
                                                  BoxShadow(
                                                    color: Color(0x1F1F87D8),
                                                    blurRadius: 10,
                                                    offset: Offset(0, 3),
                                                  ),
                                                ]
                                              : null,
                                        ),
                                        alignment: Alignment.center,
                                        child: Text(
                                          r,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: _rhythm == r
                                                ? FontWeight.w700
                                                : FontWeight.w500,
                                            color: _rhythm == r
                                                ? QtColors.blue600
                                                : QtColors.inkSub,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              for (final tag in _styleOptions)
                                QtChip(
                                  label: tag,
                                  selected: _styles.contains(tag),
                                  onTap: () => _toggleStyle(tag),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          // Frosted bottom dock
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: QtBottomDock(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    summary,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w500,
                      color: QtColors.inkSub,
                    ),
                  ),
                  const SizedBox(height: 8),
                  QtPrimaryCta(
                    label: '确认并由 AI 生成行程',
                    icon: QtIcon.sparkle,
                    loading: _submitting,
                    onPressed: _submitGenerate,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FormCardHeader extends StatelessWidget {
  const _FormCardHeader({
    required this.icon,
    required this.label,
    this.hint,
  });

  final QtIcon icon;
  final String label;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: QtColors.blue50,
                borderRadius: BorderRadius.circular(7),
              ),
              alignment: Alignment.center,
              child: QtSvgIcon(icon, size: 14.5, color: QtColors.blue600),
            ),
            const SizedBox(width: 7),
            Text(
              label,
              style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: QtColors.ink,
              ),
            ),
          ],
        ),
        if (hint != null)
          Text(
            hint!,
            style: const TextStyle(
              fontSize: 12,
              color: QtColors.inkTertiary,
            ),
          ),
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({
    required this.label,
    required this.semanticLabel,
    required this.enabled,
    required this.onTap,
  });

  final String label;
  final String semanticLabel;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: QtColors.surface,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: enabled ? onTap : null,
          customBorder: const CircleBorder(),
          child: Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: QtColors.border),
            ),
            alignment: Alignment.center,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                height: 1,
                color: enabled ? QtColors.blue600 : QtColors.inkTertiary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DestinationCoverPreviewCard extends StatelessWidget {
  const _DestinationCoverPreviewCard({
    required this.destination,
    required this.preview,
    required this.loading,
  });

  final String destination;
  final DestinationCoverPreview? preview;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final hasPhoto = preview?.hasPhoto ?? false;
    final landmark = preview?.landmarkName;
    final caption = loading && preview == null
        ? '正在匹配目的地代表地标实景…'
        : (landmark != null && landmark.isNotEmpty)
            ? '代表地标 · $landmark'
            : '首页将自动展示该城市双尺寸封面';

    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: QtColors.surfaceSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: QtColors.blue100),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 92,
              height: 50,
              child: QtDestinationCover.hero(
                destination: destination,
                imageUrl: preview?.coverImageUrl,
                showTopScrim: false,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        destination,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: QtColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: hasPhoto ? QtColors.blue50 : QtColors.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: hasPhoto ? QtColors.blue200 : QtColors.border,
                        ),
                      ),
                      child: Text(
                        hasPhoto ? '地标实景' : '城市封面',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: hasPhoto ? QtColors.blue700 : QtColors.inkSub,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    color: QtColors.inkSub,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
