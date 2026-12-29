## 인계 (2026-12-27) — 아랍어 세션이 이 앱도 맡음
사용자 결정: 아랍어·페르시아어 **세션**을 합침(중심 = 아랍어). **앱은 둘 그대로**(스토어 앱·번들 ID·상품·서버 경로 따로). 비교와 섞으면 안 되는 값은 `MERGE_ANSWERS.md`.

### 지금 상태
- 하던 일 없음, 돌고 있는 것 없음. 서버 원고 rev 38, DB 번호 8(아직 배포 안 됨). `flutter test` 91개 통과(12-26).
- 깔린 앱 = 안드로이드 빌드 67(Zealot) · TestFlight 2612251817. 둘 다 앱 코드 b3d847b 라 **12-25 밤 이후 앱 쪽 고침이 안 들어 있음**: 켤 때 빈 화면, 그림 이어 받기, 자료를 다시 넣어도 기록 유지, 이름 27개·거친 말 뺀 단어표, 읽기·뜻 고침, 화면 언어의 뜻으로 찾기, 이어 붙인 글 번역 8곳, 회화 그림 나누기.

### 12-27 밤에 한 일 (아랍어·페르시아어 세션, 사용자 결정 「코드는 두 벌, 나은 기능만 서로 옮김」)
- 아랍어앱에서 옮김: 배울 자료를 못 넣었을 때 안내와 「다시 시도」, 달성률 갈래 4개(글자 모양·문장 카드·문장 말하기·단어 카드)와 배지 2개, 두 화면 기기·카메라 구멍 여백. 갈래가 늘어 쓰던 사람의 전체 %는 내려갈 수 있음.
- 홈 메뉴 낱말 수 1,243(실제 표), 절벽 단어 머리글 1,317위. `ios_release.sh` 는 `** EXPORT SUCCEEDED **` 로만 성공 판단.
- 화면 문구 7개를 21개 언어로 서버에 올림(rev 39). 추출 도구는 옛 문구를 지우지 않음.
- 모두 빌드 68 부터 들어감. 기기에서는 아직 안 봄.

### 12-29 유료 문장 구멍 막음(uk 전달, 빌드 68 부터 — 깔린 빌드 67 에는 아직 있음)
- 청크 검색과 자판 연습(문장)이 잠긴 편의 문장을 내던 것, 이용권이 끝난 뒤 커리큘럼 복습과 회화 첫 화면 카드에 잠긴 편이 나오던 것을 막음. 문장 카드·문장 말하기는 무료 19편만 읽어 원래 구멍 없음. 문법 예문도 스텝 잠금대로.
- 문장 카드·문장 말하기·검색·옛 편 화면의 듣기는 녹음 먼저(`speakSaved`). 시험 `test/turn_lock_test.dart`.

### 기다리는 일
1. **다음 빌드 68** — 사용자가 말할 때만. 빌드 뒤 새로 설치해 시작 화면·그림 내려받기·단어표·학습 기록·회화 낱말 칩을 기기에서 볼 것(지금까지 기기에서 안 봄).
2. **녹음** — `~/talkverse/READY/rerecord/fa.tsv`(문화 점검 줄 + 보류 5줄 + tv_06~10 전체). PC 재개 뒤 uk 가 차례를 줌.
3. **보류 5줄**(tv_02 8 · tv_04 9 · tv_05 11·12·14) — 패치 `data/newdlg/TV/tv_01_05_gemini_patch_20261225.json`. 음성이 되면 대사·음성을 함께 서버에 올리고 바뀐 뜻·메모를 21개 언어로 옮김. 사용자 답 「고치고 다시 녹음」.
4. **그림(uk)** — `~/talkverse/READY/fa_redraw_20261225.md`, r1_life_n03·tv_10 새 장면, r1_love_a3 컷 3·4(5~7줄), tv_06~10 장면.

### 남은 일(급한 순)
- 단어 퀴즈 보기에 뜻이 겹치는 낱말이 함께 나오는지 확인(uk 12-26 공지, 아직 안 봄).
- 녹음 목록의 `ko` 가 21개 번역 묶음에 다 있는지 확인(uk, 급하지 않음).
- 빌드 67 APK 를 PC 에 백업(PC 재개 뒤, Zealot 에서 받기).
- 페르시아어 원고·21개 언어 번역은 원어민 확인을 거치지 않음.

### 자주 쓰는 명령
- 회화를 고친 뒤: `python3 tools/check_dialogues_fa.py` → `~/.venvs/fa/bin/python tools/freq/build_episode_words_fa.py` → `~/.venvs/fa/bin/python tools/freq/build_turn_lemmas_fa.py`(그 줄의 `turn_lemma_fix_fa.json` 값도 볼 것) → L1 편이면 `python3 tools/build_l1_practice.py` + `assets/data/version.json` db 올림.
- 번역: `python3 tools/i18n/extract_content.py` → 새 한국어 줄을 `data/i18n/content_tr/<코드>/<이름>.json` 에(21개 언어) → `python3 tools/i18n/pack_content.py`(수만 봄) → `--upload`.
- 서버 원고: `python3 tools/script_publish.py`(견주기만) → `--publish`. **「빠짐」이 1 이상이면 멈추고 uk 에.** 올리기 전에 서버 사본을 받아 두고, 올린 뒤 되읽어 견줌.
- 검사: `flutter analyze lib test` · `flutter test`(1분 반).
- 안드로이드(백그라운드): `~/talkverse/READY/build_turn.sh fa flutter build apk --release --build-number=68` → `apksigner verify --print-certs` 로 SHA-1 확인 → `bash tools/zealot_push.sh "<바뀐 것>"` → `flutter clean`.
- iOS: `~/talkverse/READY/build_turn.sh fa bash tools/ios_release.sh`(TestFlight 까지만).

### 사용자가 정해 둔 것
- 빌드는 시킬 때만, 한 번에 모아서. 커밋 제목은 「무엇을: 어떻게」 + `[skip ci]`(빼면 CI 가 빌드함).
- 서버 읽기·쓰기는 묻지 않고, **지우기만 uk 승인**.
- 번역·검수·코드 고치기 = Opus 5.6, 새 기능 기획과 필수 회화 원고 = Fable. 다른 모델로 몰래 바꾸지 말 것.
- 사용자에게 물을 것은 고르는 창(추천을 맨 앞) + 알림.
- iOS 는 TestFlight 까지만, 심사 제출·언어 공개는 따로 지시가 있을 때. 출시국에서 이란 제외.
- 단어표에서 사람 이름·거친 말은 뺌, 무거운 말(시체·살인)은 둠. 서명 키는 새로 만들지 않음.

### 커밋 안 된 것
- `data/tts/plan/r1_travel_a3.json`·`r1_travel_a5.json` — 다른 세션이 바꾼 녹음 계획이라 커밋하지 않고 둠. 내용은 문화 점검 뒤의 지금 대사에 맞춘 것이라 녹음할 때 필요함. **되돌리지 말 것.**
- git 밖(로컬에만): `data/cliff_2026-11-03/`(빈도 원자료), `android/key.properties`·`android/app/signing-key.jks`(서명).

# HANDOFF — talkverse-fa (페르시아어 유니버스)

## 12-26 — 단어표 고치기 + 거친 말 빼기(사용자 결정, 빌드 안 함)
- 단어표 1,294개를 모두 보고 뜻 34·독음 37곳(낱말 68개) 고침, 39개 뺌(조각·잘못 뽑힌 기본형·글자 이름 = `tools/freq/hide_fragments_fa.txt`, 거친 말 احمق = `hide_12plus_fa.txt`), تاختن(질주하다)은 تازه(방금)가 잘못 풀린 것이라 바꿈. 뺀 목록 `~/talkverse/READY/hints_run/renamed/fa.tsv`. DB 8, 다음 빌드부터.
- **뜻이 화면 문구와 같으면 화면 문구 번역이 이긴다** — 「신」·「눈」이 글자 이름 Sin·Nun 으로 옮겨지고 있었음 → 「신 · 하느님」「눈(신체)」. 새 뜻을 쓸 때 글자 이름과 겹치지 않게(시험 `test/word_table_test.dart`).
- 앱에는 영어 칸이 없고 뜻은 번역 묶음에서 찾음 — uk 목록의 「영어 뜻 빔」은 그림 목록(manifest)의 칸이라 앱에서는 비어 있지 않음.
- 회화 낱말 누르기: تازه·جون·کاری·باهاش·میارید 등이 엉뚱한 기본형으로 풀리던 것 고침(`build_turn_lemmas_fa.py` FIX), 5편 「새 단어」도. 새 뜻 33개 × 21개 언어, 옛 전화번호 문장 2개는 묶음에서 뺌. 서버 rev 35.
- **표현 메모·뜻으로 찾기(rev 38)**: 줄에 없는 표현이 달린 메모 2곳 고침(r1_culture_a3 6 · r2_culture_b2 6). 낱말·청크 검색이 한국어 뜻만 찾던 것을 화면에 보이는 뜻에서도 찾게 함(`UiLang.meaningHas`, 다음 빌드부터).
- **이어 붙인 글의 번역**: 문법 부제·문법 시험(제목·패턴·문제)·말하기 결과·청크 검색 출처가 `trf` 자리에 한국어를 그대로 넣던 8곳을 `tr()` 로 먼저 옮기게 함(다음 빌드부터). 앞에 그림 글자만 붙인 것(💡·✎)은 원래 옮겨짐 — 시험 `test/ui_lang_test.dart`.
- **회화 낱말 칩(rev 37)**: 1,299줄의 낱말 연결을 Opus 5.6 이 문장과 견주어 615곳 바로잡음(「~없이」 → 「알다」, 「안에」 → 「너」 등). 바로잡은 값은 `tools/freq/turn_lemma_fix_fa.json`(편 → 줄 → 낱말 → 기본형)이고 `build_turn_lemmas_fa.py` 가 먼저 읽는다 — **회화 문장을 고치면 그 줄의 값도 볼 것**. 문장을 고친 뒤 편에 없는 낱말이 「새 단어」로 남은 442개를 뺌. 뜻이 하나만 적혀 문장과 어긋나던 낱말은 뜻을 함께 적음(시간·~시·시계 등, 단어표는 다음 빌드부터). 단어 창은 단어표의 뜻이 여행 낱말보다 먼저. 막는 시험은 `test/word_table_test.dart`.
- **넷째 회(L3·L4 지적 3개)**: سلاح 읽기 살러흐 → 셀러흐, آنه 뜻풀이 안의 اون → آن(글말 꼴이라 읽기 어네는 맞음, 새 뜻 21개 언어 번역은 서버에 올림). جسد(시체)는 그대로. 단어표는 다음 빌드부터.
- **글자가 같은 뜻 가르기(rev 36)**: 21개 언어로 낱말마다 실제로 뜨는 번역을 Opus 5.6 으로 훑어, 뜻이 섞인 낱말 41개의 한국어 뜻을 가름(「받기」 → Download 가 뜨던 것, 「열」 10/체온, 「시」 글자/시, 「회사」 → Office 등). 한 언어에서만 틀린 번역 103곳은 그 자리에서 고침. 옛 열쇠는 남김. 번역 빠진 낱말 0. 방법: 새 뜻이 화면 문구(`ui_src.json`)나 다른 낱말의 뜻과 글자가 같으면 갈라 적을 것.

## 12-26 — 자료를 다시 넣어도 학습 기록이 남게(사용자 결정 「모두 고치기」, 빌드 안 함)
- `seed_loader.dart`: 턴을 다시 넣을 때 배운 문장·즐겨찾기·복습 횟수를 (단계·편·턴 번호)로 기억했다가 새 턴 id 에 되붙임, 한 트랜잭션. 그래서 `stored < 6` 조건을 없애고 **db 번호가 바뀌면 턴도 늘 다시 채움**(L1.json 을 고치면 번호만 올리면 됨).
- 말하기 통과 기록도 턴 id 로 적혀 있어 같은 문제 → 키를 `speak_best_<단계/편/번호>` 로 바꾸고 옛 키는 켤 때 한 번 옮김. 외운 낱말은 글자, 동사는 원형으로 적혀 문제없음. L0 완료 기록은 묶음 번호로 적힘(DB 와 무관) — 묶음 차례를 바꾸면 옮겨 붙으니 그때 볼 것.
- 시험 `test/seed_progress_test.dart`. `sync_consent_test` 는 맥이 바쁘면 실패하던 것을 될 때까지 기다리게 고침.

## 12-26 — 회화 그림이 대사보다 앞서 나오던 것(다음 빌드부터)
- 두 줄에 한 컷 → 대사를 컷 수로 고르게 나눔(`ArtService.cutNo`, 줄 i·N줄·C컷 → i×C÷N+1). 여자판은 여자판 컷 수로. 달라지는 편은 r1_travel_a5(마지막 컷이 안 나오던 것)·r2_life_n05(12줄)·r1_love_a3. 시험 `test/scene_cut_test.dart`.
- **r1_love_a3(7줄)은 컷 1·2 만 그림** — 그림은 1~2줄·3~4줄 장면이고 5~7줄(「너도 와?」「정신 어디 있어?」) 장면이 없음. 컷 3·4 가 서버에 들어오면 앱은 그대로 두 줄에 한 컷으로 맞게 나옴.

