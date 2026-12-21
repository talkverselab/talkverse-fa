import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../services/access.dart';
import '../services/ko_reading.dart';
import '../widgets/glyph_sheet.dart';
import '../core/platform.dart';
import '../core/pane.dart';
import '../core/theme.dart';
import '../services/dialogue_service.dart';
import '../services/learner_prefs.dart';
import '../services/dialogue_audio.dart';
import '../widgets/episode_intro.dart';
import '../widgets/episode_locked_notice.dart';
import '../services/tts_service.dart';
import '../services/turn_lemmas.dart';
import '../widgets/episode_play_pane.dart';
import '../widgets/spanish_decor.dart';
import '../services/usage.dart';
import 'dialogue_card_screen.dart';

/// 회화 홈(주제 목록) → 편 목록 → 편 화면 — 일본어앱 Grok UXUI 시안 02 「만화책 읽기형」을 옮김(2026-11-02).
/// 지금 회화는 옛 L1 이야기 2편뿐(dialogue_service.dart). 맞춤 회화·왕초보/초보 전환은 새 회화 구조가 들어온 뒤.
/// 아이패드: 홈 맨 위 「오늘의 컷」, 편 화면 = 왼쪽 대화 스크립트 + 오른쪽 큰 장면 컷(말풍선) + 하단 재생 컨트롤.
/// 폰: 각 단계가 push, 재생은 전체 화면(컷 위·스크립트 아래).
class DialogueHomeScreen extends StatefulWidget {
  const DialogueHomeScreen({super.key});
  @override
  State<DialogueHomeScreen> createState() => _DialogueHomeScreenState();
}

class _DialogueHomeScreenState extends State<DialogueHomeScreen> {
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    DialogueService.instance.ensureLoaded().then((_) {
      if (mounted) setState(() => _loading = false);
    });
    DialogueService.instance.revision.addListener(_reload);
  }

  // 서버 원고를 뒤에서 받아 다시 읽었으면 목록을 새로 그린다
  void _reload() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    DialogueService.instance.revision.removeListener(_reload);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final svc = DialogueService.instance;
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Text(tr('회화'), style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w800, fontSize: 16)),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.beni))
          : ListView(
              padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)),
              children: [
                const _TodayCut(),
                const SizedBox(height: 10),
                if (svc.essentials.isNotEmpty) ...[
                  _EssentialRow(count: svc.essentials.length, onTap: () => openPane(context, (_) => const DialogueListScreen(region: '', island: '', essential: true))),
                  const SizedBox(height: 4),
                ],
                for (final lv in svc.regions)
                  if (svc.count(lv) > 0) ...[
                    _LevelHeader(lv: lv, count: svc.count(lv)),
                    for (final isl in svc.islandsOf(lv))
                      if (svc.list(region: lv, island: isl).any((d) => !d.essential))
                        _IslandRow(
                          lv: lv,
                          island: isl,
                          count: svc.list(region: lv, island: isl).where((d) => !d.essential).length,
                          onTap: () => openPane(context, (_) => DialogueListScreen(region: lv, island: isl)),
                        ),
                    const SizedBox(height: 10),
                  ],
              ],
            ),
    );
  }
}

/// 「오늘의 컷」 — 마지막으로 열었던 편(없으면 현재 레벨 첫 편)의 장면 컷 + 읽기 시작(시안 02 홈).
class _TodayCut extends StatelessWidget {
  const _TodayCut();

