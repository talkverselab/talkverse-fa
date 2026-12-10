import csv, json, math, os, html
H = os.path.dirname(os.path.abspath(__file__)); R = '/Users/talkverse/talkverse/fa'
res = json.load(open(R + '/data/cliff_2026-11-03/res.json', encoding='utf-8')); I = res['info']
SITE = os.environ.get('CLIFF_SITE', H + '/site'); os.makedirs(SITE, exist_ok=True)
F = [int(r['freq']) for r in csv.DictReader(open(R + '/data/cliff_2026-11-03/full_lemma.csv', encoding='utf-8'))]
TOT = sum(F); LV = res['levels']; E = [l['to'] for l in LV]; e = html.escape
n = lambda v: f'{v:,}'

def chart(start, xmax, marks, title, sub):
    """start 뒤 순위부터의 누적(%) — 가로 로그 눈금, marks = [(순위, 이름)] 세로선."""
    many = len(marks) > 3
    W, Hh, L, Rr, T, B = 720, (350 if many else 300), 46, 14, (90 if many else 26), 38
    base = sum(F[start:]); x0 = math.log10(start + 1); x1 = math.log10(xmax)
    X = lambda r: L + (math.log10(r) - x0) / (x1 - x0) * (W - L - Rr)
    Y = lambda p: T + (100 - p) / 100 * (Hh - T - B)
    pts, s, step = [], 0, 1
    cum = {}
    for i in range(start, xmax):
        s += F[i]; r = i + 1; cum[r] = s / base * 100
        if r - start <= 60 or r % max(1, int(r / 150)) == 0 or r == xmax: pts.append(f'{X(r):.1f},{Y(cum[r]):.1f}')
    o = [f'<svg viewBox="0 0 {W} {Hh}" role="img" aria-label="{e(title)}">']
    for p in (0, 20, 40, 60, 80, 100):
        o.append(f'<line class="grid" x1="{L}" x2="{W-Rr}" y1="{Y(p):.1f}" y2="{Y(p):.1f}"/><text class="tick" x="{L-6}" y="{Y(p)+4:.1f}" text-anchor="end">{p}%</text>')
    for t in (1, 10, 100, 1000, 10000):
        if start + 1 <= t <= xmax: o.append(f'<line class="grid" y1="{T}" y2="{Hh-B}" x1="{X(t):.1f}" x2="{X(t):.1f}"/><text class="tick" x="{X(t):.1f}" y="{Hh-B+15}" text-anchor="middle">{n(t)}위</text>')
    o.append(f'<polyline class="curve" fill="none" points="{" ".join(pts)}"/>')
    for k, (r, name) in enumerate(marks):
        x = X(r); y = Y(cum[r]); up = (14 + k * 13) if many else T + 10 + (k % 2) * 13
        o.append(f'<line class="cut" x1="{x:.1f}" x2="{x:.1f}" y1="{up + 4}" y2="{Hh-B}"/><circle class="dot" cx="{x:.1f}" cy="{y:.1f}" r="3.5"/>'
                 f'<text class="cutl" x="{x:.1f}" y="{up}" text-anchor="{"end" if x > W / 2 else "start" if many else "middle"}">{name} {n(r)}위 · {cum[r]:.1f}%</text>')
    o.append(f'<text class="tick" x="{W-Rr}" y="{Hh-6}" text-anchor="end">빈도 순위(로그 눈금)</text></svg>')
    return f'<figure><figcaption><b>{e(title)}</b><span>{e(sub)}</span></figcaption><div class="scroll">{"".join(o)}</div></figure>'

c1 = chart(0, 8000, [(l['to'], l['level']) for l in LV], '① L0 포함 — 전체 누적', '전체 빈도 합을 100%로. 55%·60% 직전에서 L0A·L0B 를 끊습니다.')
c2 = chart(E[1], 8000, [(E[2], 'L1')], '② L0 제외', f'L0(1~{E[1]}위)를 뺀 나머지를 100%로. 55% 직전이 L1 끝입니다.')
c3 = chart(E[2], 8000, [(E[3], 'L2'), (E[4], 'L3'), (E[5], 'L4')], '③ L0·L1 제외', f'L0·L1(1~{E[2]}위)을 뺀 나머지를 100%로. 60·70·80% 직전이 L2·L3·L4 끝입니다.')