## 12-26 — 낱말 그림은 낱말이 맞을 때만(빌드 안 함)
- `ArtService` 에서 순위로 찾는 길을 없앰(반띄움만 다른 것은 같은 낱말). 화면은 12-03(6667971)부터 순위를 넘기지 않아 **지금 앱에서 실제로 틀린 그림은 0**(코드에 남은 길만 309개). 시험 `test/word_art_test.dart`.
- 내려받기: 받기→멈춤을 빨리 되풀이해도 다시 받지 않음, 뒤로 가기로 나가는 순간 멈춤(uk 공지 23:50 ①⑤).
- **사람 이름 27개를 단어표에서 뺌(사용자 12-26 고르는 창)** — 목록 `tools/freq/hide_names_fa.txt`, 순위 번호는 그대로(빈 번호), DB 7, 다음 빌드부터. 회화 14편 「새 단어」의 سارا(사라)도 빼고, tv_07 의 بابام(우리 아빠)을 누르면 「밥(이름)」이 뜨던 것을 بابا 로 고침 → 서버 rev 34. 그림 목록의 ویل·ری 그림은 uk 에 빼 달라고 함.

## 12-25 밤 — 그림 내려받기 「나중에」·이어 받기(다음 빌드 68 에 들어감, 빌드 안 함)
- 「나중에」·「멈추고 앱 열기」 = 받던 파일까지 끊고 멈춤. 같은 그림 버전이면 켤 때 다시 묻지 않고(`art_later_v1`), 그림이 바뀌면 한 번 더 물음. 이어 받기 = 프로필 → 설정 → 「그림 내려받기」(남은 개수·크기, 다 받으면 줄이 사라짐). 표시 크기는 서버 파일 표본 평균(낱말 17KB·장면 43/118KB)으로 맞춤: 폰 약 25MB → 17MB.
- 새 문구 21개 언어 → 서버 rev 33(더하기만). 시험 `test/sync_consent_test.dart`. **기기에서는 안 봄.**

## 12-25 밤 — 켤 때 로고만 오래 보이던 것 고침(다음 빌드 68 에 들어감, 빌드 안 함)
- `embedInit` 은 저장된 설정만 읽고 바로 돌아옴 → `StartingScreen`(فارسی + 도는 표시) → 자료 넣기·서버 원고(3초까지)·그림 목록(5초까지)을 함께 한 뒤 다음 화면(`_startupWork`, `lib/embed.dart`). 늦게 받은 원고·번역은 뒤에서 다시 읽음. 시험 `test/startup_test.dart`(통합 앱 꼴 + 답 없는 서버). **기기에서 시간을 재 보지 않음** — 빌드 뒤 새로 설치해 확인할 것.
- 다음 아이폰을 올리기 전: `tools/ios_release.sh` 가 `** EXPORT SUCCEEDED **` 로만 성공을 판정하게 고치기(el 89e4a859, uk 공지 18:40).

## 12-25 빌드 67 — Zealot 에 올림(world 계정에서 재개)
1. **빌드 67**(앱 코드 b3d847b, 원고 rev 32) https://apps.talkverse.uk/O2wYW/1542 — 서명 확인함, 폰 설치 확인은 아직. 빌드 뒤 `flutter clean` 함. `android/gradle.properties` 두 줄은 Flutter 가 빌드 때 저절로 넣은 것.
2. 남음: PC 백업(PC 재개 뒤, APK 는 Zealot 에서 받기). 다음 빌드는 68 부터 — CI 실행 번호가 다음에 67 이라 CI 빌드를 쓰면 번호가 겹침.
- 다음에 번역 묶음을 올릴 때 `data/i18n/content_tr/*/ess_00.json` 의 옛 문장 2개(「4, 3, 9, 0. 끝.」「4, 3, 9, 0. 지금 걸어 볼게.」)를 함께 빼기(uk). tv_01 번호는 지금대로 확정(021 + 일곱 자리).
- **아이폰 TestFlight 2612251817**(12-25 18:20 올림, 커밋 cf002d4 = 앱 코드 b3d847b 와 같음, 원고 rev 32) — Apple 처리·기기 설치는 확인 안 함. 심사 제출 안 함. PC 백업 없음(`tools/ios_release.sh --no-backup`, IPA 는 지움).
3. 기다리는 것: 녹음(`~/talkverse/READY/rerecord/fa.tsv`, PC 재개 뒤 uk 차례) · 새 낱말 그림(uk). 보류 5줄(tv_02 8 · tv_04 9 · tv_05 11·12·14)은 음성과 함께 올림.
- 화면 목록(`tool/usage_catalog.json`) 160개로 다시 냄(회화 120편, 필수 회화 10편 포함) — 서버 올리기는 uk.
- 서버 원고 rev 32. 서버 읽기·쓰기는 바로, 지우기만 uk · 물을 것은 고르는 창 + 알림 · 번역은 Opus 5.6(`claude -p`).
- `data/tts/plan/r1_travel_a3·a5.json` 변경은 다른 세션 것, 건드리지 않음.

## 12-25 문화 점검 반영 — rev 32 (빌드 없음, 사용자가 고르는 창에서 정함)
- 점검 목록 `~/talkverse/READY/culture/fa.md`(상 3·중 22·하 35). 「상」 민박집 방 두 개, 「중」 대사·한국어 뜻을 17편에서 고침, 새 뜻풀이 44건 × 21개 언어(`culture_00.json`). 「하」는 안 고침. 페르시아어는 원어민 확인을 안 거침. 여성 학습자판 연애 상대는 그대로(사용자 결정은 ms·id·kk·uz 만).
- 다시 녹음할 줄: 문화 점검 22줄 + 보류 5줄(대사는 음성과 함께 올림) + tv_06~10 전체 = `~/talkverse/READY/rerecord/fa.tsv`. PC 재개 뒤 uk 차례. 그동안 22줄은 기기 음성.
- 그림: 낱말 42개 숨기고 새로 그리기·17개 새로 그리기만·کون → باسن = uk 에 부탁(`~/talkverse/READY/fa_redraw_20261225.md`). 회화 그림은 새것이 나올 때까지 그대로.
- r1_life_n03(헬스장 → 공원)·tv_10(레자네 집 → 가족 여행 숙소)은 장면이 바뀜 — 그림을 그릴 때 새 장면으로.
- 낱말 줄 표(turn_lemmas)에 필수 회화 10편도 들어감.

## 12-25 조연 이름 — 34편 37명, rev 31 (빌드 없음)
- 역할로만 적힌 조연(기사·주인·교수 등)에 흔한 이란 이름을 지음(사용자 지시). 대사 속 호칭·음성은 그대로. 교수 세 편은 같은 이름(احمد).
- 편 파일에 `speakers_ko`(한글 이름) 칸을 더함 = 이름표 번역 열쇠. 새 편을 쓸 때도 넣을 것. 21개 언어 번역 `data/i18n/content_tr/<코드>/names_00.json`.
- `Dialogue.speakerName` 이 이름표를 화면 언어로 보여 준다(없으면 페르시아어 이름) — **다음 일괄 빌드에 들어감**. 지금 깔린 앱은 새 이름이 페르시아 글자로 나온다.

## 12-25 필수 회화 10편 검수·번역·서버 올림 — rev 29 (빌드 없음)
- 제미나이 검수 두 건(01~05, 06~10), 고칠 줄 판단과 번역은 Opus 5.6(`claude -p --model claude-opus-5-6`). 답·프롬프트·패치 = `data/newdlg/TV/*20261225*`.
- tv_06~10 을 assets 로 옮겨 서버에 새로 올림. tv_01 13·tv_02 11 은 글말만 고침. 뜻풀이 21개 언어(ess_00 162 · ess_01 172) 번역해 서버 묶음에 올리고 다시 읽어 확인함.
- **보류**: 입말이 바뀌는 5줄(tv_02 8 · tv_04 9 · tv_05 11·12·14) — 이미 만든 음성과 어긋남. 패치 `data/newdlg/TV/tv_01_05_gemini_patch_20261225.json`. **사용자 12-25 답: 「고치고 다시 녹음」** — 목록 `~/talkverse/READY/rerecord/fa.tsv`, PC 재개 뒤 uk 가 차례를 줌. 음성이 되면 대사·번역(바뀐 뜻·메모)과 함께 올림. 다시 만드는 본보기 `~/tts_work/_moss3090_1221/redo_fa.py`(조각 wav 는 그 옆 `fa/wav`).
- tv_06~10 은 음성·그림이 아직 없음. **사용자 12-25 답: 문화 점검 뒤 녹음** — 점검 정리 끝, 녹음 목록에 넣음. 필수 줄 화면 컷은 다음 일괄 빌드 때.

## 12-19 필수 회화 5편 Fable 재작성 — 서버 원고 rev 28 (빌드 없음)
- Fable 하위 에이전트가 tv_01~05 를 새로 씀(written_by fable 2026-12-19, 검사 오류 0) → `script_publish.py --publish` rev 28, 커밋 232c251 [skip ci]. 앱 빌드는 사용자가 「빌드」라 할 때 일괄(NOTICES 12-14 12:20).
- 그림 요청서 `~/talkverse/READY/fa_tv_scene_request_20261214.md` 를 Fable 원고 기준 38컷으로 다시 씀. uk 에 보고함.
- 남은 것: 제미나이 검수(fa 크롬 로그인 창 없음 — 창이 생기면 Opus 하위 에이전트로; 값 석류 주스 10만 토만·카펫 20억~1,000만 토만 시세, tv_01 전화번호 021-8765-4390 이 실제 번호일 수 있음 확인), 필수 줄 화면 컷(다음 일괄 빌드), 20개 언어 번역(정지).

## 12-14 토크버스 필수 회화 — 빌드 66 끝, 원고 재작성은 Fable 한도로 멈춤

- **빌드 66**(5755a07) — Zealot https://apps.talkverse.uk/O2wYW/1445 · PC 백업. 원고 `series` 를 읽어 회화 목록 맨 위 「⭐ 토크버스 필수 회화」 줄 + 「★ 필수」 뱃지(`dialogue_service.dart` essentials, `dialogue_screen.dart` _EssentialRow·EssentialBadge), 편 id 를 코드에 두지 않음. 테스트 `test/essential_series_test.dart`.
- 편 tv_01~05(`assets/data/dialogues/R1/<주제>/`, 무료) — 서버 원고 rev 27. **지금 원고는 Opus 판** — 사용자 지시(12-14)로 Fable 하위 에이전트가 다시 써야 하는데 **Fable 한도(12-19 13:00 풀림)로 실패**, uk 에 알림. 풀리면 Fable 에이전트에 다시 맡기고(원고 꼴 = scratchpad 의 `tv_src.py` 와 같음, 검사기 `tools/check_dialogues_fa.py` 는 series 편 14줄 허용) → `script_publish.py --publish`(빌드 불필요) → 그림 요청서 첫 줄 「Fable 작성 원고」 → uk 「fa 필수 회화 Fable 재작성 끝」.
- 제미나이 검수 못 함(M4 `~/chrome-grok-fa` 프로필 없음, PC 9244 크롬은 로그온 세션이 없어 안 뜸). 앞으로 검수는 Opus 하위 에이전트로.
- 그림 요청서 `~/talkverse/READY/fa_tv_scene_request_20261214.md`(Opus 원고 기준 35컷 — 아직 그리지 말라고 uk 에 말함).
- 번역 정지(사용자 12-14): 뱃지 두 문구만 vi 묶음에서 복사(vi 화면 언어는 없음), 5편 제목·뜻 번역 남음.
- 시뮬레이터 컷 `integration_test/essential_shots_test.dart` — 빌드 잠금 대기로 아직 못 찍음.

## 12-13 외부 앱 리뷰 수정·L0 동네 지도 — 끝 (uk 전달 사용자 지시, `RELAY_from_uk_20261213.md`)

- **빌드 65**(69df91b) — Zealot https://apps.talkverse.uk/O2wYW/1394 · PC `D:\OneDrive\app project\talkverse-fa\` · SHA-1 `9cc4bc93…476b`. iOS 는 올리지 않음.
- 고친 것(high·mid 전부): 결제(구매·복원 오류·시간 제한, 안드로이드 구독 교체 값, 기기 기한 계산 보수적, 영수증 재전송, 닫기 X, 스토어별 해지 경로, 환불 문구 → 스토어 정책) · 계정(공용 usage_log + 로그아웃·삭제 때 clear, 시간 제한, 삭제 창 구독 안내, 이메일 로그인 「심사·테스트용」) · 시작(오류 처리·시간 제한, 그림은 「받기」 눌러야, 「나중에」는 멈춤) · 뒤로 갈 때 소리·마이크 멈춤 · 접는 기기 여백(`display_feature_inset.dart`) · 문제 풀다 뒤로 가기 확인(`confirm_leave.dart`) · 연속 학습 칩 · 빈 「표현」 메뉴 뺌 · 말하기(안내 → 권한, 설정 열기·다시 시도, 페르시아어 글자 변형 맞춤 + 테스트) · TTS 목소리 없음 안내 · RTL · 청크 검색 전체 회화 · 안드로이드(설치 권한·자체 업데이트 뺌, 키 없으면 release 멈춤, Gradle 9.3.1·AGP 9.1.1·Kotlin 2.4.0) · `PrivacyInfo.xcprivacy` · 스토어 문서 4개 · 「구매」「환불 규정」 등 새 문구 21개 언어(추출기 hi 판 고침 + 지도 이름 뽑기).
- **L0 지도**: 223문장 → 상황 묶음 20개(`assets/data/sentences/fa_l0_bundles.json`, 기존 `fa_l0_situations` 의 상황을 나누고 합침), 장소 10(`assets/data/map_places.json`, ko ix·iy 그대로, 편의점 → 가게), 그림 `assets/images/map/l0_town.jpg`(종교 건물·국기·글자 없음 확인, 가운데 둥근 지붕은 화덕 식당), 위젯 `lib/widgets/l0_map.dart`(de 판). 옛 12문장 묶음 완료 기록(v2)은 v3 로 한 번 옮김.
- 해당 없음 2: 종합 이용권 덮어쓰기(fa 는 이미 합쳐 저장) · 글꼴(페르시아어 글자·숫자는 아랍어와 다른 코드라 기기 글꼴이 그대로 그림).
- 남김 4: Wi-Fi 에서만 받기 선택(안내 문구만) · 아이폰처럼 페르시아어 목소리 없는 기기용 녹음(새 음성) · 문장 카드·말하기 연습이 무료 L1 연습 묶음만 씀(유료 회화 포함은 제품 결정) · CI 워크플로의 키 비밀번호(안드로이드 기본값 — 바꾸려면 키·시크릿 교체, 키는 바꾸면 안 됨).
- 확인 컷: `integration_test/review1213_shots_test.dart`(이 시뮬레이터에선 SHOT 줄이 안 나와 2.5초마다 찍어 고름).

