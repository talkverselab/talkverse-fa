"""전체 빈도표(원형 + 접사 토큰)에 남은 안 묶인 꼴을 기본형에 묶는다(2026-12-01, 「반드시 원형으로 묶어 센다」).
입말 꼴(خوبه·اومد·چیزا·خودمون·میدونستم·اینکار …)을 풀어 기본형·접사에 더하고, 끝까지 사전에 없는 것(이름·오타·외래어)은 셈에서 뺀다.
  <hazm venv>/bin/python tools/freq/fa_lemma_merge.py   → data/cliff_2026-11-03/full_lemma.csv(word,freq) + full_lemma.json(뺀 몫)
resolve(토큰) 은 회화 커버율 계산도 같이 쓴다."""
import csv, json, os, re, sys
from collections import Counter
sys.path.insert(0, os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
from fa_morph import analyse, TR, PRES, PAST
from hazm.utils import words_list, verbs_list
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
D = R + '/data/cliff_2026-11-03'
_WL = words_list()
LEX = {w.translate(TR) for w, _, _ in _WL}
PL = {w.translate(TR) for w, _, t in _WL if 'PL' in t}
INF = {v.split('#')[0] + 'ن' for v in verbs_list() if v.split('#')[0]}
AFF = lambda t: t.startswith('-') or t.endswith('-')
LETTER = {'م': '-م', 'ت': '-ت', 'ش': '-ش'}
CL = [('مون', '-مان'), ('تون', '-تان'), ('شون', '-شان'), ('مان', '-مان'), ('تان', '-تان'), ('شان', '-شان'), ('م', '-م'), ('ت', '-ت'), ('ش', '-ش')]
PRE = [('نمی', ['ن-', 'می-']), ('می', ['می-']), ('ن', ['ن-']), ('ب', ['ب-'])]
COMMON = set()   # 빈도표에서 자주 나오는 아는 낱말(붙여 쓴 두 낱말을 가를 때)


def variants(w):
    """입말 철자 → 글말 철자 후보."""
    out = {w}
    for a, b in (('ون', 'ان'), ('وم', 'ام'), ('یک', 'چک')):
        if a in w and a != 'یک': out |= {w.replace(a, b), w[::-1].replace(a[::-1], b[::-1], 1)[::-1]}
    if w.startswith('او'): out.add('آ' + w[2:])
    if w in ('دیگه', 'مگه', 'اگه', 'آخه', 'همدیگه'): out.add(w[:-1] + 'ر')
    return out - {w} | {w}


VP = {}; VS = {}          # 과거 어간·현재 어간 → 부정사
for _v in verbs_list():
    _pa, _pr = _v.split('#')
    if _pa: VP.setdefault(_pa, _pa + 'ن')
    if _pr and _pa: VS.setdefault(_pr, _pa + 'ن')
VS.update(PRES); VP.update(PAST)
VS.update({'ذار': 'گذاشتن', 'زار': 'گذاشتن', 'نداز': 'انداختن', 'انداز': 'انداختن', 'فت': 'افتادن', 'وفت': 'افتادن', 'افت': 'افتادن', 'ا': 'آمدن', 'یا': 'آمدن', 'ار': 'آوردن', 'یار': 'آوردن', 'شین': 'نشستن', 'ایست': 'ایستادن', 'وایس': 'ایستادن', 'وایسا': 'ایستادن', 'تون': 'توانستن', 'دون': 'دانستن', 'خون': 'خواندن', 'مون': 'ماندن', 'گ': 'گفتن', 'ر': 'رفتن', 'ش': 'شدن', 'د': 'دادن', 'باش': 'بودن', 'جنب': 'جنبیدن', 'بخش': 'بخشیدن', 'فرما': 'فرمودن', 'پر': 'پریدن', 'فرست': 'فرستادن'})
VP.update({'اومد': 'آمدن', 'تونست': 'توانستن', 'دونست': 'دانستن', 'خوند': 'خواندن', 'موند': 'ماندن', 'گذاشت': 'گذاشتن', 'انداخت': 'انداختن', 'افتاد': 'افتادن', 'وایساد': 'ایستادن', 'ومد': 'آمدن', 'یومد': 'آمدن'})
VPRE = [('برنمی', ['بر-', 'ن-', 'می-']), ('برمی', ['بر-', 'می-']), ('نمی', ['ن-', 'می-']), ('می', ['می-']), ('بی', ['ب-']), ('نی', ['ن-']), ('ن', ['ن-']), ('ب', ['ب-']), ('', [])]
VEND = ['یم', 'ید', 'ین', 'ند', 'ن', 'م', 'ی', 'ه', 'د', 'ش', 'ت', '']
FIX = {'اونا': ['اون', '-hā'], 'اینا': ['این', '-hā'], 'کوچیک': ['کوچک'], 'کوچیکه': ['کوچک', '-ه'], 'چجوری': ['چه', 'جور', '-i'], 'چجور': ['چه', 'جور'], 'یجورایی': ['یک', 'جور', '-hā', '-i'], 'راجب': ['راجع'], 'خدافظ': ['خداحافظ'],
       'بعنوان': ['به', 'عنوان'], 'بطور': ['به', 'طور'], 'بهرحال': ['به', 'هر', 'حال'], 'بوجود': ['به', 'وجود'], 'بوسیله': ['به', 'وسیله'], 'اینجاس': ['اینجا', 'بودن'], 'چندتا': ['چند', 'تا'], 'زودباش': ['زود', 'بودن'], 'باشه': ['بودن', '-ه'], 'وایسا': ['ایستادن'], 'وایسین': ['ایستادن', '-ین'], 'انقدر': ['این', 'قدر'], 'اینقدر': ['این', 'قدر'], 'اونقدر': ['اون', 'قدر'], 'تاحالا': ['تا', 'حالا'], 'خیلی‌خب': ['خیلی', 'خب'], 'خیلیخب': ['خیلی', 'خب'], 'بسیارخب': ['بسیار', 'خب'], 'هیشکی': ['هیچ', 'کس'], 'بلاخره': ['بالاخره'], 'حالیکه': ['حال', '-i', 'که'], 'زمانیکه': ['زمان', '-i', 'که'], 'فکرکنم': ['فکر', 'کردن', '-م'], 'همه‌چی': ['همه', 'چی'], 'یخورده': ['یک', 'خرده'], 'دوبار': ['دو', 'بار'],
       'میاد': ['آمدن', 'می-', '-د'], 'میام': ['آمدن', 'می-', '-م'], 'میای': ['آمدن', 'می-', '-ی'], 'نمیاد': ['آمدن', 'ن-', 'می-', '-د'], 'نمیام': ['آمدن', 'ن-', 'می-', '-م'], 'بیا': ['آمدن', 'ب-'], 'بیاید': ['آمدن', 'ب-', '-ید'], 'بیاین': ['آمدن', 'ب-', '-ین']}
SUREV = {'داشت', 'داد', 'دید', 'گفت', 'رفت', 'شد', 'کرد', 'بود', 'آمد', 'اومد', 'زد', 'خورد', 'گرفت', 'خواست', 'تونست', 'دونست', 'گذاشت', 'افتاد', 'فهمید', 'رسید', 'کشت'}
LEFT = ['این', 'اون', 'آن', 'همین', 'همون', 'هیچ', 'هر', 'چه', 'چی', 'یه', 'یک', 'چند', 'بی', 'صبر', 'زود']


def base(w):
    if w == 'و': return w
    for v in [w] + sorted(variants(w) - {w}):
        if v in INF or (v in LEX and len(v) > 1): return v
    return None


def verb(w):
    """붙여 쓴·입말 동사 꼴 → [부정사, 접두…, 어미]. 접두나 어미가 있어야 동사로 본다."""
    for pre, pt in VPRE:
        if not w.startswith(pre): continue
        rest = w[len(pre):]
        for e in VEND:
            if e and not rest.endswith(e): continue
            st = rest[:len(rest) - len(e)] if e else rest
            if not st or not (pre or e): continue
            inf = VP.get(st) if pre in ('', 'ن', 'نمی', 'می', 'برمی', 'برنمی') else None
            if not inf and (pre or st in VP or len(st) > 1): inf = VS.get(st) if pre else None
            if not inf and not pre and e in ('م', 'ی', 'یم', 'ید', 'ین', 'ند', 'ن') : inf = VP.get(st)
            if inf: return [inf] + pt + (['-' + e] if e else [])
    return None


def resolve(w, depth=0):
    """토큰 하나 → 기본형·접사 토큰 목록, 못 풀면 None."""
    if AFF(w): return [w]
    if w in FIX: return FIX[w]
    if w in LETTER: return [LETTER[w]]
    if w in SUREV or (w in VP and w not in LEX): return [VP[w]]
    if w.endswith('ه') and w[:-1] in VP and (w[:-1] in SUREV or w not in LEX): return [VP[w[:-1]], '-ه']
    if w in PL and depth < 2:
        for suf in ('‌ها', 'ها', 'ان'):
            if w.endswith(suf) and base(w[:-len(suf)]): return [base(w[:-len(suf)]), '-hā']
    b = base(w)
    if b: return [b]
    if depth > 2 or len(w) < 3: return None
    w = w.replace('‌', '')
    if w in FIX: return FIX[w]
    b = base(w)
    if b: return [b]
    r = verb(w)
    if r: return r
    # 분석기가 입말 ‑ه/‑ن 을 ‑د/‑ند 로 바꿔 남긴 꼴(خفد = خفه)
    if w.endswith('د') and base(w[:-1] + 'ه'): return [base(w[:-1] + 'ه')]
    if w.endswith('ند') and base(w[:-1]): return [base(w[:-1])]
    # 계사·목적격·소유·복수(입말)
    for suf, toks in (('ست', ['بودن']), ('س', ['بودن']), ('ن', ['-ن']), ('ئه', ['-ه']), ('ه', ['-ه']), ('رو', ['را']), ('و', ['را']), ('ایی', ['-hā', '-i']), ('ای', ['-hā', '-e']), ('ا', ['-hā']), ('ی', ['-i'])) + tuple((c, [t]) for c, t in CL):
        if w.endswith(suf) and len(w) > len(suf) + 1:
            r = resolve(w[:-len(suf)], depth + 1)
            if r: return r + toks
    # 붙여 쓴 두 낱말 — 앞이 지시·수량 말일 때 먼저(اینکار·چیکار·چندتا)
    for a in LEFT:
        if w.startswith(a) and len(w) > len(a) + 1:
            r = resolve(w[len(a):], 3) if depth < 3 else None
            if r: return [base(a) or a] + r
    # 붙여 쓴 두 낱말(일반) — 둘 다 자주 쓰는 아는 낱말일 때만
    for i in range(3, len(w) - 2):
        a, c = base(w[:i]), base(w[i:])
        if a in COMMON and c in COMMON: return [a, c]
    return None


def load():
    rows = list(csv.DictReader(open(D + '/full_all.csv', encoding='utf-8')))
    return [(r['word'], int(r['freq'])) for r in rows]


def setup(rows):
    COMMON.clear(); COMMON.update(b for b in (base(w) for w, _ in rows[:4000]) if b)


if __name__ == '__main__':
    rows = load(); setup(rows)
    out, drop, fixed = Counter(), Counter(), Counter()
    for w, n in rows:
        r = resolve(w)
        if r is None: drop[w] += n; continue
        if r != [w]: fixed[w] += n
        if w.endswith('د') and len(r) == 1 and r[0].endswith('ه') and w not in LEX and r[0] == base(w[:-1] + 'ه'): out['-ه'] -= n   # 잘못 붙었던 어미 몫을 되돌림
        for t in r: out[t] += n
    tot0, kept = sum(n for _, n in rows), sum(out.values())
    ranked = out.most_common()
    with open(D + '/full_lemma.csv', 'w', encoding='utf-8', newline='') as f:
        csv.writer(f).writerows([['word', 'freq']] + ranked)
    info = dict(before_types=len(rows), types=len(ranked), tokens=kept, dropped_types=len(drop), dropped_share=round(sum(drop.values()) / tot0 * 100, 2),
                merged_types=len(fixed), merged_share=round(sum(fixed.values()) / tot0 * 100, 2), dropped_top=drop.most_common(60), merged_top=[(w, resolve(w)) for w, _ in fixed.most_common(40)])
    json.dump(info, open(D + '/full_lemma.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
    print({k: v for k, v in info.items() if not k.endswith('top')}); print(info['merged_top']); print(info['dropped_top'])
