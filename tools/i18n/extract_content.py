#!/usr/bin/env python3
"""학습 자료 뜻풀이 뽑기 — assets/data 의 한국어 뜻풀이·설명을 번역 원본 `data/i18n/content_src/<갈래>.json` 으로.

  python3 tools/i18n/extract_content.py

· 갈래 차례 = 배우는 차례(L0 문장 → 언어감각·문법 → 낱말 → 회화). 앞 갈래에 나온 문장은 뒤 갈래에서 뺀다. 화면 문구(ui_src)에 있는 것도 뺀다.
· 한글 독음(rd 등)·도구 메모(_meta)·낱말 칩(lemmas)은 뽑지 않는다.
· 항목 = {"ko": 한국어, "fa": 같은 칸의 페르시아어(있으면 — 번역할 때 뜻을 잡는 데 쓴다)}.
· 번역 원고 data/i18n/content_tr/<코드>/<갈래>.json {한국어: 번역} → tools/i18n/pack_content.py 가 서버 묶음으로.
(베트남어앱 tools/i18n/extract_content.py 를 옮김, 2026-12-03)
"""
import csv, glob, json, re
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DATA = ROOT / 'assets/data'
HAN = re.compile('[가-힣]')
FA = re.compile('[؀-ۿ]')
SKIP = {'rd', 'rd_n', 'rd_f', 'read', 'reading', '_meta', 'lemmas', 'ic', 'emotion', 'tags', 'new', 'cast', 'kind'}
CTX = ('fa', 'tl_col', 'tl', 'tx', 'word', 'text', 'es', 'q', 'a')
AREAS = ['sentences', 'grammar', 'freq', 'vocab', '../curriculum_fa.json', 'dialogues']


def walk(o, out, key=''):
    if isinstance(o, dict):
        ctx = next((o[k] for k in CTX if isinstance(o.get(k), str) and FA.search(o[k]) and not HAN.search(o[k])), '')
        for k, v in o.items():
            if k in SKIP: continue
            if isinstance(k, str) and FA.search(k) and isinstance(v, dict):   # 낱말 → {ko, rd} 표
                if isinstance(v.get('ko'), str) and HAN.search(v['ko']): out.append((v['ko'], k))
                continue
            if isinstance(v, str):
                if HAN.search(v): out.append((v, ctx))
            else:
                walk(v, out, k)
    elif isinstance(o, list):
        for v in o:
            if isinstance(v, str):
                if HAN.search(v): out.append((v, ''))
            else:
                walk(v, out, key)


def main():
    seen = set(json.loads((ROOT / 'data/i18n/ui_src.json').read_text(encoding='utf-8'))['s'])
    dst = ROOT / 'data/i18n/content_src'
    dst.mkdir(parents=True, exist_ok=True)
    total = 0
    for a in AREAS:
        base = (DATA / a).resolve()
        files = [base] if a.endswith('.json') else sorted(Path(p) for p in glob.glob(str(base / '**/*'), recursive=True) if p.endswith(('.json', '.csv')))
        out = []
        for p in files:
            if p.name in ('turn_lemmas.json', 'audio_manifest.json', '_meta.json'): continue
            if p.suffix == '.csv':
                for r in csv.DictReader(open(p, encoding='utf-8')):
                    if HAN.search(r.get('ko') or '') and not r['ko'].startswith('제외'): out.append((r['ko'], r.get('word', '')))
            else:
                walk(json.loads(p.read_text(encoding='utf-8')), out)
        rows = []
        for ko, fa in out:
            if ko in seen: continue
            seen.add(ko); rows.append({'ko': ko, 'fa': fa} if fa else {'ko': ko})
        name = Path(a).name.replace('.json', '')
        (dst / f'{name}.json').write_text(json.dumps(rows, ensure_ascii=False, indent=0) + '\n', encoding='utf-8')
        total += len(rows)
        print(f'{name}: {len(rows)}문장 · {sum(len(r["ko"]) for r in rows):,}글자 · 페르시아어 짝 {sum("fa" in r for r in rows)}')
    print('합', total)


if __name__ == '__main__':
    main()
