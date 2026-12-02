#!/usr/bin/env python3
"""사용자 리뷰 페이지(아티팩트용) — L0 자주 쓰는 문장 + 회화 60편. 줄마다 「좋아요 / 고칠 것」과 메모를 적으면 아티팩트 DB(review/<키>)에 남는다.
  python3 tools/review/review_page_fa.py <출력 폴더>      → index.html + data.json (publish_files 로 올림, 기능 선언 db·user)
키: L0 문장 = 문장 번호(s001), 회화 줄 = <편id>.<턴>, 편 전체 = <편id>. Gemini 검수 답(data/review/l0/*_gemini.md)이 있으면 그날 아래에 붙인다. 소리는 없다(아티팩트는 바깥 음성을 못 읽음)."""
import glob, json, os, re, sys
R = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True)
J = lambda p: json.load(open(p, encoding='utf-8'))
S = [x for st in J(R + '/assets/data/sentences/fa_l0_sentences.json')['sets'] for x in st['sentences']]
groups = []
for k in range(0, len(S), 20):
    d = k // 20 + 1; g = f'{R}/data/review/l0/l0_day{d:02d}_gemini.md'
    note = re.sub(r'^<!--.*?-->\s*', '', open(g, encoding='utf-8').read()).replace('Gemini의 응답', '').strip() if os.path.exists(g) else ''
    groups.append({'tab': 'l0', 'id': f'l0_day{d}', 'title': f'{d}일차', 'sub': f'문장 {len(S[k:k + 20])}개', 'note': note,
                   'lines': [{'k': x['id'], 'fa': x['fa'], 'rd': x['rd'], 'ko': x['ko']} for x in S[k:k + 20]]})
# {name} 자리(학습자 이름)는 리뷰에서 「알렉스」로 채워 보인다(사용자 12-02 「이름 그냥 정해서 진행해」) — 녹음 남성판과 같은 이름(data/tts/voices.json fill).
_J = {'은': '는', '이': '가', '을': '를', '과': '와', '아': '야', '이랑': '랑', '이에요': '예요', '이라고': '라고'}
def nm(s, key):
    if key == 'ko': s = re.sub(r'\{name\}(이라고|이에요|이랑|은|이|을|과|아)(?![가-힣])', lambda m: '알렉스' + _J[m.group(1)], s)
    return s.replace('{name}', 'الکس' if key == 'fa' else '알렉스')
LV = {'R1': '초보', 'R2': '중급', 'R3': '고급'}; ISL = {'travel': '여행', 'survival': '생존', 'life': '생활', 'love': '연애', 'friends': '친구', 'culture': '문화', 'work': '일', 'study': '공부'}
for f in sorted(glob.glob(R + '/assets/data/dialogues/R*/*/*.json')):
    e = J(f)
    groups.append({'tab': 'dlg', 'id': e['id'], 'title': e['title'], 'sub': f"{LV.get(e['region'], e['region'])} · {ISL.get(e['island'], e['island'])} · {len(e['turns'])}턴", 'scene': nm(e.get('scene', ''), 'ko'),
                   'who': {k: nm(v, 'ko') for k, v in e.get('speakers', {}).items()}, 'lines': [{'k': f"{e['id']}.{t['num']}", 'sp': t['speaker'], 'fa': nm(t['tl_col'], 'fa'), 'rd': nm(t.get('rd', ''), 'rd'), 'ko': nm(t['ko'], 'ko')} for t in e['turns']]})
