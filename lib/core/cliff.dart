/// 페르시아어 절벽 — 2026-11-03 산출, 누적 55/60/70% 에 처음 닿는 순위(R1~R3). 경계는 이 파일 한 곳에만 둔다.
/// 소수언어 정책(2026-11-03): 앱에 보이는 구간은 R1~R3 + 그 밖 EXT. 단어 표는 1,500위까지(사용자 결정 2026-11-03).
const List<int> kCliffs = [50, 72, 185];
const List<int> kCliffPct = [55, 60, 70];
const int kWordCap = 1500;
const double kWordCapPct = 87.3;
const int kAt80 = 561; // 누적 80% 에 닿는 순위
const int kUnit = 20; // 한 단원 단어 수

/// 화면 이름: 절벽 구간 R1~R3 → L0A·L0B·L1(사용자 12-01, vi 579c4b4 기준). 내부 키 R1~R3 과 EXT(보충)는 그대로.
const kCliffNames = {'R1': 'L0A', 'R2': 'L0B', 'R3': 'L1'};
String cliffLabel(String region) => kCliffNames[region] ?? region;
