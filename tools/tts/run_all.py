#!/usr/bin/env python3
"""전편 회화 음성 생성 진행기(M6 에서 길게 돈다). 묶음마다: 작업 파일 → PC 생성 → 받아 오기 → 받아쓰기 검사·재생성(두 번까지) → mp4·R2·D1.
  <venv>/bin/python tools/tts/run_all.py <작업폴더> [묶음 크기=12]     끝난 편은 <작업폴더>/done.txt 에 적히고 다시 돌리면 건너뛴다.
시작할 때 감정 계획을 지금 대본으로 다시 만들고, 참고 음성은 PC 에 없는 것만 만든다(다 있으면 건너뜀). 작업폴더는 옛 시험 조각이 없는 새 폴더(~/tts_work/fa_v2).
MOSS(language Persian) 기준. uk 「fa 지금 시작」 뒤에만 돌린다.
PC 쪽은 작업 스케줄러 'TTS job 2060'(run_job.sh)이 돈다 — 참고 음성 2060, 문장 3090. 중간에 멈춰도 있는 파일은 건너뛰고 이어서 한다."""
import glob, json, os, subprocess, sys, time
import ttslib as L
PC = 'Administrator@100.127.143.37'; HERE = os.path.dirname(os.path.abspath(__file__))
work = sys.argv[1]; N = int(sys.argv[2]) if len(sys.argv) > 2 else 12
os.makedirs(f'{work}/job', exist_ok=True); os.makedirs(f'{work}/wav', exist_ok=True)
log = lambda *a: print(time.strftime('%H:%M:%S'), *a, flush=True)


def sh(*a, check=True, **k):
    return subprocess.run(a, check=check, capture_output=True, text=True, **k)


def pc_run():
    """작업 스케줄러를 돌리고 JOB_END 까지 기다린다."""
    while 'Ready' not in sh('ssh', PC, "(Get-ScheduledTask -TaskName 'TTS job 2060').State", check=False).stdout:
        time.sleep(30)                     # 앞선 작업(참고 음성 등)이 끝날 때까지
    sh('scp', '-q', f'{work}/job/moss_jobs.json', f'{PC}:D:/tts_test/job/')
    sh('ssh', PC, "Remove-Item D:\\tts_test\\job\\vox_jobs.json -ErrorAction SilentlyContinue; Start-ScheduledTask -TaskName 'TTS job 2060'")
    time.sleep(20)
    while True:
        r = sh('ssh', PC, "(Get-ScheduledTask -TaskName 'TTS job 2060').State", check=False).stdout
        if 'Ready' in r:
            return
        time.sleep(30)


def fetch(path):
    os.makedirs(os.path.dirname(f'{work}/wav/{path}'), exist_ok=True)
    sh('scp', '-q', '-r', f'{PC}:D:/tts_test/job/out/{L.OUT}/{path}', os.path.dirname(f'{work}/wav/{path}') + '/', check=False)


done = set(open(f'{work}/done.txt').read().split()) if os.path.exists(f'{work}/done.txt') else set()
ids = [e for e in L.planned() if e not in done]
log('남은 편', len(ids))


def ready():
    while 'Ready' not in sh('ssh', PC, "(Get-ScheduledTask -TaskName 'TTS job 2060').State", check=False).stdout:
        time.sleep(30)


def pc_refs():
    """PC 에 있는 참고 음성 이름. 목록을 못 읽으면 멈춘다(빈 목록으로 보고 전부 다시 만들지 않게)."""
    r = sh('ssh', PC, "if (Test-Path D:\\tts_test\\job\\out\\ref_fa) { (Get-ChildItem D:\\tts_test\\job\\out\\ref_fa -Filter *.wav).Name }; 'LIST_OK'", check=False).stdout.split()
    if 'LIST_OK' not in r:
        sys.exit('참고 음성 목록을 못 읽음')
    return set(r)