# 새 회화(Gemini 작성, 리뷰 전) — data/review/l1chat/e<NN>_gemini.md, 독음은 rd.json(손으로 적음). 키 = l1chat_e<NN>.<줄>
_L = re.compile(r'^\s*([AB])\s*[:：]\s*(.+)$'); _RD = J(R + '/data/review/l1chat/rd.json') if os.path.exists(R + '/data/review/l1chat/rd.json') else {}
_PL = {e['ep']: e for e in J(R + '/data/review/l1chat/plan.json')['episodes']} if os.path.exists(R + '/data/review/l1chat/plan.json') else {}
_BN = {'s': 'سارا', 'n': 'نگار', 'a': 'آرش', 'r': 'رضا'}; new = []
for f in sorted(glob.glob(R + '/data/review/l1chat/e[0-9][0-9]_gemini.md')):
    k = int(os.path.basename(f)[1:3]); raw = [l for l in open(f, encoding='utf-8').read().split('\n') if l.strip() and not l.startswith('<!--') and 'Gemini의 응답' not in l]
    ms = [m for m in map(_L.match, raw) if m]; title = next((l.lstrip('# ').strip() for l in raw if not _L.match(l) and not l.startswith('반전')), f'{k}편')
    pl = _PL.get(k, {}); rd = _RD.get(f'e{k:02d}', [])
    new.append({'tab': 'new', 'id': f'l1chat_e{k:02d}', 'title': f'L1 {k}. {title}', 'sub': f"{pl.get('who', '')} · 8턴", 'scene': f"상황: {pl.get('situation', '')} / 반전: {pl.get('twist', '')} / 넣어 달라고 한 낱말: " + ', '.join(w[1] for w in pl.get('words', [])),
                'who': {'A': '알렉스', 'B': _BN.get(pl.get('b'), 'B')},
                'lines': [{'k': f'l1chat_e{k:02d}.{i + 1}', 'sp': m.group(1), 'fa': m.group(2).split('|')[0].strip(), 'rd': rd[i] if i < len(rd) else '', 'ko': m.group(2).split('|')[-1].strip(), 'lit': m.group(2).split('|')[1].strip() if m.group(2).count('|') >= 2 else ''} for i, m in enumerate(ms)]})
groups = new + groups
with open(OUT + '/data.json', 'w', encoding='utf-8') as f:
    f.write('[\n' + ',\n'.join(json.dumps(g, ensure_ascii=False, separators=(',', ':')) for g in groups) + '\n]\n')
