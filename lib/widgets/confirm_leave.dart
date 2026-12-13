import 'package:flutter/material.dart' hide Text;

import '../core/tr_text.dart';
import '../core/l10n.dart';

/// 진행 중인 시험·연습에서 뒤로 가기(안드로이드 뒤로 단추·스와이프)를 누르면 한 번 묻는다(외부 리뷰 12-13).
/// [active] 가 false 면 그냥 나간다.
class ConfirmLeave extends StatelessWidget {
  final bool active;
  final Widget child;
  const ConfirmLeave({super.key, required this.active, required this.child});

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !active,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop) return;
      final nav = Navigator.of(context);
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          content: Text(tr('그만둘까요? 지금 풀던 문제는 저장되지 않아요.')),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(tr('계속하기')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(tr('그만두기')),
            ),
          ],
        ),
      );
      if (ok == true) nav.pop();
    },
    child: child,
  );
}