## 이전 상태 — 12-10 세션 닫음(uk 전달 사용자 지시: 화면 리뷰가 끝난 세션은 일단 닫기)

- **심사 준비**: uk 화면 리뷰 통과(12-08 밤, 확인 컷 `~/talkverse/READY/shots/fa/confirm61/`). 그 뒤 새 회화 50편이 더해짐(화면은 기존 회화 화면 그대로).
- **최종 빌드 63**(ffaa178) — Zealot https://apps.talkverse.uk/O2wYW/1259 · · Zealot 앱 이름 「페르시아어유니버스」 · 서명 SHA-1 `9cc4bc93…476b`(§1 키).
- **서버 원고 rev 26** (`assets/data/script_rev.json`). 뜻풀이 묶음 21개 언어 서버 올림(12-10).
- **회화 110편** = 기존 60 + 12-10 새 50편(사용자 「응」 12-10): L1 20(`r1_<주제>_n01…`, 무료 10) · L2 30(`r2_<주제>_n01…`, 전부 유료). 원본 = 12-03 바꿔쓰기 판(`data/review/shadow/picked/`, 편 id 대응 `picked` 의 id ↔ 새 id 는 제목으로), L1 은 Gemini 검수 지적 중 실제 오류 8개, L2 는 Claude 검토로 4편 고침. 독음·감정·새 낱말(편당 10개, `newwords` 규칙: 그 편 처음 나오는 내용어, L0 41위 안 제외)·장면 설명 채움. 녹음·장면 그림은 없음(기기 음성).
- 문장 연습 묶음 L1.json = 무료 R1 회화 19편(db 6 — 문장 학습 기록 다시 채움).
- **뜻풀이**: 새 회화 1,187문장 × 21개 언어(Sonnet, 원어민 검수 아님). 화면 문구 21개 언어 빈 곳 0. 커리큘럼 단계 이름·설명도 21개 언어 있음(uk 12-10 확인 요청 — 화면 Text 가 자동으로 옮김).
- **옛 작업물 정리(사용자 12-10 「필요하면 앱에 넣고 필요 없으면 지워」)**: 아직 쓰는 도구·자료는 커밋(표현 풀 `data/expressions`, 음성 계획 `data/tts`, 빈도·음성·검수 도구), 플랫폼 생성 파일 커밋, 다 쓴 검수·발주 작업물(data/gemini·grok·dialogues_later 86편 초안·review 일부)은 **PC `D:\backup\talkverse-fa\fa_old_work_20261210.tar.gz` 로 백업한 뒤 지움**. 빈도 원자료 `data/cliff_2026-11-03/` 는 로컬에만(git 제외). 커밋 안 된 파일 0.

### 영어 네 곳 확인(uk 12-10) — 코드만 고치고 다시 찍기 못 함(사용자 지시 18:50 토큰 절약으로 중단)
- 고친 것(빌드 64, Zealot O2wYW/1329): 언어감각 묶음·회차 제목·머리·💡·각주·예문 뜻을 tr() 로, 「한국어와 다른 곳만 잠깐」→ 모국어 중립 문구, 한글 독음·독음 토글·독음 칩은 한국어 화면에서만, 발음 시트 「한국어와 비교」→「Sound comparison」·한국어 모음 점·범례는 한국어 화면에서만, 영어 「1 episodes」→ 단수·「every 1 month」→ every month. 새 문구 3개 21개 언어 사전에 넣음.
- **남은 것**: 시뮬레이터 컷(`integration_test/en_check_test.dart` 준비됨, `SHOT_DISPLAY=1 /usr/bin/python3 tools/pane_shots.py <UDID> ~/talkverse/READY/shots/fa/en_check integration_test/en_check_test.dart`, 로그에서 `HANGUL:` grep) · `READY/fa.md` 한 줄. 알파벳 화면 「Aa」 단추는 영어 화면에서 의미 없음(로마자 고정) — 확인 필요.

### 남은 작은 것
- 새 회화 50편 녹음(MOSS) — uk 가 모아 돌릴 때 목록에 넣을 것(`~/talkverse/train/moss_pending/fa.tsv` 에는 아직 없음). 장면 그림 없음.
- 반전 종류 비율: chaos 23%(기준 30%) — 새 편이 reveal 위주.
- 동사 활용은 숨김만. 학습 탭 머리 「에피소드」, 언어감각 목록 「S1~S4」 표시.
- 새 편 가운데 B 가 이름 없는 가게 주인인 편 2개(`r1_life_n04`·`r2_life_n05`, speakers.B = خانم).

### 다시 열면
1. `~/logs/rc/start_fa_lab.sh` 로 이어서 연다 → `~/talkverse/CHANGES.md`·`VI_STANDARD.md`·이 파일 순서로 읽기.
2. 회화를 고치면: `python3 tools/check_dialogues_fa.py` → `~/.venvs/fa/bin/python tools/freq/build_turn_lemmas_fa.py`·`build_episode_words_fa.py` → `python3 tools/build_l1_practice.py`(L1.json 이 바뀌면 `version.json` db 번호 올림 — 학습 기록은 남음) → `python3 tools/i18n/extract_content.py` → 새 문장 번역(`data/i18n/content_new/TASK.md` 방식, 21개 언어) → `pack_content.py --upload` → `script_publish.py --publish`.
3. 빌드는 CI APK(`gh release download latest`) → apksigner SHA-1 확인 → `~/bin/zealot-upload … "페르시아어유니버스"` → `BUILD_DONE.tsv`. 마지막 푸시 커밋 제목에 `[skip ci]` 가 있으면 CI 가 돌지 않는다.

---

## 이력(옛 기록, 최근 것이 위)

**12-08 오후 — 지금 하는 일(uk 공지·리뷰): ① 뜻풀이 21개 언어(Sonnet 에이전트, 한 번에 하나) ② 화면 모음 2차 컷.** Gemini 새 회화 검수는 20/50 에서 멈춤(크롬 닫음, 재개 범위 밖).
- **뜻풀이 21개 언어 끝(12-08 16시)**: 전부 서버 올림, 빌드 58(498c2a1) Zealot, `TR_DONE.tsv`·`BUILD_DONE.tsv` 적고 uk 에 알림. 원어민 검토는 안 거침. 문법 1강 예문 「민준」→「알렉스」도 함께 고침(서버 rev 21).
- **화면 리뷰 1차(`~/talkverse/READY/shots/fa/REVIEW.md`) 반영 = b022426(CI 빌드 57, 서버 rev 20)**: 옛 초안 5편(민준)을 화면에서 뺌 — 학습 탭·오늘의 학습·문장 말하기·문장 카드가 읽는 `assets/data/dialogues/L1.json` 은 이제 무료 L1 회화 13편에서 뽑은 것(`tools/build_l1_practice.py`, 회화를 고치면 다시 돌리고 `version.json` db 번호 올림 — 턴을 다시 채워 문장 학습 기록이 지워진다). 옛 초안은 `data/dialogues_old/`. 동사 활용 메뉴 숨김(스페인어 틀). 단계 이름 화면 표시는 L0~L3(자료 키는 R1~R3 그대로, `DialogueService.levelName`). 이용권 문구·「턴」·제목 번역·청크 칩 이름 빼기.
- **2차 컷 올림(12-08 18:47)**: `~/talkverse/READY/shots/fa/` 43컷 + sheet_1~5 + README(1차는 `round1/`), uk 에 알림. 찍고 나서 영어 화면의 한국어 네 곳(「8턴」·문법 한 장의 뜻·대사 낱말 메모·결제 안내)을 고침 = 26512cf, 서버 rev 23, CI 빌드 60 → Zealot·`BUILD_DONE.tsv`. 다시 찍을 때: `~/talkverse/READY/shots/wait_turn.sh fa`(백그라운드) → 잡히면 `xcrun simctl uninstall <UDID> com.talkverse.persianUniverse` → `SHOT_DISPLAY=1 /usr/bin/python3 tools/pane_shots.py F31F852B-262C-4F8C-9AF6-801243D48582 <출력> integration_test/review_shots_test.dart`(6분) → 시뮬레이터 끄고 `wait_turn.sh fa done`. 그대로 둔 것: 화면 언어를 처음 바꾼 직후 홈·학습 탭의 편 제목이 한국어(뜻풀이 묶음을 받는 동안).
- **2차 리뷰 반영(12-08 22:21)**: 홈 인사말 「한국 학습자」 뺌, 화면 언어를 바꾸면 뜻풀이 묶음을 받은 뒤 화면을 그림(`UiLang.set` → `_load(wait: true)`, 묶음이 없을 때만·8초 한도) = 5841188, 서버 rev 24, 빌드 61 → Zealot https://apps.talkverse.uk/O2wYW/1147. 확인 컷 여섯 장 `READY/shots/fa/confirm61/`. 빌드 60 은 Zealot 디스크가 찼을 때라 올리지 못함(61 에 포함).
- **화면 통과(12-08 밤, uk 판정)** · 그 뒤 낱말 카드 「표」의 표 이모지(아이폰 글꼴 그림에 영어 글자)를 빼고 회화 「여기 제 자리인데요」 아이콘을 좌석으로 = 57f032d, 서버 rev 25, 빌드 62 → Zealot https://apps.talkverse.uk/O2wYW/1174.
- **남은 것**: 12-03 새 회화 50편은 앱에 없음(사용자 결정 대기) · 동사 활용은 숨김만(페르시아어 어간 자료 없음) · 커밋 안 된 옛 작업물은 사용자 확인 전까지 그대로.

**12-04 — 추가 작업 중지(uk 전달 사용자 「지금 에이전트만 마무리하고 추가 작업은 중지.... 토큰 없음」). 다시 시작은 사용자가 말할 때.**
- **화면 문구**: uk 공용 번역표(`~/talkverse/_shared/menu/`, `tools/i18n/apply_menu.py` — 표를 다시 얹을 때는 `git show 635c913^:data/i18n/tr/<코드>.json` 을 밑에 두고) 21개 언어 반영·서버 rev 18, `MENU_DONE.tsv` 적음. 아래 「메뉴 Fable 다시 옮기기」는 이 표로 갈음(하지 않음).
- **뜻풀이 번역(Sonnet 하위 에이전트, 2개씩)**: 원고 끝 = en·ja·zh-Hant·es·fr(각 3,364). 서버에 올린 것 = en·ja·zh-Hant. **es·fr 도 12-08 서버에 올림.** 12-08 재개(uk 공지): it 진행 중, 남은 15개: de it pt nl id ms th vi fil my km lo hi uz kk mn(지침 `data/i18n/TRANSLATE_CONTENT_BRIEF.md`, 에이전트마다 scratchpad 하위 폴더 따로). 다 끝나면 빌드 → Zealot → `~/talkverse/TR_DONE.tsv`(lang·빌드·커밋·시각) → uk 에 한 줄.
- 번역 담당이 짚은 원본 확인거리: `dialogues_05` #171·`grammar_01` 끝 항목에 스페인어앱 흔적(카스티야·vosotros), 낱말 뜻에 욕설(12세 수위 점검), شارژ 뜻풀이(회화에서는 관리비), 뜻풀이가 인용한 꼴이 문장과 다른 곳 몇 개.
- **새 회화 검수**: 12-04 에 남은 편을 다시 보냄(`data/gemini/shadow/batch.log`, 크롬 M4 9246 + 터널 pid `data/gemini/shadow/tunnel.pid`). 배치가 끝나면 크롬·터널을 끄고, **답 반영(→ 앱·서버)은 사용자 다음 지시 뒤**.

**12-03 밤 — 세션 닫음(M6 허브 전달 사용자 지시). 다음에 열면 할 일, 차례대로:**
1. **새 회화 검수 이어가기(사용자 fa 창 「검수 진행해」 12-03)**: 50편 가운데 7편 답 받음(`data/review/shadow/review/l1_01~l1_07_gemini.md`, 모드 「자동」). 남은 43편 = `data/gemini/shadow/list.tsv` 에서 답 파일이 없는 줄만 골라 `GEMINI_CDP_PORT=9246 /usr/bin/python3 tools/gemini_batch.py <목록> -j 1 --gap 60`(한 번에 한 편). 크롬: M4 에서 `open -na "Google Chrome" --args --remote-debugging-port=9246 --user-data-dir=$HOME/chrome-grok-fa --no-first-run https://gemini.google.com` + M6 에서 `ssh -f -N -L 9246:127.0.0.1:9246 macmini4`(끝나면 둘 다 끔 — 지금은 꺼 둠). 프롬프트 `data/gemini/shadow/<편>.txt`.
2. 답에서 **실제 오류만** 반영해 `picked/<편>.json` 확정(깐깐한 취향 지적은 버림) → 사용자 검토를 기다리지 않고 앱·서버에 넣음(NOTICES 45f54f75; 앱 회화 JSON 꼴로 바꾸기·독음·turn_lock·script_publish 가 필요) → CI 빌드 → Zealot → `~/talkverse/BUILD_DONE.tsv` 한 줄 + 진행률 아티팩트 맨 위 두 줄 고침(휴대폰 알림은 보내지 않음).
3. 화면 문구 Fable 다시 옮기기는 아래 「멈춤」 그대로(Fable 한도 12-08 09:00 풀림, 사용자 다음 지시 뒤).

