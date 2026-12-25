#!/usr/bin/env python3
"""회화 편의 새 낱말(턴 `new`) 뜻·독음 표 → assets/data/vocab/episode_words.json (회화 앞 「새 단어」 화면).
뜻은 절벽 단어표 → 주제 단어장 → 기본형으로 풀어 다시 찾기 → tools/freq/gloss_episode_fa.tsv 차례. 못 찾은 낱말이 있으면 멈춘다.
  ~/.venvs/fa/bin/python tools/freq/build_episode_words_fa.py   (저장소 루트에서)"""
import csv, glob, json, sys
sys.path.insert(0, 'tools'); sys.path.insert(0, 'tools/freq')
import fa_lemma_merge as M
M.setup(M.load())
top = {}
for r in csv.DictReader(open('assets/data/freq/lang_es_top.csv', encoding='utf-8')):
    if not r['ko'].startswith('제외'): top.setdefault(r['word'], (r['ko'], r['rd'], int(r['rank'])))
tw = {}
for t in json.load(open('assets/data/vocab/travel_words.json', encoding='utf-8'))['themes']:
    for s in t['sections']:
        for x in s['words']: tw.setdefault(x['tx'].strip(), (x.get('ko', ''), x.get('rd', ''), 9999))
add = {a: (b, c, 9999) for a, b, c in (l.rstrip('\n').split('\t') for l in open('tools/freq/gloss_episode_fa.tsv', encoding='utf-8') if l.strip())}
out, miss = {}, []
for f in sorted(glob.glob('assets/data/dialogues/R[0-4]/*/*.json')):
    for t in json.load(open(f, encoding='utf-8'))['turns']:
        for w in t.get('new', []):
            if w in out: continue
            hit = top.get(w) or tw.get(w) or add.get(w)
            if not hit:
                r = [x for x in (M.resolve(w) or []) if x in top]
                hit = top[r[0]] if len(r) == 1 else None
            if not hit or not hit[0]: miss.append(w); continue
            out[w] = {'ko': hit[0], 'rd': hit[1], **({'rank': hit[2]} if hit[2] < 9999 else {})}
assert not miss, miss
# 새 낱말은 아니지만 회화 줄에서 누르면 뜻이 떠야 하는 낱말(단어표에 없음)
for w, (b, c, _) in add.items(): out.setdefault(w, {'ko': b, 'rd': c})
json.dump({'_meta': '회화 편 새 낱말의 뜻·독음 · tools/freq/build_episode_words_fa.py', 'words': out}, open('assets/data/vocab/episode_words.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0, sort_keys=True)
print(len(out), 'L0', sum(1 for v in out.values() if v.get('rank', 9999) <= 41))