  @override
  Widget build(BuildContext context) {
    final svc = DialogueService.instance;
    final last = svc.lastOpenedId != null ? svc.byId(svc.lastOpenedId!) : null;
    final d = last ?? (svc.all.isNotEmpty ? svc.all.first : null);
    if (d == null) return const SizedBox.shrink();
    final wide = isWide(context);
    final t = d.turns.first;
    final info = Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Text(tr(last == null ? '오늘의 컷' : '이어서 읽기'), style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.beni, letterSpacing: 1)),
      const SizedBox(height: 4),
      Text('${d.emoji} ${tr(d.title)}', maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.sumi)),
      const SizedBox(height: 2),
      Text('${tr(DialogueService.levelKo[d.region] ?? d.region)} · ${tr(DialogueService.islandKo[d.island] ?? d.island)} · ${trf('{0}턴', [d.turns.length])}', style: const TextStyle(fontSize: 11, color: AppColors.muted)),
      const SizedBox(height: 6),
      Text(d.scene, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: AppColors.sumiLight, height: 1.4)),
      const SizedBox(height: 10),
      FilledButton.icon(
        onPressed: () async {
          if (await Access.ensure(context, Access.canDialogue(d)) && context.mounted) openPane(context, (_) => DialogueScreen(dialogue: d));
        },
        style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, shape: const StadiumBorder(), visualDensity: VisualDensity.compact),
        icon: const Icon(Icons.menu_book_rounded, size: 18),
        label: Text(tr('읽기 시작'), style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
    ]);
    final cut = SizedBox(height: wide ? 230 : 196, child: SceneCut(dialogue: d, turn: t, bubble: true)); // 그림 + 아래 대사 띠
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(16), boxShadow: kCardShadow),
      child: wide
          ? Row(crossAxisAlignment: CrossAxisAlignment.center, children: [Expanded(flex: 5, child: cut), const SizedBox(width: 14), Expanded(flex: 6, child: info)])
          : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [cut, const SizedBox(height: 10), info]),
    );
  }
}

class _LevelHeader extends StatelessWidget {
  final String lv;
  final int count;
  const _LevelHeader({required this.lv, required this.count});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
        child: Row(children: [
          GradText(DialogueService.levelCode(lv), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
          const SizedBox(width: 8),
          Text(tr(DialogueService.levelKo[lv] ?? lv), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.sumi)),
          const SizedBox(width: 8),
          Text(trf('{0}편', [count]), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
        ]),
      );
}

/// 「★ 필수」 뱃지 — 필수 회화 편(원고 `series`).
class EssentialBadge extends StatelessWidget {
  const EssentialBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
        decoration: BoxDecoration(color: const Color(0xFFC44536), borderRadius: BorderRadius.circular(10)),
        child: Text('★ ${tr('필수')}', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
      );
}

/// 회화 목록 맨 위 줄 — 「토크버스 필수 회화」(편은 서버 원고의 series 로 정해진다, 12-14).
class _EssentialRow extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _EssentialRow({required this.count, required this.onTap});
  @override
  Widget build(BuildContext context) => Container(
        key: const ValueKey('essential-row'),
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(color: AppColors.washiDeep, border: Border.all(color: const Color(0xFFC44536), width: 1.4), borderRadius: BorderRadius.circular(14), boxShadow: kCardShadow),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            onTap: onTap,
            leading: const Text('⭐', style: TextStyle(fontSize: 26)),
            title: Text(tr('토크버스 필수 회화'), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
            subtitle: Text(trf('{0}편', [count]), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            trailing: const Row(mainAxisSize: MainAxisSize.min, children: [EssentialBadge(), SizedBox(width: 4), Icon(Icons.chevron_right, color: AppColors.muted)]),
          ),
        ),
      );
}

class _IslandRow extends StatelessWidget {
  final String lv;
  final String island;
  final int count;
  final VoidCallback onTap;
  const _IslandRow({required this.lv, required this.island, required this.count, required this.onTap});
  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(14), boxShadow: kCardShadow),
        child: Material(
          color: Colors.transparent,
          child: ListTile(
            onTap: onTap,
            leading: Text(DialogueService.islandEmoji[island] ?? '💬', style: const TextStyle(fontSize: 26)),
            title: Text(tr(DialogueService.islandKo[island] ?? island), style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
            subtitle: Text(trf('{0}편', [count]), style: const TextStyle(fontSize: 11, color: AppColors.muted)),
            trailing: Icon(DialogueService.instance.list(region: lv, island: island).any(Access.canDialogue) ? Icons.chevron_right : Icons.lock_outline, color: AppColors.muted),
          ),
        ),
      );
}

/// 주제의 편 목록.
class DialogueListScreen extends StatelessWidget {
  final String region;
  final String island;
  final bool essential; // 맨 위 「토크버스 필수 회화」 줄에서 열었으면 필수 편만
  const DialogueListScreen({super.key, required this.region, required this.island, this.essential = false});

