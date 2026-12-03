import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';

import '../core/l10n.dart';
import '../core/theme.dart';
import '../data/entitlement.dart';

/// 잠긴 편을 열었을 때 본문 대신 보이는 안내 + 「이용권 보기」(vi episode_screen 의 자물쇠 안내 자리, 2026-12-03).
class EpisodeLockedNotice extends StatelessWidget {
  final VoidCallback onChanged; // 결제 화면에서 돌아오면 다시 그림
  const EpisodeLockedNotice({super.key, required this.onChanged});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.lock_outline, size: 44, color: AppColors.muted),
            const SizedBox(height: 14),
            Text(tr('이 편은 이용권이 있으면 열립니다.'), key: const ValueKey('episode-locked'), textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.sumi)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () async {
                await Entitlement.showPaywall(context);
                onChanged();
              },
              style: FilledButton.styleFrom(backgroundColor: AppColors.beni, shape: const StadiumBorder()),
              child: Text(tr('이용권 보기')),
            ),
          ]),
        ),
      );
}
