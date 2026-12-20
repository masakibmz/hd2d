"""Index the shipped captures. No retouching, HTTP service or external JS."""
from pathlib import Path
from struct import unpack
import re,json
root=Path(__file__).resolve().parents[2]
photos=root/"实机照片/R9/定版"
work=root/"制作记录/R9/定版"
def names(path):
    return [p.stem for p in sorted((photos/path).glob("*.png"))]
def group(path,labels,rename=None):
    labels=labels.split() if isinstance(labels,str) else labels
    return [[(path+"/" if path else "")+s+".png",rename.get(s,s) if rename else s] for s in labels]
sky=group("界面",["留景·"+t for t in ("晴昼","暮秋黄昏","烟雨","月夜")])
catalog={
    "退亦有方":group("同场","武学前 五键起手 五键回击 五键授盾 实机三鸣 五键三刃 五键三刃飞行 对阵三响 对阵三刃"),
    "第四剑得盾":group("同场","木桩普攻1 木桩普攻2 木桩普攻3 木桩普攻4 第四剑接蓄力 第四剑三刃 第四剑三刃飞行"),
    "护体与交锋":group("同场","真气盾承伤 护体不断蓄 对阵三响 对阵三刃 对阵三刃飞行 常规格挡")+group("图鉴","命中1 命中2 命中3 远距命中1 远距命中2 远距命中3"),
    "出刃与收势":group("图鉴","无盾久按 无盾一斩 无盾收招 无盾一刃 提早收势1 提前松开1 提早收势2 提前松开2 出剑13 出剑20 出剑29 飞行 远距花开"),
    "四向换剑":group("图鉴",[f"{face}换剑{i}" for face in "背正右左" for i in [1,2,3]]),
    "剑谱与设置":group("界面","设置·天时景致 设置·键位掌法 设置·声律观感助战 剑谱·真气盾 设置·按键冲突 设置·改键后 木桩·默认交互 木桩·新交互 木桩·改键教学 试剑坪·改键武学 试剑坪·改键三刃 对阵·改键战斗栏 剑谱·改键后 设置·恢复默认")+group("窗口","月夜·近景与帧率 设置·实测帧率"),
    "晴雨与灯火":sky+group("界面","渡口·雨夜 槐渡镇·檐雨 试剑坪·雨落青石 槐渡镇·暮秋黄昏 渡口·近景 按住观景 设置·烟雨 设置·月夜"),
    "全章回访":group("章节","first asked indoor tea_break bag_coin cat toss journal training martial charged_fourth duelbegin parry defeat won bag_bamboo ending reload",{"first":"街口","asked":"问路","indoor":"茶楼","tea_break":"小憩","bag_coin":"旧铜钱","cat":"摸猫","toss":"许愿","journal":"纪事","training":"试剑木桩","martial":"退亦有方","charged_fourth":"第四剑接蓄力","duelbegin":"切磋","parry":"卸势","defeat":"落败","won":"胜出","bag_bamboo":"竹牌","ending":"尾声","reload":"再入槐渡"}),
    "逐帧对照":group("",sorted(p.stem for p in photos.glob("[0-9][0-9]·*.png"))+["主角·像素动作总览","沈霜·像素动作总览"]),
}
indexed={pic for figs in catalog.values() for pic,_ in figs}
rest=[]
for path in ["图鉴","同场","界面","章节","窗口"]:
    for file,title in group(path,names(path)):
        if file not in indexed:rest.append([file,title])
catalog["其余原图"]=rest
all_pics={pic for figs in catalog.values() for pic,_ in figs}
for pic in all_pics:
    p=photos/pic
    with p.open("rb") as src:
        head=src.read(24)
        assert head[:8]==bytes.fromhex("89504e470d0a1a0a")
        size=unpack(">II",head[16:])
        if "/" in pic:assert size in [(1920,810),(3840,1620)],(pic,size)
assert len(names("图鉴"))==203 and len(catalog["逐帧对照"])==16
assert len(names("同场"))>=30 and len(names("界面"))>=34
log=(work/"实录/movie.log").read_text(encoding='utf8')
cuts={title:int(frame)/60 for frame,title in re.findall(r'^SHOT (\d+) (\S+) ',log,re.M)}
seek={"轻步":"街口待机","四连斩":"四段连斩","第四剑得盾":"第四剑接蓄力","无盾一刃":"无盾蓄力","数字 5":"退亦有方","接锋三刃":"真气盾接锋","太极与处决":"太极卸劲","剑谱":"剑谱","天时":"天时景致","改键":"键位掌法","助战":"声律观感助战"}
marks=[[k,round(cuts[v],3)] for k,v in seek.items()]
source=Path(__file__).with_suffix('.html').read_text(encoding='utf8')
for key,content in [('STILLS',catalog),('FILM',marks),('RIVER',sky),('COUNT',len(all_pics))]:
    source=source.replace('@'+key+'@',json.dumps(content,ensure_ascii=False))
for link in re.findall(r'(?:href|src)="([^"]+)"|url\(\'([^\']+)\'\)',source):
    href=next(v for v in link if v)
    if not href.startswith("#"):assert (photos/href).is_file(),href
(photos/"实机图录.html").write_text(source,encoding="utf8")
print("PASS",len(all_pics),"images,",len(marks),"timestamps,",len(catalog),"groups")
