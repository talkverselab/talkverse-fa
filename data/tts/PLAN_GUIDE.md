# 회화 음성 감정 계획 작성법 (페르시아어)

편마다 `data/tts/plan/<편id>.json` 한 파일. 검사 `python3 tools/tts/check_plan.py <편id>...`. 일본어앱 `data/tts/PLAN_GUIDE.md` 와 같은 틀.

```json
{"ep":"r1_x_a1",
 "cast":{"B":"sara","C":"man_m"},
 "turns":{
  "1":{"segs":[["cheerful","سلام {name}!"]]},
  "2":{"segs":[["surprised","جدی؟"],["gentle","پس بریم."]]}
 }}
```

- **segs** = 턴을 말하는 순서대로 나눈 조각 `[감정, 본문]` 또는 `[감정, 본문, 읽기]`. 이어 붙이면 그 턴의 **`tl_col`(입말)** 과 같아야 한다(공백·문장부호는 검사에서 무시). 음성은 입말을 읽는다.
- **읽기(세 번째 칸)** = 음성 모델이 읽을 글. 숫자는 글자로(`5` → `پنج`). 두 글자 미만 조각은 만들지 않는다.
- **감정은 문장마다 대사 맥락으로 정한다.** 감정이 바뀌는 곳에서만 나눈다. neutral 만 쓰지 말 것 — 점원·안내는 polite, 받아치기는 tsukkomi, 심쿵 턴은 gentle·shy.
  감정: neutral polite stiff cheerful amused teasing excited surprised shout tsukkomi annoyed sad worried flustered shy gentle.
- **cast**: A(학습자)는 쓰지 않는다(자동 am/af). 고정 인물 سارا=sara · نگار=negar · آرش=arash · رضا=reza. 그 밖은 나이·성별로 man_y/man_m/man_o/woman_y/woman_m/woman_o/kid · 안내 방송=announce · 키오스크=robot. speakers 에 있는 A 외 모든 인물을 넣는다.
- **자리 표시**: `{name}`·`{country}`·`{city}`·`{lang}` 은 그대로 둔다(자동). 그 밖의 자리는 `fill` 에 `{text, rd, ko}` 로.
- **남성판·여성판**: 페르시아어는 문법 성별이 없어 거의 필요 없다. آقا/خانم 처럼 학습자 성별로 말이 바뀌는 턴만 `m`·`f` 에 그 판의 `text`·`rd`·`ko`·`segs` 를 넣는다.
- 침묵 턴(`...`)은 `{"segs":[["neutral","..."]]}` 로 둔다(자동으로 뺀다).

## 자동 생성(2026-11-07)
계획은 손으로 쓰지 않는다. 회화 파일의 턴 `emotion`·`segs` 와 편 `cast` 를 고치고 `python3 tools/tts/make_plan.py` 로 만든다. 그 뒤 `check_plan.py`, `make_jobs.py`.
