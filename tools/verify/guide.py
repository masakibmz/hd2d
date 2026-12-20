"""Typeset the Windows quick guide from the same text as its plain-text copy."""
from pathlib import Path
from shutil import copy2
from reportlab.pdfgen.canvas import Canvas
from reportlab.pdfbase import pdfmetrics as pdf
from reportlab.pdfbase.ttfonts import TTFont
from reportlab.lib.colors import HexColor
from pypdf import PdfReader
from fontTools import subset
from fontTools.ttLib import TTFont as OpenType
from fontTools.varLib.instancer import instantiateVariableFont

root=Path(__file__).resolve().parents[2]
work=root/"制作记录/R9/定版"
views=root/"实机照片/R9/定版"
dest=root/"build/R9"
staged=work/"游玩说明.pdf"
assets=work/"说明底稿"
assets.mkdir(exist_ok=True)
song=OpenType(root/"assets/fonts/NotoSerifSC-VF.ttf")
chosen=subset.Subsetter()
chosen.populate(text=Path(__file__).read_text(encoding="utf-8"))
chosen.subset(song)
instantiateVariableFont(song,{"wght":520},inplace=True)
song.save(assets/"GuideSong.ttf")
pdf.registerFont(TTFont("Song",str(assets/"GuideSong.ttf")))
pdf.registerFont(TTFont("Brush",str(root/"assets/fonts/MaShanZheng-Regular.ttf")))

W,H=612,864
left,right=44,568
ink="#173732"
dark="#263732"
muted="#54594d"
red="#983722"
line="#d7c8a9"
c=Canvas(str(staged),pagesize=(W,H),pageCompression=1,invariant=1)
c.setTitle("槐渡问剑　第一章 · 槐渡镇　游玩说明 R9")
c.setAuthor("槐渡问剑")
c.setSubject("行走、试剑、真气盾、设置与取景")
plain=["槐渡问剑　第一章 · 槐渡镇　　R9",""]
def text(x,y,s,px=11.6,color=dark,face="Song",limit=right):
    missing=set(s)-set(map(chr,pdf.getFont(face).face.charWidths))
    assert not missing,(s,missing)
    width=pdf.stringWidth(s,face,px)
    assert x+width<=limit+.1,(s,round(x+width,2),limit)
    c.setFillColor(HexColor(color))
    c.setFont(face,px)
    c.drawString(x,H-y,s)
def rule(y):
    c.setLineWidth(.56)
    c.setStrokeColor(HexColor(line))
    c.line(left,H-y,right,H-y)
def dot(x,y,r=2.6):
    c.setFillColor(HexColor(red))
    c.circle(x,H-y,r,fill=1,stroke=0)
def page(no,title,side):
    c.bookmarkPage(str(no))
    c.addOutlineEntry(title,str(no))
    c.setFillColor(HexColor("#f7f3e8"))
    c.rect(0,0,W,H,fill=1,stroke=0)
    text(left,45,"槐渡问剑    /    第一章 · 槐渡镇",10.4,muted)
    text(479,45,"游玩说明     R9",10.5,red)
    text(41,96,title,38,ink,"Brush")
    cap=41+pdf.stringWidth(title,"Brush",38)+21
    dot(cap,86,3)
    text(cap+13,90,side,12.7,muted)
    plain.extend(["",title+"　·　"+side,""])
    rule(798)
    text(left,824,"槐渡问剑   ·   "+["入镇","试剑","设置"][no-1],10,muted)
    text(512,824,f"0{no}    /    03",10,red)
def section(y,title):
    dot(left+3,y-7)
    text(left+15,y,title,22,ink,"Brush")
    plain.extend(["",title])
def body(y,content,px=11.6,color=dark):
    text(left,y,content,px,color)
    plain.append(content)
def row(y,hotkey,copy):
    text(left,y,hotkey,11.45,red,limit=168)
    text(174,y,copy,11.45)
    plain.append(f"　{hotkey}　　{copy}")
def scene(name,x,y,w,h,source_width=1920,source_height=810):
    # PDF clipping paths preserve the actual rendered image and its proportions.
    path=assets/(Path(name).name+".jpg")
    assert path.is_file(),path
    c.saveState()
    clip=c.beginPath()
    clip.rect(x,H-y-h,w,h)
    c.clipPath(clip,stroke=0,fill=0)
    scale=max(w/source_width,h/source_height)
    ax=x+(w-1920*scale)/2
    ay=H-y-h+(h-810*scale)/2
    c.drawImage(str(path),ax,ay,width=1920*scale,height=810*scale,mask='auto')
    c.restoreState()

page(1,"初入槐渡","青石旧渡，一剑问真形")
scene("界面/留景·暮秋黄昏",left,121,524,211)
body(362,"完整解压后，双击「槐渡问剑.exe」或「启动槐渡问剑.cmd」。请保留同目录的 .pck 和许可。",11.15)
body(385,"初来选「踏入槐渡」，再来选「继续游历」。第一次入镇需稍候片刻，游戏会准备场景与声音。",11.15)
section(429,"街巷与卷册")
row(458,"W A S D","沿街行走，松手收步。在城中按住 Shift 疾跑，反向可折返。")
row(483,"F","与人交谈、进门、细看或喝茶。对话中再按可继续或确认。")
row(508,"W / S　或　鼠标","上下选择。对话里也能点选答案，按空格可补齐当前句。")
row(533,"B","打开行囊、剑谱与纪事。W / S 或 Tab 换页，A / D 或滚轮选物。")
row(558,"Tab","展开或收起当前任务的详情。")
row(583,"Esc","游历或切磋时打开设置。对话、卷册、取景中先返回上一层。")
section(631,"沿街问剑")
row(661,"一　探听","在茶楼找陆三爷，或到杂货铺问孙嫂，打听「四岳真形」。")
row(686,"二　登台","沿北侧石阶上山，到真形观拜访守拙道人。")
row(711,"三　试剑","过牌楼，到镇北竹林向沈霜讨教。得了竹牌，记得回观里复命。")
body(753,"进度自动保存。要返回主菜单，打开设置后按 Home。重新开始需要按提示再次确认。",10.95,muted)
body(774,"下页介绍两种得盾方法。以下均为默认键位，改键后请以游戏内提示和剑谱为准。",10.95,muted)
c.showPage()