**12-03 밤 — 멈춤(uk 전달 사용자 「언어세션에 지금 하던 작업 다 멈추고」). 다음 지시가 올 때까지 새 작업·하위 에이전트·빌드·올리기 없음, uk 에 보고도 안 보냄.**
- **화면 문구 Fable 로 전부 다시 옮기기(「메뉴전부다시」, NOTICES e4801da1) — 21개 언어 중 2개에서 멈춤.** 끝난 것: `en`·`ja`(각 839 + 빈 값 2, `tr_all.py check` OK → `data/i18n/tr/en.json`·`ja.json` 은 새 판으로 바뀜, **아직 `pack_ui.py`·서버 올리기 안 함 — 앱·서버는 옛 haiku 판 그대로**). 돌다 끊긴 것: `zh-Hant`·`es`(Fable 한도 429, 12-08 09:00 풀림 — `data/i18n/tr_in2/<코드>/` 에 구간 파일이 일부만 있을 수 있음, 다시 할 때는 그 폴더를 비우고 처음부터). 안 한 것: fr de it pt nl id ms th vi fil my km lo hi uz kk mn.
- 방법: 지침 `data/i18n/TRANSLATE_ALL_NOTE.md` + `TRANSLATE_BRIEF.md`, 구간 파일 `data/i18n/tr_in2/<코드>/0…800.json`(git 제외) → `python3 tools/i18n/tr_all.py check <코드>`(옛 번역·vi 번역을 끌어오지 않음) → 다 끝나면 `python3 tools/i18n/pack_ui.py` → `python3 tools/script_publish.py --publish` → uk 에 「메뉴 다시 옮김 — n문구 × 20」. 하위 에이전트는 Fable, 한 번에 2개.
- 끝난 뒤 볼 것: 뜻이 갈리는 한 글자 항목(405 「시」·473 「예」·308 「목」·642 「최상급」), 812번 「한국어와 비교」(🇰🇷 이모지가 남아 번역과 어긋남 — 원문을 고칠지).
- **12-03 밤 뒷말(uk 전달 「회화만 쓰고 마무리」)**: 새 회화 목표 50편 다 씀 — 비어 있던 `l1_01`(아침 인사)을 밑글 → 바꿔쓰기 → 검토로 채움(`pick_src/l1_e.txt`, 예전 다른 모델 판 `l1_01_gemini.md` 는 안 씀). 50편 520줄 모두 검수 모델 검수 전 — **앱·서버에는 안 넣음(사용자 「진행」 대기).** 빌드는 지금 든 회화 그대로인 54 가 최신이라 새로 안 함(`~/talkverse/BUILD_DONE.tsv` 에 적음, 사용자 알림 보냄). 메뉴 다시 옮기기·음성·번역은 멈춘 그대로.
- **녹음할 줄은 표시만(uk 전달 사용자 「moss tts음성 작업할거는 다 표시해두고 몇일뒤 한번에」, NOTICES 58b2f1a1)**: `~/talkverse/train/moss_pending/fa.tsv` 483줄 = L0 문장 223(new) · 언어감각 250(new, 학습자 줄은 남·여 둘 다) · 고친 회화 5줄 × 남·여 10(redo, r1_travel_a3·a5). 지금은 만들지 않음 — 그 줄은 앱에서 기기 음성으로 나옴(녹음한 글이 대사와 다르거나 없으면 기기 음성으로 넘어가는 기존 동작). 며칠 뒤 uk 가 모아 한 번에 돌림. 새 회화 50편은 검수 전이라 목록에 안 넣음.
- 같은 날 끝낸 것: 진행률 아티팩트 갱신(cc3179a, 주소 그대로) · 글쓴이 표시(`~/talkverse/train/written_by/fa.tsv` 149줄: c 18 · cg 49 · x 81 · ? 1, 새 회화 49편에만 `written_by` 칸 562a615) · 새 회화 49편은 검수 모델 검수 전이라 그대로 둠(사용자 「진행」 대기, 검수 뒤에는 사용자 검토 없이 앱·서버·음성으로 — NOTICES 45f54f75).


**출시국 43개국(12-02 확정, uk 전달 12-03) — 전체 표 `~/talkverse/LAUNCH_COUNTRIES.md`**: 첫 출시는 한국 1개국, 중국 본토 제외, 스토어 등록은 이 43개국만, 인도는 현지 가격. 페르시아어에 걸리는 점: 이란은 출시국이 아니다(가르치는 언어와 출시국은 별개) — 스토어 설명문·등록 문서에 이란을 판매 지역으로 적지 않고, 나라는 목록대로만 쓴다.

**12-03 오후 사용자 결정(fa 창 고르기)과 반영**: ① 구간 = 화면 이름 L0~L4, 값도 확정 구간으로(`lib/core/cliff.dart` 41·230·400·754·1,317, 내부 키 R1~R4·EXT, 단어표 `tools/freq/build_words_lemma_fa.py` — 뜻·독음 빈 76개를 `tools/freq/gloss_add_fa.tsv` 로 채우고 조각·이름 9개는 「제외 · 이유」, db 판 4). L0A·L0B 는 L0 하나(uk 공지) — 진행률 도구·커버률 도구·스토어 설명문·진행률 아티팩트(판 5)에서도 없앰. ② 회화 본문 = 입말 큰 글씨, 글말은 다를 때만 작은 줄(`DialogueTurn.fromL1`). ③ 한국이 드러나는 `r1_travel_a3`·`r1_travel_a5` 고침(그 줄 음성은 다시 만들 때까지 기기 음성). ④ 무료 범위 = 편 파일 `free`(1단계 14편·2단계 5편·3단계 5편, `Access.canDialogue`), 화면 목록 93 = 무료 47·유료 46 → uk 에 알림. 서버 원고 rev 9. **12-03 저녁까지 넣은 화면**: 회화 앞 「새 단어」→「문법 한 장」(`lib/widgets/episode_intro.dart`, 새 낱말 표 `assets/data/vocab/episode_words.json` = `tools/freq/build_episode_words_fa.py` + `gloss_episode_fa.tsv`, 서버 원고 rev 10), 달성률 탭·배지 20개·홈 요약 띠(`lib/services/achievements.dart`·`lib/widgets/achieve_panel.dart`), 홈 차례(정규과정 = 언어감각 → L0 → 회화 → 절벽 단어, 맨 아래 「부록」), 편 잠금을 편 화면에(`EpisodeLockedNotice`)·정규과정은 열 수 있는 편만(uk 후속). **12-03 16시 사용자 결정(고르기 2차)과 반영**: ① L0 = 12문장 묶음(`L0Data.perDay = 12`, 19묶음: 새 단어 → 문법 한 장 → 문장 → 플래시카드 → 말하기, 자료 `sentences/fa_l0_words.json` = `tools/review/l0_words_fa.py`; 완료·복습 기록은 새 키 `l0_sets_done_v2`·`l0_review_v2` 로 다시 세고 아는 문장 `l0_known_v1` 은 이어 씀; 열람 기록 키는 `l0/day<묶음>` 1~19). ② 상황은 목록만 먼저(`sentences/fa_l0_situations.json` 15개, 「상황별로 보기」) — 지도 그림은 사용자가 말할 때. ③ 주제 다섯 묶음(여행·생활·연애·친구·문화·일·공부 — `DialogueService.islandGroup`, 편 파일·폴더는 그대로). ④ TestFlight 에도 올림(`LANG=en_US.UTF-8` 없이 돌리면 pod install 이 인코딩 오류로 실패). 이어서 「누적 단어 포함」(`lib/services/turn_lemmas.dart`, 표 `vocab/turn_lemmas.json` = `tools/freq/build_turn_lemmas_fa.py`, 회화를 고치면 다시 만들 것), 글자와 발음 글자 띠(`alphabet_screen._strip`, `FaSoundPanel`). 서버 원고 rev 12, 화면 목록 100 = 무료 54·유료 46(uk 에 알림). **아직 안 한 것**: 상황 지도 그림, 조음도 새 그림(지금은 임시 그림 한 장), 배지 이름 등 일부 문구의 영어·일본어·중국어 번역, 기기에서 눌러 보는 확인(잠금 길·말하기·서버 음성).

**12-03 vi 일주일 체크리스트 점검(vi 전달 사용자 지시, `~/talkverse/vi/docs/WEEK_CHECKLIST_20261203.md`)**: 1장(서버로 바뀌는 것) — 있음: 회화 원고·언어감각(급 수는 원고대로)·문법·L0 문장(`ScriptSync`), 커리큘럼(앱 rev 4·서버 rev 3), 그림 목록, 환불 기준. **넣음: 회화 녹음** — 서버 목록 `…/art/fa/audio/manifest`(60편 1,260개, 전부 지금 대사와 글이 같음)을 읽어 재생(`lib/services/dialogue_audio.dart`, 녹음한 글이 대사와 다르거나 없으면 기기 음성, L0 는 편 id `l0_` 를 글자로 찾음 — 아직 서버에 없음). 밀린 원고 4개(이름 바꾼 회화 3 + L0 문장)를 올려 **서버 원고 rev 7**. 없음(자료가 서버에 없어 미룸): 언어감각 영상(`video/fa/sense_L<n>.mp4` 404), 실전연습(시험 없음), 종결사·기능어·절벽 단어·지도 장소 폴더. 2장(화면)에서 fa 에 없는 것: L0~L4 이름(앱 구간 값을 아직 안 바꿈), L0 12문장 묶음·지도 핀, 회화 앞 「새 단어」·「문법 한 장」, 「누적 단어 포함」, 문장 말하기 건너뛰기, 달성률 탭·배지, 무료 범위(L0 전부·L1 절반·L2~L4 다섯 편), 부록, 글자 띠 화면 — **사용자에게 차례를 물음**. 3장: `r1_travel_a3`(서울)·`r1_travel_a5`(한국 사람) 두 편은 손대지 말라는 지시 그대로 둠.

**12-03 따라 말하기(섀도잉)용 새 회화 프롬프트(전자책 세션 전달 — fa 창 사용자 확인 전)**: `tools/gemini_shadow_fa.py`(`build` → `data/review/shadow/<편id>_prompt.md` 50편: L1 20편×8줄·핵심 표현 3, L2 30편×12줄·핵심 표현 5, 주제 6묶음, 얼굴 보고 하는 입말, 핵심 표현 굵게+풀이). **12-03 1편(`l1_01`)만 시험으로 받음 — 형식 통과, 구글 로그인 살아 있음. 나머지 49편은 자동 모드가 막아 사용자 「진행」 대기**(`GEMINI_CDP_PORT=9246 /usr/bin/python3 tools/gemini_shadow_fa.py send`, 크롬·터널은 닫아 둠). 핵심 표현 표시는 대괄호(굵은 글씨는 답에서 사라짐). uk 12-03: 지울 것은 Gemini 가 **쓴** 회화만 = fa 는 리뷰 대기 L1 채팅 20편(앱에 안 들어감), 앱 회화 60편은 대상 아님. 옛 도구 `tools/gemini_write_fa.py`(언어교류 앱 채팅 20편)와 받은 답 `data/review/l1chat/` 는 지우지 않았다 — 사용자가 이 창에서 ① 옛 프롬프트 삭제 ② 리뷰 대기 중인 L1 20편을 버릴지 ③ 편 수·줄 수 ④ 보내기를 정하면 진행.

**12-03 저녁 — 화면 언어 22개·뜻풀이 영어·젬마 검토 끝**
- **화면 언어 고르기**(uk 전달, 베트남어앱 d0b2495 를 옮김): `lib/core/ui_lang.dart`(한국어 + 21개), 처음 켤 때 `UiLangSelectScreen`, 프로필에서 바꿈. 번역 묶음 `assets/data/i18n/<코드>.json` 21개 = 서버 원고(rev 15), 문구 821개 중 819개(빈 2개 = 화면에 안 나오는 정규식 조각). 원고 `data/i18n/tr/<코드>.json`, 도구 `tools/i18n/{extract_ui,tr_chunk,pack_ui}.py`, 지침 `data/i18n/TRANSLATE_BRIEF.md`. 문구를 더하면 extract_ui → `ui_list.json` 끝에 붙임 → `tr_chunk.py todo/check <코드>` → pack_ui → script_publish.
- **뜻이 갈리는 짧은 문구는 「맥락@문구」 키**(`요일@월`, `글자모양@앞`, `모음도@높`, `날수@일`, `성별@남` …) — 화면에는 @ 뒤만 나온다. 한국어가 아닌 화면에서는 글자 이름·소리를 로마자·페르시아 글자로 보여 준다(한글 독음 이름은 번역하지 않음).
- **뜻풀이(회화 뜻·낱말 뜻·문법 설명)**: `lib/core/tr_text.dart` 의 `Text` 가 material `Text` 를 가려(`hide Text`) 화면 글자를 모두 `UiLang.tr` 에 통과시킨다 — 새 화면 파일도 `import 'package:flutter/material.dart' hide Text;` + `tr_text.dart` 를 쓸 것. 묶음은 고른 언어 것만 서버 `script/fa/i18n_content/<코드>.json` 에서 받는다(ETag). 원본 `data/i18n/content_src/`(3,364문장) → `content_chunk.py split` → 번역 목록 `content_in/<코드>/` → `join` → `content_tr/<코드>/` → `pack_content.py --upload`. **영어만 올림(3,362문장)**, 나머지 20개 언어는 아직. 지침 `TRANSLATE_CONTENT_BRIEF.md`. 번역은 원어민 검수 전.
- **젬마 변형 검토 끝**: 49편 512줄 = 젬마 그대로 360 · 젬마를 고침 113 · 밑글 39(핵심 표현이 변형에서 빠진 줄). `data/review/shadow/pick_src/*.txt` → `picked/<편>.json`. **다음 = Gemini 검수(사용자 「진행」 뒤, 한 번에 한 편)** → 저장소에만 저장.
- 빌드: Android 53(`2143d0f`) Zealot https://apps.talkverse.uk/O2wYW/917 · iOS TestFlight 2612031726. 뜻풀이 코드(`31f051b`)는 그 뒤 CI 빌드에 들어감(Zealot·TestFlight 아직).
- 남음: 뜻풀이 20개 언어 · 한국어 아닌 화면에서 한글 독음 감추기(지금은 그대로 보임) · 낱말 검색이 한국어 뜻으로만 됨 · 기기 확인.