PAGE = r'''<!DOCTYPE html>
<html lang="ko">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>페르시아어 리뷰</title>
<link rel="stylesheet" href="https://fonts.googleapis.com/css2?family=Vazirmatn:wght@400;600;800&family=Noto+Sans+KR:wght@400;500;700;900&display=swap">
<style>
/* 배치: 위에 탭(L0 문장 · 회화)과 진행 숫자, 아래에 묶음(일차·편)을 접어 두고 줄마다 표시 두 개와 메모 칸 */
:root{--bg:#f6f8f7;--card:#fff;--fg:#17211e;--mut:#5d6b66;--line:#dbe3df;--ok:#1f8a6b;--fix:#d9363e;--acc:#2f6fb5;--on:#fff;
--kr:"Noto Sans KR",system-ui,sans-serif;--fa:"Vazirmatn","Geeza Pro","Noto Sans KR",Tahoma,sans-serif}
@media (prefers-color-scheme:dark){:root:not([data-theme="light"]){--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--ok:#4fc3a0;--fix:#f0646b;--acc:#6aa5e6;--on:#0e1513;color-scheme:dark}}
:root[data-theme="dark"]{--bg:#121816;--card:#1b2320;--fg:#e9efec;--mut:#9aa9a3;--line:#2c3733;--ok:#4fc3a0;--fix:#f0646b;--acc:#6aa5e6;--on:#0e1513;color-scheme:dark}
*{box-sizing:border-box}
body{margin:0;background:var(--bg);color:var(--fg);font-family:var(--kr);font-size:15px;line-height:1.6}
main{max-width:820px;margin:0 auto;padding:24px 16px 64px;display:flex;flex-direction:column;gap:16px}
h1{font-size:24px;font-weight:900;margin:0}
p{margin:0}.mut{color:var(--mut);font-size:13px}
.bar{position:sticky;top:0;z-index:5;background:var(--bg);padding:8px 0;display:flex;flex-wrap:wrap;gap:8px;align-items:center;border-bottom:1px solid var(--line)}
button{font:inherit;color:inherit;cursor:pointer}
.tab{border:1px solid var(--line);background:var(--card);border-radius:18px;padding:6px 14px;font-weight:700;font-size:14px}
.tab[aria-pressed=true]{background:var(--fg);color:var(--bg);border-color:var(--fg)}
.stat{margin-left:auto;font-size:12.5px;color:var(--mut);font-variant-numeric:tabular-nums}
#save{font-size:12.5px;color:var(--mut)}
details{background:var(--card);border:1px solid var(--line);border-radius:10px}
summary{padding:12px 14px;cursor:pointer;display:flex;flex-wrap:wrap;gap:4px 10px;align-items:baseline;font-weight:700}
summary .sub{font-weight:400;font-size:12.5px;color:var(--mut)}summary .cnt{margin-left:auto;font-weight:500;font-size:12.5px;color:var(--mut);font-variant-numeric:tabular-nums}
summary:focus-visible,button:focus-visible,textarea:focus-visible{outline:2px solid var(--acc);outline-offset:2px}
.body{padding:0 14px 14px;display:flex;flex-direction:column;gap:10px}
.scene{font-size:13px;color:var(--mut)}
.ln{border-top:1px solid var(--line);padding-top:10px;display:grid;grid-template-columns:1fr auto;gap:6px 10px;min-width:0}
.tx{min-width:0}.who{font-size:11.5px;font-weight:700;color:var(--mut)}
.fa{font-family:var(--fa);font-size:20px;font-weight:600;line-height:1.5;direction:rtl;text-align:right;overflow-wrap:anywhere}
.rd{font-size:12px;color:var(--mut)}.ko{font-size:14px}
.mk{display:flex;gap:6px;align-items:flex-start}
.mk button{border:1px solid var(--line);background:var(--bg);border-radius:8px;padding:5px 9px;font-size:12.5px;font-weight:700;white-space:nowrap}
.mk button.ok[aria-pressed=true]{background:var(--ok);border-color:var(--ok);color:var(--on)}
.mk button.fix[aria-pressed=true]{background:var(--fix);border-color:var(--fix);color:var(--on)}
textarea{grid-column:1/-1;width:100%;min-height:38px;resize:vertical;font:inherit;font-size:14px;color:var(--fg);background:var(--bg);border:1px solid var(--line);border-radius:8px;padding:7px 9px}
.gm{white-space:pre-wrap;font-size:13px;background:var(--bg);border:1px dashed var(--line);border-radius:8px;padding:10px;overflow-wrap:anywhere}
.gm b{display:block;margin-bottom:4px}
.whole{border-top:1px solid var(--line);padding-top:10px}
@media (max-width:520px){.ln{grid-template-columns:1fr}.mk{justify-content:flex-end}}
</style>
</head>
<body>
<main>
<header><h1>페르시아어 리뷰</h1>
<p class="mut">새로 쓴 회화(Gemini 작성, 리뷰 전), L0 「자주 쓰는 문장」 __NS__개, 옛 회화 __ND__편입니다. 줄마다 「좋아요」나 「고칠 것」을 누르고, 고칠 내용은 메모에 적어 주세요. 편을 다 보면 맨 아래 「이 편 전체 판정」을 눌러 주세요. 적은 것은 저절로 저장되고 Claude 가 읽어 반영합니다. 학습자 이름 자리는 「알렉스」로 채워 보입니다(앱에서는 설정한 이름이 나옵니다). 소리는 이 페이지에서 나오지 않습니다.</p></header>
<div class="bar"><button class="tab" id="t-new" aria-pressed="false">새 회화</button><button class="tab" id="t-l0" aria-pressed="true">L0 문장</button><button class="tab" id="t-dlg" aria-pressed="false">회화</button><span id="save" role="status">불러오는 중…</span><span class="stat" id="stat"></span></div>
<div id="list"><p class="mut">목록을 불러오는 중입니다.</p></div>
</main>
<script>
const $=(t,c,x)=>{const e=document.createElement(t);if(c)e.className=c;if(x!=null)e.textContent=x;return e};
let DATA=[],MARK={},tab='l0',db=null,canSave=false;const pending={},timers={};
const LS='fa_review_v1';
try{MARK=JSON.parse(localStorage.getItem(LS)||'{}')}catch(e){}
const saveMsg=t=>{document.getElementById('save').textContent=t};
const id=k=>k.replace(/[^A-Za-z0-9_.-]/g,'_');
function keep(){try{localStorage.setItem(LS,JSON.stringify(MARK))}catch(e){}}
async function push(k){
  if(!db||!canSave)return;
  if(pending[k]){pending[k]=2;return}
  pending[k]=1;saveMsg('저장하는 중…');
  try{
    const m=MARK[k];
    if(!m||(!m.s&&!m.m))await db.doc('review/'+id(k)).delete();
    else await db.doc('review/'+id(k)).set({key:k,status:m.s||'',memo:m.m||'',at:new Date().toISOString()});
    saveMsg('저장됨');
  }catch(e){
    if(e&&e.code==='invalid_argument'){canSave=false;saveMsg('이 계정은 저장 권한이 없어 이 기기에만 남습니다')}
    else saveMsg('저장하지 못했습니다. 이 기기에는 남아 있고, 다시 고치면 다시 보냅니다');
  }
  const again=pending[k]===2;pending[k]=0;if(again)push(k);
}
function change(k,f,v){
  const m=MARK[k]||(MARK[k]={});m[f]=v;if(!m.s&&!m.m)delete MARK[k];keep();stat();
  clearTimeout(timers[k]);timers[k]=setTimeout(()=>push(k),f==='m'?900:50);
  if(!db)saveMsg('이 기기에만 저장됨');
}
function marks(k){
  const w=$('div','mk');
  for(const [s,c,t] of [['ok','ok','좋아요'],['fix','fix','고칠 것']]){
    const b=$('button',c,t);b.type='button';b.dataset.k=k;b.dataset.s=s;b.setAttribute('aria-pressed',(MARK[k]||{}).s===s?'true':'false');
    b.onclick=()=>{const cur=(MARK[k]||{}).s===s?'':s;change(k,'s',cur);w.querySelectorAll('button').forEach(x=>x.setAttribute('aria-pressed',x.dataset.s===cur?'true':'false'));count(b.closest('details'))};
    w.appendChild(b)}
  return w}
function memo(k,ph){const t=$('textarea');t.id='m-'+id(k);t.placeholder=ph;t.value=(MARK[k]||{}).m||'';t.setAttribute('aria-label',ph);t.oninput=()=>change(k,'m',t.value.trim());return t}
function count(d){if(!d)return;const g=DATA.find(x=>x.id===d.dataset.g);if(!g)return;
  const done=g.lines.filter(l=>(MARK[l.k]||{}).s).length,fix=g.lines.filter(l=>(MARK[l.k]||{}).s==='fix').length;
  const v=(MARK[g.id]||{}).s;d.querySelector('.cnt').textContent=(v==='ok'?'통과 · ':v==='fix'?'고칠 것 · ':'')+done+'/'+g.lines.length+(fix?' · 줄 고칠 것 '+fix:'')}
function fill(d,g){
  const b=d.querySelector('.body');if(b.dataset.done)return;b.dataset.done='1';
  if(g.tab==='new'&&!DATA.some(x=>x.tab==='new')){}
  if(g.scene){const who=Object.entries(g.who||{}).map(([a,n])=>a+' = '+n).join(' · ');b.appendChild($('p','scene',g.scene+(who?'  ('+who+')':'')))}
  for(const l of g.lines){
    const r=$('div','ln'),t=$('div','tx');
    if(l.sp)t.appendChild($('div','who',(g.who&&g.who[l.sp]?g.who[l.sp]:l.sp)));
    const fa=$('div','fa',l.fa);fa.lang='fa';t.appendChild(fa);
    if(l.rd)t.appendChild($('div','rd',l.rd));if(l.lit){const x=$('div','rd','글말: '+l.lit);x.dir='auto';t.appendChild(x)}t.appendChild($('div','ko',l.ko));
    r.appendChild(t);r.appendChild(marks(l.k));r.appendChild(memo(l.k,'고칠 내용(비워 둬도 됩니다)'));b.appendChild(r)}
  const w=$('div','whole ln'),wt=$('div','tx');wt.appendChild($('div','ko',g.tab==='l0'?'이날 문장 전체 판정':'이 편 전체 판정'));w.appendChild(wt);w.appendChild(marks(g.id));w.appendChild(memo(g.id,g.tab==='l0'?'이날 문장 전체에 대한 의견':'이 편 전체에 대한 의견'));b.appendChild(w);
  if(g.note){const n=$('div','gm');n.appendChild($('b',null,'Gemini 검수 답(참고)'));n.appendChild(document.createTextNode(g.note));b.appendChild(n)}
}
function render(){
  const box=document.getElementById('list');box.textContent='';if(!DATA.some(x=>x.tab===tab)){box.appendChild($('p','mut','아직 없습니다.'));}
  for(const g of DATA.filter(x=>x.tab===tab)){
    const d=$('details');d.dataset.g=g.id;const s=$('summary');
    s.appendChild($('span',null,g.title));s.appendChild($('span','sub',g.sub));s.appendChild($('span','cnt',''));
    d.appendChild(s);d.appendChild($('div','body'));d.addEventListener('toggle',()=>d.open&&fill(d,g));box.appendChild(d);count(d)}
  document.getElementById('t-new').setAttribute('aria-pressed',tab==='new');document.getElementById('t-l0').setAttribute('aria-pressed',tab==='l0');document.getElementById('t-dlg').setAttribute('aria-pressed',tab==='dlg');stat()}
function stat(){const ls=DATA.flatMap(g=>g.lines);const done=ls.filter(l=>(MARK[l.k]||{}).s).length,fix=ls.filter(l=>(MARK[l.k]||{}).s==='fix').length;
  document.getElementById('stat').textContent='본 줄 '+done+'/'+ls.length+' · 고칠 것 '+fix}
document.getElementById('t-new').onclick=()=>{tab='new';render()};document.getElementById('t-l0').onclick=()=>{tab='l0';render()};document.getElementById('t-dlg').onclick=()=>{tab='dlg';render()};
(async()=>{
  try{DATA=await (await fetch('data.json')).json()}catch(e){document.getElementById('list').textContent='목록을 불러오지 못했습니다. 페이지를 새로 고쳐 주세요.';return}
  render();
  const guard=setTimeout(()=>{if(!db)saveMsg('저장소에 아직 닿지 못했습니다. 지금 적는 것은 이 기기에 남습니다')},10000);
  try{
    db=window.claude&&window.claude.use?await window.claude.use('db'):null;
    if(!db){clearTimeout(guard);saveMsg('이 기기에만 저장됩니다(저장소 없음)');return}
    const snap=await db.collection('review').limit(1000).get();clearTimeout(guard);canSave=true;
    const remote={};snap.docs.forEach(x=>{const v=x.data()||{};if(typeof v.key==='string')remote[v.key]={s:v.status==='ok'||v.status==='fix'?v.status:'',m:typeof v.memo==='string'?v.memo:''}});
    const local=MARK;MARK=Object.assign({},local,remote);keep();render();
    for(const k of Object.keys(local))if(!remote[k])push(k);
    saveMsg('저장소에 연결됨');
  }catch(e){clearTimeout(guard);saveMsg('저장소를 읽지 못했습니다. 지금 적는 것은 이 기기에 남습니다')}
})();
</script>
</body>
</html>
'''
open(OUT + '/index.html', 'w', encoding='utf-8').write(PAGE.replace('__NS__', str(len(S))).replace('__ND__', str(sum(g['tab'] == 'dlg' for g in groups))))
print('묶음', len(groups), '줄', sum(len(g['lines']) for g in groups), 'data.json', os.path.getsize(OUT + '/data.json'))
