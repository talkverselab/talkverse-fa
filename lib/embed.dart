import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'core/display_feature_inset.dart';
import 'core/embed_env.dart';
import 'core/l10n.dart';
import 'core/theme.dart';
import 'data/account.dart';
import 'data/db/app_database.dart';
import 'data/db/seed_loader.dart';
import 'data/purchase.dart';
import 'screens/main_screen.dart';
import 'screens/sync_screen.dart';
import 'services/achievement_service.dart';
import 'services/content_sync.dart';
import 'services/dialogue_audio.dart';
import 'services/script_sync.dart';
import 'services/usage.dart';
import 'services/tts_service.dart';
import 'services/audio_service.dart';
import 'services/speech_service.dart';
import 'screens/ui_lang_select_screen.dart';
import 'services/turn_lemmas.dart';
import 'services/ko_reading.dart';
import 'services/learner_prefs.dart';

export 'core/embed_env.dart' show embedded;

/// 통합 앱(Talkverse) 연결점 — 2026-11-09, ~/talkverse/talkverse-app/EMBED_GUIDE.md(일본어앱 d0da8b6 와 같은 틀).
/// 단독 앱 `main()` 도 이 두 함수를 쓴다: `await embedInit(standalone: true)` → `runApp(embedApp())`.
/// 통합 앱: `await embedInit()` → 이 언어 화면을 열 때 `embedApp(onSwitchLanguage: …)`.

late final AppDatabase appDb;
bool _inited = false;

/// 켤 때 오래 걸리는 일(자료 넣기·서버 원고·그림 목록)의 결과 — null 이면 아직 하는 중(시작 화면), 끝나면 내려받기 화면을 띄울지.
final ValueNotifier<bool?> _startup = ValueNotifier(null);

/// 기본 자료를 넣지 못해 배울 자료가 하나도 없으면 그 내용 — 첫 화면에서 안내와 「다시 시도」(아랍어앱에서 옮김, 12-27).
final ValueNotifier<String?> startupError = ValueNotifier(null);

/// 「다른 언어 배우기」 — 통합 앱이 넘긴 콜백(없으면 메뉴를 안 보인다).
VoidCallback? switchLanguage;

/// 초기화 전부(화면 방향·runApp 제외). 여러 번 불러도 한 번만 한다.
Future<void> embedInit({bool standalone = false}) async {
  if (_inited) return;
  _inited = true;
  embedded = !standalone;
  WidgetsFlutterBinding.ensureInitialized();
  appDb = AppDatabase();
  await KoReadingPrefs.load();
  await UiLang.init(); // 화면 언어(설명 언어) — 번역 묶음은 서버 원고로도 받는다
  await LearnerPrefs.load();
  await AchievementService.instance.load();
  // Talkverse ID(선택 로그인) — 기다리지 않는다(오프라인이어도 앱은 바로 뜬다)
  Account.load();
  WidgetsBinding.instance.addObserver(_PauseMedia()); // 앱이 뒤로 가면 소리·마이크 멈춤(외부 리뷰 12-13)
  Usage.init().ignore(); // 화면 열람 기록(환불 규정의 열람률) — 실패해도 앱에는 영향 없음
  // 스토어 결제 — 통합 앱이면 구매 스트림은 공용 결제가 넘겨준다(Purchase.ownStream = false)
  Purchase.ownStream = standalone;
  // 가격·상품 ID = Talkverse 공통(~/talkverse/PRICING.md, 2026-11-09 확정). 스토어 등록은 사용자(docs/store/STORE_PRODUCTS.md).
  Purchase.configure('fa', kPlans);
  unawaited(_startupWork().then((sync) => _startup.value = sync)); // 기다리지 않는다 — 시작 화면을 먼저 그린다(12-25)
}

/// 기본 자료 넣기. 실패해도 앞서 넣은 자료가 남아 있으면 그대로 연다(다음 실행 때 다시 넣는다) — 업데이트 때 실패한 사람을 막아 세우지 않는다.
Future<void> _seed() async {
  try {
    await SeedLoader(appDb).seedIfNeeded();
    startupError.value = null;
  } catch (e) {
    debugPrint('seed 실패 $e');
    var usable = false;
    try {
      usable = await SeedLoader(appDb).turnCount() > 0 && await SeedLoader(appDb).wordCount() > 0;
    } catch (_) {}
    startupError.value = usable ? null : '$e';
  }
}

/// 켤 때 오래 걸리는 일 — 시작 화면을 그려 둔 채 셋을 함께 한다. 무엇이 실패하거나 늦어도 앱은 열린다.
Future<bool> _startupWork() async {
  // 회화 원고는 켤 때마다 무조건 서버 판을 확인해 받는다 — 그림·음성 내려받기(선택·「나중에」)와 따로(일본어앱 빌드 114, 2026-11-18 전달).
  // startupWait 까지만 기다리고 앱을 연다(받기는 뒤에서 이어지고, 끝나면 회화 목록과 번역 묶음을 다시 읽는다).
  Future<void> script() async {
    try {
      final got = ScriptSync.instance.refresh().then((changed) async {
        if (changed) await UiLang.reload();
      });
      await got.timeout(ScriptSync.startupWait);
    } catch (_) {}
  }

  // 그림(장면 컷·단어 그림) 기기 내려받기: 버전이 다르면 로딩 화면에서 받고 시작(2026-11-04)
  Future<bool> art() async {
    try {
      final v = WidgetsBinding.instance.platformDispatcher.views.first;
      final wide = v.physicalSize.shortestSide / v.devicePixelRatio >= 600;
      return await ContentSync.instance.init(large: wide).timeout(const Duration(seconds: 5));
    } catch (_) {
      return false;
    }
  }

  final (_, _, sync) = await (_seed(), script(), art()).wait;
  unawaited(TurnLemmas.init()); // 회화 줄의 낱말 표(새 낱말 줄·「누적 단어 포함」)
  unawaited(DialogueAudio.instance.init()); // 회화 녹음 목록 — 뒤에서 받는다(없으면 기기 음성)
  return sync;
}

