/// 페르시아어 절벽 — 2026-12-02 확정(사용자 「구간 2000」), 12-03 앱 반영. 기본형 순위표 상위 2,000개 = 100% 로 보고
/// 55·60% → 나머지의 55% → 그 나머지의 30·60% 에서 끊는다. 경계는 이 파일 한 곳에만 둔다.
/// 화면 이름 L0~L3 + L4(학습범위 밖). 내부 키는 R1~R4·EXT 그대로(단어표 region 칸). 단어 표는 L4 끝 1,317위까지.
const List<int> kCliffs = [41, 230, 400, 754];
const List<int> kCliffPct = [60, 82, 87, 93];
const int kWordCap = 1317;
const String kCliffWordCount = '1,243'; // 단어표에 실제로 있는 L0~L4 낱말 수(뺀 낱말 때문에 순위 끝과 다르다) — 시험이 표를 세어 견준다
const double kWordCapPct = 97.1;
const int kAt80 = 193; // 누적 80% 에 닿는 순위
const int kUnit = 20; // 한 단원 단어 수

/// 화면 이름: 내부 키 R1~R4·EXT → L0~L4(사용자 12-03, vi 기준 — L0A·L0B 구분 없음).
const kCliffNames = {'R1': 'L0', 'R2': 'L1', 'R3': 'L2', 'R4': 'L3', 'EXT': 'L4'};
String cliffLabel(String region) => kCliffNames[region] ?? region;