  @override
  Widget build(BuildContext context) {
    final svc = DialogueService.instance;
    final list = essential ? svc.essentials : svc.list(region: region, island: island).where((d) => !d.essential).toList();
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Text(essential ? '⭐ ${tr('토크버스 필수 회화')}' : '${DialogueService.islandEmoji[island] ?? ''} ${tr(DialogueService.islandKo[island] ?? island)} · ${tr(DialogueService.levelKo[region] ?? region)}',
            style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w800, fontSize: 15)),
      ),
      body: ListView.separated(
        padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)),
        itemCount: list.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, i) {
          final d = list[i];
          return Container(
            decoration: BoxDecoration(color: AppColors.washi, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(14), boxShadow: kCardShadow),
            child: Material(
              color: Colors.transparent,
              child: ListTile(
                // 무료 편(편 파일 free) 밖은 이용권 — 목록에는 자물쇠로 보이고, 누르면 결제 화면
                onTap: () async {
                  if (await Access.ensure(context, Access.canDialogue(d)) && context.mounted) openPane(context, (_) => DialogueScreen(dialogue: d));
                },
                leading: Text(d.emoji, style: const TextStyle(fontSize: 24)),
                title: d.essential
                    ? Row(children: [
                        Flexible(child: Text(tr(d.title), maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi))),
                        const SizedBox(width: 6),
                        const EssentialBadge(),
                      ])
                    : Text(d.title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                subtitle: Text(d.scene, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, color: AppColors.muted, height: 1.3)),
                trailing: Access.canDialogue(d)
                    ? Text(trf('{0}턴', [d.turns.length]), style: const TextStyle(fontSize: 11, color: AppColors.muted))
                    : const Icon(Icons.lock_outline, size: 18, color: AppColors.muted),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// 편 화면 — 시안 02 만화책 읽기형. 아이패드: 왼쪽 대화 스크립트 + 오른쪽 큰 장면 컷(같은 패널, ▶ 로 순차 재생).
/// 폰: 버블 목록 + 맨 위 「▶ 모든 문장 듣기」(전체 화면 재생).
class DialogueScreen extends StatefulWidget {
  final Dialogue dialogue;
  final bool intro; // 새 단어·문법 한 장을 먼저 보일지
  const DialogueScreen({super.key, required this.dialogue, this.intro = true});
  @override
  State<DialogueScreen> createState() => _DialogueScreenState();
}

class _DialogueScreenState extends State<DialogueScreen> {
  Dialogue get d => widget.dialogue;
  /// 회화 앞 차례(vi 12-03): 0 = 새 단어 → 1 = 문법 한 장 → 2 = 회화. 새 낱말이 없으면 0 은 저절로 넘어간다.
  late int _stage = widget.intro ? 0 : 2;
  /// 편 잠금은 목록이 아니라 여기서(uk 12-03) — 어느 길로 들어와도 잠긴 편은 본문 대신 자물쇠 안내.
  bool get _locked => RegExp(r'^r\d_').hasMatch(d.id) && !Access.canDialogue(d);
  void _afterWords() => setState(() => _stage = EpisodeGrammarIntro.has(d) ? 1 : 2);

  @override
  void initState() {
    super.initState();
    if (_locked) return; // 잠긴 편은 열람 기록도 남기지 않는다
    DialogueService.instance.setLastOpened(d.id);
    if (RegExp(r'^r\d_').hasMatch(d.id)) Usage.dialogue(d.id); // 열람 기록 — 맞춤 회화는 빼고, 잠긴 편은 목록에서 막혀 여기 오지 않는다
  }

  @override
  void dispose() {
    TtsService.instance.stop();
    super.dispose();
  }

  void _openPlay({int at = 0}) => openFull(context, (_) => _PlayFull(dialogue: d, at: at));

  @override
  Widget build(BuildContext context) {
    final wide = isWide(context);
    return Scaffold(
      backgroundColor: AppColors.washi,
      appBar: AppBar(
        title: Column(mainAxisSize: MainAxisSize.min, children: [
          Text('${d.emoji} ${tr(d.title)}', style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w800, fontSize: 15)),
          const SizedBox(height: 2),
          Text('${tr(DialogueService.levelKo[d.region] ?? d.region)} · ${tr(DialogueService.islandKo[d.island] ?? d.island)} · ${trf('{0}턴', [d.turns.length])}',
              style: const TextStyle(color: AppColors.muted, fontSize: 10, letterSpacing: 1)),
        ]),
        actions: [
          const KoReadingToggleAction(),
          IconButton(
            tooltip: tr('그림 카드(글자 없이)'),
            icon: const Icon(Icons.style_outlined, color: AppColors.ai),
            onPressed: () => openFull(context, (_) => DialogueCardScreen(dialogue: d)),
          ),
        ],
      ),
      body: _locked
          ? EpisodeLockedNotice(onChanged: () => setState(() {}))
          : _stage == 0
          ? EpisodeWordIntro(dialogue: d, onDone: _afterWords)
          : _stage == 1
              ? EpisodeGrammarIntro(dialogue: d, onDone: () => setState(() => _stage = 2))
              : wide
          ? EpisodePlayPane(key: ValueKey(d.id), dialogue: d, autoPlay: false)
          : Column(children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                child: Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => _openPlay(),
                      style: FilledButton.styleFrom(backgroundColor: AppColors.beni, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 12), shape: const StadiumBorder()),
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: Text(tr('모든 문장 듣기'), style: const TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Text(d.scene, style: const TextStyle(fontSize: 12, color: AppColors.sumiLight, height: 1.4)),
              ),
              const BrushDivider(height: 2),
              Expanded(
                child: ListView.builder(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, 24 + bottomInset(context)),
                  itemCount: d.turns.length,
                  itemBuilder: (context, i) => _Bubble(d: d, t: d.turns[i], onPlayFrom: () => _openPlay(at: i)),
                ),
              ),
            ]),
    );
  }
}