rows = ''.join(f'<tr><th><span class="lv l{i}">{l["level"]}</span></th><td>{n(l["from"])}~{n(l["to"])}</td><td>{n(l["words"])}</td><td>{l["share"]:.2f}</td><td>{l["cum"]:.1f}%</td><td>{l["per100"]:.2f}</td><td>{l["known"]:.1f}%</td><td>{l["lines"]:.1f}%</td></tr>' for i, l in enumerate(LV))
rows += f'<tr class="out"><th><span class="lv l6">L4 밖</span></th><td>{n(E[5]+1)}~</td><td>{n(len(F)-E[5])}</td><td>{100-LV[5]["cum"]:.2f}</td><td>100%</td><td>0.00</td><td>—</td><td>—</td></tr>'
held = ''.join(f'<tr><th><span class="lv l{i}">{l["level"]}</span></th><td>{n(l["words"])}</td><td>{n(round(l["words"]*l["held"]/100))}</td><td><div class="bar"><i style="width:{l["held"]}%"></i></div></td><td>{l["held"]:.1f}%</td></tr>' for i, l in enumerate(LV))
reg = ''.join(f'<tr><th>{nm}</th>' + ''.join(f'<td>{v:.1f}%</td>' for v in res['byreg'][k]) + '</tr>' for k, nm in (('R1', '초보(28편)'), ('R2', '중급(17편)'), ('R3', '고급(15편)')))
old = [(50, 'R1', 55), (72, 'R2', 60), (185, 'R3', 70)]
steps = ''.join(f'<li class="l{i}"><b>{l["level"]}</b><span>{n(l["to"])}위</span><small>{n(l["words"])}개</small></li>' for i, l in enumerate(LV))
NOMETA = [sum(1 for x in l['list'] if not x[3]) for l in LV]
lists = ''.join(f'<details data-lv="{i}"><summary><span class="lv l{i}">{l["level"]}</span> {n(l["from"])}~{n(l["to"])}위 · {n(l["words"])}개</summary><div class="words" id="w{i}"><p class="muted">불러오는 중…</p></div></details>' for i, l in enumerate(LV))
with open(SITE + '/words.json', 'w', encoding='utf-8') as f:
    recs = [json.dumps([i, *w], ensure_ascii=False, separators=(',', ':')) for i, l in enumerate(LV) for w in l['list']]
    f.write('[\n' + ',\n'.join(recs) + '\n]\n')
beyond = ' · '.join(f'<span lang="fa" dir="rtl">{e(w)}</span>' for w, _ in res['beyond']['top'][:18])

OPT = json.load(open(R + '/data/cliff_2026-11-03/options.json'))
opt = ''.join(f'<tr><th>상위 {n(o["N"])}개</th><td>{o["pop"]}%</td>' + ''.join(f'<td>{n(x)}</td>' for x in o['ends']) + f'<td>{o["cum"][4]}%</td><td>{o["known"][4]}%</td><td>{o["place"][0]} · {o["place"][1]} · {o["place"][2]} · {o["place"][3]}</td></tr>' for o in OPT)
import glob as _g, collections as _c
_isl = _c.Counter(json.load(open(f, encoding='utf-8'))['island'] for f in _g.glob(R + '/assets/data/dialogues/R*/*/*.json'))
DOM = [('여행', ['travel', 'survival']), ('생활', ['life']), ('연애', ['love']), ('친구·문화', ['friends', 'culture']), ('일·공부', ['work', 'study'])]
assert sum(_isl.values()) == sum(_isl[k] for _, ks in DOM for k in ks)
dom = ''.join(f'<tr><th>{nm}</th><td>{sum(_isl[k] for k in ks)}편</td><td style="text-align:left">{" · ".join(f"{k} {_isl[k]}" for k in ks)}</td></tr>' for nm, ks in DOM)
L0S = sum(len(x['sentences']) for x in json.load(open(R + '/assets/data/sentences/fa_l0_sentences.json', encoding='utf-8'))['sets'])

