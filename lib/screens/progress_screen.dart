import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/platform.dart';
import '../core/theme.dart';
import '../services/achievements.dart';
import '../widgets/achieve_panel.dart';
import '../widgets/achievement_desk.dart';
import '../widgets/spanish_decor.dart';

/// 「달성률」 탭 — 전체 %·갈래별 막대·배지·연속 일수, 아래에 성과 데스크(이번 주 한 줄·되돌아보기·주제 섬).
/// 옛 숫자 카드 셋은 뺐다(아랍어앱과 같게, 12-27) — 회화 턴은 「문장 카드」 막대로 옮겼고,
/// 핵심 동사는 메뉴에서 열 길이 없으며, 빈도 단어(DB)는 늘 「전체 / 전체」 였다.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.cal,
        appBar: AppBar(
          title: Text(tr('달성률')),
          actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: () => Achieve.tick.value++)],
        ),
        body: ListView(
          padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomInset(context)),
          children: const [
            AchievePanel(),
            SizedBox(height: 20),
            AchievementDesk(),
            SizedBox(height: 24),
            BandDivider(),
            SizedBox(height: 12),
            Center(
              child: Text(
                'قطره قطره جمع گردد، وانگهی دریا شود',
                style: TextStyle(color: AppColors.tintaLight, fontSize: 12, letterSpacing: 2),
              ),
            ),
          ],
        ),
      );
}
