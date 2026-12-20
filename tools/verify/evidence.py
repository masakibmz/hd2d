"""Audit the R9 release, diagnostic logs and deterministic screenshot pairs."""
from pathlib import Path
import json,re,hashlib,csv,statistics,zipfile
from collections import Counter
root=Path(__file__).resolve().parents[2]
work=root/'制作记录/R9/定版'
photos=root/'实机照片/R9/定版'
zip_path=root/'build/槐渡问剑_第一章_Windows_x64_R9.zip'
outdir=root/'制作记录/R9/发行复测'
def digest(path):
    with path.open("rb") as stream:
        return hashlib.file_digest(stream,"sha256").hexdigest()
def get(rel):
    return re.sub(r'\x1b\[[0-9;]*m','',(work/rel).read_text(encoding='utf-8-sig'))
def verified(file,text):
    log=get(file)
    assert text in log,(file,text)
    assert not re.search(r'(?:SCRIPT ERROR|(?:^|\n)(?:ERROR|WARNING|BAD |FAIL ))',log),file
    return log

logs={
    "动作检查.log":"1110 cels; 0 faults.",
    "图集检查.log":"两张精灵表均通过检查",
    "动作取景/shots.log":"END 203 shots 0 failures",
    "录音复核.log":"PASS · 14 / 14",
    "实录/movie.log":"REEL 41 []",
    "实录/解码.log":"frame= 4866",
    "导出.log":"[ DONE ] savepack",
    "发行正常启动.log":"HUAIDU 4.5.2-stable",
    "同场复测/visible.log":"CHECKS 408 FAILED []",
    "界面定测/settings.log":"SETTINGS checks=352 failures=0 shots=34",
    "解压同场/visible.log":"CHECKS 408 FAILED []",
    "解压设置/settings.log":"SETTINGS checks=352 failures=0 shots=34",
    "解压窗口/window.log":"WINDOW checks=14 restart=false failures=[]",
    "解压窗口/restart.log":"WINDOW checks=5 restart=true failures=[]",
    "压缩校验.log":"PASS 14 "
}
for mode in ["工程","解压"]:
    logs[mode+"时序/clockwork.log"]="CLOCKWORK tests=14809 failures=0"
    logs[mode+"章节/journey.log"]="VERDICT PASS 98 FAIL 0 [] meters 253"
for mode in ["初测诊断","练剑诊断","工程长测","解压长测","解压复验"]:
    if mode=="解压复验" and not (work/mode).is_dir():continue
    logs[mode+"/performance.log"]=" failures []"
for name,expected in logs.items():verified(name,expected)
print("LOGS",len(logs),"clean")
required=("preferences.gdc","ink_settings.gdc","cast.gdc","duel_hud.gdc","hero_wuxia.png","rival_wuxia.png",
          "chime1_01.wav","chime2_01.wav","chime3_01.wav","data/卷册.json","data/文案剧本.json")
exp=get("导出.log")
for asset in required:assert asset in exp,asset
assert not any(f"res://{excluded}/" in exp for excluded in ["tools","制作记录","实机照片","screenshots","build"])
assert digest(root/"游玩说明.pdf")==digest(root/"build/R9/游玩说明.pdf")
with zipfile.ZipFile(zip_path) as z:
    assert len(z.namelist())==14 and not z.testzip()
    for name in z.namelist():
        assert digest(outdir/name)==digest(root/"build/R9"/name.split("/",1)[1])
assert digest(zip_path) in get("压缩校验.log")
print("RELEASE",zip_path.stat().st_size,digest(zip_path))
def photos_in(directory):
    return {("留影" if re.match(r"^20\d\d-",p.name) else p.stem):digest(p) for p in directory.glob("*.png")}
pairs=[("同场",photos/"同场复测",photos/"同场",30),("设置",photos/"界面",photos/"解压设置",34),
       ("章节",work/"工程章节/route_run",work/"解压章节/route_run",25)]
for label,source,target,n in pairs:
    if not source.exists():source=work/"过程截图"/source.name
    if not target.exists():target=work/"过程截图"/target.name
    a,b=photos_in(source),photos_in(target)
    assert len(a)==n and len(b)==n and a.keys()==b.keys()
    different=[k for k in a if a[k]!=b[k]]
    print("PNG",label,"identical",n-len(different),"/",n,"different",different)
    assert not different
assert len(photos_in(photos/"图鉴"))==203
assert len(photos_in(photos/"章节"))==25
assert len(photos_in(photos/"窗口"))==2
assert len(list(photos.glob("[0-9][0-9]·*.png")))==14
print("GALLERY",sum(len(list((photos/d).glob("*.png"))) for d in ["","图鉴","同场","章节","界面","窗口"]))
def old_bottleneck():
    text=get("../工程终测/performance.log")
    pipes=[int(line.split()[4]) for line in text.splitlines() if line.startswith("PIPE ")]
    for stage in ("practice","duel"):
        sample=[]
        for line in text.splitlines():
            if not line.startswith("SLOW "):continue
            parts=line.split()
            if parts[3]!=stage or float(parts[2])<=16.667:continue
            sample.append((int(parts[1]),[int(v)/1000 for v in re.findall(r"/us=(\d+)",line)]))
        major=Counter(r.index(max(r)) for _,r in sample)
        med=[round(statistics.median([r[i] for _,r in sample]),3) for i in range(3)]
        near_pipe=sum(min(abs(frame-i) for i in pipes)<=2 for frame,_ in sample)
        print("HISTORY",stage,len(sample),"dominant sections",major,"median wait/logic/submit",med,"within two pipeline frames",near_pipe)
old_bottleneck()
records=json.loads(get("帧统计.json"))
for label,run in records.items():
    if not label.startswith("R9"):continue
    print("FRAMES",label,run['stats']['all'],"rolling 1s min",run['rolling_second']['min_frames'],
          "worst",run['worst_state'],run['worst_costs'],"slow",run["slow_frames"])
print("PASS R9")
