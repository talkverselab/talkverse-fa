# 아랍어 세션에 넘기는 답 (페르시아어, 2026-12-27)

견준 것: `~/talkverse/fa`(28487ea) ↔ `~/talkverse/ar/app`(12-27 작업 폴더). 파일 이름·낱말 검색과 줄 견주기로 본 것이고, 두 앱을 나란히 켜 보지는 않았다. **옮기기 전에 아랍어 쪽 코드를 한 번 더 볼 것.**

## 1. 페르시아어 앱이 앞선 곳 · 이 앱에만 있는 파일

### 아랍어에 없는 기능
| 기능 | 파일 | 왜 나은가 |
|---|---|---|
| 화면 언어의 뜻으로 찾기 | `lib/core/ui_lang.dart` `meaningHas` → `word_freq_screen.dart`·`chunk_index_service.dart` | 영어 화면에서 「company」로도 찾아짐. 아랍어는 같은 이름의 함수가 없고 시험 `chunk_search_meaning_test.dart` 가 있으니 다른 방식으로 이미 되는지 먼저 볼 것 |
| 회화 줄의 낱말 → 기본형 표 | `lib/services/turn_lemmas.dart`, `assets/data/vocab/turn_lemmas.json`, `tools/freq/build_turn_lemmas_fa.py`, `turn_lemma_fix_fa.json` | 줄마다 문장과 견주어 바로잡은 표라 눌렀을 때 엉뚱한 뜻이 안 뜸. 아랍어는 `word_lookup.dart` 로 그때그때 찾음 |
| 「누적 단어 포함」 단추 | `turn_lemmas.dart` + `episode_play_pane.dart` | 앞 단계에서 배운 낱말에도 줄을 그음 |
| 회화 앞 「새 단어」 소개 | `lib/widgets/episode_intro.dart`, `assets/data/vocab/episode_words.json` | 편의 새 낱말을 소리와 함께 먼저 보여 줌 |

### 이 앱에만 있는 파일의 역할
- `core/display_feature_inset.dart` 접는 폰의 가림 여백(아랍어는 `core/platform.dart` 에 같은 일) · `widgets/confirm_leave.dart` 문제 풀다 뒤로 가기 확인(아랍어는 화면마다 직접)
- `services/access.dart` 무료·유료 경계 한곳(아랍어는 다른 파일에 있음) · `widgets/episode_locked_notice.dart` 잠긴 편 안내 · `widgets/achieve_panel.dart` 달성률 갈래별 막대
- `services/vocab_service.dart` 단어장 찾기 · `screens/conversation_screen.dart` 레벨별 회화 목록
- 페르시아어 고유: `services/persian_script.dart`(글자 모양) · `persian_phonetics.dart`(소리) · `screens/alphabet_screen.dart` · `widgets/fa_sound_sheet.dart` · `screens/keyboard_screen.dart` · `widgets/persian_keyboard_guide.dart`

### 둘 다 있는 것(다시 옮길 필요 없음)
회화 그림 고르게 나누기, 시작 화면, 그림 「나중에」, 기록 되붙이기, 조연 이름 화면 언어, 필수 회화 줄, L0 지도.

### 시험·도구
- 옮기면 좋은 시험: `scene_cut_test` · `word_table_test` · `ui_lang_test`(실제 번역 묶음 21개로 메모를 모두 돌림) · `seed_progress_test`.
- 도구는 이름이 비슷해도 자료 꼴이 달라 그대로 바꿔 쓰지 말 것. 특히 `script_publish.py`·`pack_content.py` 는 **앱마다 서버 경로가 박혀 있음**.

### 아랍어가 앞선 곳(페르시아어로 옮길 후보)
언어감각 영상, `core/blocked_words.dart`(거친 말을 화면에서 막음 — 페르시아어는 표에서 뺌), 계정·부록 화면, `UiLang.epoch`(처음에 한국어를 골라도 넘어감), 화면 문구와 겹치는 낱말 뜻을 따로 담는 표(`ui_lang.dart` `_c`).

## 2. 맞추면 안 되는 곳

| 항목 | 페르시아어 | 아랍어 |
|---|---|---|
| 언어 코드 | `fa` | `ar` |
| Flutter 패키지 이름 | `persian_universe`(통합 앱이 이 이름으로 부름) | 아랍어 것 |
| 안드로이드 앱 ID | `com.talkverse.persian_universe` | `com.talkverse.ar` |
| **iOS 번들 ID** | **`com.talkverse.persianUniverse`** (밑줄 없음, 안드로이드와 다름) | `com.talkverse.arabicUniverse` |
| 상품 ID | `lang_fa_1m`·`_3m`·`_1y`·`_life` (+ 공용 `all_1y`·`all_life`) | `lang_ar_*` |
| 옛 상품 ID(복원용) | `com.talkverse.persianUniverse.lifetime`, `lang_fa` → `lang_fa_life` | 아랍어 것 |
| 저장 접두 · DB 파일 | `fa_` · 단독 앱 DB `spanish_universe`(이름이 이상해도 **바꾸면 학습 기록이 끊김**) | 아랍어 것 |
| 서버 경로 | `/art/fa/…`, `/art/script/fa/…`, `/api/curriculum/fa` | `/ar` |
| Zealot 앱 이름 | 「페르시아어유니버스」 | 아랍어 것 |
| 저장소 | `talkverselab/talkverse-fa`(공개, 브랜치 `master`) | 따로(`main`) |

