from pathlib import Path
import csv,json,statistics
from collections import Counter
d=Path(__file__).resolve().parents[2]/"制作记录/R9/定版"
cases={"R9 解压版 · 长测":"解压长测/soak.csv","R9 解压版 · 复验":"解压复验/soak.csv",
       "R9 工程 · 长测":"工程长测/soak.csv","R9 工程 · 诊断":"练剑诊断/soak.csv",
       "设置重绘优化前 · 诊断":"初测诊断/release_frames.csv",
       "历史 · 上轮工程":"../工程终测/soak.csv","历史 · 旧试包":"../发行长测/soak.csv"}
cases={label:file for label,file in cases.items() if (d/file).exists()}
labels={"town":"主街","crossing":"换景","practice":"练剑","duel":"对决","folio":"行囊","settings":"设置"}
def measures(values):
    n=len(values)
    a=sorted(values)
    at=lambda p: round(a[int(n*p)],3)
    return [n,round(sum(values)*.001,3),round(1000/statistics.mean(a),2),at(.5),at(.95),at(.99),at(.999),round(a[-1],3),sum(x>10 for x in a),sum(x>16.667 for x in a)]
def windows(values):
    import bisect, itertools
    elapsed=list(itertools.accumulate((round(v*1000) for v in values),initial=0))
    counts=[bisect.bisect_right(elapsed,t+1_000_000)-index-1 for index,t in enumerate(elapsed) if t+1_000_000<=elapsed[-1]]
    slowest=min(counts)
    longest=max((sum(1 for _ in group) for over,group in itertools.groupby(values,lambda x:x>10) if over),default=0)
    return dict(windows=len(counts),min_frames=slowest,from_us=elapsed[counts.index(slowest)],longest_over_10ms=longest)
def collect(path):
    rows=list(csv.DictReader((d/path).open(encoding="utf-8-sig")))
    spans=[]
    for i,row in enumerate(rows):
        key=row["stage"]
        if not spans or spans[-1][0]!=key:spans.append([key,i,1])
        else:spans[-1][2]+=1
    ds=[float(r["ms"]) for r in rows]
    times={k:measures([x for x,r in zip(ds,rows) if r["stage"]==k]) for k in labels if any(r['stage']==k for r in rows)}
    times["all"]=measures(ds)
    worst=ds.index(max(ds))
    clocks=["wait_ms","logic_ms","submit_ms","gpu_ms","render_cpu_ms"]
    all_clocks={}
    for name in clocks:
        if name not in rows[0]:continue
        times_for_clock=[float(r[name]) for r in rows if float(r[name])>=0.]
        if not times_for_clock:continue
        values=sorted(times_for_clock)
        all_clocks[name]=[round(statistics.mean(values),3),round(values[int(.99*len(values))],3),round(values[-1],3)]
    tallest={k:round(float(rows[worst][k]),3) for k in all_clocks}
    indicators=("flecks","ghosts","nodes","waves")
    counts={k:[min(int(r[k]) for r in rows),max(int(r[k]) for r in rows)] for k in indicators if k in rows[0]}
    slow=Counter(r['stage'] for r in rows if float(r['ms'])>16.667)
    perf=dict(rolling_second=windows(ds),stats=times,spans=spans,worst=worst+1,
              worst_state=rows[worst]["stage"]+" / "+rows[worst]["actor"]+" / "+rows[worst]["opponent"],
              states=Counter([r["actor"] for r in rows]),dt=[round(x,3) for x in ds],
              costs_mean_p99_max=all_clocks,worst_costs=tallest,pool_min_max=counts,slow_frames=slow)
    if all_clocks:
        perf['by_stage']={}
        for stage in times:
            if stage=='all':continue
            subset=[r for r in rows if r['stage']==stage]
            perf['by_stage'][stage]={}
            for name in all_clocks:
                t=sorted(float(r[name]) for r in subset if float(r[name])>=0.)
                perf['by_stage'][stage][name]=[round(statistics.mean(t),3),round(t[int(.99*len(t))],3),round(t[-1],3)]
    return perf
data={k:collect(file) for k,file in cases.items()}
summary={k:{i:t for i,t in v.items() if i!="dt"} for k,v in data.items()}
(d/"帧统计.json").write_text(json.dumps(summary,ensure_ascii=False,indent=2),encoding="utf8")
for k,v in data.items():
    print(k,v["stats"]["all"],v["rolling_second"]["min_frames"],v['worst_state'],v['worst_costs'],v['slow_frames'])