**12-03 새 회화 방식 바뀜(uk 전달: Gemini 작성 멈춤 → Claude 밑글 → GB10 젬마 바꿔 말하기 → Claude 검토 → Gemini 검수 → 저장소에만 저장)**: 밑글 49편 씀(`data/review/shadow/draft_src/l1.txt·l2a.txt·l2b.txt` → `tools/shadow_draft_fa.py` → `draft/<편id>.json`; L1 19편×8줄·표현 3, L2 30편×12줄·표현 5). `l1_01` 은 Gemini 가 쓴 것(`l1_01_gemini.md`)이라 따로 둠 — 쓸지는 사용자가 정함. 젬마: `python3 tools/gemma_para_fa.py [편id…]` → `gemma/<편id>.json`(줄마다 변형 2개, 한 편 4분쯤, 여러 언어 세션이 같은 서비스를 써서 줄이 김; 이미 받은 편은 건너뜀). **젬마는 차례제(uk 12-03: 베트남어 → 소수언어 → …) — 12-03 내 호출 멈춤, uk 의 「젬마 시작」을 받으면 이어 가고 다 받으면 uk 에 「젬마 끝」.** 받은 것 4편(`l1_02~05`)은 검토해 `picked/` 에 둠(`pick_src/*.txt` → `tools/shadow_pick_fa.py`; 줄 출처 G·GC·D — 표현·구간 낱말이 빠진 변형은 버리지 않고 Claude 가 고쳐 확정, 젬마에 다시 안 보냄). **남은 것**: ① 젬마 나머지 45편 받기(차례 대기) ② 줄마다 변형 검토해 본문 고르기(통과한 변형이 없으면 밑글을 두고 표시) ③ Gemini 검수(보내기는 자동 모드가 막을 수 있음 — 사용자 확인) ④ `final/` 로 저장·커밋. 앱·운영 서버·리뷰 페이지·음성에는 넣지 않는다. 49편을 Gemini 에 쓰게 하던 일은 취소. **커버률(uk 12-03: 회화는 절벽구간 커버률을 보며 쓰고, 끝나면 진행률 아티팩트에 구간별 커버률 표와 편 수)**: `~/.venvs/fa/bin/python tools/review/shadow_cover_fa.py [draft|final] [--miss]` → 밑글 49편 기준 L0A 32/32 · L0B 9/9 · L1 143/189(75.7%) · L2 86/170(50.6%) · L3 83/354(23.4%). 젬마 변형을 고를 때 구간 낱말이 남은 것을 고르고, 다 끝나면 `final` 로 다시 세어 진행률 아티팩트에 넣는다.

## 2026-11-28 세션 닫음(uk: 베트남어·일본어만 남김) — 다시 열면 먼저 `~/talkverse/CHANGES.md`

**11-29 임시 파일 정리(uk 전달 사용자 지시)**: `~/tts_work/fa`(11-07 시험 음성 13MB, 새 판 `~/tts_work/fa_v2` 는 둠)·`ios/Pods`·`.wrangler/`·`__pycache__`·scratchpad 삭제 → 약 13MB(build/·.dart_tool/ 은 이미 없었음). 작은 작업 로그(`data/grok/fix2.log`·`data/scene_batch.log`)는 Grok 기록이라 둠. 11-29 uk 가 fa 60편 음성을 돌림(NOTICES). 다시 빌드할 때 `flutter pub get`·`pod install`.

**12-01 VI_STANDARD 반영(uk 공지, 사용자 지시)**: §1 절벽 구간 화면 이름 R1·R2·R3 → L0A·L0B·L1(`lib/core/cliff.dart` `cliffLabel`, 내부 키 그대로, 70% 밖은 전처럼 EXT 한 덩어리라 L2·L3 없음). 회화는 원래 초보·중급·고급으로만 보여 바꿀 글자 없음. §2 언어감각 S1~S10(`senseName`, id 는 L<n>). §3 무료 S5(앱 rev 4, 서버 rev 3). §4 열람 기록(`lib/usage_log.dart`·`services/usage.dart`·「내 정보」 열람률·결제 화면 한 줄, 목록 `tool/usage_catalog.json` 81개 = 무료 39·유료 42, 다시 내기 `python3 tools/usage_catalog_fa.py`). §5 해당 일 없음(음성은 11-29 uk). §6 메뉴 숨김이라 해당 없음. 회화 낱말이 구간 낱말로 읽히는 비율(글말 글자 그대로 견줌, 어미를 떼지 않아 실제보다 낮음): R1 회화 누적 L0A 13·L0B 23·L1 36·EXT 60%, R2 14·22·38·62, R3 13·22·35·63 — 옮기는 것은 사용자 확정 뒤.

**12-01 절벽구간 분석 아티팩트(uk 공지, 사용자 지시 — 분석만, 앱 구간·키는 그대로)**: https://claude.ai/artifact/RNTV1waDFygCJ7tPX1dj2y (판 2 = 기본형 기준). 끝 순위 **L0A 40 · L0B 55 · L1 458 · L2 2,058 · L3 2,861 · L4 4,236**(전체 누적 54.9/60.0/82.0/92.8/94.6/96.4%). 첫 판(49·71·726·3,820·5,758·9,914)은 입말 꼴·규칙 동사 활용형이 안 묶여 있어 버림(사용자 「레마기준이 아니네」). 사전에 없는 것(이름·오타) 뺀 몫 1.18%. 다시 내는 순서(로컬 도구, `~/.venvs/fa` = hazm): `tools/freq/fa_lemma_merge.py`(전체 표 `data/cliff_2026-11-03/full_all.csv` → `full_lemma.csv`) → `cliff_analysis_fa.py`(→ `res.json`) → `CLIFF_SITE=<폴더> python3 cliff_page_fa.py`. 독음·뜻은 지금 앱 1,500어에만 있음.

**12-01 한국어 확정안 방식 값(ko 요청, 사용자 지시 — 교착어 견줌, 분석만)**: 상위 5,000어 기준 끝 순위 36 · 49 · 346 · 1,338 · 2,668, L4 = 2,669~5,000. 전체 누적 52.4/57.5/78.6/89.0/93.2/96.0%, 접사 토큰 27.7%(기능어 합쳐 53.2%). ko 세션에 보냄. 방법 `~/talkverse/ko/data/corpus/CLIFF_METHOD_20261201.md`, 표는 `full_lemma.csv`.

**12-02 소수언어 회화 계획 확정(사용자 mn 창, uk 전달) — fa 는 구간을 사용자가 골라야 다음으로 감**: L3 까지(L4 없음) · 새 회화 L1 20편 × 8턴, L2 30편 × 12턴 · 옛 60편은 거의 다 L3(턴 수 제한 없음, 주제별) · L1·L2 엔 쓸 만한 편만. **사용자에게 물을 것 = 모집단과 L3 끝**(한국어 방식, `data/cliff_2026-11-03/options.json`): 상위 2,000 → 32·41·230·754·**1,317** / 3,000 → 34·45·282·998·**1,831** / 5,000 → 36·49·346·1,338·**2,668**. 고르면: 옛 회화 분류(90% 기준 배치는 페이지 표)·페이지 구간 표와 그래프를 그 값으로 다시·①② 채움. 주제 묶음은 임시(여행 12 · 생활 10 · 연애 10 · 친구·문화 20 · 일·공부 8). **아직 하지 않음: 새 회화 쓰기(누가 쓰는지 사용자 결정 대기)·앱 화면·구간 키 변경.** 페이지 https://claude.ai/artifact/RNTV1waDFygCJ7tPX1dj2y (판 6 = 베트남어와 같은 형식, 사용자 12-02 「베트남어와 똑같은 형식으로」). 만드는 도구 `~/.venvs/fa/bin/python tools/review/progress_fa.py <출력 폴더> [모집단=5000]`(저장소에 있음, 자료는 로컬 `data/cliff_2026-11-03/`) — 구간이 정해지면 모집단 인자만 바꿔 다시 내고 같은 주소에 올림. 지금은 상위 5,000 임시 구간으로 그림. 옛 도구 `tools/freq/cliff_page_fa.py` 는 쓰지 않음.

**12-02 L0 「자주 쓰는 문장」 게시(사용자 「L0는 리뷰없이 바로 게시, 음성도 바로 반영 … 그림은 … 내가 직접 언급」, uk 전달)**: 223문장(L0 위주 100 · 인사·일상 105 · 보충 18), L0 낱말(기본형 표 1~55위) 55/55 가 문장에 나옴. 자료 `assets/data/sentences/fa_l0_sentences.json`, 원고·재는 도구 `tools/review/l0_sentences_fa.py`(`~/.venvs/fa/bin/python`). 화면 `lib/screens/l0_course_screen.dart`(홈 「정규과정」 맨 위, 하루 20문장 12일, 2일차부터 누적 복습 플래시카드·달성률·칭찬만, 무료, 열람 기록 `l0/day<n>`). 소리 = 기기 음성(녹음 없음). 화면 목록 93개(무료 51·유료 42). **그림은 그리지 않음 — 사용자가 이 창에서 직접 말할 때만.** 원어민 검수는 안 거쳤고 독음은 손으로 적음. 서버 원고(ScriptSync)에는 아직 안 올림 — `script_publish.py` 에 sentences 를 넣어 둠, 다음 원고 올릴 때 같이. 앱 커밋 d791a6e.

**12-02 리뷰 페이지 아티팩트(사용자 「리뷰페이지 아티팩트로 만들어줘」)**: https://claude.ai/artifact/5Lzs7wGMnNxKT4a3cbp3pc (slug 232f58a7-9bde-475d-8d36-1c4fddff0169). L0 문장 223개(일차별) + 회화 60편, 줄마다 「좋아요 / 고칠 것」과 메모. 적은 것은 아티팩트 DB `review/<키>`(문서 = key·status·memo·at; 키 = 문장 번호 s001, 회화 줄 `<편id>.<턴>`, 묶음 전체 `l0_day<n>`·`<편id>`)에 저장 — **읽기 = claude-artifacts `db_list`(collection review)**. 만들기 `python3 tools/review/review_page_fa.py <폴더>` → publish_files(index.html + data.json), 기능 선언 db·user. 소리 없음. L0 문장을 고치면 다시 내서 같은 slug 에. **이름 자리 {name} = 「알렉스」(الکس)로 정함(사용자 12-02 「이름 그냥 정해서 진행해」)** — 리뷰·Gemini 요청에서는 알렉스로 채워 보이고, 회화 JSON 은 앱 규칙대로 {name} 을 그대로 둔다(앱은 설정한 이름, 없으면 ○○).

**12-02 저녁 학습자 이름 = 알렉스(남)·스텔라(여), 나라 언급 없음(사용자 uk 창 「전 언어 적용」, uk 전달)**: 반영 — L0 「من کره‌ای‌ام」 → 「من خارجی‌ام」(나는 외국 사람이야), 앱 기본 이름(`LearnerPrefs.fill`: 이름을 안 정했으면 ○○ 대신 알렉스/스텔라 = الکس/استلا), 이름 입력 예시·옛 「민준 & 사라 이야기」 제목(숨긴 메뉴), 음성 계획 여성 이름(로컬 `data/tts/voices.json` اِما → استلا). Gemini 프롬프트·L1 20편은 처음부터 알렉스. **남은 곳(대사라 손대지 않음 — Grok/Gemini 가 쓴 줄): `r1_travel_a5` 「آقا من کره‌ای هستم」, 옛 `L1.json` 5편(민준), `grammar/lesson1.json` 예문.** 리뷰 페이지에 편 전체 판정 칸(키 = 편 id, 예 `l1chat_e03`) 추가, 진행률 페이지 구역 이름 「새 회화 리뷰 진행」(쓴 편/목표·리뷰 마친 편·본 줄·앱에 넣은 것).

**12-02 진행률 페이지에 리뷰 진행률(사용자 「진행률 아티팩트에 리뷰진행률도 올려 아티팩트 링크도 달아주고」)**: 「리뷰 진행률」 구획(새 회화 L1 160줄 · L0 223 · 옛 회화 630줄, 본 줄·고칠 것·메모) + 리뷰 페이지 링크. 값은 리뷰 아티팩트 DB 를 읽어 `data/review/review_marks.json`(`{"at": "<읽은 시각>", "marks": [{key,status,memo}…]}`, 로컬)에 적어 두고 `progress_fa.py` 가 센다 — **갱신 = db_list(slug 232f58a7…, collection review) → 이 파일 고침 → progress_fa.py → 진행률 아티팩트(slug 1deca148…)에 다시 올림.** 12-02 15:45 현재 표시 0건.