- **말**: 이란 표준(테헤란) 입말. 대사에 입말 `tl_col`·글말 `tl` 두 칸. 아랍어 앱은 이집트(카이로) 말이라 방언 표시·규칙을 옮기지 말 것.
- **글자**: 32자. پ چ ژ گ 가 더 있고, ی(U+06CC)·ک(U+06A9)는 아랍어 ي·ك 와 **다른 코드**. 숫자도 ۰۱۲۳(U+06F0~), 아랍어 ٠١٢٣ 와 다름. 반띄움(U+200C)은 철자의 일부라 지우면 안 됨. 아랍어의 글자 맞추기(ى→ي, ة→ه)를 페르시아어에 쓰지 말 것.
- **독음**: `docs/DIALOGUE_NOTES.md` 표. 긴 â = 「어」(سلاح 셀러흐), 짧은 a = 「아」. و 는 대개 ㅂ 소리. 아랍어 독음 규칙과 다름.
- **자료 범위**: 회화 120편(필수 10편 포함), 단어표 1,255줄, L0 223문장·20묶음, 문법 1스텝, 언어감각 과정. 표본 이름·음식·돈(토만)·가족 풍습은 이란 것.
- 단어표 파일 이름 `lang_es_top.csv`, 대사 칸 이름 `es` 는 옛 틀의 이름일 뿐 내용은 페르시아어.
- **뜻 적기**: 새 한국어 뜻이 글자 이름이나 화면 문구와 같으면 번역이 뒤섞임(「신」·「눈」·「받기」). 앱마다 화면 문구가 달라 겹치는 낱말도 다름.

### 페르시아어에서 꺼 둘 메뉴
- 「사알투무니하」(아랍어 글자 화면) · 머리의 방언 이름(「이집트 아랍어」) · 「글자와 발음」의 「28자」 글(페르시아어는 32자)
- 「표현」 — 내용이 비어 12-13 에 뺌 · 「동사 활용」 — 스페인어 틀이라 12-08 에 숨김(페르시아어 어간 자료 없음)
- 언어감각 영상 — 페르시아어 영상이 없음

## 3. 그림 — 같이 쓰면 안 되는 낱말·장면

- 지금 두 목록의 낱말 그림 595개가 같은 파일(공용 개념 그림)이고, 그것은 뜻으로 맞춘 것이라 괜찮다. 문제는 **철자로 맞출 때**다: 두 목록에 철자가 같은 낱말이 148개 있고, 아래는 **뜻이 다르다**(페르시아어 뜻 / 아랍어 뜻). 그림·뜻·음성을 철자로 옮기지 말 것.

| 낱말 | 페르시아어 | 아랍어 |
|---|---|---|
| ما | 우리 | ~않다 |
| هم | 또한 | 그들 |
| ولی | 하지만 | 후견인 |
| یا | 또는 | ~야(부름) |
| هی | 이봐 | 그녀 |
| حرف | 말 | 글자 |
| سر | 머리 | 비밀 |
| تمام | 끝난 | 좋아 |
| نظر | 의견 | 보다 |
| قرار | 약속 | 결정 |
| کم | 적은 | 얼마나 |
| شو | 되어라 | 쇼 |
| دور | 먼 | 역할 |
| جا | 자리 | 오다 |
| شهر | 도시 | 달(월) |
| زود | 일찍 | 늘리다 |
| اتفاق | 사건 | 합의 |
| جواب | 대답 | 편지 |
| رئیس | 우두머리 | 대통령·장 |
| قول | 약속 | 말해 |
| موقع | 때 | 위치 |
| کل | 전체 | 모든 |
| عنوان | 제목 | 주소 |
| عکس | 사진 | 반대 |
| دلیل | 이유 | 증거 |
| ده | 열(10) | 이것 |
| بس | 그만 | 그냥·하지만 |
| سری | 시리즈·번 | 비밀의 |
| روح | 영혼 | 가라·영혼 |
| دل | 마음 | 길을 알려주다 |
| خراب | 고장 난 | 폐허 |
| عمل | 행동 | 했다 |
| نفس | 숨 | 같은·자신 |
| نام | 이름 | 잤다 |
| شش | 여섯 | 쉿 |
| سم | 독 | 이름 |
| دم | 앞 | 피 |
| مشروب | 술 | 음료 |
| قدم | 걸음 | 내밀다 |
| محل | 장소 | 가게 |
| عجب | 대단하다 | 마음에 들다 |
| حد | 한계 | 누군가 |
| وکیل | 변호사 | 대리인 |
| کیف | 가방 | 어떻게 |
| فک | 턱 | 풀다 |
| کاش | ~면 좋을 텐데 | 현금 |
| شکر | 설탕 | 감사하다 |
| طبق | ~에 따라 | 접시 |
| سن | 나이 | 이(치아)·나이 |
| جسد | 시체 | 몸 |
| شراب | 와인 | 양말 |
| خیر | 아니요 | 좋은 일 |
| صاحب | 주인 | 친구 |
| صلح | 평화 | 고치다 |
| قدر | 정도 | 운명 |
| معلوم | 분명한 | 정보 |
| تصویر | 영상 | 촬영 |
| ثبت | 등록 | 증명하다 |
| موجود | 생물 | 있는 |
| زبون | 혀 | 손님 |
| طریق | 방법 | 길 |
| حمل | 운반 | 임신 |
| سطح | 수준 | 옥상 |
| کره | 버터 | 싫어하다 |