page(2,"试剑坪","无名剑法与退亦有方")
for i,label in enumerate(["一　展锋","二　回扫","三　斜压"]):
    x=left+i*177
    scene(f"图鉴/背换剑{i+1}",x,121,170,128,960,738)
    text(x+56,269,label,11,muted)
section(311,"如何蓄出三刃")
row(340,"轻点左键或 R","收势时再点可连出四剑。第四剑挥出，就会获得真气盾。")
row(365,"主键区数字 5","按一次施展「退亦有方」。「出畏之」后连使两次「执讯连连」。")
row(390,"第三剑挥出","真气盾随剑势升起。中途卸势或闪避可撤招，但不会得盾。")
row(415,"长按左键或 R","无盾最多一响一刃。有盾起手可蓄三响，听到几响就能发几刃。")
row(440,"松手发剑","一响即放是一刃，两响即放是两刃，蓄满才有第三道墨云。")
body(479,"练习时，靠近试剑坪木桩。按 5，等青色盾环亮起便按住 R，听足三响再松手。",11.45)
body(503,"也可连点四剑，看到盾环就按住左键。左下显示盾量、余时与可蓄刃数，右下显示武学冷却。",11.2)
section(549,"见招拆招")
row(578,"E　或　轻点右键","白光、红光临身时卸势。若总差半拍，可在设置里选宽松判定。")
row(603,"按住右键","格挡消耗真气。金色重招须闪避。")
row(628,"Shift","向选定方向闪避。闪身后轻点左键或 R，回刺「流云贯日」。")
row(653,"1　或　Q","切磋时施「太极卸劲」。等剑气临身再出手，可借力弹回。")
row(678,"F","对手气竭时靠近处决。切磋落败可重试。")
rule(707)
body(731,"真气盾可抵 24 点伤害，持续 3 秒。再获盾会刷新，盾量不叠加。武学自起手冷却 6 秒。",10.95,muted)
body(752,"护盾会先抵消格挡后的伤害。若伤害超过余盾，剩余部分仍会伤及自身并打断蓄力。",10.95,muted)
body(773,"出刃不消耗盾。只要在有盾时开始蓄力，即使途中时间耗尽，仍能蓄满这一次。",10.95,muted)
c.showPage()

page(3,"设置与取景","按 Esc 打开设置，再按返回")
scene("界面/设置·天时景致",left,121,524,221)
section(383,"天时与键位")
row(413,"天时 · 景致","选晴昼、暮秋黄昏、烟雨或月夜。按住空格看全景，松开返回。")
row(438,"T　/　Y","T 换时辰，Y 切晴雨。也可在黄昏或月夜里听雨。")
row(463,"键位 · 掌法","点选要改的操作，按新键或鼠标键。若键位已占用，先改另一项。")
row(488,"取消与还原","按 Esc 取消本次改键。按退格或点「恢复默认」只还原键位。")
section(533,"声律、观感与助战")
row(562,"音量　/　M","分别调总音量、音乐、刀剑音效、环境氛围。M 切换静音。")
row(587,"显示　/　F11","窗口与无边框全屏切换。可选近景特写、屏幕震动和帧率显示。")
row(612,"卸势判定辅助","标准为 184 毫秒，宽松为 284 毫秒。两档均需主动卸势。")
section(655,"留景")
row(684,"V　/　Home","V 进入取景，W A S D 平移，滚轮推拉，Home 复位，Esc 退出。")
row(709,"[　]　 /　 ,　 .","方括号调焦，逗号和句号调节虚化强度。")
row(734,"P","保存 3840 × 1620 的照片，发行版放在游戏目录的 screenshots 中。")
body(775,"更改即时生效。设置保存在 user://settings.cfg，游戏进度另存于 user://travel.json。",10.9,muted)
c.showPage()
c.save()
doc=PdfReader(str(staged))
assert len(doc.pages)==3
content="\n".join(p.extract_text() for p in doc.pages)
assert all(k in content for k in ["真气盾","退亦有方","184","284","settings.cfg","第四剑","流云贯日","无盾最多一响一刃"])
assert chr(0) not in content
for page in doc.pages:
    for ref in page['/Resources']['/Font'].values():
        font=ref.get_object()
        if font["/Subtype"]=="/TrueType":assert '/FontFile2' in font['/FontDescriptor']
copy2(staged,root/"游玩说明.pdf")
copy2(staged,dest/"游玩说明.pdf")
(dest/"游玩说明.txt").write_text("\n".join(plain).strip()+"\n",encoding='utf-8-sig',newline='\r\n')
print("PASS",len(doc.pages),"pages",len(content),"characters",staged.stat().st_size,"bytes")
