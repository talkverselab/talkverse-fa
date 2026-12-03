#!/usr/bin/env python3
"""「페르시아어 절벽구간과 진행률」 한 페이지 — 베트남어 페이지(~/talkverse/_shared/cliff_progress_sample_vi.html, vi tools/review/progress_vi.py)와
구획 차례·표의 칸·그래프 모양을 같게 만든다(사용자 12-02 「베트남어와 똑같은 형식으로」). 소수언어라 L3 까지.
  <hazm venv>/bin/python tools/review/progress_fa.py <출력 폴더> [모집단=2000]
구간 확정(사용자 2026-12-02 fa 창 「구간 2000」·「L2를 L2와 L3로 나누고 L3를 L4로 바꾸고 학습범위 밖으로」): 상위 2,000개 = 100%.
끊는 법 = 55·60% → 나머지의 55% → 그 나머지의 30·60%(L2·L3) → 그 나머지의 60%(L4, 학습범위 밖). 낱말 = 기본형 + 접사 토큰(data/cliff_2026-11-03/full_lemma.csv)."""
import csv, datetime, glob, html, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, R + '/tools'); sys.path.insert(0, R + '/tools/freq')
from fa_morph import analyse, words
import fa_lemma_merge as M
OUT = sys.argv[1]; N = int(sys.argv[2]) if len(sys.argv) > 2 else 2000
D = R + '/data/cliff_2026-11-03'; e = html.escape; n = lambda v: f'{v:,}'
M.setup(M.load())
rows = list(csv.DictReader(open(D + '/full_lemma.csv', encoding='utf-8')))
W = [r['word'] for r in rows]; F = [int(r['freq']) for r in rows]
INFO = json.load(open(D + '/full_lemma.json', encoding='utf-8'))
ALL = sum(F) + round(83998591 * INFO['dropped_share'] / 100)      # 뺀 것까지 넣은 전체 대사
rank = {w: i + 1 for i, w in enumerate(W)}
meta = {r['word']: (r['rd'], r['ko']) for r in csv.DictReader(open(R + '/assets/data/freq/lang_es_top.csv', encoding='utf-8-sig')) if int(r['rank']) <= 1500}


def ends(f, start, targets):
    base, s, out, ti = sum(f[start:]), 0, [], 0
    for i in range(start, len(f)):
        s += f[i]
        while ti < len(targets) and s / base * 100 >= targets[ti]: out.append(i); ti += 1
    return out


def cut(pop):
    f = F[:pop]; a, b = ends(f, 0, [55, 60]); (l1,) = ends(f, b, [55]); l2, l3 = ends(f, l1, [30, 60]); (l4,) = ends(f, l3, [60])
    return [a, b, l1, l2, l3, l4]


toks = lambda s: [y for w in words(re.sub(r'\{name\}', ' ', s)) for x in analyse(w) for y in (M.resolve(x) or [x])]
EPS = []
for fn in sorted(glob.glob(R + '/assets/data/dialogues/R*/*/*.json')):
    d = json.load(open(fn, encoding='utf-8')); EPS.append((d['island'], [rank.get(t, 10**9) for x in d['turns'] for t in toks(x['tl_col'])]))
DT = [r for _, e_ in EPS for r in e_]; DSEEN = set(DT)
L0S = [s for x in json.load(open(R + '/assets/data/sentences/fa_l0_sentences.json', encoding='utf-8'))['sets'] for s in x['sentences']]
SSEEN = {rank.get(t, 10**9) for s in L0S for t in toks(s['fa'])}

NEW = {'l1': [], 'l2': []}      # 새 회화(바꿔쓰기·검토를 마친 판, 검수 전 — 앱에는 아직 없음)
for fn in sorted(glob.glob(R + '/data/review/shadow/picked/*.json')):
    d = json.load(open(fn, encoding='utf-8')); NEW[os.path.basename(fn)[:2]].append([rank.get(t, 10**9) for x in d['lines'] for t in toks(x['fa'])])
