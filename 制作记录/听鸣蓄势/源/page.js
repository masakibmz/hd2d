const $=id=>document.getElementById(id);
const labels={W:'朝左',E:'朝右',S:'朝前 · 南',N:'朝后 · 北'};
const checkpoint=[[0,'背剑'],[400,'按下'],[796,'一刃',396],[1206,'二刃',806],[1619,'三刃',1219],[2140,'满蓄'],[3270,'归背']];
const state={face:'N',dye:0,t:0,dark:false,plain:false,playing:true,manual:false,speed:1};
const {directions,sequence,SIZE,SOLE,palette}=ASSETS;
const frames={};
const tag=(el,v)=>{if(el.getAttribute('aria-pressed')!==String(v))el.setAttribute('aria-pressed',v)};
function unpack(cel,base){
  const c=surface(SIZE,SIZE), g=c.getContext('2d'),p=g.createImageData(SIZE,SIZE);
  if(base)p.data.set(base);
  const s=atob(cel.body);
  for(let k=0;k<s.length;k+=3){
    const at=s.charCodeAt(k)+256*s.charCodeAt(k+1),col=palette[s.charCodeAt(k+2)];
    p.data.set(col,at*4);
  }
  g.putImageData(p,0,0);
  return {c,rgba:p.data};
}
function prepare(){
  for(const key of directions){
    frames[key]=ASSETS.data[key].map(row=>{
      let base;
      return row.map((cel,id)=>{
        const frame=unpack(cel,base);
        if(id===0)base=frame.rgba;
        return {image:frame.c,hand:vec(cel.hand[0]+.5,cel.hand[1]-1.5),
          feet:cel.feet.map(([x,y])=>vec(x+.5,y)),off:cel.off,tip:cel.tip};
      });
    });
  }
}
function fighter(g,cel){
  g.save();g.imageSmoothingEnabled=false;
  g.drawImage(cel.image,-SOLE[0],-SOLE[1]);g.restore();
}
function contact(g,cel){
  const [a,b]=cel.feet;
  oval(g,mix(a,b,.5),24,6,'#06101687');
  for(const p of [a,b]){
    oval(g,p,10,2.8,'#020912e7');oval(g,p,7,1.5,'#080910d8');
  }
}
function box(c){
  const w=c.clientWidth,h=c.clientHeight,dpr=Math.min(window.devicePixelRatio||1,2);
  const W=Math.round(w*dpr),H=Math.round(h*dpr);
  if(c.width!==W||c.height!==H){c.width=W;c.height=H}
  const g=c.getContext('2d');
  g.setTransform(W/w,0,0,H/h,0,0);
  g.clearRect(0,0,w,h);
  return [g,w,h];
}
function population(face,id,t,clock=t){
  const ms=heldTime(t);
  const blades=[0,1,2].map(i=>placement(face,i,ms,clock));
  if(t>=2550)for(const q of blades){q.flash=0;q.light=smooth(0,100,q.age)}
  const index=frameAt(ms>=1219&&t===2549?ms+Math.max(0,clock-t):ms),cel=frames[face][index][id];
  return {ms,blades,index,cel,lit:blades.filter(q=>q.lit).length};
}
function scene(g,w,h,face,id,t,options={}){
  const {plain=false,dark=false,clock=t}=options;
  const cast=population(face,id,t,clock),{ms,blades,cel}=cast;
  const zoom=plain?Math.min(h/77,w/115):Math.min(h/139,w/187);
  const z=options.zoom||zoom;
  const dx=plain?({W:6,E:-6,S:0,N:6})[face]:0;
  const x=Math.round(w/2+dx*z),y=Math.round(h/2+(plain?26:face==='N'?37:face==='S'?22:30)*z);
  g.save();g.beginPath();g.rect(0,0,w,h);g.clip();
  groundLayer(g,w,h,x,y,z,dark);
  g.translate(x,y);g.scale(z,z);
  if(!plain){
    formation(g,blades,ms,clock,false);
    for(const q of blades)trail(g,face,q,ms,clock,id);
    for(const q of blades)if(!q.inFront)suspended(g,q,clock,id);
  }
  contact(g,cel);fighter(g,cel);
  if(!plain){
    formation(g,blades,ms,clock,true);
    strings(g,blades,cel.hand);
    for(const q of blades)if(q.inFront)suspended(g,q,clock,id);
  }
  g.restore();return cast;
}
function portrait(g,w,h,face,id,index,z){
  const cel=frames[face][index][id];
  const x=Math.round(w*.5+({W:6,E:-6,S:1,N:5})[face]*z),y=Math.round(h*.5+26*z);
  g.save();g.beginPath();g.rect(0,0,w,h);g.clip();
  g.translate(x,y);g.scale(z,z);contact(g,cel);fighter(g,cel);g.restore();
}
let dirty=true,oldThumb='',last;
function group(id,ix){[...$(id).children].forEach((b,i)=>tag(b,ix===i))}
function sync(){
  const s=state;
  group('mode',+s.plain);group('speed',[.25,.5,1].indexOf(s.speed));group('bg',+s.dark);
  group('gear',s.dye);group('dirs',directions.indexOf(s.face));
  $('play').textContent=s.playing?'暂停':'播放';$('count').hidden=s.plain;
  $('stamp').children[0].textContent=labels[s.face];
  $('hold').classList.toggle('held',s.manual);
  $('hold').textContent=s.manual?'蓄势中…':'按住蓄力';
  dirty=true;last=null;
}
function paint(){
  const s=state;
  const [g,w,h]=box($('stage'));
  const {ms,lit,index}=scene(g,w,h,s.face,s.dye,s.t,s);
  $('time').value=Math.round(s.t);
  $('rail').style.setProperty('--pc',s.t/cycle*100+'%');
  const phase=s.t>=2550?'演示归背':s.t<400?(s.plain?'预备':'背剑'):ms<396?(s.plain?'起势':'离背'):ms<1219?'蓄势':'满蓄';
  $('stamp').children[1].textContent=phase;
  $('clock').textContent=(ms/1000).toFixed(3)+' s';
  $('count').lastElementChild.textContent=lit+' / 3';
  for(let i=0;i<3;i++)$('count').children[i].classList.toggle('on',i<lit);
  group('points',s.t>=2550?6:checkpoint.findLastIndex(([t])=>s.t>=t));
  const key=s.dye+'|'+index;
  if(dirty||key!==oldThumb){
    oldThumb=key;
    [...$('dirs').children].forEach((b,i)=>{
      const [ctx,cw,ch]=box(b.children[0]);
      portrait(ctx,cw,ch,directions[i],s.dye,index,Math.min(cw/100,ch/61));
    });
  }
  dirty=false;
}
function seek(t,playing=false){
  state.t=Math.max(0,Math.min(cycle,t));state.clock=state.t;state.playing=playing;state.manual=false;
  sync();paint();
}
function press(){
  if(state.manual)return;
  state.t=400;state.clock=400;state.manual=true;state.playing=false;sync();paint();
}
function release(){
  if(!state.manual)return;
  state.manual=false;state.playing=false;sync();paint();
}
function toggle(){seek(state.t>=cycle?0:state.t,!state.playing)}
function advance(now){
  const dt=last==null?0:Math.min(100,now-last);last=now;
  const s=state;
  if(!document.hidden&&(s.playing||s.manual)){
    if(s.manual){s.clock+=dt*s.speed;s.t=Math.min(2549,s.clock)}
    else {s.t=(s.t+dt*s.speed)%cycle;s.clock=s.t}
    paint();
  }else if(dirty)paint();
  requestAnimationFrame(advance);
}
function inputs(){
  $('gear').innerHTML=Steel.hues.map(h=>'<button style="--c:'+h.sky+'">'+h.name+'</button>').join('');
  $('dirs').innerHTML=directions.map(k=>'<button><canvas></canvas><span>'+labels[k]+'</span></button>').join('');
  $('points').innerHTML=checkpoint.map(([t,title,val])=>'<button>'+title+(val?'<small>'+val+' ms</small>':'')+'</button>').join('');
  $('rail').innerHTML=checkpoint.map(([t])=>'<i style="left:'+(t/cycle*100)+'%"></i>').join('');
  const bind=(name,fn)=>[...$(name).children].forEach((b,i)=>b.onclick=()=>{fn(i);sync()});
  bind('mode',i=>state.plain=!!i);bind('bg',i=>state.dark=!!i);
  bind('dirs',i=>state.face=directions[i]);bind('gear',i=>state.dye=i);
  bind('speed',i=>state.speed=[.25,.5,1][i]);
  bind('points',i=>seek(checkpoint[i][0]));
  $('stage').onclick=toggle;$('play').onclick=toggle;
  $('time').oninput=e=>seek(+e.target.value);
  $('prev').onclick=()=>seek(state.t-1000/60);$('next').onclick=()=>seek(state.t+1000/60);
  $('replay').onclick=()=>seek(0,true);
  $('hold').onpointerdown=e=>{
    if(e.button!==0)return;
    e.preventDefault();e.currentTarget.setPointerCapture(e.pointerId);press();
  };
  for(const e of ['pointerup','pointercancel','lostpointercapture'])$('hold').addEventListener(e,release);
  window.addEventListener('blur',release);
  window.addEventListener('keydown',e=>{
    if(e.metaKey||e.ctrlKey||e.altKey)return;
    if(e.code==='KeyR'){e.preventDefault();if(!e.repeat)press();return}
    if(e.code==='Space'){e.preventDefault();if(!e.repeat)toggle()}
    if(e.code==='ArrowRight'||e.code==='ArrowLeft'){e.preventDefault();seek(state.t+(e.code==='ArrowRight'?1:-1)*1000/60)}
  });
  window.addEventListener('keyup',e=>{if(e.code==='KeyR')release()});
  window.addEventListener('resize',()=>{dirty=true});
  document.addEventListener('visibilitychange',()=>{last=null});
}
try{
  prepare();images.court=new Image();images.court.src=ASSETS.court;
  await images.court.decode();images.stone=createStone();
  inputs();sync();paint();
  window.study={scene,population,portrait,frames,labels,seek,state,placement,frameAt,heldTime,surface};
  requestAnimationFrame(advance);
}catch(e){
  $('error').hidden=false;$('error').textContent='画帧加载失败 · '+e.message;throw e;
}