page = f'''<title>페르시아어 절벽구간과 진행률</title>
<meta name="claude:viewport-fit-sides" content="cover">
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Vazirmatn:wght@400;600&family=IBM+Plex+Sans+KR:wght@400;500;700&display=swap">
<style>
/* 배치: 한 단 보고서 — 맨 위에 끝 순위 여섯 칸, 그 아래 표 → 그래프 셋 → 회화 → 낱말 목록(접어 둠) */
:root {{ --bg:#f7f9f9; --panel:#ffffff; --fg:#16262b; --muted:#5d7178; --line:#d7e0e2; --accent:#0e7c86; --accent-ink:#ffffff;
  --l0:#0a4f57; --l1:#0e7c86; --l2:#3a9aa0; --l3:#7fb9b6; --l4:#b7d6d1; --l5:#dbe9e6; --l6:#eef2f1; --on-dark:#ffffff; --on-light:#16262b; --warn:#a2541a;
  --text:"IBM Plex Sans KR",system-ui,-apple-system,"Apple SD Gothic Neo","Malgun Gothic",sans-serif; --fa:"Vazirmatn","Geeza Pro",Tahoma,sans-serif; }}
@media (prefers-color-scheme: dark) {{ :root:not([data-theme="light"]) {{ --bg:#0f1719; --panel:#162124; --fg:#e4eded; --muted:#93a7ab; --line:#2a393d; --accent:#4fc3c9; --accent-ink:#06282b;
  --l0:#8fe0e2; --l1:#4fc3c9; --l2:#2f9aa1; --l3:#237078; --l4:#1c4f55; --l5:#1a3a3f; --l6:#1a2a2d; --on-dark:#06282b; --on-light:#e4eded; --warn:#e6a36a; color-scheme:dark }} }}
:root[data-theme="dark"] {{ --bg:#0f1719; --panel:#162124; --fg:#e4eded; --muted:#93a7ab; --line:#2a393d; --accent:#4fc3c9; --accent-ink:#06282b;
  --l0:#8fe0e2; --l1:#4fc3c9; --l2:#2f9aa1; --l3:#237078; --l4:#1c4f55; --l5:#1a3a3f; --l6:#1a2a2d; --on-dark:#06282b; --on-light:#e4eded; --warn:#e6a36a; color-scheme:dark }}
body {{ background:var(--bg); color:var(--fg); font-family:var(--text); font-size:15px; line-height:1.6 }}
main {{ max-width:860px; margin:0 auto; padding-block:28px 56px; padding-left:max(16px,env(safe-area-inset-left,0px)); padding-right:max(16px,env(safe-area-inset-right,0px)); display:flex; flex-direction:column; gap:36px }}
header p, section>p, li {{ max-width:68ch }}
h1 {{ font-size:26px; line-height:1.25; margin:0 0 8px; text-wrap:balance }}
h2 {{ font-size:18px; margin:0 0 10px; text-wrap:balance }}
p {{ margin:0 0 8px }} .muted {{ color:var(--muted) }} small,.note {{ font-size:13px; color:var(--muted) }}
section {{ display:flex; flex-direction:column; gap:6px; min-width:0 }}
.steps {{ list-style:none; margin:14px 0 0; padding:0; display:grid; grid-template-columns:repeat(6,1fr); gap:6px }}
.steps li {{ border-radius:6px; padding:10px 8px; display:flex; flex-direction:column; gap:2px; min-width:0 }}
.steps b {{ font-size:13px }} .steps span {{ font-size:17px; font-weight:700; font-variant-numeric:tabular-nums }} .steps small {{ color:inherit; opacity:.85 }}
@media (max-width:560px) {{ .steps {{ grid-template-columns:repeat(3,1fr) }} }}
.l0 {{ background:var(--l0); color:var(--on-dark) }} .l1 {{ background:var(--l1); color:var(--on-dark) }} .l2 {{ background:var(--l2); color:var(--on-dark) }}
.l3 {{ background:var(--l3); color:var(--on-light) }} .l4 {{ background:var(--l4); color:var(--on-light) }} .l5 {{ background:var(--l5); color:var(--on-light) }} .l6 {{ background:var(--l6); color:var(--on-light) }}
@media (prefers-color-scheme: dark) {{ :root:not([data-theme="light"]) .l2 {{ color:var(--on-light) }} }}
:root[data-theme="dark"] .l2 {{ color:var(--on-light) }}
.lv {{ display:inline-block; min-width:44px; text-align:center; border-radius:4px; padding:1px 7px; font-size:12.5px; font-weight:700 }}
.scroll {{ overflow-x:auto; background:var(--panel); border:1px solid var(--line); border-radius:8px }}
table {{ border-collapse:collapse; width:100%; font-variant-numeric:tabular-nums; font-size:14px }}
th,td {{ padding:8px 10px; text-align:right; white-space:nowrap; border-top:1px solid var(--line) }}
thead th {{ border-top:0; font-size:12.5px; color:var(--muted); font-weight:500; white-space:normal; vertical-align:bottom; min-width:64px }}
tbody th, thead th:first-child {{ text-align:left }} tr.out td, tr.out th {{ color:var(--muted) }}
figure {{ margin:0 0 14px; display:flex; flex-direction:column; gap:6px; min-width:0 }} figcaption {{ display:flex; flex-direction:column }} figcaption span {{ font-size:13px; color:var(--muted) }}
svg {{ display:block; width:100%; min-width:560px; height:auto }}
.grid {{ stroke:var(--line); stroke-width:1 }} .tick {{ fill:var(--muted); font-size:11px; font-family:var(--text) }} .curve {{ stroke:var(--accent); stroke-width:2.2 }}
.cut {{ stroke:var(--warn); stroke-width:1.2; stroke-dasharray:4 3 }} .dot {{ fill:var(--warn) }} .cutl {{ fill:var(--fg); font-size:11px; font-weight:700; font-family:var(--text) }}
.bar {{ width:140px; max-width:28vw; height:8px; background:var(--l6); border-radius:4px; overflow:hidden; display:inline-block; vertical-align:middle }} .bar i {{ display:block; height:100%; background:var(--accent) }}
details {{ border:1px solid var(--line); border-radius:8px; background:var(--panel); margin-bottom:6px }} summary {{ padding:10px 12px; cursor:pointer; font-weight:500 }}
summary:focus-visible, a:focus-visible {{ outline:2px solid var(--accent); outline-offset:2px }}
.words {{ padding:0 12px 12px; display:grid; grid-template-columns:repeat(auto-fill,minmax(200px,1fr)); gap:2px 14px; max-height:420px; overflow-y:auto }}
.w {{ display:grid; grid-template-columns:44px 1fr; gap:6px; align-items:baseline; font-size:13.5px; border-bottom:1px solid var(--line); padding:3px 0; min-width:0 }}
.w i {{ font-style:normal; color:var(--muted); font-variant-numeric:tabular-nums; font-size:12px }} .w b {{ font-family:var(--fa); font-weight:600; font-size:16px }} .w span {{ grid-column:2; color:var(--muted); font-size:12.5px; overflow-wrap:anywhere }}
[lang="fa"] {{ font-family:var(--fa) }} ul {{ margin:0; padding-left:18px }}
</style>
<main>
<header>
  <p class="note">Talkverse · 페르시아어 · 2026-12-01 · 기본형 기준으로 다시 계산 · 분석만(앱의 구간·단원·기록 키는 그대로)</p>
  <h1>페르시아어 절벽구간과 진행률</h1>
  <p>베트남어에서 확정한 방법을 페르시아어 빈도표에 적용했습니다. 모든 어형을 기본형에 묶어 센 값입니다. 끝 순위는 <b>{' · '.join(n(x) for x in E)}</b>위입니다.</p>
  <ol class="steps">{steps}</ol>
</header>

<section>
  <h2>레벨의 뜻과 회화 목표</h2>
  <div class="scroll"><table><thead><tr><th>레벨</th><th>뜻</th><th>형식</th><th>지금</th><th>목표</th></tr></thead><tbody>
    <tr><th><span class="lv l0">L0</span></th><td style="text-align:left">화자들이 가장 많이 쓰는 문장</td><td style="text-align:left">한 문장씩, 하루 20문장</td><td>{L0S}문장</td><td>앱에 넣음</td></tr>
    <tr><th><span class="lv l2">L1</span></th><td style="text-align:left">챗으로 갈 수 있는 교두보</td><td style="text-align:left">짧은 채팅, 8턴</td><td>새 회화 0편</td><td>20편</td></tr>
    <tr><th><span class="lv l3">L2</span></th><td style="text-align:left">친구를 만들 수 있는 교두보</td><td style="text-align:left">연애 위주 채팅·대화, 12턴</td><td>새 회화 0편</td><td>30편</td></tr>
    <tr><th><span class="lv l4">L3</span></th><td style="text-align:left">일상 회화 가능</td><td style="text-align:left">장면 회화, 턴 수 제한 없음, 주제별</td><td>옛 회화 60편</td><td>옛 회화 대부분</td></tr>
  </tbody></table></div>
  <p class="note">소수언어 계획(12-02): L3 까지이고 L4 는 없습니다. 새로 쓰는 회화는 L1 20편, L2 30편입니다. 옛 회화 60편은 거의 다 L3 로 옮기고 L1·L2 에는 쓸 만한 편만 남깁니다. 옛 회화 분류와 레벨별 낱말 목표는 아래에서 구간을 고른 뒤 채웁니다. L0 문장에는 L0 낱말 55개가 모두 나옵니다.</p>
  <h2 style="margin-top:18px">L3 로 갈 옛 회화 60편의 주제별 묶음(임시)</h2>
  <div class="scroll"><table><thead><tr><th>주제(임시)</th><th>편 수</th><th>지금 앱의 주제</th></tr></thead><tbody>{dom}</tbody></table></div>
  <p class="note">주제 묶음의 이름과 개수는 아직 정해지지 않아 다른 언어의 다섯 주제를 임시로 썼습니다. L1·L2 에 남길 편은 구간을 고른 뒤 가립니다.</p>
</section>

<section>
  <h2>고를 안 — 모집단과 L3 끝</h2>
  <p>페르시아어 구간은 아직 정하지 않았습니다. 빈도 상위 몇 개를 100%로 놓느냐에 따라 끝 순위가 달라집니다. 끊는 법은 한국어 확정안과 같습니다(55·60% → 나머지의 55% → 60% → 60%, L3 에서 끝).</p>
  <div class="scroll"><table><thead><tr><th>모집단</th><th>전체 대사에서 차지하는 몫</th><th>L0A 끝</th><th>L0B 끝</th><th>L1 끝</th><th>L2 끝</th><th>L3 끝</th><th>L3 까지 전체 누적</th><th>지금 회화에서 아는 낱말</th><th>옛 회화 60편 배치 (L1 · L2 · L3 · 밖)</th></tr></thead><tbody>{opt}</tbody></table></div>
  <p class="note">배치는 편마다 그 구간까지의 낱말로 대사 낱말의 90% 이상을 아는 첫 구간입니다. 다른 소수언어가 고른 값: 카자흐어 모집단 2,000·L3 끝 915, 몽골어 모집단 5,000·L3 끝 2,130, 미얀마어 L3 끝 909. 아래 구간 표와 그래프는 모집단을 자르지 않은 첫 계산(L4 까지)이라, 구간을 고르면 그 값으로 다시 그립니다.</p>
</section>

<section>
  <h2>합친 안</h2>
  <div class="scroll"><table>
    <thead><tr><th>구간</th><th>빈도 순위</th><th>낱말 수</th><th>덮는 몫 (%p)</th><th>전체 누적</th><th>낱말 100개당 %p</th><th>지금 회화에서 아는 낱말 (누적)</th><th>통째로 읽히는 줄 (누적)</th></tr></thead>
    <tbody>{rows}</tbody></table></div>
  <p class="note">끝 순위는 문턱을 넘기 직전 순위입니다. 회화 두 열은 공개 회화 60편, {n(res['turns'])}줄, 낱말 {n(res['tokens'])}개로 쟀습니다. 줄 하나는 한 턴입니다.</p>
  <ul>
    <li>L1 까지는 베트남어(89·115·413)와 크기가 비슷합니다. L2 부터는 더 깁니다. L2 가 {n(LV[3]['words'])}개(베트남어 570개), L4 끝이 {n(E[5])}위(베트남어 1,528위)입니다.</li>
    <li>누적 비율은 두 언어가 거의 같습니다({' / '.join(f"{l['cum']:.1f}" for l in LV)}%). 페르시아어는 같은 비율에 닿는 데 낱말이 더 많이 듭니다.</li>
    <li>기본형으로 묶기 전에는 끝 순위가 49·71·726·3,820·5,758·9,914 였습니다. 입말에서 붙여 쓴 꼴과 규칙 동사의 활용형이 따로 세어져 뒤 구간이 부풀어 있었습니다.</li>
    <li>L1 까지({n(E[2])}개) 익히면 지금 회화 낱말의 {LV[2]['known']:.1f}%를 알지만, 모르는 낱말 없이 읽히는 줄은 {LV[2]['lines']:.1f}%입니다. L2 까지 가야 {LV[3]['lines']:.1f}%가 됩니다.</li>
  </ul>
</section>

<section>
  <h2>그래프 세 개</h2>
  {c1}{c2}{c3}
</section>

<section>
  <h2>지금 회화가 각 구간 낱말을 담은 비율</h2>
  <p>구간 낱말 가운데 공개 회화 60편에 한 번이라도 나오는 낱말의 비율입니다.</p>
  <div class="scroll"><table><thead><tr><th>구간</th><th>구간 낱말</th><th>회화에 나온 낱말</th><th></th><th>비율</th></tr></thead><tbody>{held}</tbody></table></div>
  <p class="note">베트남어 회화 126편은 L0A 97 · L0B 85 · L1 75 · L2 45 · L3 25 · L4 19%입니다. 페르시아어는 편수가 절반이고 L2 부터 구간이 넓어 낮습니다.</p>
</section>

<section>
  <h2>지금 앱의 구간과 견주기</h2>
  <div class="scroll"><table><thead><tr><th>지금 앱(화면 이름)</th><th>끝 순위</th><th>기준</th><th>새 방법</th><th>끝 순위</th></tr></thead><tbody>
    <tr><th>L0A (내부 R1)</th><td>50</td><td>전체 55%에 닿는 순위</td><th><span class="lv l0">L0A</span></th><td>{E[0]}</td></tr>
    <tr><th>L0B (내부 R2)</th><td>72</td><td>전체 60%에 닿는 순위</td><th><span class="lv l1">L0B</span></th><td>{E[1]}</td></tr>
    <tr><th>L1 (내부 R3)</th><td>185</td><td>전체 70%에 닿는 순위</td><th><span class="lv l2">L1</span></th><td>{E[2]}</td></tr>
    <tr><th>EXT</th><td>1,500</td><td>단어 그림 범위(누적 87.3%)</td><th><span class="lv l3">L2</span></th><td>{n(E[3])}</td></tr>
  </tbody></table></div>
  <p class="note">지금 앱의 순위는 기본형으로 묶기 전 표의 것이라 새 순위와 낱말이 한 칸씩 맞지는 않습니다. L1 은 185위에서 {E[2]}위로 늘어납니다. 독음·뜻이 있는 낱말은 지금 앱의 1,500개뿐이라, 새 목록에서 L2 의 {NOMETA[3]}개, L3·L4 전부는 낱말만 있습니다.</p>
</section>

<section>
  <h2>구간별 낱말 목록</h2>
  <p class="note">순위 · 낱말 · 독음 · 뜻. 독음과 뜻은 지금 앱에 있는 낱말에만 붙어 있습니다.</p>
  {lists}
</section>

<section>
  <h2>재는 법</h2>
  <ul>
    <li>① 전체 빈도 합의 55%·60% 직전 순위가 L0A·L0B 끝. ② L0 를 뺀 나머지를 100%로 놓고 55% 직전이 L1 끝. ③ L0·L1 을 뺀 나머지를 100%로 놓고 60·70·80% 직전이 L2·L3·L4 끝. 그 뒤는 L4 밖.</li>
    <li>모든 어형을 기본형에 묶어 셉니다. 동사는 기본형 하나에 접두 <span lang="fa">می-</span>·<span lang="fa">ب-</span>·<span lang="fa">ن-</span> 와 인칭 어미를 따로, 명사는 어간에 소유 접미사·복수 <span lang="fa">ها</span>·에자페를 따로 셉니다. 그래서 1~71위에는 어미와 접사가 많습니다.</li>
    <li>회화는 입말 본문을 같은 방식으로 쪼개 빈도 순위와 맞췄습니다. 구두점과 이름 자리는 뺐습니다.</li>
    <li>입말 꼴도 기본형에 묶었습니다. 예: <span lang="fa">خوبه</span> → <span lang="fa">خوب</span> + <span lang="fa">-ه</span>, <span lang="fa">اومدم</span> → <span lang="fa">آمدن</span> + <span lang="fa">-م</span>, <span lang="fa">میدونستم</span> → <span lang="fa">دانستن</span>, <span lang="fa">چیزا</span> → <span lang="fa">چیز</span> + 복수, <span lang="fa">اینکار</span> → <span lang="fa">این</span> + <span lang="fa">کار</span>. 이렇게 다시 묶은 몫이 전체의 {I['merged_share']}%입니다.</li>
    <li>사전에 없는 것은 셈에서 뺐습니다. 뺀 몫은 전체의 <b>{I['dropped_share']}%</b>({n(I['dropped_types'])}종류)이고, 사람 이름·지명·오타·낱글자입니다. 예: {' · '.join(f'<span lang="fa" dir="rtl">{e(w)}</span>' for w in res['dropped'][:10])}.</li>
    <li>남은 한계: 사전에 실린 이름(흔한 사람 이름)은 걸러지지 않습니다. <span lang="fa">رو</span>·<span lang="fa">را</span>, <span lang="fa">اگه</span>·<span lang="fa">اگر</span>, <span lang="fa">اون</span>·<span lang="fa">آن</span> 처럼 입말과 글말이 둘 다 사전에 있는 짝은 따로 셉니다. 과거 어간과 글자가 같은 명사(<span lang="fa">مرد</span> 등)는 명사로 셉니다.</li>
    <li>묶은 뒤 빈도표는 낱말 {n(TOT)}개, {n(len(F))}종류입니다(묶기 전 {n(I['before_types'])}종류). 끊는 계산 도구는 베트남어와 같은 것을 썼습니다.</li>
  </ul>
</section>
</main>
<script>
let data=null;
const esc=s=>String(s).replace(/[&<>"]/g,c=>({{'&':'&amp;','<':'&lt;','>':'&gt;','"':'&quot;'}}[c]));
async function fill(d){{
  const box=d.querySelector('.words'); if(box.dataset.done) return;
  try{{ data=data||await (await fetch('words.json')).json(); }}catch(e){{ box.innerHTML='<p class="muted">낱말 목록을 불러오지 못했습니다. 페이지를 새로 고쳐 주세요.</p>'; return; }}
  const lv=+d.dataset.lv;
  box.innerHTML=data.filter(r=>r[0]===lv).map(r=>`<div class="w"><i>${{r[1]}}</i><b lang="fa" dir="rtl">${{esc(r[2])}}</b>${{r[3]||r[4]?`<span>${{esc(r[3])}}${{r[3]&&r[4]?' · ':''}}${{esc(r[4])}}</span>`:''}}</div>`).join('');
  box.dataset.done='1';
}}
document.querySelectorAll('details[data-lv]').forEach(d=>d.addEventListener('toggle',()=>d.open&&fill(d)));
</script>
'''
open(SITE + '/index.html', 'w', encoding='utf-8').write(page)
print(len(page), os.path.getsize(SITE + '/words.json'))