NL = {k: sum(len(json.load(open(f, encoding='utf-8'))['lines']) for f in glob.glob(R + f'/data/review/shadow/picked/{k}_*.json')) for k in NEW}
NSEEN = {'L1': {r for e_ in NEW['l1'] for r in e_}}; NSEEN['L2'] = NSEEN['L1'] | {r for e_ in NEW['l2'] for r in e_}; NSEEN['L0'] = set(); NSEEN['L3'] = NSEEN['L2']
E = cut(N); L4E = E.pop(); POP = sum(F[:N]); NAMES = ['L0', 'L1', 'L2', 'L3']; COL = ['c0', 'c2', 'c3', 'c5']
# L0 는 하나(사용자 12-03 「L0A L0B -> L0로 통합」) — E[0](55%)는 셈에만 쓰고 화면에는 내지 않는다
B = [(nm, c, (E[i] if i else 0) + 1, E[i + 1]) for i, (nm, c) in enumerate(zip(NAMES, COL))]
# 가르치지 않을 낱말 — 지우지 않고 표시만(눈으로 고른 것뿐이라 다 잡지는 못함)
EX = {w: '이름으로 제외' for w in 'مری لندن الکس اسکات دنی لیلی جرمی گریس هارولد الیس علی لیلا کارل وین جی تونس آنا رز گری'.split()}
EX.update({w: '잘못 붙은 조각으로 제외' for w in 'پید همچ اینکا گرف دیم ایه آرو شو ام ست اش اره موه دوس'.split()})
exn = lambda a, b: sum(1 for k in range(a, b + 1) if W[k - 1] in EX)
dot = lambda c: f'<span class="dot {c}"></span>'
meter = lambda c, a, b: f'<div class="mt"><span class="{c}" style="width:{min(100, round(a / b * 100)) if b else 0}%"></span></div><span class="mv">{a}/{b} · {round(a / b * 100) if b else 0}%</span>'
DOM = [('여행', ['travel', 'survival']), ('생활', ['life']), ('연애', ['love']), ('친구·문화', ['friends', 'culture']), ('일·공부', ['work', 'study'])]
isl = {}
for i_, _ in EPS: isl[i_] = isl.get(i_, 0) + 1
domtxt = ' · '.join(f'{nm} {sum(isl.get(k, 0) for k in ks)}' for nm, ks in DOM)

# ① 레벨의 뜻과 회화 목표
G = [('L0', 'c0', '화자들이 가장 많이 쓰는 문장', '자주 쓰는 문장', f'문장 {len(L0S)}개', '—', '기기 음성'),
     ('L1', 'c2', '챗으로 갈 수 있는 교두보', '짧은 채팅(8턴)', '0편<span class="sub">옛 0 · 새 0</span>', meter('c2', len(NEW['l1']), 20) + '<span class="sub">바꿔쓰기·검토 끝, 검수 전</span>', '—'),
     ('L2', 'c3', '친구를 만들 수 있는 교두보', '연애 위주의 긴 채팅·대화(12턴)', '0편<span class="sub">옛 0 · 새 0</span>', meter('c3', len(NEW['l2']), 30) + '<span class="sub">바꿔쓰기·검토 끝, 검수 전</span>', '—'),
     ('L3', 'c5', '일상 회화 가능', f'장면 회화, 턴 수 제한 없이 주제별<span class="sub">임시 묶음: {domtxt}</span>', f'{len(EPS)}편<span class="sub">옛 {len(EPS)} · 새 0</span>', '—', f'녹음 {len(EPS)}편')]
t1 = ''.join(f'<tr><th>{dot(c)}{l}</th><td class="tx">{a}</td><td class="tx">{b}</td><td>{now_}</td><td class="m">{goal}</td><td class="tx">{au}</td></tr>' for l, c, a, b, now_, goal, au in G)

# 리뷰 진행률 — 리뷰 아티팩트 DB(review/<키>)를 읽어 둔 사본 data/review/review_marks.json 으로 센다(이 페이지는 다른 아티팩트의 DB 를 직접 못 읽음).
REVIEW_URL = 'https://claude.ai/artifact/5Lzs7wGMnNxKT4a3cbp3pc'
_rm = json.load(open(R + '/data/review/review_marks.json', encoding='utf-8')) if os.path.exists(R + '/data/review/review_marks.json') else {'at': '', 'marks': []}
_new = NEW['l1']
_tot = {'new': (f'새 회화 L1 {len(_new)}편', len(_new) * 8), 'l0': (f'L0 자주 쓰는 문장 {len(L0S)}개', len(L0S)), 'old': (f'옛 회화 {len(EPS)}편', sum(len(json.load(open(f, encoding="utf-8"))["turns"]) for f in glob.glob(R + '/assets/data/dialogues/R*/*/*.json')))}
_grp = lambda k: 'new' if k.startswith('l1chat_') else 'l0' if re.fullmatch(r's\d+', k) or k.startswith('l0_day') else 'old'
_line = lambda k: bool(re.fullmatch(r's\d+', k)) or '.' in k
def _row(g, c, name, written, done_total, lines, inapp):
    ms = [m for m in _rm['marks'] if _grp(m.get('key', '')) == g]
    seen = sum(1 for m in ms if _line(m['key']) and m.get('status')); fix = sum(1 for m in ms if _line(m['key']) and m.get('status') == 'fix')
    done = sum(1 for m in ms if not _line(m['key']) and m.get('status'))
    return f'<tr><th>{dot(c)}{name}</th><td class="m">{written}</td><td class="m">{meter(c, done, done_total) if done_total else "—"}</td><td class="m">{meter(c, seen, lines) if lines else "—"}</td><td>{fix if lines else "—"}</td><td>{inapp}</td></tr>'
