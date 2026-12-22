const $=id=>document.getElementById(id);
const labels={W:'朝左',E:'朝右',S:'朝前 · 南',N:'朝后 · 北'};
const checkpoint=[[0,'背剑'],[400,'按下'],[796,'一刃',396],[1206,'二刃',806],[1619,'三刃',1219],[2140,'满蓄'],[3270,'归背']];
const state={face:'W',full:true,sound:false,dye:0,t:0,dark:false,plain:false,playing:true,manual:false,once:false,speed:1};
const actionPoints=checkpoint.slice(0,-1).concat([[releaseAt,'松手'],[releaseAt+685,'三斩'],[3930,'归背']]);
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
function population(face,id,t,clock=t,full=false){
  const action=full&&t>=releaseAt,age=t-releaseAt;
  const ms=action?2150:heldTime(t);
  const blades=[0,1,2].map(i=>action?flying(face,i,t):placement(face,i,ms,clock));
  if(!full&&t>=releaseAt)for(const q of blades){q.flash=0;q.light=smooth(0,100,q.age)}
  const index=action?sequence.length+ASSETS.cutTimes.findLastIndex(k=>k<=age):
    full&&t<400?frames[face].length-1:frameAt(t===releaseAt-1?Math.max(ms,clock-400):ms);
  const cel=frames[face][index][id];
  const lit=action?departures.filter(k=>age<k).length:blades.filter(q=>q.lit).length;
  return {ms,blades,index,cel,lit,action,age};
}
function scene(g,w,h,face,id,t,options={}){
  const {plain=false,dark=false,clock=t,full=false}=options;
  const cast=population(face,id,t,clock,full),{ms,blades,cel,action,age}=cast;
  const zoom=plain?Math.min(h/77,w/119):Math.min(h/139,w/187);
  const z=options.zoom||zoom;
  const dx=plain?({W:4,E:-4,S:0,N:3})[face]:0;
  const x=Math.round(w/2+dx*z),y=Math.round(h/2+(plain?26:face==='N'?37:face==='S'?22:30)*z);
  function orbit(fore){
    const fade=action?1-smooth(0,530,age):1;
    if(!fade)return;
    g.save();g.globalAlpha*=fade;formation(g,blades,ms,clock,fore,id);g.restore();
  }
  g.save();g.beginPath();g.rect(0,0,w,h);g.clip();
  groundLayer(g,w,h,x,y,z,dark);
  g.translate(x,y);g.scale(z,z);
  if(!plain){
    orbit(false);
    if(!action)for(const q of blades)trail(g,face,q,ms,clock,id);
    for(const q of blades)if(!q.inFront){
      returnTrail(g,face,q,t,id);suspended(g,q,clock,id);
    }
  }
  contact(g,cel);fighter(g,cel);
  if(!plain){
    orbit(true);
    if(action)cutArc(g,face,id,age);
    else if(t<releaseAt)bladeGlint(g,cel,ms,id);
    for(const q of blades)if(q.inFront){
      returnTrail(g,face,q,t,id);suspended(g,q,clock,id);
    }
  }
  g.restore();return cast;
}
function portrait(g,w,h,face,id,index,z){
  const cel=frames[face][index][id];
  const action=index-sequence.length;
  const rise=Math.max(0,Math.min(1,action/3,(16-action)/6));
  z=lerp(z,Math.min(z,w/128,h/99),rise);
  const x=Math.round(w*.5+({W:3,E:-3,S:1,N:4})[face]*z),y=Math.round(h*.5+(26+17*rise)*z);
  g.save();g.beginPath();g.rect(0,0,w,h);g.clip();
  g.translate(x,y);g.scale(z,z);contact(g,cel);fighter(g,cel);g.restore();
}
let dirty=true,oldThumb='',last;
// Web Audio 使用原分声。只在用户打开声音后解码，拖动、暂停、换剑立即清掉已排的节点。
let audio,voice,ready=false;
const cache=new Map();
function stopSound(){
  if(!voice)return;
  const now=audio.currentTime;
  voice.bus.gain.setTargetAtTime(0,now,.006);
  for(const s of voice.nodes)s.stop(now+.03);
  voice=null;
}
async function enableSound(){
  if(!audio)audio=new AudioContext();
  await audio.resume();
  if(!cache.size)for(const [i,row] of ASSETS.sounds.entries()){
    for(const [key,raw] of Object.entries(row)){
      const bytes=Uint8Array.from(atob(raw),c=>c.charCodeAt(0));
      cache.set(i+key,audio.decodeAudioData(bytes.buffer));
    }
  }
  await Promise.all([...cache].map(async([k,b])=>cache.set(k,await b)));
  ready=true;
}
function playSound(){
  stopSound();
  const {dye,t,speed,manual,playing,sound,full}=state;
  if(!ready||!sound||(!manual&&!playing)||document.hidden)return;
  const now=audio.currentTime,bus=audio.createGain(),nodes=[];
  bus.gain.value=.64;bus.connect(audio.destination);voice={bus,nodes};
  function cue(key,when,gain,bed=false){
    const delay=(when-t)/1000;
    if((!bed&&delay<0)||(bed&&t>=releaseAt))return;
    const s=audio.createBufferSource(),volume=audio.createGain();
    s.buffer=cache.get(dye+key);s.playbackRate.value=speed;
    volume.gain.value=gain;s.connect(volume);volume.connect(bus);
    if(bed){s.loop=true;s.loopStart=1.51;s.loopEnd=2.19}
    nodes.push(s);
    const offset=bed&&manual?(state.clock-400)/1000:Math.max(0,-delay);
    s.start(now+Math.max(0,delay)/speed,offset);
    if(bed&&!manual){
      const end=now+(releaseAt-t)/1000/speed;
      volume.gain.setTargetAtTime(0,end,.017);s.stop(end+.12);
    }
  }
  cue('charge',400,.48,true);
  cue('note0',1055,.92);cue('note1',1615,.96);
  if(full&&!manual)departures.forEach((d,i)=>{
    cue('cut'+i,releaseAt+d,.9);
    cue('back'+i,releaseAt+d+outbound,.46);
  });
}
function group(id,ix){[...$(id).children].forEach((b,i)=>tag(b,ix===i))}
function sync(){
  const s=state;
  group('mode',s.full?0:s.plain?2:1);tag($('sound'),s.sound);$('sound').textContent=s.sound?'声音开':'声音关';group('speed',[.25,.5,1].indexOf(s.speed));group('bg',+s.dark);
  group('gear',s.dye);group('dirs',directions.indexOf(s.face));
  $('play').textContent=s.playing?'暂停':'播放';$('count').hidden=s.plain;
  $('count').style.setProperty('--light',Steel.hues[s.dye].hot);
  $('stamp').children[0].textContent=labels[s.face];
  $('hold').classList.toggle('held',s.manual);
  $('hold').textContent=s.manual?'蓄势中…':'按住蓄力';
  $('holdNote').textContent=s.full?'满蓄松手出剑':'松开后定格';
  $('hint').textContent=s.full?'按住 R 蓄力 · 满蓄后松手出剑，提前松手定格':'按住 R 试蓄 · 松开后定格，末段演示归背';
  dirty=true;last=null;playSound();
}
function paint(){
  const s=state;
  const [g,w,h]=box($('stage'));
  const {ms,lit,index,action,age}=scene(g,w,h,s.face,s.dye,s.t,s);
  $('time').value=Math.round(s.t);
  $('rail').style.setProperty('--pc',s.t/cycle*100+'%');
  const phase=action?(age<95?'松手':age<262?'一斩':age<685?'二斩':age<1010?'三斩':age<1373?'回锋':'归背'):s.t>=2550?'演示归背':s.t<400?(s.plain?'预备':'背剑'):ms<396?(s.plain?'起势':'离背'):ms<1219?'蓄势':'满蓄';
  $('stamp').children[1].textContent=phase;
  $('clock').textContent=(action?'+':'')+((action?age:ms)/1000).toFixed(3)+' s';
  $('count').lastElementChild.textContent=lit+' / 3';
  for(let i=0;i<3;i++)$('count').children[i].classList.toggle('on',i<lit);
  group('points',(s.full?actionPoints:checkpoint).findLastIndex(([t])=>s.t>=t));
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
function seek(t,playing=false,once=false){
  state.once=once;
  state.t=Math.max(0,Math.min(cycle,t));state.clock=state.t;state.playing=playing;state.manual=false;
  sync();paint();
}
function press(){
  if(state.manual)return;
  state.once=false;state.t=400;state.clock=400;state.manual=true;state.playing=false;sync();paint();
}
function release(){
  if(!state.manual)return;
  if(state.full&&state.t>=1619){seek(releaseAt,true,true);return}
  state.manual=false;state.playing=false;sync();paint();
}
function toggle(){seek(state.t>=cycle?0:state.t,!state.playing,state.once)}
function advance(now){
  const dt=last==null?0:Math.min(100,now-last);last=now;
  const s=state;
  if(!document.hidden&&(s.playing||s.manual)){
    if(s.manual){s.clock+=dt*s.speed;s.t=Math.min(2549,s.clock)}
    else if(s.once&&s.t+dt*s.speed>=cycle)seek(cycle);
    else {const was=s.t;s.t=(s.t+dt*s.speed)%cycle;s.clock=s.t;if(s.t<was)playSound()}
    paint();
  }else if(dirty)paint();
  requestAnimationFrame(advance);
}
function inputs(){
  $('gear').innerHTML=Steel.hues.map(h=>'<button style="--c:'+h.sky+'">'+h.name+'</button>').join('');
  $('dirs').innerHTML=directions.map(k=>'<button><canvas></canvas><span>'+labels[k]+'</span></button>').join('');
  const bind=(name,fn)=>[...$(name).children].forEach((b,i)=>b.onclick=()=>{fn(i);sync()});
  function steps(){
    const marks=state.full?actionPoints:checkpoint;
    $('points').innerHTML=marks.map(([t,title,val])=>'<button>'+title+(val?'<small>'+val+' ms</small>':'')+'</button>').join('');
    $('rail').innerHTML=marks.map(([t])=>'<i style="left:'+(t/cycle*100)+'%"></i>').join('');
    bind('points',i=>seek(marks[i][0]));
  }
  steps();
  $('sound').onclick=async()=>{
    if(!state.sound)try{await enableSound()}catch(e){$('error').hidden=false;$('error').textContent='声音加载失败 · '+e.message;return}
    state.sound=!state.sound;sync();
  };
  bind('mode',i=>{state.plain=i===2;state.full=i===0;steps();if(state.t>=releaseAt)seek(2140,state.playing)});bind('bg',i=>state.dark=!!i);
  bind('dirs',i=>state.face=directions[i]);bind('gear',i=>state.dye=i);
  bind('speed',i=>state.speed=[.25,.5,1][i]);

  $('stage').onclick=toggle;$('play').onclick=toggle;
  $('time').oninput=e=>seek(+e.target.value);
  $('prev').onclick=()=>seek(state.t-1000/60);$('next').onclick=()=>seek(state.t+1000/60);
  $('replay').onclick=()=>seek(0,true);
  $('hold').onpointerdown=e=>{
    if(e.button!==0)return;
    e.preventDefault();e.currentTarget.setPointerCapture(e.pointerId);press();
  };
  for(const e of ['pointerup','pointercancel','lostpointercapture'])$('hold').addEventListener(e,release);
  window.addEventListener('blur',()=>{if(state.manual)seek(state.t)});
  window.addEventListener('keydown',e=>{
    if(e.metaKey||e.ctrlKey||e.altKey)return;
    if(e.code==='KeyR'){e.preventDefault();if(!e.repeat)press();return}
    if(e.code==='Space'){e.preventDefault();if(!e.repeat)toggle()}
    if(e.code==='ArrowRight'||e.code==='ArrowLeft'){e.preventDefault();seek(state.t+(e.code==='ArrowRight'?1:-1)*1000/60)}
  });
  window.addEventListener('keyup',e=>{if(e.code==='KeyR')release()});
  window.addEventListener('resize',()=>{dirty=true});
  document.addEventListener('visibilitychange',()=>{last=null;if(document.hidden&&state.manual)seek(state.t);playSound()});
}
try{
  prepare();images.court=new Image();images.court.src=ASSETS.court;
  await images.court.decode();images.stone=createStone();
  inputs();sync();paint();
  window.study={scene,population,portrait,frames,labels,seek,state,placement,frameAt,heldTime,surface,hues:Steel.hues};
  requestAnimationFrame(advance);
}catch(e){
  $('error').hidden=false;$('error').textContent='画帧加载失败 · '+e.message;throw e;
}