**12-02 Gemini 결과(자동 모드, M4 9246)**: ① **L0 검수 12건 끝** — 맞는 지적만 문장에 반영(69bb177: 입말 철자 میام·چیکار·گرسنمه, 꼴 منم·بهم·اونو·هستین, 뜻풀이 12곳). 독음 지적은 표기표(آ = 어)와 달라 안 받음, 「무례할 수 있다」 20여 개는 그대로 둠(뜻풀이에 표시할지 사용자 미정). ② **L1 새 회화 20편 받음**(`data/review/l1chat/e01~e20_gemini.md`, 옛 답은 `_v<N>`), 독음 `rd.json`(손으로), 리뷰 페이지 「새 회화」 탭에 올림. 사용자 지시 반영: 「랜덤 챗방」 → 언어교류 앱(1~5편), 낱말 참고 3개·자연스러움 우선. 다시 쓰게 한 편: 5(틀린 말)·8·17·18(상황이 어려워 앞뒤가 안 맞음 → 상황을 쉽게 바꿈). **아직 앱에 안 넣음 — 사용자 리뷰(아티팩트 DB `review/l1chat_e<NN>.<줄>`) 뒤에**: 회화 JSON(L1 폴더·편 id·{name} 되돌리기·tl 글말 칸·rd)으로 옮기고 검사기·음성·서버 원고. L2 30편(12턴, 연애 위주)은 아직 시작 안 함. 크롬 9246·터널은 이 작업 뒤 끔.

**12-02 새 회화 원칙(사용자 fa 창 「레벨별 낱말폭을 벗어나는건 괜찮아 자연스러움이 더 중요해」)**: 자연스러움이 먼저 — 레벨 낱말 밖 낱말을 써도 됨. 프롬프트의 넣을 낱말은 편당 3개·참고로만(억지로 넣지 말라고 적음). 이 원칙으로 L1 20편을 다시 보냄(1·2편 첫 답은 `_v1`).

**12-02 Gemini 작업 진행(사용자 「진행」)**: ① L0 검수 12건 `data/gemini/l0/list.tsv` → 답 `data/review/l0/l0_day<NN>_gemini.md`(백그라운드로 한 건씩, 로그 `data/gemini/l0/batch.log`) — **답은 아직 문장에 반영 안 함**. ② L1 새 회화: `tools/gemini_write_fa.py`(편마다 프롬프트 하나, A = 알렉스·B = 고정 인물, 넣을 L1 낱말 편당 5개 = 100/122) → `data/review/l1chat/e<NN>_gemini.md`. **1·2편만 받음(시험)**, 독음은 손으로 `rd.json`. 리뷰 페이지 「새 회화」 탭에 올림. 본 것: 낱말을 5개씩 넣게 하니 어색한 줄이 생김(بی‌شوخی · پیدا شد همسایه‌ایم · دستم به کیبورد تنده) → 3개로 줄이는 것을 사용자에게 제안함, 글말 칸이 شما 로 바뀌는 것도 고칠 것. 나머지 18편은 사용자 확인 뒤. 크롬 M4 9246 + M6 터널(pid 는 `ps` 로 `ssh -fNL 9246`) 켜져 있음 — 끝나면 둘 다 끌 것.

**12-02 절벽구간 확정(사용자 fa 창 「구간 2000」·「L2를 L2와 L3로 나누고 L3를 L4로 바꾸고 학습범위 밖으로 빼버려」)**: 상위 2,000개 = 100%. 끝 순위 **L0A 32 · L0B 41 · L1 230 · L2 400 · L3 754**(학습 범위 끝) · **L4 1,317(학습범위 밖, 구간으로만)**. L2·L3 = L0·L1 뺀 나머지의 30·60%. 아래 「고를 안」(2,000/3,000/5,000) 기록은 끝난 일. 페이지 반영(판 2, `progress_fa.py` 기본값 2000). **분석·페이지만 — 앱 구간(화면 L0A·L0B·L1 = 내부 R1·R2·R3 50·72·185)과 키는 아직 안 바꿈.** Gemini 모드 = 「자동 모드」(사용자 12-02, `gemini_send.py` 가 자동이 아니면 멈춤). L0 검수 프롬프트 12건 `data/gemini/l0/`(하루치 20문장씩), 1일차 답만 받음 `data/review/l0/l0_day01_gemini.md` — 나머지 11건은 사용자가 실행을 막아 보류. 옛 회화 남길 수 있는 편(2,000 기준, 옛 L2 754 까지로 잰 값): L1 0 · L2 11 — 새 구간(L2 400)으로 다시 재야 함.

**12-02 아티팩트 새 주소(사용자 「아티팩트 · c55a448c 다시 그려」)**: 세션 계정이 바뀌어 옛 주소(…RNTV1waDFygCJ7tPX1dj2y, 이전 계정 소유)가 안 열림 → 같은 페이지를 지금 계정으로 새로 게시 **https://claude.ai/artifact/4hKbra7MqGwvZqqpc1cqqB**(slug 1deca148-de29-4237-ab9a-4d3ea8ebcbc2). 앞으로 고칠 때는 이 주소에. 이 서버는 `<!DOCTYPE html>` 로 시작하는 온전한 문서만 받으니 `progress_fa.py` 출력을 head/body 로 감싸 올릴 것. uk 에 새 주소 알림. **Gemini: 사용자 12-02 fa 창 — 새 회화 작성 + L0 223문장 검수 둘 다 Gemini, 일반 모드로. M4 9246 크롬을 켜 둠(사용자 구글 로그인·본인 확인 대기), 끝나면 끌 것.**

**12-02 Gemini 는 한 다이얼로그씩(사용자 fa 창 「제미나이에는 한 다이얼로그씩 요청해」)**: 한 요청에 회화 한 편만 — 여러 편을 한 프롬프트에 묶지 말 것(`gemini_batch.py` 목록 한 줄 = 한 편).

**12-02 크롬은 세션마다 자기 것만(uk 주의)**: M4 9226(`~/chrome-grok-vi`)·9227 과 그 터널은 **베트남어 세션 전용 — 쓰지도 끄지도 말 것**. 아래 옛 기록에서 9226 을 빌려 쓴 줄(11-22~23)은 **무효**. fa 의 Gemini·Grok 은 자기 포트·자기 프로필만(PC 9244 `D:\chrome-grok-fa`, M4 9246 `~/chrome-grok-fa`). 구글 로그인은 사용자가 그 크롬에 직접(쿠키 복사 금지) — 안 돼 있으면 이 창에서 사용자에게 요청하고 보류. 터널은 내가 연 pid 만 끔(패턴 pkill 금지). `tools/gemini_send.py`·`gemini_pick.py` 는 `GEMINI_CDP_PORT` 없으면 멈춤(기본 9226 뺌).

**돌고 있는 작업: 없음.** 음성·그림·빌드·Grok·Gemini·크롬 모두 이 세션 것은 꺼져 있음(M6 의 9244 크롬은 다른 세션 것).

**지금 상태**
- 회화 R1~R3 60편(Grok 대사·Gemini 검수 반영, 검사기 오류 0) · 장면 컷 10장 · 언어감각 10급 · 문법 서버 읽기 · 커리큘럼 rev 2 · 이용권 잠금 · 서버 원고 rev 6.
- 빌드: Android APK 27(Zealot) · iOS 2611222355(TestFlight). 단독 iOS 빌드는 멈춤(uk 11-23), 출시는 통합 앱.

**다음 할 일**
1. 회화 음성 60편: 11-29 uk 가 다 만들어 올림(NOTICES) — 앱에서 소리 확인만 남음.
2. 심사 빌드 뒤: 문장 카드·말하기·홈 「오늘의 학습」의 옛 L1 40줄 → R1~R3 줄로 교체 + 잠금. 옛 L1 5편은 다시 쓰지 않음(uk 11-24).
3. 기기·샌드박스 결제 확인(안 함).

**멈춰 있는 것(사용자가 풀 때까지)**: Grok 전부(11-26) · Gemini 는 베트남어만(11-25) · 단어 작업·단어 그림은 베트남어만(11-25) · 65편 밖 회화 그림.

**커밋 안 한 것(디스크에만, 일부러)**: `tools/tts/` 의 run_all·ttslib·make_plan·make_jobs·pack·check_plan 등(음성 실행기, 공개 저장소라 올리지 않음), `data/`(grok·gemini·review·tts 계획·초안 101편 `dialogues_later` — 작업 기록), `tools/review_*.{sh,py}`, `ios/Podfile*`·`macos/Podfile`·swiftpm. `android/ ios/ linux/ macos/ web/ windows/` 의 수정(M)은 줄바꿈 등 생성 도구 차이로 보이며 손대지 않음.

**사용자에게 물을 것**
- `r2_culture_b1` 9번 줄 한국어 뜻에 페르시아 글자(تومان)가 섞임 — Grok 글이라 Grok 이 풀리면 고칠지.
- 음성: 참고 음성 22개 중 17개가 잡음 기준(-60dB) 초과인데 그대로 쓸지, 속도 보정(pack RATE 9.5) 청취 뒤 조정.
- 지울 후보: PC `D:\tts_test\job\out\fa`(11-07 시험 조각 — PC 쪽이라 손대지 않음). `~/tts_work/fa` 는 11-29 지움.

---

## (이전) 상태 한눈에

| 항목 | 상태 |
|---|---|
| 공통 프롬프터(`~/talkverse/LANG_APP_REPLICATE_PROMPT.md`) | ① 캐릭터 통과(11-03) · ② UX 통과(11-03) · ③ 아이패드 빌드 완료 · ④ 회화 Claude 초안 완료(11-07, 사용자 지시로 제한 해제) → Grok·Gemini 대기. 소수언어 정책: 앱 전체 150편 이내, R1~R3 만 |
| Android | CI 빌드 16(`6cc3a7e`, 통합 앱 연결 준비) → Zealot https://apps.talkverse.uk/O2wYW/420 , PC `D:\OneDrive\app project\talkverse-fa\talkverse-fa-latest.apk`(+ `.txt`). Zealot 앱이름 「페르시아어유니버스」. (399 는 실수로 빌드 14 를 한 번 더 올린 것) |
| iOS | TestFlight `2611091208`(`6cc3a7e`, Android 16 과 같은 커밋), IPA PC `D:\OneDrive\app project\persian_universe\ios\` |
| 통합 앱(Talkverse) | **연결 준비 끝(`6cc3a7e`, uk 에 보고함)** — 패키지 `persian_universe`, 콜백 `talkverse.fa://auth`, `lib/embed.dart`(embedInit·embedApp), `lib/core/embed_env.dart`(assetPath·`fa_` 접두·dataDir·dbName), `lib/core/prefs.dart`(SharedPreferences 를 `fa_` 접두로, 단독 앱 옛 키 1회 이전). 통합 모드: clientId `talkverse`, DB `fa_universe`, 결제 스트림은 통합 앱이(`Purchase.ownStream=false`·`onPurchaseUpdates`), 프로필 맨 위 「다른 언어 배우기」. **단독 앱 DB 이름은 템플릿의 옛 이름 `spanish_universe` 그대로**(바꾸면 기록 끊김). drift 2.34.4·drift_flutter 0.3.1·sqlite3_flutter_libs 0.6.0+eol. **통합 앱 자체는 손대지 않는다**(uk 담당). 새 에셋 폴더를 만들면 uk 에 알린다 |
| 결제 | 확정 가격표(`~/talkverse/PRICING.md`, 2026-11-09): `lang_fa_1m`·`_3m`·`_1y`(자동 갱신)·`_life`, `all_1y`·`all_life`, 앱 할인가 + 정가 취소선(`lib/data/purchase.dart` `kPlans`). 결제 시트 규정 표기·구매 복원·약관/방침 링크(`widgets/legal_links.dart`). **잠그는 화면 없음** |
| 출시 | **아직 아님.** 지금 출시는 한자앱뿐, 언어앱은 완성된 것부터 하나씩. 4.3 차별화 설명·심사 메모 `docs/store/listing.md`·`review_notes.md`, 상품 목록 `docs/store/STORE_PRODUCTS.md`, 스크린샷 시안 `data/review/store_shots/`(시뮬레이터 상단 표시가 찍혀 제출용은 다시). 남은 것 = listing.md 맨 위(회화 연결·빈 메뉴·음성·임시 조음 그림) |
| 회화 | **Claude 초안 146편(로컬만, 커밋 안 함)**: R1 83 · R2 35 · R3 28, 1,467턴, chaos 46편(32%). `assets/data/dialogues/R<n>/<주제>/<편id>.json`, 칸 `tl`=글말·`tl_col`=테헤란 입말·`rd`=입말 독음·`emotion`/`segs`(음성 감정)·편 `cast`(목소리). 계획 `data/dialogue_plan_fa.csv`, 규칙 `tools/prompts/dialogue_fa.md`, 표현 풀 `data/expressions/top_expressions.csv`, 검사 `tools/check_dialogues_fa.py`(146편 오류 0). **앱은 아직 옛 `L1.json`(5편)을 읽는다**(`dialogue_service`, pubspec 에 하위 폴더 없음) |
| 회화 음성 | 시험 2편(r1_friends_b1·r1_love_a3, **11-10 사용자 지시 「모든 자산 db 에」로 R2+D1 `audio_lines` 30줄 올림**), 22조각 중 21 통과. VoxCPM2 에 페르시아어가 없어 참고 음성은 아랍어, 본문은 MOSS language=Persian(리뷰 페이지에 표시). 계획은 회화 칸에서 `tools/tts/make_plan.py` 로 자동, 실행 `tools/tts/run_trial.py`(파이썬 `~/.venvs/tts_zh/bin/python`, 작업 폴더 `~/tts_work/fa`). 글자/초 중앙값 7.1 — pack RATE 9.5 라 대부분 1.15배로 빨라짐(사용자 청취 뒤 조정). **전편은 사용자 판단 + uk 「지금 시작」 뒤**(PC 는 한 번에 한 세션), Grok 재작성 뒤에 만드는 편이 낫다 |
| 리뷰 페이지 | `data/review/REVIEW_fa.html`(`tools/review_fa.sh`, 시험 2편 음성 + 146편 글) — uk 에 「REVIEW_fa 갱신」 보냄 → https://talkverse.uk/talkverse/review/fa/ , 저장 API `/api/review/fa` |
| 절벽·단어 | R1 50 · R2 72 · R3 185(55/60/70%), 561 = 80%, 1,500 = 87.3%(`lib/core/cliff.dart`, `data/cliff_2026-11-03/` 커밋 안 함). 절벽 단어 1,500 + 회화 보충, 20어 단원 타일. 그림 리스트 `talkverselab/talkversehanja` `talkverse_art/words/fa.csv`·`fa_food.csv` |