rv = (_row('new', 'c2', 'L1 새 회화(8턴)', meter('c2', len(NEW['l1']), 20), len(NEW['l1']), NL['l1'], '0편') +
      _row('l2', 'c3', 'L2 새 회화(12턴)', meter('c3', len(NEW['l2']), 30), len(NEW['l2']), NL['l2'], '0편') +
      _row('l0', 'c0', 'L0 자주 쓰는 문장', f'문장 {len(L0S)}개', -(-len(L0S) // 20), len(L0S), '전부(게시)') +
      _row('old', 'c5', '옛 회화(L3 로 갈 것)', f'{len(EPS)}편', len(EPS), _tot['old'][1], f'{len(EPS)}편'))

# ② 레벨별 낱말 목표
LV = [('L0', 'c0', 1, E[1]), ('L1', 'c2', E[1] + 1, E[2]), ('L2', 'c3', E[2] + 1, E[3]), ('L3', 'c5', E[3] + 1, E[4])]
t2 = ''
for l, c, a, b in LV:
    ks = [k for k in range(a, b + 1) if W[k - 1] not in EX]; learn = len(ks); goal = round(learn * .95)
    met = sum(1 for k in ks if k in SSEEN or (l == 'L3' and k in DSEEN))      # L1·L2 회화는 아직 없어 L0 문장에서 만난 것뿐
    anyw = sum(1 for k in ks if k in SSEEN or k in DSEEN)
    met2 = sum(1 for k in ks if k in SSEEN or k in NSEEN[l] or (l == 'L3' and k in DSEEN)); new2 = f'<span class="sub">새 회화를 넣으면 {met2}/{goal if l != "L3" else learn} · {round(met2 / (goal if l != "L3" else learn) * 100)}%</span>' if l in ('L1', 'L2') else ''
    nowc = {'L0': f'문장 {len(L0S)}개', 'L1': '0편', 'L2': '0편', 'L3': f'{len(EPS)}편'}[l]
    plan = {'L0': f'문장 {len(L0S)}개', 'L1': f'20편<span class="sub">새로 쓴 것 {len(NEW["l1"])}</span>', 'L2': f'30편<span class="sub">새로 쓴 것 {len(NEW["l2"])}</span>', 'L3': f'{len(EPS)}편 안팎<span class="sub">옛 회화 대부분</span>'}[l]
    if l == 'L3': t2 += f'<tr><th>{dot(c)}{l}</th><td>{nowc}</td><td>{plan}</td><td>{n(learn)}</td><td>{exn(a, b)}</td><td>—</td><td class="m">{meter(c, met, learn)}</td><td>—</td><td class="m">{meter(c, anyw, learn)}</td></tr>'
    else: t2 += f'<tr><th>{dot(c)}{l}</th><td>{nowc}</td><td>{plan}</td><td>{n(learn)}</td><td>{exn(a, b)}</td><td>{n(goal)}</td><td class="m">{meter(c, met, goal)}{new2}</td><td>{max(0, goal - met)}<span class="sub">{("넣으면 " + str(max(0, goal - met2))) if new2 else ""}</span></td><td class="m">{meter(c, anyw, learn)}</td></tr>'

# ③ 구간
bars = ('<div class="bars" style="margin-top:6px"><span class="lab">낱말 수</span><div class="bar">' + ''.join(f'<span class="{c}" style="flex:{b - a + 1}" title="{nm}"></span>' for nm, c, a, b in B) +
        f'<span class="c6" style="flex:{L4E - E[4]}" title="L4"></span>' + '</div><span class="lab">덮는 몫</span><div class="bar">' + ''.join(f'<span class="{c}" style="flex:{sum(F[a - 1:b]) / POP * 100:.1f}" title="{nm}"><b>{nm}</b></span>' for nm, c, a, b in B) +
        f'<span class="c6" style="flex:{sum(F[E[4]:L4E]) / POP * 100:.1f}" title="L4"><b>L4</b></span><span class="rest" style="flex:{sum(F[L4E:N]) / POP * 100:.1f}"></span></div></div>')
t3 = ''.join(f'<tr><th>{dot(c)}{nm}</th><td>{n(a)}~{n(b)}위</td><td>{n(b - a + 1)}</td><td>{sum(F[a - 1:b]) / POP * 100:.1f}%p</td><td>{sum(F[:b]) / POP * 100:.1f}%</td><td>{sum(F[a - 1:b]) / POP * 100 / (b - a + 1) * 100:.1f}</td>'
             f'<td class="grp">{sum(r <= b for r in DT) / len(DT) * 100:.1f}%</td></tr>' for nm, c, a, b in B)
row = lambda nm, c, a, b: (f'<tr><th>{dot(c)}{nm}</th><td>{n(a)}~{n(b)}위</td><td>{n(b - a + 1)}</td><td>{sum(F[a - 1:b]) / POP * 100:.1f}%p</td><td>{sum(F[:b]) / POP * 100:.1f}%</td><td>{sum(F[a - 1:b]) / POP * 100 / (b - a + 1) * 100:.1f}</td>'
                           f'<td class="grp">{sum(r <= b for r in DT) / len(DT) * 100:.1f}%</td></tr>')
t3 += row('L4<span class="sub">학습범위 밖</span>', 'c6', E[4] + 1, L4E) + row('그 뒤<span class="sub">학습범위 밖</span>', 'c4', L4E + 1, N)
fr = lambda a, b: f'{n(F[a - 1])}~{n(F[b - 1])}번'
FEAT = [('L0', 'c0', '말의 뼈대', f'인칭 어미와 동사 접두, 전치사·대명사, 가장 흔한 동사와 꼭 해야 한다·아주·~도·~까지를 말하는 틀. 셋 중 하나가 붙여 쓰는 접사입니다. 여기까지가 「자주 쓰는 문장」으로 배우는 범위입니다. 낱말 하나가 {fr(1, E[1])} 나옵니다.', 'می- · -م · کردن · بودن · که · به · من · تو · دانستن · دیدن · باید · خیلی'),
        ('L1', 'c2', '기본 동사·명사·형용사', f'일·생각·시간·가족과 기분을 말하는 낱말, 인사와 대답. 가벼운 동사(کردن·زدن·گرفتن)와 짝을 이루는 명사가 많습니다. {fr(E[1] + 1, E[2])}.', 'کار · فکر · خوب · دوست · وقت · خونه · کمک · سلام · ممنون · امروز'),
        ('L2', 'c3', '생활 낱말', f'가족·장소·시간과 걱정·기쁨 같은 기분을 말하는 낱말. {fr(E[2] + 1, E[3])}.', 'زن · دنیا · بابا · مادر · برادر · شهر · اتاق · دکتر · خوشحال · نگران'),
        ('L3', 'c5', '장면 낱말', f'사람 사이의 일과 몸·물건·돈을 말하는 낱말. 여기까지가 학습 범위입니다. {fr(E[3] + 1, E[4])}.', 'عکس · خواهر · غذا · شماره · تغییر · موضوع · دلار · مراقب · راست · بلند'),
        ('L4', 'c6', '분야 낱말(학습범위 밖)', f'장면마다 달라지는 낱말이라 순위가 우연에 가깝습니다. 구간으로만 두고 가르치지는 않습니다. {fr(E[4] + 1, L4E)}.', 'رنگ · دیوار · تولد · استراحت · خطرناک · دارو · تخت · سالم · احترام')]
feat = ''.join(f'<tr><th>{dot(c)}{nm}</th><td class="tx"><b>{t}</b></td><td class="tx">{d}</td><td class="tx" lang="fa" dir="rtl">{x}</td></tr>' for nm, c, t, d, x in FEAT)

# ④ 그래프(가로축 3,000 낱말까지, 모집단 = 100%)
XM = min(3000, N)


def chart(x0, cuts, cols, lab):
    base = sum(F[x0:N]); cum = []; t_ = 0
    for x in F[x0:XM]: t_ += x; cum.append(t_ / base * 100)
    Wd, H, l, r, t, b = 720, 300, 44, 14, 16, 34; pw = Wd - l - r; ph = H - t - b
    X = lambda rk: l + (rk - x0) / (XM - x0) * pw; Y = lambda p: t + ph - p / 100 * ph
    o = f'<svg viewBox="0 0 {Wd} {H}" role="img" aria-label="{lab}">'
    for p in (0, 20, 40, 60, 80, 100): o += f'<line x1="{l}" x2="{Wd - r}" y1="{Y(p):.1f}" y2="{Y(p):.1f}" class="g"/><text x="{l - 6}" y="{Y(p) + 4:.1f}" class="ax" text-anchor="end">{p}%</text>'
    prev = x0; cuts = [c for c in cuts if c < XM]
    for i, c in enumerate(cuts + [XM]):
        pts = [(X(prev), Y(0))] + [(X(k), Y(cum[k - x0 - 1] if k > x0 else 0)) for k in range(prev, c + 1, 2)] + [(X(c), Y(cum[c - x0 - 1])), (X(c), Y(0))]
        o += f'<polygon points="{" ".join(f"{a:.1f},{q:.1f}" for a, q in pts)}" fill="var(--{cols[i]})" opacity=".8"/>'
        if i < len(cuts):
            if X(c) < l + 60:      # 왼쪽 끝에 몰린 끊는 자리(L0)는 글자를 오른쪽 빈 곳에 따로 적는다
                o += f'<line x1="{X(c):.1f}" x2="{X(c):.1f}" y1="{Y(cum[c - x0 - 1]):.1f}" y2="{Y(0):.1f}" class="cut"/><text x="{l + 90}" y="{Y(34) + i * 18:.1f}" class="ax" style="fill:var(--fg)">{c:,}위 · {cum[c - x0 - 1]:.0f}%</text>'
            else:
                up = 22 + (14 if i % 2 and X(c) - X(cuts[i - 1]) < 90 else 0)
                o += f'<line x1="{X(c):.1f}" x2="{X(c):.1f}" y1="{Y(cum[c - x0 - 1]) - up:.1f}" y2="{Y(0):.1f}" class="cut"/><text x="{X(c):.1f}" y="{Y(cum[c - x0 - 1]) - up - 4:.1f}" class="ax" text-anchor="middle">{c:,}위 · {cum[c - x0 - 1]:.0f}%</text>'
        prev = c
    o += f'<polyline points="{" ".join(f"{X(k):.1f},{Y(cum[k - x0 - 1]):.1f}" for k in range(x0 + 1, XM + 1, 3))}" fill="none" stroke="var(--fg)" stroke-width="1.6"/>'
    for xt in (x0 + 1, 1000, 2000, XM):
        if xt > x0 and (xt == x0 + 1 or xt - x0 > 150): o += f'<text x="{X(xt):.1f}" y="{H - 12}" class="ax" text-anchor="middle">{xt:,}위</text>'
    return o + '</svg>'


leg = lambda items: '<div class="leg">' + ''.join(f'<span>{dot(c)}{t}</span>' for c, t in items) + '</div>'
g1 = chart(0, [E[1]], ['c0', 'c4'], 'L0 포함'); g2 = chart(E[1], [E[2]], ['c2', 'c4'], 'L0 제외'); g3 = chart(E[2], [E[3], E[4], L4E], ['c3', 'c5', 'c6', 'c4'], 'L0·L1 제외')
p0 = sum(F[:E[1]]) / POP * 100; p1 = sum(F[:E[2]]) / POP * 100

# ⑤ 낱말 목록
def tiles(a, b, out=False):
    o = ''
    for k in range(a, b + 1):
        w = W[k - 1]
        if out: o += f'<li class="x"><span class="rk">{k}</span><span class="vi" lang="fa" dir="rtl">{e(w)}</span></li>'
        elif w in EX: o += f'<li class="x"><span class="rk">{k}</span><span class="vi" lang="fa" dir="rtl">{e(w)}</span><span class="ko">{EX[w]}</span></li>'
        else:
            rd, ko = meta.get(w, ('', '')); o += f'<li><span class="rk">{k}</span><span class="vi" lang="fa" dir="rtl">{e(w)}</span><span class="rd">{e(rd)}</span><span class="ko">{e(ko)}</span></li>'
    return o


lists = ''.join(f'<details class="lv"><summary>{dot(c)}<b>{nm}</b><span class="sm">{n(a)}~{n(b)}위 · 학습 {n(b - a + 1 - exn(a, b))}개' + (f' · 제외 {exn(a, b)}개' if exn(a, b) else '') + f'</span></summary><ul class="tiles">{tiles(a, b)}</ul></details>' for nm, c, a, b in B)
lists += f'<details class="lv"><summary>{dot("c6")}<b>L4</b><span class="sm">{n(E[4] + 1)}~{n(L4E)}위 · {n(L4E - E[4])}개 · 학습범위 밖(구간으로만 둠)</span></summary><ul class="tiles">{tiles(E[4] + 1, L4E)}</ul></details>'
lists += f'<details class="lv"><summary>{dot("c4")}<b>그 뒤</b><span class="sm">{n(L4E + 1)}위~ · {n(len(W) - L4E)}개 · 학습범위 밖, 지우지 않고 둠(앞 400개만 보임)</span></summary><ul class="tiles">{tiles(L4E + 1, L4E + 400, True)}</ul></details>'
nometa = sum(1 for k in range(1, E[4] + 1) if W[k - 1] not in EX and W[k - 1] not in meta)

PIC = json.load(open(R + '/data/review/art_manifest.json', encoding='utf-8'))['items'] if os.path.exists(R + '/data/review/art_manifest.json') else []
_pw = {i['word'] for i in PIC if i.get('key_512')}
pic = ''.join(f'<tr><th>{dot(c)}{l}</th><td>{n(b - a + 1 - exn(a, b))}</td><td class="m">{meter(c, sum(1 for k in range(a, b + 1) if W[k - 1] in _pw and W[k - 1] not in EX), b - a + 1 - exn(a, b))}</td><td>{n(b - a + 1 - exn(a, b) - sum(1 for k in range(a, b + 1) if W[k - 1] in _pw and W[k - 1] not in EX))}</td></tr>' for l, c, a, b in LV)
S = json.load(open(R + '/data/review/progress_snapshot.json', encoding='utf-8'))
kv = lambda rows: '<div class="tw"><table><tbody>' + ''.join(f'<tr><th style="text-align:left;white-space:nowrap">{a}</th><td class="tx">{b}</td></tr>' for a, b in rows) + '</tbody></table></div>'
snap = ('<section><h2>지금 상태</h2>' + ''.join(f'<p style="font-size:17px;font-weight:700;margin:4px 0">{t}</p>' for t in S.get('top', [])) + kv(S['now']) + '</section><section><h2>낱말 그림</h2><div class="tw"><table><thead><tr><th>레벨</th><th>학습 낱말</th><th style="text-align:left">그림 있음</th><th>그림 없음</th></tr></thead><tbody>' + pic +
        f'</tbody></table></div><p class="mut" style="margin-top:10px">서버 그림 목록 {n(len(PIC))}장 가운데 학습 낱말과 글자가 같은 것만 셌습니다. 목록에는 음식처럼 구간 밖 낱말의 그림도 들어 있습니다. L0 는 어미·조사 같은 문법 낱말이 많아 그림을 붙이기 어렵습니다.</p></section>'
        '<section><h2>사용자가 정할 것</h2>' + kv(S['decide']) + '</section>')
sample = open(os.path.expanduser('~/talkverse/_shared/cliff_progress_sample_vi.html'), encoding='utf-8').read()
style = sample[sample.index('<style>'):sample.index('</style>') + 8].replace('"Be Vietnam Pro","Noto Sans KR",system-ui,sans-serif', '"Vazirmatn","Geeza Pro","Noto Sans KR",Tahoma,sans-serif')
css = sample[sample.index('<style>.mt{'):sample.index('<main>')] + '<style>a{color:var(--c5);font-weight:700}</style>'
now = datetime.datetime.now().strftime('%Y년 %-m월 %-d일 %H:%M')
page = f'''<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>페르시아어 절벽구간과 진행률</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Vazirmatn:wght@400;600;800&family=Noto+Sans+KR:wght@400;500;700;900&display=swap">
{style}{css}</head>
<body>
<main>
<header><h1>페르시아어 절벽구간과 진행률</h1>
<p class="mut">{now} 기준입니다. 페르시아어는 소수언어라 레벨이 L3 까지입니다. 절벽구간은 빈도 상위 {n(N)}개를 100%로 놓고 끊었습니다(L0 1~{E[1]}위 · L1 ~{n(E[2])} · L2 ~{n(E[3])} · L3 ~{n(E[4])}위). 그 뒤 L4(~{n(L4E)}위)는 구간으로만 두고 학습범위 밖입니다. 낱말은 기본형과 붙여 쓰는 접사로 셌습니다. 회화는 {len(EPS)}편입니다.</p></header>
{snap}
<section><h2>레벨의 뜻과 회화 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th style="text-align:left">뜻</th><th style="text-align:left">형식</th><th>지금 있는 것</th><th style="text-align:left">새로 쓰는 회화 / 목표</th><th style="text-align:left">음성</th></tr></thead><tbody>{t1}</tbody></table></div>
<p class="mut" style="margin-top:10px">옛 회화 {len(EPS)}편은 장면(여행·생활·연애 등)을 먼저 정하고 쓴 것이라 거의 다 L3 에 두고 주제별로 나눕니다. 주제 묶음의 이름과 개수는 아직 정해지지 않아 다른 언어의 다섯 주제를 임시로 썼습니다. L1·L2 에는 옛 회화 가운데 쓸 만한 편만 남기고 나머지는 절벽구간 낱말에 맞춰 새로 씁니다(L1 20편 × 8턴, L2 30편 × 12턴). 새 회화는 L1 {len(NEW['l1'])}편({NL['l1']}줄) · L2 {len(NEW['l2'])}편({NL['l2']}줄)을 썼습니다. 밑글을 쓰고, 바꿔쓰기 모델이 낸 변형을 줄마다 견주어 골라 확정한 판입니다(변형 그대로 367줄 · 변형을 고친 것 113줄 · 밑글 그대로 40줄). 검수 모델의 검수는 아직이라 앱에는 넣지 않았습니다. L0 문장은 검수 모델의 지적 가운데 맞는 것을 반영한 판입니다.</p></section>
<section><h2>새 회화 리뷰 진행</h2>
<div class="tw"><table><thead><tr><th>묶음</th><th style="text-align:left">쓴 편 수 / 목표</th><th style="text-align:left">리뷰를 마친 편</th><th style="text-align:left">본 줄 / 전체</th><th>고칠 줄</th><th>앱에 넣은 것</th></tr></thead><tbody>{rv}</tbody></table></div>
<p class="mut" style="margin-top:10px">리뷰 페이지: <a href="{REVIEW_URL}">「페르시아어 리뷰」</a> — 줄마다 「좋아요 / 고칠 것」과 메모, 편마다 전체 판정 칸이 있습니다. 「리뷰를 마친 편」은 편 전체 판정을 누른 편 수이고, L0 는 하루치(20문장) 묶음으로 셉니다. 이 표는 {_rm['at'] or '아직 읽지 않음'} 에 읽은 값이라 그 뒤에 누른 것은 다음에 고칠 때 들어갑니다. 새 회화는 검수와 리뷰를 마친 뒤 앱에 넣습니다. 리뷰 페이지에는 아직 예전 L1 초안이 올라 있고, 지금 판으로 바꾸는 일이 남았습니다.</p></section>
<section><h2>레벨별 낱말 목표</h2>
<div class="tw"><table><thead><tr><th>레벨</th><th>회화 편 수(지금)</th><th>회화 편 수(예정)</th><th>학습 낱말</th><th>제외</th><th>목표(95%)</th><th style="text-align:left">그 레벨까지 배우면서 만나는 낱말 / 목표</th><th>더 넣을 낱말</th><th style="text-align:left">전체 회화 어디에든 나오는 낱말</th></tr></thead><tbody>{t2}</tbody></table></div>
<p class="mut" style="margin-top:10px">「그 레벨까지 배우면서 만나는 낱말」은 이런 뜻입니다. 예를 들어 L1 줄은, L0 문장과 L1 회화를 모두 공부한 사람이 L1 낱말 가운데 실제로 한 번이라도 본 낱말 수입니다. 앱에는 아직 L1·L2 회화가 없어 막대는 L0 문장에서 만난 낱말만 셉니다. 작은 글씨는 새로 쓴 회화가 앱에 들어갔을 때의 값입니다. 목표 95%는 다른 언어의 기준을 그대로 적은 것이고, 소수언어에도 둘지는 아직 정해지지 않았습니다. L3 는 주제별로 골라 배우는 단계라 낱말 목표를 두지 않았습니다. 오른쪽 칸은 레벨과 상관없이 L0 문장과 회화 어디에든 나오는 낱말 수입니다. 뜻풀이와 독음이 없는 학습 낱말이 {n(nometa)}개 있습니다.</p></section>
<h1 style="margin-top:14px">절벽구간</h1>
<section><h2>구간 — L0 · L1 · L2 · L3 · L4</h2>
{bars}
<div class="tw" style="margin-top:14px"><table><thead><tr><th>구간</th><th>빈도 순위</th><th>낱말 수</th><th>덮는 몫</th><th>전체 누적</th><th>낱말 100개당 %p</th><th class="grp">지금 회화 {len(EPS)}편에서 아는 낱말(누적)</th></tr></thead><tbody>{t3}</tbody></table></div>
<h2 style="margin-top:22px">구간별 특징</h2><div class="tw"><table><thead><tr><th>구간</th><th style="text-align:left">성격</th><th style="text-align:left">어떤 낱말인가</th><th style="text-align:left">보기</th></tr></thead><tbody>{feat}</tbody></table></div>
<p class="mut" style="margin-top:10px">학습 범위는 1~{n(E[4])}위(L3 끝)이고, L4와 그 뒤는 학습범위 밖입니다. 「덮는 몫」과 「전체 누적」은 상위 {n(N)}개의 합을 100%로 놓은 값이고, 이 {n(N)}개는 전체 대사의 {POP / ALL * 100:.1f}%입니다.</p>
<p class="mut" style="margin-top:6px">끊는 법: L0는 모집단의 60%. L1은 L0를 뺀 나머지의 55%. L2 · L3는 L0 · L1을 뺀 나머지의 60%까지를 덮는 몫이 같게 둘로 나눈 것(30 · 60%). L4는 그 뒤 나머지의 60%. 끝 순위는 문턱을 넘기 직전 순위입니다. 모든 어형을 기본형에 묶었고, 사전에 없는 말(이름·오타)은 셈에서 뺐습니다(전체의 {INFO['dropped_share']}%).</p></section>
<section><h2>그래프 1 — L0 포함, 전체 낱말로</h2><div class="fig">{g1}{leg([('c0', 'L0'), ('c4', '그 뒤')])}</div>
<p class="mut" style="margin-top:8px">세로는 모집단에서 차지하는 누적 몫입니다. 낱말 {E[1]}개가 {p0:.0f}%를 덮습니다.</p></section>
<section><h2>그래프 2 — L0 제외, {E[1] + 1}위부터 남은 낱말로</h2><div class="fig">{g2}{leg([('c2', 'L1'), ('c4', '그 뒤')])}</div>
<p class="mut" style="margin-top:8px">L0가 덮는 {p0:.0f}%를 빼고 남은 {100 - p0:.0f}%를 100%로 놓았습니다. 그 55%에 닿는 {n(E[2])}위가 L1의 끝입니다.</p></section>
<section><h2>그래프 3 — L0 · L1 제외, {E[2] + 1}위부터 남은 낱말로</h2><div class="fig">{g3}{leg([('c3', 'L2'), ('c5', 'L3'), ('c6', 'L4(학습범위 밖)'), ('c4', '그 뒤')])}</div>
<p class="mut" style="margin-top:8px">L0 · L1이 덮는 {p1:.0f}%를 빼고 남은 {100 - p1:.0f}%를 100%로 놓았습니다. 30%와 60%에서 끊어 L2 · L3가 되고, 그 나머지의 60%까지가 L4입니다. L4부터는 학습범위 밖입니다.</p></section>
<section><h2>낱말 목록 — {n(E[4])}위가 기준</h2>
<p class="mut">학습 범위 안에서 가르치지 않을 낱말 {exn(1, E[4])}개는 지우지 않고 「○○로 제외」라고 적었고, {n(E[4] + 1)}위부터(L4와 그 뒤)는 「학습범위 밖」으로 두었습니다. 제외 표시는 눈으로 고른 이름과 잘못 붙은 조각뿐이라, 사람 이름과 조각은 아직 남아 있습니다. 뜻이 비어 있는 낱말은 아직 뜻풀이를 만들지 않은 것입니다.</p>
<div style="margin-top:14px">{lists}</div></section>

</main>
</body>
</html>
'''
os.makedirs(OUT, exist_ok=True)
open(OUT + '/index.html', 'w', encoding='utf-8').write(page)
print('끝 순위', E, '쪽 크기', len(page), '뜻 없는 학습 낱말', nometa)