/// runApp 에 넘기는 위젯(통합 앱은 이 언어 화면으로). [onSwitchLanguage] 가 있으면 프로필 맨 위에 「다른 언어 배우기」.
/// [onOrientation] = 단독 앱이 화면 방향을 다시 계산할 때(통합 앱은 넘기지 않는다).
Widget embedApp({VoidCallback? onSwitchLanguage, void Function(double shortest)? onOrientation}) {
  switchLanguage = onSwitchLanguage;
  return PersianUniverseApp(startup: _startup, onOrientation: onOrientation);
}

class PersianUniverseApp extends StatelessWidget {
  /// 켤 때 할 일의 결과(null = 하는 중 → 시작 화면, true = 그림 내려받기 화면부터).
  final ValueListenable<bool?> startup;
  final void Function(double shortest)? onOrientation;
  const PersianUniverseApp({super.key, required this.startup, this.onOrientation});

  @override
  Widget build(BuildContext context) {
    // 표시 언어가 바뀌면 key 가 바뀌어 앱 전체가 새로 그려진다 (홈으로 돌아감).
    return ValueListenableBuilder<String>(
      valueListenable: UiLang.notifier,
      builder: (context, lang, _) => MaterialApp(
        key: ValueKey(lang),
        scaffoldMessengerKey: TtsService.messenger,
        title: tr('페르시아어유니버스'),
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light(),
        darkTheme: AppTheme.dark(),
        themeMode: ThemeMode.light,
        // 아이폰 Dynamic Type·갤럭시 글자 크기 설정이 커도 타일이 깨지지 않게 1.2배까지만
        builder: (context, child) {
          final mq = MediaQuery.of(context);
          if (onOrientation != null) WidgetsBinding.instance.addPostFrameCallback((_) => onOrientation!(mq.size.shortestSide));
          return MediaQuery(
            data: mq.copyWith(textScaler: mq.textScaler.clamp(maxScaleFactor: 1.2)),
            // 두 화면 기기(듀오)·좌우 시스템 여백 — 모든 화면 공통(외부 리뷰 12-13, vi 판)
            child: DisplayFeatureInset(child: child ?? const SizedBox.shrink()),
          );
        },
        // 첫 실행 순서(12-08 통일): 내려받기 → 화면 언어 고르기 → 홈
        home: ListenableBuilder(
          listenable: Listenable.merge([startup, startupError]),
          builder: (_, _) {
            final sync = startup.value;
            if (sync == null) return const StartingScreen();
            if (startupError.value != null) return const StartupErrorScreen();
            return sync && !SyncScreen.passed ? const SyncScreen(next: _FirstLang(child: MainScreen())) : const _FirstLang(child: MainScreen());
          },
        ),
      ),
    );
  }
}

/// 켤 때 할 일을 하는 동안 바로 보이는 시작 화면 — 화면 언어를 고르기 전일 수 있어 글자는 배우는 말 이름만.
class StartingScreen extends StatelessWidget {
  const StartingScreen({super.key});
  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppColors.washi,
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('فارسی', locale: Locale('fa'), textDirection: TextDirection.rtl, style: TextStyle(fontSize: 40, fontWeight: FontWeight.w800, color: AppColors.sumi)),
            SizedBox(height: 24),
            SizedBox(width: 28, height: 28, child: CircularProgressIndicator(strokeWidth: 3, color: AppColors.muted)),
          ]),
        ),
      );
}

/// 기본 자료를 넣지 못했을 때 — 빈 앱을 여는 대신 안내와 「다시 시도」. 성공하면 [startupError] 가 비어 다음 화면으로 넘어간다.
class StartupErrorScreen extends StatefulWidget {
  const StartupErrorScreen({super.key});
  @override
  State<StartupErrorScreen> createState() => _StartupErrorScreenState();
}

class _StartupErrorScreenState extends State<StartupErrorScreen> {
  bool _busy = false;

  Future<void> _retry() async {
    setState(() => _busy = true);
    await _seed();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(tr('학습 자료를 준비하지 못했어요'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                const SizedBox(height: 8),
                Text(tr('저장 공간이 부족하지 않은지 확인한 뒤 다시 시도해 주세요. 계속 안 되면 앱을 지웠다가 다시 설치해 주세요.'),
                    textAlign: TextAlign.center, style: const TextStyle(height: 1.5, color: AppColors.sumiLight)),
                const SizedBox(height: 18),
                FilledButton(onPressed: _busy ? null : _retry, child: Text(tr('다시 시도'))),
              ]),
            ),
          ),
        ),
      );
}

/// 처음 켰을 때 화면 언어를 고르게 하고(한 번), 고르면 본 화면으로.
class _FirstLang extends StatefulWidget {
  final Widget child;
  const _FirstLang({required this.child});
  @override
  State<_FirstLang> createState() => _FirstLangState();
}

class _FirstLangState extends State<_FirstLang> {
  @override
  Widget build(BuildContext context) => UiLang.chosen ? widget.child : UiLangSelectScreen(onDone: () => setState(() {}));
}

/// 앱이 뒤로 갈 때(전화·홈 단추) 재생 중인 소리와 듣고 있는 마이크를 멈춘다.
class _PauseMedia with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.paused && state != AppLifecycleState.hidden) return;
    TtsService.instance.stop().ignore();
    AudioService.instance.stop().ignore();
    DialogueAudio.instance.stop().ignore();
    SpeechService.instance.cancel().ignore();
  }
}