- **장면 그림**: 두 앱에 이름이 같은 편이 있다 — `r1_life_a3`, `tv_01`~`tv_05`. **내용이 다른 편**이고 파일은 서버에서 `scene/fa/…`·`scene/ar/…` 로 갈려 있다(겹치는 파일 0). 편 id 만 보고 옮기지 말 것.
- **옷·집·풍경**: 이란 여성은 느슨한 루사리와 긴 겉옷, 배경은 이란 도시. 이집트 옷·거리 그림을 페르시아어에 쓰지 말 것(반대도 같음). 숨기고 새로 그릴 낱말 = `~/talkverse/READY/fa_redraw_20261225.md`.
- 술(مشروب·شراب) 낱말 그림은 페르시아어에만 해당.

## 4. 서버

- 바탕 주소 `https://auth.talkverse.uk`, 저장소 R2 `talkverse-art`.

| 무엇 | 경로 | 지금 |
|---|---|---|
| 원고(회화·문법·문장·낱말 표·화면 문구) | `/art/script/fa/…`, 목록 `index.json` | **rev 38** = `assets/data/script_rev.json` |
| 뜻풀이 번역 묶음 | `/art/script/fa/i18n_content/<코드>.json` | 21개 언어. rev 와 **따로** 올라감 |
| 낱말 그림 목록 | `/art/fa/manifest` | 1,037개 |
| 장면 그림 목록 | `/art/fa/scene/manifest` | 12편 64컷 |
| 음성 목록 | `/art/fa/audio/manifest` | 115편 2,448개(tv_06~10 만 없음) |
| 커리큘럼 | `/api/curriculum/fa` | 무료 범위 값도 여기서 옴 |

주의할 것
- 앱은 서버 번호가 더 높으면 **서버의 화면 문구 묶음을 통째로** 쓴다. 새 문구를 앱에 넣으면 서버 `i18n/<코드>.json` 에도 올릴 것. 옛 문구는 지우지 말 것(깔린 앱이 찾음).
- **단어표(`freq/lang_es_top.csv`)는 서버로 가지 않는다** — 앱 안에 들어 있어 빌드해야 바뀐다. 바꾸면 `assets/data/version.json` 의 db 번호를 올린다(지금 8, 아직 배포 안 됨).
- L0 묶음은 끝에만 더할 것(마친 기록이 묶음 번호로 저장됨).
- 회화를 고치면 음성과 어긋난다 — 고친 줄은 다시 녹음 목록에.
- 그림 목록의 순위는 앱 단어표의 순위와 다르다. 순위로 그림을 찾지 말 것.
- 파일 지우기는 uk 승인.

## 5. 빌드 설정과 기다리는 일

- **안드로이드**: `android/key.properties` + `android/app/signing-key.jks`(git 밖). 서명 SHA-1 `9cc4bc932638be43a3982df20b71c4750288476b` — **다르면 올리지 말 것**(폰에서 덮어 설치가 안 되고 학습 기록이 사라짐). M6 의 `~/.android/debug.keystore` 는 **다른 키**라 복사해 넣지 말 것. 아랍어 앱의 키를 쓰지 말 것. 백업은 Doppler `SIGNKEY_*`.
- **버전**: `pubspec.yaml` 은 `0.1.0+1` 그대로 두고 빌드할 때 `--build-number` 를 준다. 마지막 67 → **다음 68**. `[skip ci]` 없이 푸시하면 CI 가 자기 실행 번호(다음 67)로 빌드해 번호가 겹친다.
- **iOS**: 팀 `QP8QRMA9CC`, 자동 서명, 최소 iOS 15.0, Sign in with Apple(`Runner.entitlements`). 빌드 번호는 시각(yymmddHHMM), 마지막 2612251817. `tools/ios_release.sh`. 빌드 뒤 Flutter 가 바꾼 `ios/` 설정 파일은 되돌린다.
- `flutter_launcher_icons` 는 쓰지 말 것(iOS 번들 ID 를 망가뜨림).
- 빌드는 사용자가 말할 때만, `~/talkverse/READY/build_turn.sh fa …` 로 차례를 지켜서. 디스크 여유가 30GB 아래면 기다린다(12-27 저녁 27GB).
- 기다리는 일은 `HANDOFF.md` 맨 위.