if ids:
    r = sh(sys.executable, f'{HERE}/make_plan.py', *ids)   # 계획이 옛 대본이면 옛 줄을 읽는다(11-24: 60편 모두 옛 계획이었다)
    log(r.stdout.strip())
    c = sh(sys.executable, f'{HERE}/check_plan.py', *ids, check=False)
    if '문제 0 ' not in c.stdout + ' ' or '문제 0' not in r.stdout:
        sys.exit('감정 계획 문제\n' + c.stdout + r.stdout)
    sh(sys.executable, f'{HERE}/make_jobs.py', f'{work}/job', '--refs', *ids)
    vf = f'{work}/job/vox_jobs.json'
    refs = json.load(open(vf, encoding='utf-8')); os.remove(vf)
    have = pc_refs(); todo = [j for j in refs if os.path.basename(j['out']) not in have]
    log('참고 음성', len(refs), '없는 것', len(todo))
    if todo:
        json.dump(todo, open(vf, 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
        ready()
        sh('scp', '-q', vf, f'{PC}:D:/tts_test/job/')
        sh('ssh', PC, "Remove-Item D:\\tts_test\\job\\moss_jobs.json -ErrorAction SilentlyContinue; Start-ScheduledTask -TaskName 'TTS job 2060'")
        time.sleep(20); ready(); os.remove(vf)
        have = pc_refs(); miss = [os.path.basename(j['out']) for j in refs if os.path.basename(j['out']) not in have]
        if miss:
            sys.exit(f'참고 음성 {len(miss)}개 안 만들어짐: {miss[:8]}')
        log('참고 음성 끝')
for i in range(0, len(ids), N):
    eps = ids[i:i + N]
    sh(sys.executable, f'{HERE}/make_jobs.py', f'{work}/job', *eps); pc_run()
    for ep in eps:
        fetch(ep)
    for rnd in range(3):
        # whisper 가 한 파일에서 멈추는 일이 있어(일본어 7시간) 편별 하위 프로세스 + 600초 제한. 넘기면 그 편 재생성본은 버리고 넘어간다.
        tot = 0
        for ep in eps:
            try:
                r = subprocess.run([sys.executable, f'{HERE}/qa.py', f'{work}/wav', ep, '--jobs', f'{work}/job/qa_{ep}.json'], capture_output=True, text=True, timeout=600)
                log(r.stdout.strip() or r.stderr.strip()[-200:])
            except subprocess.TimeoutExpired:
                log('TIMEOUT', ep)
                for f in glob.glob(f'{work}/wav/retake/{ep}/*.wav'):
                    os.remove(f)
        jobs = []
        for ep in eps:
            p = f'{work}/job/qa_{ep}.json'
            if os.path.exists(p):
                jobs += json.load(open(p)); os.remove(p)
        tot = len(jobs)
        if tot == 0:
            break
        json.dump(jobs, open(f'{work}/job/moss_jobs.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=0)
        pc_run()
        for ep in eps:
            fetch(f'retake/{ep}')
    for ep in eps:   # 마지막(3회째) 재생성본도 검사·반영한 뒤 묶는다 — 빠지면 받아만 두고 예전 판을 올린다(11-24, fr a39cf4b)
        try:
            r = subprocess.run([sys.executable, f'{HERE}/qa.py', f'{work}/wav', ep], capture_output=True, text=True, timeout=600)
            log('마지막', r.stdout.strip() or r.stderr.strip()[-200:])
        except subprocess.TimeoutExpired:
            log('TIMEOUT(마지막)', ep)
    for ep in eps:
        r = sh(sys.executable, f'{HERE}/pack.py', f'{work}/wav', ep, '--upload', check=False)
        if r.returncode:
            log('실패', ep, (r.stderr or r.stdout)[-300:]); continue
        log(r.stdout.strip()); open(f'{work}/done.txt', 'a').write(ep + '\n')
log('끝')
