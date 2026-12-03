import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/cliff.dart';
import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';

/// 앱 소개 — 이 앱의 뼈대인 **절벽구간** 설명(일본어앱 구조, 사용자 지시 2026-11-07). 공개 저장소라 말뭉치 제공처·작품 이름은 적지 않는다.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.washi,
        appBar: AppBar(
          title: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(tr('앱 소개'), style: const TextStyle(color: AppColors.sumi, fontSize: 16, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(tr('절벽구간 — 이 앱이 단어를 나누는 기준'), style: const TextStyle(color: AppColors.sumiLight, fontSize: 10, letterSpacing: 1)),
          ]),
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 24 + bottomInset(context)),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(color: AppColors.washiDeep, border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(8)),
              child: Text(
                trf('영화·드라마 페르시아어 대사에서 자주 나오는 말은 아주 적습니다. 처음 {0}개 단어가 자주 쓰는 말의 60%를 차지하고, {1}개면 82%, {2}개면 93%입니다. 그 뒤로는 단어를 아무리 더 외워도 들리는 비율이 조금씩만 오릅니다 — 이 급한 경사를 「절벽」이라 부르고, 구간을 나눕니다.', [kCliffs[0], kCliffs[1], kCliffs[3]]),
                style: const TextStyle(color: AppColors.sumi, fontSize: 14, height: 1.6),
              ),
            ),
            const SizedBox(height: 18),
            _H(tr('1. 단어 기준')),
            const _CliffTable(),
            const SizedBox(height: 18),
            _H(tr('2. 산출 방식')),
            _P(tr('말뭉치 — 영화·드라마의 페르시아어 대사 약 1,300만 줄(8,400만 토큰). 소리 설명·기호·숫자는 뺐습니다.')),
            _P(tr('단어 세기 — 동사는 부정사 하나로 묶고, 붙어 나오는 접사도 각각 하나로 셉니다.')),
            _P(tr('빈도 — 각 단어의 등장 횟수 ÷ 전체 등장 횟수. 가중치 없음.')),
            _P(tr('구간 — 자주 쓰는 2,000개를 100%로 보고 빈도순으로 누적해 L0(60%)·L1(82%)·L2(87%)·L3(93%)에서 끊습니다. L4 는 학습 범위 밖입니다.')),
            const SizedBox(height: 18),
            _H(tr('3. 앱에서 쓰는 곳')),
            _P(tr('절벽 단어 — L0→L1→L2→L3, L4 순서로 20어씩 한 단원. 「회화 단어 포함」을 누르면 이 앱의 회화에 나오는 단어가 「회화」 구간으로 뒤에 붙습니다.')),
            _P(tr('회화 — 문장의 단어를 누르면 뜻이, 길게 누르면 글자 모양이 나옵니다.')),
          ],
        ),
      );
}

class _H extends StatelessWidget {
  final String text;
  const _H(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: AppColors.sumi, fontSize: 16, fontWeight: FontWeight.w800)),
      );
}

class _P extends StatelessWidget {
  final String text;
  const _P(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(text, style: const TextStyle(color: AppColors.sumiLight, fontSize: 13, height: 1.55)),
      );
}

/// 구간표 — R1~R3 + EXT: 순위 범위 · 개수 · 누적 %. 막대는 구간 등폭.
class _CliffTable extends StatelessWidget {
  const _CliffTable();

  static const _colors = [AppColors.beni, AppColors.beniLight, AppColors.beniDeep, AppColors.ai, AppColors.muted];

  @override
  Widget build(BuildContext context) {
    final rows = <(String, String, String, String)>[];
    var prev = 0;
    for (var i = 0; i < kCliffs.length; i++) {
      rows.add((cliffLabel('R${i + 1}'), '${prev + 1}-${kCliffs[i]}', trf('{0}어', [kCliffs[i] - prev]), '${kCliffPct[i]}%'));
      prev = kCliffs[i];
    }
    rows.add((cliffLabel('EXT'), '${prev + 1}-$kWordCap', trf('{0}어', [kWordCap - prev]), '$kWordCapPct%'));
    return Container(
      decoration: BoxDecoration(border: Border.all(color: AppColors.line), borderRadius: BorderRadius.circular(8)),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
          child: Row(children: [
            for (var i = 0; i < rows.length; i++)
              Expanded(
                child: Container(
                  height: 10,
                  margin: EdgeInsets.only(right: i < rows.length - 1 ? 2 : 0),
                  decoration: BoxDecoration(color: _colors[i], borderRadius: BorderRadius.circular(2)),
                ),
              ),
          ]),
        ),
        for (var i = 0; i < rows.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(border: Border(top: BorderSide(color: AppColors.line, width: i == 0 ? 0 : 0.6))),
            child: Row(children: [
              Container(
                width: 40,
                padding: const EdgeInsets.symmetric(vertical: 2),
                alignment: Alignment.center,
                decoration: BoxDecoration(color: _colors[i], borderRadius: BorderRadius.circular(2)),
                child: Text(rows[i].$1, style: const TextStyle(color: AppColors.washi, fontSize: 10, fontWeight: FontWeight.w800)),
              ),
              const SizedBox(width: 10),
              Expanded(child: Text(rows[i].$2, style: const TextStyle(color: AppColors.sumi, fontSize: 13, fontWeight: FontWeight.w700))),
              SizedBox(width: 64, child: Text(rows[i].$3, textAlign: TextAlign.right, style: const TextStyle(color: AppColors.sumiLight, fontSize: 12))),
              SizedBox(
                width: 72,
                child: Text(trf('누적 {0}', [rows[i].$4]), textAlign: TextAlign.right, style: const TextStyle(color: AppColors.sumi, fontSize: 12, fontWeight: FontWeight.w700)),
              ),
            ]),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 12),
          child: Text(tr('L3 밖은 L4(학습 범위 밖)로 묶고, 1,317위에서 끊습니다.'), style: const TextStyle(color: AppColors.sumiLight, fontSize: 11, height: 1.5)),
        ),
      ]),
    );
  }
}
