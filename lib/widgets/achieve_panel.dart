import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../services/achievements.dart';

/// 달성률 화면(배우기 맨 위 요약 띠를 누르면 열림).
class AchieveScreen extends StatelessWidget {
  const AchieveScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(title: Text(tr('달성률'))),
        body: ListView(padding: const EdgeInsets.all(16), children: const [AchievePanel()]),
      );
}

/// 달성률 — 전체 %·갈래별 막대·배지 20개·연속 일수(베트남어앱 달성률 탭을 옮김, 2026-12-03).
/// [compact] = 배우기 맨 위 요약 띠(전체 %·연속 일수·배지 수만).
class AchievePanel extends StatelessWidget {
  final bool compact;
  final VoidCallback? onTap;
  const AchievePanel({super.key, this.compact = false, this.onTap});

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: Achieve.tick,
        builder: (context, tick, _) => FutureBuilder<AchSnapshot>(
          key: ValueKey(tick),
          future: Achieve.snapshot(),
          builder: (context, snap) {
            final s = snap.data;
            if (s == null) return const SizedBox(height: 56);
            return compact ? _strip(s) : _full(s);
          },
        ),
      );

  Widget _strip(AchSnapshot s) => Material(
        color: AppColors.washiDeep,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: const ValueKey('achieve-strip'),
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
            child: Row(children: [
              SizedBox(
                width: 36,
                height: 36,
                child: Stack(alignment: Alignment.center, children: [
                  CircularProgressIndicator(value: s.overall / 100, strokeWidth: 4, backgroundColor: AppColors.line, color: AppColors.farsi),
                  Text('${s.overall}', style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, color: AppColors.sumi)),
                ]),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(trf('달성률 {0}% · 🔥 {1}일 연속 · 배지 {2}/{3}', [s.overall, s.streak, s.earned, s.badges.length]),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.sumi)),
              ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ]),
          ),
        ),
      );

  Widget _full(AchSnapshot s) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: AppColors.washiDeep, borderRadius: BorderRadius.circular(16)),
          child: Row(children: [
            SizedBox(
              width: 76,
              height: 76,
              child: Stack(alignment: Alignment.center, children: [
                SizedBox(width: 76, height: 76, child: CircularProgressIndicator(value: s.overall / 100, strokeWidth: 8, backgroundColor: AppColors.line, color: AppColors.farsi)),
                Text('${s.overall}%', key: const ValueKey('achieve-overall'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.sumi)),
              ]),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(tr('전체 달성률'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.sumi)),
                const SizedBox(height: 6),
                Text(trf('🔥 {0}일 연속 · 공부한 날 {1}일', [s.streak, s.studyDays]), style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(trf('배지 {0} / {1}', [s.earned, s.badges.length]), style: const TextStyle(fontSize: 13, color: AppColors.sumiLight, fontWeight: FontWeight.w700)),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 14),
        for (final a in s.areas)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Text('${a.emoji} ${tr(a.title)}', style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.sumi)),
                const Spacer(),
                Text('${a.done}/${a.total}${tr(a.unit)} · ${a.pct}%', style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w700)),
              ]),
              const SizedBox(height: 5),
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(value: a.rate, minHeight: 8, backgroundColor: AppColors.line, color: a.complete ? AppColors.matcha : AppColors.farsi),
              ),
            ]),
          ),
        const SizedBox(height: 8),
        Text(tr('배지'), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.sumi)),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, c) {
            final cols = (c.maxWidth / 96).floor().clamp(3, 8);
            final w = (c.maxWidth - (cols - 1) * 8) / cols;
            return Wrap(spacing: 8, runSpacing: 8, children: [
              for (final b in s.badges)
                Tooltip(
                  message: tr(b.how),
                  triggerMode: TooltipTriggerMode.tap,
                  child: Container(
                    width: w,
                    padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                    decoration: BoxDecoration(
                      color: b.earned ? AppColors.washi : AppColors.washiDeep,
                      border: Border.all(color: b.earned ? AppColors.farsi : AppColors.line, width: b.earned ? 1.6 : 1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Opacity(
                      opacity: b.earned ? 1 : 0.35,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(b.emoji, style: const TextStyle(fontSize: 26)),
                        const SizedBox(height: 4),
                        Text(tr(b.title), textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800, color: AppColors.sumi, height: 1.2)),
                      ]),
                    ),
                  ),
                ),
            ]);
          },
        ),
      ]);
}