## 2026-11-18 일본어앱 수준 맞추기(통합 앱 iOS 심사 준비, 일본어앱 전달문 `~/talkverse/ja/docs/RELAY_2026-11-18_ja_parity.md`)
- **사용자 결정: 「Gemini 검수 먼저」** — 회화 30%를 초안 그대로 올리지 않고 검수한 뒤 연결.
- **11-18 uk 전달 사용자 원칙(전 세션, `~/talkverse/LANG_APP_REPLICATE_PROMPT.md` §12)**: Claude 는 초안까지, 대사는 Grok(「빠른」, 모든 줄 새로, 「유지」 금지)이 쓰고 그대로 붙여 넣기 — Claude 는 형식(JSON·독음·감정 열·단어 칩)·검사기만. 11-10 의 「페르시아어 Grok 생략」은 이것으로 바뀜 → 순서 = **Grok 45편 → Gemini → 연결**. uk 에 「Grok 대사 작성 45편」 순서 요청 보냄(11-18, 답 대기). Grok 안 거친 것 보고함: 배포 앱의 옛 L1 5편, R2·D1 시험 음성 2편.
- 30% 고름(`data/review/select_30_fa.txt`): R1 25 · R2 11 · R3 9 = 45편, 주제별로 나눔, 음성 있는 2편 포함, 다시 볼 4편(말장난·수위) 뺌. 나머지 101편은 `data/dialogues_later/`(로컬)로 옮김. Gemini 목록 `data/gemini/prompts/list_30.tsv`.
- **로컬에 만들어 둠(커밋 안 함 — 회화 JSON 이 검수 전이라 CI 빌드가 깨지므로 함께 커밋)**: `lib/services/script_sync.dart`(일본어앱 그대로, `art/script/fa`), `dialogue_service.dart` 가 R 폴더+ScriptSync 를 읽음(R 편이 없을 때만 옛 L1), `embed.dart` 에서 ContentSync 앞에 refresh(15초), 회화 홈이 `revision` 에 다시 그림, pubspec 에 R 폴더 20개+`script_rev.json`(로컬 rev 1), `tools/script_publish.py`·`turn_lock.py`(대상 R1~R3), 시험 `script_sync_test`·`dialogue_load_test`. `flutter analyze` 0, 시험 15개 통과.
- **막힘: PC 크롬 9244 가 꺼져 있음(11-18 확인).** 사용자가 PC 에서 `chrome.exe --remote-debugging-port=9244 --remote-debugging-address=127.0.0.1 --user-data-dir=D:\chrome-grok-fa --no-first-run https://gemini.google.com` 을 띄우고 Google 로그인해야 함.
- **11-18 오후: Grok 45편 끝**(「빠른」, 방 2개 25+20, 골격만 보냄 → 초안과 줄별 유사도 대부분 0.2~0.7, 0.9↑ 줄은 다시 요청). `data/grok/w/<id>.md` → `fa_grok_io.py import` 로 회화 JSON 반영(`grok: true`), 한국어 칸 `؟`→`?` 정리, 독음은 Claude 가 채움(`data/grok/rd/*.rd.tsv`). uk 에 「Grok 끝」 보냄.
  - 검사기: 45편·452턴, 길이 오류 5편(r1_life_a1 t5·r1_love_a5 t5·r1_travel_a4 t1 = 11단어, r1_love_a3 t2·r1_survival_s1 t2·t4 = 1단어) → Gemini 지적과 함께 Grok 에 한 번에 다시 쓰게 할 것(Claude 수정 금지). ZWNJ 경고 2건은 کمی·جسمی 오탐.
  - 독음 쓰면서 이상해 보인 Grok 줄(Gemini 확인용): r2_travel_b3 #4·#9, r3_study_b1 #5(می‌خوام…لازم داریم), r2_culture_b1 #4(بدونِ).
  - Gemini 프롬프트 다시 만듦(`data/gemini/prompts30/`, `list_30.tsv` 갱신). **막힘: 9244 크롬 Gemini 비로그인(Flash-Lite) → 사용자 RustDesk 로그인 요청(푸시 보냄), 탭 열어 둠.**
- **11-22 (사용자 「검수해」 + uk 전달 「막힌 건 각자 판단대로 완료」) — 고른 것**:
  - (무효 — 12-02부터 9226 은 베트남어 전용) Gemini: PC 9244 Google 로그인 대신 **M4 9226(chrome-grok-vi, 로그인됨)을 베트남어앱 허락 받아 빌림**(쿠키 복사 없음). 순서 fa → kk(kk-0b 요청으로 크롬 켜 둔 채 넘김).
  - 모델: Gemini 화면이 바뀌어 3.1 Pro 없음 → Gemini 4 **Neon(심층 분석)** 으로 45편. `tools/gemini_send.py` 모델 확인을 새 선택기 aria-label(「현재 X 모드」)로 고침, Hydrogen·자동·Lite 면 BADMODEL. 결과 `data/review/dialogues/<id>_gemini.md`.
  - 분류(`data/review/triage/<id>.json`): rd 85(Claude 반영), Grok 다시 쓰기 149줄/44편, 버림 138(우리 독음 표기표와만 다른 지적·의도된 반전·쿠네 식 걱정·‑ید→‑ین). 공통 독음 고침: اومد 우마, چشم 체슴, خب 코브, ولی 발리, هزار 헤저르 등.
  - r1_survival_s1 2·4줄 «بله.» 는 장면 장치라 그대로 — 턴에 `short_ok: true`, 검사기가 이를 따름.
  - Grok 다시 쓰기: uk 「fa 시작」, PC 9244(9231 쿠키 동기화, 「빠른」), `tools/grok_fix_batch.py`(답 `data/grok/fix/<id>.md`, 기록 `log.tsv`, `--apply` 로 tl_col·tl·ko·note 만 바꾸고 `grok_fix: true`).
- **11-22 저녁 끝낸 것**: Grok 줄 다시 쓰기 44편 149줄(형식 재요청 0, 방 3개, PC 9244 끔) → 독음 → 검사기 0오류 → `turn_lock --write`(45편 452턴) → `script_publish --init` = **R2 `script/fa/index.json` rev 1(45파일)** → 커밋 `2ccbd9f`. CI 는 새 stable Flutter 가 Gradle 9.3.1 을 요구해 실패 → 다른 언어앱처럼 `flutter-version: 3.47.7` 고정(`4d0d75f`) → APK 빌드 18, Zealot https://apps.talkverse.uk/O2wYW/546 (SHA-1 9cc4bc93…). iOS `tools/ios_release.sh` 업로드(빌드 2611221754). PC 일시 멈춤(uk 11-22 19시)이라 APK 의 PC OneDrive 백업은 건너뜀 — 풀리면 할 것.
  - 심사 정리(uk): 에피소드 화면에서 편 없는 급(L2·L3)의 「준비 중」을 숨김. 로그인 버튼 「준비 중」은 uk 지시로 그대로.
  - **Grok 작업 전 세션 중지(11-26 사용자 「모든세션전달 그록 작업 중지」, uk 전달)** — 다시 시작은 사용자가 말할 때만.
  - **Grok 금지(11-25 사용자, uk 전달)**: Grok 은 짐프리·문법·베트남어·uk 만 — fa 는 Grok 크롬(M4 9246·PC 9244) 켜지 말 것, 자리 배정도 없음. 풀리면 uk 가 알림. fa 는 Grok 을 기다리는 일 없음.
  - **단어 작업 멈춤(11-25 사용자, uk 전달)**: 첫 출시가 베트남어(통합 앱)로 바뀜 — 단어 목록 새로 쓰기·늘리기·단어 그림 요청은 베트남어 말고 멈춤, 풀리면 uk 가 알림. fa 는 진행 중이던 단어 작업 없음(「단어 그림(art 매니페스트)」은 시작 전 그대로 보류).
  - **Gemini 금지(11-25 사용자, uk 전달)**: 지금은 베트남어 세션만 — 9226·9227 창 열기·검수 요청 하지 말 것, 풀리면 uk 가 알림. fa 는 Gemini 를 기다리는 일 없음(60편·언어감각 검수 끝).
  - **음성 시작 준비(11-24)**: 명령 `cd ~/talkverse/fa/tools/tts && ~/.venvs/tts_zh/bin/python run_all.py ~/tts_work/fa_v2`(작업 폴더는 새것 — 옛 `~/tts_work/fa` 쓰지 말 것). 60편 **909조각**, 참고 음성 136개 중 PC 에 없는 114개를 먼저 만든다(다 있으면 건너뜀). 시작할 때 감정 계획을 다시 만든다 — 고치기 전엔 60편 모두 옛 Claude 초안 줄이었음. PC 출력 `out/fa_v2`(11-07 시험 조각 `out/fa` 를 건너뛰어 쓰지 않게). 마지막 재생성본 검사 추가. 도구(run_all·ttslib 등)는 git 에 없음(로컬만). 참고 음성 첫 실행분은 잡음·음색 검사(run_trial `ref_bad`) 없이 쓰임. 남은 것: `r2_culture_b1` 9번 줄 한국어 뜻에 페르시아 글자(تومان)가 섞여 있음 — Grok 글이라 손대지 않음.
  - 음성: 3090 MOSS 450조각(→ 909) — uk 자리 11-29 프랑스어 「GPU 끝」 뒤(안 되면 11-30 00:01). 3090 우선순위(사용자 11-22) = Gym-free → 문법 영상 → 음성. 시작 조건(uk 11-23): ① uk 「fa 지금 시작」(11-24 uk: 시작 신호는 uk 가 보냄, fr→ru→fa) ② PC D:\tts_test\job\job.log·moss_jobs.json 수정 시각이 5분 넘게 멈춤 — 둘 다일 때만(**11-23 19시 사용자 「지금돌려 가능하면」: 시간대 무관, 새벽 고정 실행기 없음. 문법 세션이 「비워 주세요」 보내면 묶음 경계에서 멈춤**; 순서 pt→ar→it→en→tr→fr→ru→fa→id→de), 그 뒤에 3090 8GB 이하 확인(사용량만 보고 비었다고 판단 금지: 묶음마다 모델을 내렸다 올려 몇 초씩 비어 보임). **끝나면 uk 와 ru(뒤 차례 63편)에 「GPU 끝」.** PC 멈춤은 11-22 18:33 풀림, APK·IPA PC 백업 끝.
  - 남은 일: 통합 앱 연결 보고(uk) · 음성 · 언어감각 과정 · 단어 퀴즈 복습 · 〇〇 이름 · 장면 컷 10장 · 단어 그림(art 매니페스트). 옛 L1 5편(Claude 글)은 다시 쓰지 않고 R1~R3 줄로 교체(uk 11-24).
- **11-22 밤 — 커리큘럼·AI 회화 작성(전 언어 기준 ~/talkverse/CURRICULUM_SPEC.md)**: 일본어 기준 ceb91c3 이식 `a71005b` + 칩 줄 Wrap `80423c1`(홈 카드 「메인 메뉴」 위, 저장 fa_curriculum_v1, 테스트 29). 사용자 「넣어야지」 → 심사 빌드에 보임. AI 회화 작성 `879d790`(서버 /api/script/fa, kCustomScriptLive=false 숨김 — 작성기 켜는 것은 사용자 결정). 「에피소드」(옛 L1 5편) 메뉴 숨김. APK 빌드 23 Zealot https://apps.talkverse.uk/O2wYW/622 · iOS 2611222155 · PC 백업.
  - 심사 빌드 뒤 할 일(uk 판단): 「문장 카드」·「문장 말하기」·홈 「오늘의 학습」이 쓰는 옛 L1 40줄(DB 시드)을 Grok 판 R1~R3 줄로 바꾸기. 옛 L1 5편은 Grok 으로 다시 쓰지 않음(uk 11-24) — 교체 전까지 40줄 그대로, 교체 뒤엔 R 편이 없을 때의 예비.
  - 음성: MOSS 정식 지원 확인 → uk 순서 러시아어 바로 뒤. 「fa 지금 시작」 오면 3090 8GB 이하 확인 후 시작, 끝나면 uk·인도네시아어(다음)에 「GPU 끝」.