class _PlayFull extends StatelessWidget {
  final Dialogue dialogue;
  final int at;
  const _PlayFull({required this.dialogue, required this.at});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text('${dialogue.emoji} ${tr(dialogue.title)}', style: const TextStyle(color: AppColors.sumi, fontWeight: FontWeight.w800, fontSize: 15))),
        body: EpisodePlayPane(dialogue: dialogue, initialIndex: at),
      );
}

class _Bubble extends StatelessWidget {
  final Dialogue d;
  final DialogueTurn t;
  final VoidCallback onPlayFrom;
  const _Bubble({required this.d, required this.t, required this.onPlayFrom});

  @override
  Widget build(BuildContext context) {
    final me = t.speaker == 'A';
    final name = d.speakerName(t.speaker);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: me ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!me) _avatar(name),
          Flexible(
            child: Container(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              decoration: BoxDecoration(
                color: me ? AppColors.beni.withValues(alpha: 0.08) : AppColors.washi,
                border: Border.all(color: AppColors.line),
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(me ? 16 : 4),
                  bottomRight: Radius.circular(me ? 4 : 16),
                ),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Text(name, style: const TextStyle(fontSize: 10, color: AppColors.muted)),
                  const SizedBox(width: 6),
                  InkWell(
                    onTap: () => speakTurn(d, t),
                    child: const Icon(Icons.volume_up, size: 16, color: AppColors.beni),
                  ),
                  const SizedBox(width: 4),
                  InkWell(onTap: onPlayFrom, child: const Icon(Icons.play_circle_outline, size: 16, color: AppColors.ai)),
                ]),
                const SizedBox(height: 4),
                TappablePersianText(LearnerPrefs.fill(t.tl), lemmas: TurnLemmas.of(d, t), weak: TurnLemmas.weakOf(d, t), style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.4)),
                if (t.gloss.isNotEmpty) Text(t.gloss, style: const TextStyle(fontSize: 11.5, color: AppColors.ai, fontWeight: FontWeight.w600)),
                if (t.rd.isNotEmpty) KoReadingText(LearnerPrefs.fill(t.rd, ko: true), style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                const SizedBox(height: 3),
                Text(LearnerPrefs.fill(t.ko, ko: true), style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, height: 1.35)),
                if (t.note.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text('💡 ${t.note}', style: const TextStyle(fontSize: 11, color: AppColors.beniDeep, height: 1.35)),
                ],
              ]),
            ),
          ),
          if (me) _avatar(name),
        ],
      ),
    );
  }

  Widget _avatar(String name) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: CircleAvatar(
          radius: 14,
          backgroundColor: AppColors.washiDeep,
          child: Text(name.isEmpty ? '?' : name.characters.first, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: AppColors.sumi)),
        ),
      );
}
