const $=id=>document.getElementById(id);
const many=q=>[...document.querySelectorAll(q)];
const model={mode:'walk',dye:0,face:0,near:false,dark:false,actual:false,t:0,focus:-1,
 playing:true,speed:1,loop:true};
const speedList=[.25,.5,1];
const dirs=Array.from({length:8},(_,i)=>shot('walk',i));
let seq,last=0,oldUi='',lastSteps='',detailPhase=0,dirty=true;
const flags=(id,n)=>many('#'+id+' > button').forEach((b,i)=>set(b,i===n));
function set(b,isOn){
  const v=String(isOn);if(b.getAttribute('aria-pressed')!==v)b.setAttribute('aria-pressed',v);
}
function bind(id,fn){
  many('#'+id+' > button').forEach((b,i)=>b.onclick=()=>fn(i));
}
function tickControls(){
  const m=model;
  flags('modes',cards.indexOf(m.mode));flags('speed',speedList.indexOf(m.speed));
  flags('forge',m.dye);flags('choose',m.dye);flags('size',+m.actual);flags('distance',+m.near);flags('light',+m.dark);
  set($('loop'),m.loop);
  $('play').innerHTML='<svg viewBox="0 0 24 24" style="fill:currentColor;stroke:none">'+(m.playing?'<path d="M6 4h4v16H6zM14 4h4v16h-4z"/>':'<path d="M6 3v18l15-9Z"/>')+'</svg>';
  $('play').setAttribute('aria-label',m.playing?'暂停':'播放');
  $('distance').hidden=!seq.echo;$('tracing').hidden=!seq.tracks.length;
  $('guide').textContent=seq.mode==='turn'?'点选转身起点':seq.tracks.length?'点选出剑朝向':'点选朝向';
  $('origin').textContent=seq.echo?'松手后 · 毫秒，按桩距估算往返':'按 2 后 · 毫秒，回旋仅作表现';
  document.documentElement.style.setProperty('--dye',Steel.hues[m.dye].sky);
  $('steel').textContent=Steel.hues[m.dye].name;
  dirty=true;oldUi='';last=0;
}
function jump(t,play=false){
  model.t=clamp(t,0,seq.duration);model.playing=play;tickControls();paintPlayer();
}
function toggle(){
  const m=model;jump(m.t>=seq.duration?0:m.t,!m.playing);
}
function step(k){jump(model.t+k*1000/60)}
function populate(){
  const m=model;
  $('modes').innerHTML=pattern.map((txt,i)=>'<button data-mode="'+cards[i]+'"><span>'+['壹','贰','叁','肆'][i]+'</span>'+txt+'</button>').join('');
  $('forge').innerHTML=Steel.hues.map((h,i)=>'<button class="blade" style="--color:'+h.sky+'" title="换用'+h.name+'"><span class="swatch"><b>'+h.name+'</b><small>'+h.stone+'</small></span><div class="sample"><span>常态</span><canvas></canvas></div><div class="sample"><span>点亮</span><canvas></canvas></div></button>').join('');
  $('directions').innerHTML=names.map((s,i)=>'<button class="dir" title="'+s+'"><canvas></canvas><span><b>'+arrows[i]+'</b>'+s+'</span></button>').join('');
  bind('modes',i=>{
    if(m.mode===cards[i]){jump(0,true);return}
    const moving=i>1,was=m.mode==='echo'||m.mode==='pass';
    if(moving!==was)m.face=moving?2:0;
    m.mode=cards[i];m.focus=-1;rebuild();jump(0,true);
  });
  const metal=i=>{m.dye=i;tickControls();paintPlayer()};
  bind('forge',metal);bind('choose',metal);
  bind('directions',i=>{m.face=i;rebuild();jump(m.mode==='turn'?0:m.t,m.playing)});
  bind('distance',i=>{m.near=!!i;rebuild();jump(m.t,m.playing)});
  bind('size',i=>{m.actual=!!i;tickControls()});
  bind('light',i=>{m.dark=!!i;tickControls()});
  bind('speed',i=>{m.speed=speedList[i];tickControls()});
  $('loop').onclick=()=>{m.loop=!m.loop;tickControls()};
  $('play').onclick=toggle;$('stage').onclick=toggle;
  $('next').onclick=()=>step(1);$('prev').onclick=()=>step(-1);
  $('restart').onclick=()=>jump(0,true);
  $('time').oninput=e=>jump(+e.target.value);
  $('zoom').onclick=()=>{$('detail').showModal();dirty=true;oldUi=''};
  $('close').onclick=()=>$('detail').close();
  $('detail').onclose=()=>{last=0;dirty=true;oldUi=''};
  $('detail').onclick=e=>{if(e.target===$('detail'))$('detail').close()};
  addEventListener('keydown',e=>{
    if(e.ctrlKey||e.altKey||e.metaKey||$('detail').open)return;
    if(e.key===' '){e.preventDefault();if(!e.repeat)toggle()}
    if(e.key==='ArrowRight'||e.key==='ArrowLeft'){e.preventDefault();step(e.key==='ArrowRight'?1:-1)}
    if(/^[1-4]$/.test(e.key))$('modes').children[Number(e.key)-1].click();
  });
  addEventListener('resize',()=>{dirty=true;lastSteps=''});
  document.addEventListener('visibilitychange',()=>{last=0});
  for(const el of many('.icon[title]'))el.setAttribute('aria-label',el.title);
}
function rebuild(){
  const m=model;
  seq=shot(m.mode,m.face,m.near);
  $('time').max=seq.duration;
  $('beats').innerHTML=seq.note.map(([n,txt])=>'<button title="'+Math.round(n)+' ms">'+txt+'</button>').join('');
  bind('beats',i=>jump(seq.note[i][0]));
  const marks=seq.tracks.length?seq.tracks.flatMap(v=>[v.leave,v.hit,v.dock]).concat(seq.start):seq.note.map(x=>x[0]);
  $('rail').innerHTML=marks.map(n=>'<span style="left:'+n/seq.duration*100+'%"></span>').join('');
  $('tracks').replaceChildren();
  for(const h of seq.tracks){
    const lane=document.createElement('div');lane.className='track';$('tracks').append(lane);
    const solo=document.createElement('button');solo.className='single';solo.textContent=['一','二','三'][h.i]+'剑';
    solo.title='突出这把剑的轨迹，再点取消';lane.append(solo);
    solo.onclick=()=>{m.focus=m.focus===h.i?-1:h.i;tickControls()};
    lane.append(document.createElement('output'));
    const nodes=[[h.leave,'离背'],[h.hit,'命中'],[h.bend,'折返']];
    if(h.back)nodes.push([h.back,'回击']);
    nodes.push([h.dock,'归背']);
    for(const [time,text] of nodes){
      const b=document.createElement('button');b.innerHTML=text+'<span>+'+Math.round(time-seq.start)+'</span>';
      b.dataset.time=time;
      b.onclick=()=>{m.focus=h.i;jump(time)};lane.append(b);
    }
  }
  tickControls();
}
function pointUi(p,list,count,z){
  const m=model, t=m.t;
  const n=heading(p.a),state=n+p.text+count+list.filter(v=>v.lit).length+seq.tracks.map(v=>status(seq,t,v.i)+(t>=v.back?'·':'')).join('/')+seq.note.findLastIndex(v=>v[0]<=t);
  const stamp=k=>(k/1000).toFixed(3);
  $('clock').innerHTML='<b>'+stamp(t)+'</b> / '+stamp(seq.duration)+' s';
  $('time').value=Math.round(t);$('rail').style.setProperty('--pc',100*t/seq.duration+'%');
  if(state===oldUi)return;
  oldUi=state;
  $('bearing').innerHTML='<i>'+arrows[n]+'</i>'+names[n];
  $('action').textContent=p.text;
  $('onBack').textContent=count;$('away').textContent=3-count;
  let label=Steel.hues[m.dye].stone;
  const lit=list.filter(q=>q.lit).length;
  if(lit>0&&count===3)label='点亮 '+lit+' / 3';
  if(count!==3)label=seq.pass?'三锋追斩':'听鸣回锋';
  if(m.actual)label=z<gameScale-.01?'适屏 '+Math.round(z/gameScale*100)+'%':'原寸 1×';
  $('legend').textContent=label;
  many('.marks b').forEach((b,i)=>b.classList.toggle('away',outside(seq.tracks[i],t)));
  flags('directions',seq.mode==='turn'?n:m.face);
  flags('beats',seq.note.findLastIndex(v=>v[0]<=t));
  many('.track').forEach((line,i)=>{
    line.querySelector('output').textContent=status(seq,t,i);
    set(line.querySelector('.single'),m.focus===i);
    const btn=[...line.querySelectorAll('button[data-time]')];
    const ix=btn.findLastIndex(b=>+b.dataset.time<=t);
    btn.forEach((b,k)=>b.classList.toggle('picked',ix===k));
  });
}
function canvas2d(c,ratio){
  const r=ratio||Math.min(devicePixelRatio||1,2);
  const w=c.clientWidth,h=c.clientHeight;
  if(!w||!h)return;
  const W=Math.round(w*r),H=Math.round(h*r);
  if(c.width!==W||c.height!==H){c.width=W;c.height=H}
  const g=c.getContext('2d');
  g.setTransform(W/w,0,0,H/h,0,0);g.clearRect(0,0,w,h);
  return [g,w,h];
}
function sample(c,dye,on,phase,real=false){
  const dims=canvas2d(c,Math.max(2,devicePixelRatio));
  if(!dims)return;
  const [g,w,h]=dims;
  const size=real?swordSpan*gameScale/350:Math.min(w/383,h/51);
  g.save();g.translate(w*.5-104.5*size,h*.5);g.scale(size,size);
  Steel.draw(g,dye,on,phase);g.restore();
}
function thumbnails(){
  const m=model;
  let k=Math.floor(m.t*.012),tag=k+'|'+m.dye+'|'+m.dark;
  if(!dirty&&tag===lastSteps)return;
  lastSteps=tag;
  let z;
  many('#directions canvas').forEach((c,i)=>{
    const [g,w,h]=canvas2d(c);
    z=Math.min(gameScale,h/83,w/84);
    const t=(k%8)*1000/12+.01,s=dirs[i],{list,p}=frame(s,t,m.dye);
    g.save();g.translate(w*.5-z*(p.face===1?4*p.flip:3),h*.5+36.5*z);g.scale(z,z);
    foot(g,p.at);carry(g,s,p,t,m.dye,list);g.restore();
  });
  $('scaleNote').textContent=z<gameScale-.01?'适屏 '+Math.round(z/gameScale*100)+'%':'听潮坪 · 约 1×';
  $('scaleNote').title='按 1920 × 810 默认听潮坪镜头估算，每个角色像素约 '+gameScale.toFixed(2)+' 像素。';
}
let lastSample=-200;
function paintPlayer(){
  const m=model,modal=$('detail').open;
  if(modal){
    many('#inspect canvas').forEach((c,i)=>sample(c,m.dye,i,detailPhase));
    many('#actualBlades canvas').forEach((c,i)=>sample(c,m.dye,i,detailPhase,true));
    return;
  }
  const [g,w,h]=canvas2d($('stage'));
  const {p,list,count,z}=render(g,w,h,seq,m.t,m.dye,m);
  pointUi(p,list,count,z);
  if(dirty||abs(lastSample-m.t)>=40){
    lastSample=m.t;
    many('#forge canvas').forEach((c,i)=>sample(c,i>>1,i%2,m.t*(i%2?.00068:.00029)+.11*(i>>1)));
  }
  thumbnails();dirty=false;
}
function update(now){
  const dt=last?Math.min(100,now-last):0;last=now;
  const m=model;
  if($('detail').open){detailPhase+=dt*.00054;paintPlayer()}
  else if(m.playing&&!document.hidden){
    m.t+=dt*m.speed;
    if(m.t>=seq.duration){
      if(m.loop)m.t%=seq.duration;
      else {m.playing=false;m.t=seq.duration;tickControls()}
    }
    paintPlayer();
  }else if(dirty)paintPlayer();
  requestAnimationFrame(update);
}
async function run(){
  await Promise.all(['hero','court','post'].map(async name=>{
    const img=new Image();img.src=ASSETS[name];await img.decode();images[name]=img;
  }));
  images.stone=createStone();
  populate();rebuild();paintPlayer();window.loaded=true;
  requestAnimationFrame(update);
}
run().catch(error=>{
  $('error').textContent='载入失败 · '+error.message;$('error').hidden=false;console.error(error);
});