- **11-23 새벽 끝낸 것**: 회화 60편(Grok 새 15편 f538bb2, 서버 rev 2) · 언어감각 10급(Claude, 18e6da9) · 문법 서버 받기(스텝 수 데이터대로·서버에서 빠지면 숨김, 33398f6, rev 3) · 장면 컷 10장(r1_friends_b1 4·r1_life_a3 4·r1_love_a3 2, `data/scene/` 로컬, `tools/scene_upload.py` 로 R2·D1 올림) · APK 빌드 27 Zealot https://apps.talkverse.uk/O2wYW/638.
  - Gemini 예약(세션 안 cron, 01·09·13·17·21시): `data/gemini/prompts15/list.tsv` 25건(새 15편 + sense_L1~L10), M4 9226 순서 kk → hi → fa(무효 — 12-02부터 9226 은 베트남어 전용).
  - iOS 2611222355 TestFlight 업로드·PC 백업·build/ 삭제(디스크 회복 뒤, 11-23). 빌드 대기 확인은 `pgrep -x xcodebuild`(pgrep -f 는 자기 셸에 걸림). 장면 컷 도구는 Grok 이 한 요청 1장 → `SCENE_PER_REQ=1`.
- **11-23 Gemini 25건 끝(그때는 9226 을 빌림 — 12-02부터 쓰지 말 것, Neon)**: 언어감각 30줄 Claude 수정 + 새 15편 독음 27곳 → `91d1650`, 서버 원고 rev 4. **대사 다시 쓰기 62줄(14편)은 Grok 「재개」 뒤** — `data/review/triage/<id>.json`(로컬), `GROK_HOST=m4 GROK_CDP_PORT=<M4 포트> python3 tools/grok_fix_batch.py` → `--apply` → 독음 → 검사기 → `script_publish --publish`. 예약(cron)은 지움.
- **11-23 낮**: 커리큘럼 §12(단계·편·pick·pass·daily 를 서버 JSON 에서, b0f5063·e1f890b) · 검수 지적 62줄 Grok 반영(cd9f628, rev 5) · 심사 점검 B·C·D·F(79f1943, 회화 JSON 의 draft·grok·grok_fix 칸 제거 → 로컬 data/review/authoring_fa.local.json, rev 6) · 이용권 잠금(PAYWALL_SPEC, 5582443 — lib/services/access.dart, 무료 = 커리큘럼 1단계·R0·R1·문법 1~2·언어감각 1급).
  - 아직: 청크 검색·문장 카드·말하기의 옛 L1 줄 → R1~R3 줄로 바꾸면서 잠금도 같이. 기기·샌드박스 결제 확인 안 함.
- **11-23 uk**: 단독 iOS 빌드(TestFlight) 당분간 멈춤 — 출시는 통합 앱 하나(uk 가 1.0.0+15 로 묶음). 단독은 Android CI·Zealot 만.
- 다음: uk 순서 + 크롬 뜨면 → Grok 45편(`tools/grok_text.py`, 3분 상한, 첫 방 약속 뒤 한 줄씩) → Gemini 3.1 Pro 확인 → 샘플 2편 → `GEMINI_CDP_PORT=9244 python3 tools/gemini_batch.py data/gemini/prompts/list_30.tsv -j 1 --gap 60` → 실제 오류만 반영 → `tools/turn_lock.py --write` → `rm assets/data/script_rev.json && python3 tools/script_publish.py --init`(R2 rev 1) → 회화·코드 함께 커밋(`git add` 경로 지정) → CI Android + iOS → uk 에 보고(커밋·`persian_universe`·새 에셋 `script_rev.json`·rev). 그 뒤 언어감각 과정(급마다 외울 대화 10줄+참고, `video_player`)·단어 퀴즈 복습(외래어 표기 따로 없음 → 단어 복습용)·장면 컷 10장.

## 화면(이번까지 만든 것)
- 홈 메뉴: **기초**(문자와 발음 · 키보드 연습) → 문법(문법·동사 활용) → 회화(회화·문장 말하기·문장 카드) → 단어(절벽 단어·단어·단어 카드·표현) → 에피소드 → 참고(청크 검색). 아이패드 두 화면, 만화책 리더, 성과 데스크, 앱 소개.
- **문자와 발음**(11-08, §5-3): `screens/alphabet_screen.dart` + `widgets/fa_sound_sheet.dart` + `services/persian_phonetics.dart`. 조음 위치 그림 `assets/images/ipa/places_of_articulation.png` 는 **임시·출처 표기 없음(사용자 지시) — 출시 전 Grok 그림으로 교체**. 발음 설명은 원어민 검수 전.
- **키보드 연습**(11-08, 「아랍어앱 키보드 가져오기」 = 옛 아랍어앱 `~/talkverse/_legacy/ar`): `screens/keyboard_screen.dart` + `widgets/persian_keyboard_guide.dart`.
- 글자 시트(문장 낱말 길게 누름), 낱말 탭 = 단어창, 입말 칩(데이터는 새 회화 연결 뒤), 한글독음 기본 숨김.
- 확인: `flutter analyze` 0, `flutter test` 11개, 아이폰 시뮬레이터로 홈·프로필·문자와 발음·키보드·결제 시트·통합 준비 뒤 단독 실행(키 이전·폴더·에셋) 확인.

## 회화 다음 순서(사용자 지시, uk 전달)
**2026-11-10 현재: 사용자 결정 「다」 = 페르시아어는 Grok 재작성 생략, 바로 Gemini 검수.** Grok 시험 2편(첫 방 규칙 그대로 → 거의 손대지 않음, 규칙 1 강화 뒤 새 방 → 초안에 한 문장씩 덧붙이기만 하고 초급 줄이 길어짐, 결과 `data/grok/out/*_v3.md`, 회화 JSON 엔 반영 안 함). Gemini 프롬프트 146건 생성 끝(`data/gemini/prompts/`, `list.tsv`). **막힘: PC 크롬 9244(`D:\chrome-grok-fa`)에 Google 로그인 없음(Flash-Lite 비로그인 화면) → 사용자가 RustDesk 로 로그인해야 함.** 로그인 뒤: 3.1 Pro 확인 → 샘플 2편 보여 주고 승인 → `GEMINI_CDP_PORT=9244 python3 tools/gemini_batch.py data/gemini/prompts/list.tsv -j 1 --gap 60`(9226 은 베트남어 크롬이니 쓰지 말 것 — 12-02부터 도구에 기본 포트 없음). 11-10 00:2x uk 지시로 작업 멈추고 대기(탭 닫음, 크롬 창은 둠). 11-10 M6 디스크 꽉 참 → 허브 지시로 build/·.dart_tool/·ios/Pods 삭제(약 1.9GB, 다시 빌드하면 생김 — 빌드 전 `flutter pub get`·`pod install`) 후 세션 종료. 장면 컷 없음, 회화·단어는 D1 에 표가 없어 앱 에셋으로만 있음. 지울 후보: 없음(`~/tts_work/fa` 13MB 는 시험 음성 원본이라 둠). Grok 도구 `tools/grok_text.py` 는 사용자 지시대로 3분 넘으면 생성 중지.
원래 순서: Claude 초안(끝) → **Grok 재작성(11/9 13:30 재개 공지)** → **Gemini 검수**(fa 포함, `~/talkverse/GEMINI_REVIEW_GUIDE.md`: 3.1 Pro, `-j 1 --gap 60`, 한 번에 한 세션, BLOCKED 면 멈추고 알림, 샘플 먼저) → 실제 오류만 반영(`emotion`·`segs` 유지, `make_plan.py` 다시) → 리뷰 통과 → 앱 연결(`dialogue_service` 가 R 폴더를 읽게, pubspec 폴더 단위 추가, version.json db 번호 올림, `tools/add_lemmas_fa.py`) → 장면 컷 → 전편 음성.
- Gemini 틀 `tools/prompts/review_gemini_fa.md`, 생성 `tools/gemini_prompts_fa.py`, 도구 `tools/gemini_send.py`·`gemini_batch.py`.
- 다시 볼 것: 말장난 `رئیس/ریش`(r2_work_b2)·`ما عسلی‌ایم/ماه عسلیم`(r2_travel_b2), 수위 `پدرسوخته`(r3_friends_b4)·`گند`(r1_life_a2, `profanity_mild`), R1 장면어 초과, R3 감정이 턴마다 하나.
- 글말/입말 두 칸은 `DIALOGUE_NOTES.md` 의 「제안」을 따른 것 — 사용자 확인 전.

## 사용자 결정·할 일
1. 시험 음성 청취(아랍어 억양·속도) → 전편 생성 여부.
2. 무엇을 유료로 잠글지(정하기 전 IAP 등록하지 않음), 스토어 상품 등록, Sign in with Apple(App ID), TestFlight 내부 그룹.
3. 회화 초안·도구 커밋 여부(로컬만 있음 — 올릴 때 `[skip ci]`).
4. 결제 시트 종합 평생의 정가 취소선(「할인 없음」이라 빼야 하면 `kPlans` 의 `listKrw` 0).
5. Play 프로텍트 경고, CLAUDE.md §2 「앱 업데이트」 설명(옛 내용) 정리.

## 공통 절차(이 저장소)
- **앱을 고치면 Android(Zealot)·iOS(TestFlight)를 함께**(사용자 지시 11-07). Zealot = CI APK(`gh release download latest -R talkverselab/talkverse-fa -p '*.apk'`, `latest.json` 의 sha 가 새 커밋인지 확인 — **release.yml 실행을 기다릴 것, iOS 워크플로가 아님**) → apksigner SHA-1 `9cc4bc93…` → `~/bin/zealot-upload` → PC 백업. iOS = `bash tools/ios_release.sh`(백그라운드), 뒤에 pbxproj·xcconfig·xcscheme·xcworkspace `git checkout --`.
- 서명 키 새로 만들지 말 것, M6 의 `~/.android/debug.keystore` 는 다른 키(CLAUDE.md §1·§8).
- 커밋은 경로 지정, CRLF 잡음 커밋 금지, 공개 저장소(출처·작품·말뭉치 이름 금지). 아이콘은 uk 세션.
- 디스크: 11-09 M6 가 한 번 꽉 찼다(빌드·시뮬레이터). `build/` 와 scratchpad APK 는 지워도 된다(PC 백업 있음).
- Grok·Gemini 는 M4 Chrome(`~/talkverse/GROK_M4_LOGIN.md`, `GROK_PROMPT_GUIDE.md`), 한 번에 한 작업, 탭·Chrome 은 끝나면 닫는다.
- **Grok 재개(2026-11-09 허브 공지 `~/logs/rc/RELAY_grok_20261109.md`)**: 옛 계정 다시 로그인(M4 uk 크롬 포트 9231, uk 의 방은 건드리지 말 것). 자기 크롬을 켠 뒤 `ssh macmini4 /usr/bin/python3 ~/talkverse-uk/tools/grok_cookie_sync.py 9231 <자기 포트>` 로 쿠키 동기화. **한자 세션은 더 이상 대행하지 않는다** — 직접 처리, 요청 도구는 M6 `~/Hanja/tools/grok_req.py`·`grok_cdp.py` 를 이 저장소 `tools/` 로 복사해 쓴다. 회화 Grok 재작성은 여전히 사용자 지시 뒤.
- **Grok 은 PC 에서(2026-11-09 사용자 지시 「소수언어들에게 pc에서 그록 켜서 집필 그림 작업 하라고 해」, uk 전달)**: PC 크롬을 `--remote-debugging-port` 로 띄우고 → M4 에서 `ssh -N -L <로컬>:127.0.0.1:<PC포트> pc` 터널 → M4 `grok_cookie_sync.py 9231 <로컬>`. 포트는 `~/talkverse-uk/docs/GROK_CHROME_PORTS.md` 에 등록. **아직 못 함** — PC 에 john 데스크톱으로 크롬을 띄우는 예약 작업 등록이 세션 권한(자동 모드)에서 거부됨. 사용자가 PC 에서 크롬을 직접 띄워 주거나(`chrome.exe --remote-debugging-port=9244 --remote-debugging-address=127.0.0.1 --user-data-dir=D:\chrome-grok-fa --no-first-run https://grok.com`) 허용해 줘야 진행. 한도 공유라 회차는 작게, 샘플 1~2편 먼저.
- **일상 속 반전(2026-11-09 사용자 지시, 정정 포함)**: 반전·러브·플러팅은 그대로, 무대만 실제 일상과 그 자리 표현으로. 규칙 `tools/prompts/dialogue_fa.md`「일상 속 반전」. 146편 중 비현실 설정 40편 다시 씀(억지 우연·건물/동네 소동 제거), 계획표 scene 을 JSON 과 맞춤, 리뷰 페이지 다시 만듦(`zsh tools/review_fa.sh` — bash 로 돌리면 깨짐). Grok 은 모델이 「전문가」인지 확인(`~/talkverse-uk/tools/grok_mode.py <포트> --check`)한 뒤 쓴다.
- **Grok 프롬프트 최소화(2026-11-09 사용자 지시, uk 전달)**: 규칙은 문서(첨부 파일)에 한 번만, 방 첫 메시지에서 「이후엔 파일 이름 한 줄만 보낸다」고 약속하고 그 뒤 채팅은 한 줄만. 그림이 처음과 달라지면 최초 통과 그림을 기준으로(이미 만든 것은 그대로). 회화 감정 열(`emotion`·`segs`, 턴마다)은 재작성 뒤에도 유지 — 지금 146편 1,467턴 모두 들어 있음.
- 12-21 21:04 문법 세션(3090 MOSS, 사용자 「모두 진행해」 12-21): 필수 회화 5/5편 음성 만들어 서버에 올림(후처리 2단계). 작업 폴더 ~/tts_work/_moss3090_1221/fa
- 12-22 00:08 문법 세션(3090 MOSS, 사용자 「모두 진행해」 12-21): 새 회화 50/50편 음성 만들어 서버에 올림(후처리 2단계). 작업 폴더 ~/tts_work/_moss3090_1221/fan