template="""<!DOCTYPE html>
<html lang="zh-Hans">
<meta charset=utf-8>
<meta name=viewport content="width=device-width, initial-scale=1">
<title>槐渡问剑 · 逐帧耗时</title>
<style>
body{color:#212927;background:#f5f1e7;font:520 17px/1.6 song,SimSun,serif;margin:3.2vw auto;width:min(94%,1360px)}
@font-face{font-family:song;src:url("../../../assets/fonts/NotoSerifSC-VF.ttf");font-weight:200 900}
@font-face{font-family:mo;src:url("../../../assets/fonts/MaShanZheng-Regular.ttf")}
h1{font:clamp(28px,4.4vw,55px)/1.18 mo,KaiTi,serif;margin:0}main{display:flex;justify-content:space-between;align-items:center;gap:.6em;flex-wrap:wrap}
h1 small{font:540 22px song,SimSun,serif;letter-spacing:.1em}select{font:inherit;background:none;padding:.35em .7em;color:#772c21;border:1px solid #c5bca8}
span{color:#782d21}canvas{display:block;width:100%;height:332px;cursor:crosshair}
#track{font-size:16px;font-family:monospace;height:1.9em;margin:.5em}
table{width:100%;text-align:right;font:15px/1.9 Consolas,song,monospace;border-collapse:collapse}
th,td{padding:.24rem .68rem;white-space:nowrap}th:first-child,td:first-child{text-align:left}
thead,tr:last-child{border-bottom:1px solid #b6aa94}tbody tr:last-child{font-weight:bold;border-top:1px solid #b6aa94}td:nth-last-child(-n+2){color:#933721}
p{max-width:78em;font-size:16px;color:#5e5b50}a{color:#7f3227;margin-right:1.5em}
#fig{overflow-x:auto}#caption{font-size:18px} #costs{padding:.8em 0;border-top:1px solid #b6aa94;margin:1em 0}
#track{height:auto;min-height:1.9em} #plot:focus-visible{outline:1px solid #a84025}
</style>
<main><h1>槐渡问剑 <small>逐帧耗时</small></h1><select id="take" aria-label="测试轮次"></select></main>
<p>Godot 4.5.2 · Forward+ · NVIDIA GeForce RTX 5060 · 1920 × 810 · 上限 144 FPS · 垂直同步开启</p>
<div id="caption"></div>
<canvas id="plot" tabindex="0" aria-label="逐帧耗时，单位毫秒，方向键逐帧查看"></canvas>
<div id="track"></div>
<div id="fig"><table>
<thead><tr><th>场景</th><th>帧数</th><th>秒</th><th>平均 FPS</th><th>中位 ms</th><th>P95</th><th>P99</th><th>P99.9</th><th>最长 ms</th><th>＞10 ms</th><th>＞16.67 ms</th></tr></thead>
<tbody id="results"></tbody>
</table></div>
<div id="costs"></div>
<p>横轴为帧序号，悬停、点按或用左右键查看帧时。绿色线为 100 FPS 的 10 毫秒预算，赭色线为 60 FPS 的 16.67 毫秒预算。画布按每帧原值绘制，横向多帧共用一个像素时保留最高值。</p>
<p>从进入可操作界面后连续测量两次渲染结束之间的墙钟时间，包含输入、游戏逻辑、渲染提交及等待。排除启动载入和预热，测量期间不截图、不录屏，记录留在内存，跑完写出。平均 FPS 用总帧数除以总用时，P99 表示 99% 的帧在该时间内完成。以每个渲染帧的边界为起点，统计随后一秒内实际完成的帧数。末尾不足一秒的片段只计入整段统计。</p>
<p>帧间等待包含限帧和系统调度。逻辑段从场景树开始处理到绘制前，提交段从绘制前到绘制后，含驱动等待。只有诊断轮另开视口计时，GPU 与 CPU 可能异步并行，不能与各段相加。历史轮次使用旧规则，缺少设置页和两路授盾训练，供排查时参考。</p>
<p><a href="../../../实机照片/R9/定版/实机图录.html">回实机图录</a><a href="帧统计.json">统计数据</a><a id="csv">本轮逐帧 CSV</a></p>
<script>
const db=DATA_HERE, stages=LABELS_HERE, src=MAP_HERE, c=document.querySelector('#plot'), s=document.querySelector('#take')
for(const k of Object.keys(db))s.add(new Option(k,k))
const colors={town:'#41625a',crossing:'#915b29',practice:'#3f556d',duel:'#8c4833',folio:'#6e6259',settings:'#726386'}
const sections={wait_ms:'帧间等待',logic_ms:'逻辑和界面',submit_ms:'提交及等待',gpu_ms:'视口 GPU',render_cpu_ms:'视口 CPU'}
let sel=-1
function update(){
 let d=db[s.value], a=d.stats.all
 document.querySelector('#csv').href=src[s.value]
 document.querySelector('#caption').innerHTML='平均 <span>'+a[2]+' FPS</span>　P99 <span>'+a[5]+' ms</span>　最长一帧 <span>'+a[7]+' ms</span>　出现在第 '+d.worst+' 帧<br>最慢一秒 <span>'+d.rolling_second.min_frames+' 帧</span>　连续超过 10 毫秒最多 <span>'+d.rolling_second.longest_over_10ms+' 帧</span>'
 document.querySelector('#results').innerHTML=Object.entries(d.stats).map(([k,row])=>'<tr><td>'+(stages[k]||'全程')+'</td>'+row.map(x=>'<td>'+x+'</td>').join('')+'</tr>').join('')
 const groups=Object.entries(d.costs_mean_p99_max)
 document.getElementById('costs').innerHTML=groups.length?'<b>最长一帧</b>　'+stages[d.worst_state.split(" / ")[0]]+'　'+Object.entries(d.worst_costs).slice(0,3).map(([key,t])=>sections[key]+' '+t.toFixed(3)+' ms').join('　')+'<br><b>各段 P99</b>　'+groups.map(([key,t])=>sections[key]+' '+t[1].toFixed(3)+' ms').join('　'):'历史数据只记录总帧时。'
 sel=d.worst-1;draw()
}
function draw(){
 const d=db[s.value],z=window.devicePixelRatio||1
 const w=c.clientWidth,h=c.clientHeight, W=w-65, H=h-53, n=d.dt.length
 c.width=w*z;c.height=h*z
 const g=c.getContext("2d");g.scale(z,z)
 let hi=Math.max(20,Math.ceil(d.stats.all[7]/5)*5), y=t=>h-17-H*t/hi, x=i=>48+i*W/n
 g.font='14px Consolas,song,monospace';g.textAlign='center'
 for(let [stage,start,length] of d.spans){
  let a=x(start),b=x(start+length)
  g.fillStyle=colors[stage];g.fillRect(a,14,b-a-1,4)
  if(b-a>38)g.fillText(stages[stage],(a+b)/2,34)
 }
 for(let t of [0,5,10,16.67,hi]){
  g.fillStyle=t===10?'#1f796c':t===16.67?'#91311e':'#726b5a'
  g.fillText(t,20,y(t)+4);g.fillRect(x(0),y(t),W,.8)
 }
 for(let [k,start,len] of d.spans){
  g.fillStyle=colors[k];g.globalAlpha=.69
  for(let j=start;j<start+len;j++)g.fillRect(x(j),y(d.dt[j]),Math.max(1,W/n),y(0)-y(d.dt[j]))
 }
 g.globalAlpha=1
 if(sel>=0&&sel<n){
  g.fillStyle='#9d321c';g.fillRect(x(sel),38,1,H)
  g.beginPath();g.arc(x(sel),y(d.dt[sel]),4,0,7);g.fill()
  let stage=d.spans.find(v=>sel>=v[1] && sel<v[1]+v[2])[0]
  document.querySelector('#track').textContent=stages[stage]+' · 第 '+(sel+1)+' 帧　'+d.dt[sel].toFixed(3)+' ms'
 }
}
function inspect(e){sel=Math.max(0,Math.min(db[s.value].dt.length-1,Math.floor((e.offsetX-48)/(c.clientWidth-65)*db[s.value].dt.length)));draw()}
c.addEventListener('pointermove',inspect);c.addEventListener('pointerdown',inspect)
c.addEventListener('keydown',e=>{if(!['ArrowLeft','ArrowRight'].includes(e.key))return;e.preventDefault();sel=Math.max(0,Math.min(db[s.value].dt.length-1,sel+(e.key==='ArrowLeft'?-1:1)));draw()})
s.onchange=update;window.onresize=draw;update();document.fonts.ready.then(draw)
</script></html>"""
(d/"帧耗时.html").write_text(template.replace("DATA_HERE",json.dumps(data,ensure_ascii=False)).replace("LABELS_HERE",json.dumps(labels,ensure_ascii=False)).replace("MAP_HERE",json.dumps(cases,ensure_ascii=False)),encoding="utf8")

