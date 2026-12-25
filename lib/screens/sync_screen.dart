import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/content_sync.dart';
import '../widgets/spanish_decor.dart';

/// 그림(장면 컷·단어 그림) 내려받기 화면 — 묻지 않고 받지 않는다(외부 리뷰 12-13): 개수·크기를 먼저 보이고 「받기」를 눌렀을 때 시작.
/// 「나중에」·「멈추고 앱 열기」 = 정말 멈춘다. 같은 그림 버전으로는 켤 때 다시 묻지 않고, 프로필 설정의 「그림 내려받기」에서 이어 받는다(12-25).
/// [next] 가 있으면 첫 실행 화면(끝나면 그리로), 없으면 설정에서 연 화면(끝나면 닫힘).
class SyncScreen extends StatefulWidget {
  final Widget? next;
  const SyncScreen({super.key, this.next});

  /// 이번 실행에서 이 화면을 이미 지났는가 — 화면 언어를 고르면 앱 전체가 다시 그려지는데, 그때 다시 뜨지 않게.
  static bool passed = false;

  @override
  State<SyncScreen> createState() => _SyncScreenState();
}

class _SyncScreenState extends State<SyncScreen> {
  final _sync = ContentSync.instance;
  bool _left = false, _started = false, _listing = false;
  int _failed = 0;
  late (int, int) _size = _sync.estimate; // 받는 동안 줄어들지 않게 시작할 때 값

  bool get _settings => widget.next == null;

  @override
  void initState() {
    super.initState();
    if (!_sync.listed) _list();
  }

  /// 뒤로 가기로 나가도 뒤에서 계속 받지 않는다. 나가는 순간 한 번만 — dispose 는 늦게 와서 다시 연 화면의 받기를 끊을 수 있다.
  void _popped(bool didPop, Object? _) {
    if (didPop && _started && !_left) _sync.cancel();
  }

  /// 켤 때 목록을 못 받았으면 여기서 다시 받는다.
  Future<void> _list() async {
    setState(() => _listing = true);
    await _sync.ensureListed();
    if (!mounted) return;
    setState(() {
      _listing = false;
      _size = _sync.estimate;
    });
  }

  void _start() {
    setState(() {
      _started = true;
      _failed = 0;
      _size = _sync.estimate;
    });
    _sync.download().then((_) {
      if (!mounted || _left) return;
      final left = _sync.missing;
      left > 0 ? setState(() => _failed = left) : _go();
    });
  }

  void _later() {
    _sync.later().ignore();
    _go();
  }

  void _go() {
    if (_left) return;
    _left = true;
    final next = widget.next;
    if (next == null) {
      Navigator.of(context).pop();
      return;
    }
    SyncScreen.passed = true;
    Navigator.of(context).pushReplacement(PageRouteBuilder(
      pageBuilder: (_, _, _) => next,
      transitionsBuilder: (_, a, _, child) => FadeTransition(opacity: a, child: child),
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }

  static const _body = TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.5);

  Widget _note(String t, [TextStyle style = _body]) => Padding(padding: const EdgeInsets.only(bottom: 8), child: Text(t, textAlign: TextAlign.center, style: style));

  Widget _primary(String t, VoidCallback f) => Padding(
        padding: const EdgeInsets.only(top: 12, bottom: 10),
        child: FilledButton(
          onPressed: f,
          style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, minimumSize: const Size.fromHeight(50), shape: const StadiumBorder()),
          child: Text(t, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w800)),
        ),
      );

  Widget _secondary(String t, VoidCallback f) => OutlinedButton(
        onPressed: f,
        style: OutlinedButton.styleFrom(foregroundColor: AppColors.sumi, minimumSize: const Size.fromHeight(46), side: const BorderSide(color: AppColors.line), shape: const StadiumBorder()),
        child: Text(t, textAlign: TextAlign.center, style: const TextStyle(fontWeight: FontWeight.w700)),
      );

  List<Widget> _ask() {
    if (_listing) return const [Center(child: CircularProgressIndicator(color: AppColors.beni))];
    if (!_sync.listed) {
      return [
        _note(tr('네트워크에 연결하지 못했습니다. 와이파이·데이터를 확인해 주세요.')),
        _primary(tr('다시 시도'), _list),
        _secondary(_settings ? tr('닫기') : tr('앱 열기'), _go),
      ];
    }
    final (n, mb) = _size;
    return [
      _note(trf('그림 {0}장 · 약 {1}MB', [n, mb]), const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
      if (!_settings) _note(tr('처음 한 번만 그림을 내려받습니다. 다음부터는 바로 열립니다.')),
      _note(tr('모바일 데이터를 쓰는 중이면 요금이 들 수 있어요. Wi-Fi 에서 받는 것을 권해요.')),
      if (!_settings) _note(tr('나중에 프로필의 「그림 내려받기」에서 이어 받을 수 있어요.')),
      _primary(tr('받기'), _start),
      _secondary(_settings ? tr('닫기') : tr('나중에 — 받지 않고 앱 열기'), _later),
    ];
  }

  List<Widget> _progress(SyncProgress p) => [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(value: p.total == 0 ? null : p.ratio, minHeight: 10, backgroundColor: AppColors.washiDeep, color: AppColors.beni),
        ),
        const SizedBox(height: 10),
        _note('${p.done} / ${p.total}', const TextStyle(fontSize: 12, color: AppColors.muted)),
        if (_failed > 0) ...[
          _note(trf('그림 {0}장을 받지 못했어요.', [_failed]), const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.beni)),
          _primary(tr('다시 시도'), _start),
          _secondary(_settings ? tr('닫기') : tr('앱 열기'), _later),
        ] else ...[
          const SizedBox(height: 14),
          _secondary(_settings ? tr('멈추기') : tr('멈추고 앱 열기'), _later),
        ],
      ];

  @override
  Widget build(BuildContext context) => PopScope(onPopInvokedWithResult: _popped, child: Scaffold(
        backgroundColor: AppColors.washi,
        appBar: _settings ? AppBar(backgroundColor: AppColors.washi) : null, // 뒤로 가기
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: ValueListenableBuilder<SyncProgress>(
                  valueListenable: _sync.progress,
                  builder: (context, p, _) => Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Center(child: GradText(tr('페르시아어유니버스'), style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900))),
                    const SizedBox(height: 28),
                    _note(_started && _failed == 0 ? tr('그림을 내려받는 중') : tr('그림 내려받기'), const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                    const SizedBox(height: 6),
                    ...(_started ? _progress(p) : _ask()),
                  ]),
                ),
              ),
            ),
          ),
        ),
      ));
}
