/* 独立演示时钟，单位 ms，选帧用战斗时间。角色坐标沿用每像素 0.02625 m。
 * 任何时刻都能直接求值，逐帧倒退时不会移动旧轨迹，也不需要保留上一轮的剑。 */
const PI=Math.PI, tau=2*PI, rad=PI/180, {sin,cos,abs}=Math;
const clamp=(x,a=0,b=1)=>Math.max(a,Math.min(b,x));
const lerp=(a,b,t)=>a+(b-a)*t;
const norm=(a,b,t)=>clamp((t-a)/(b-a));
const smooth=(a,b,t)=>{let u=norm(a,b,t);return u*u*(3-2*u)};
const vec=(x=0,y=0)=>({x,y});
const add=(a,b,k=1)=>vec(a.x+k*b.x,a.y+k*b.y);
const sub=(a,b)=>vec(a.x-b.x,a.y-b.y);
const mul=(a,t)=>vec(a.x*t,a.y*t);
const mix=(a,b,k)=>vec(lerp(a.x,b.x,k),lerp(a.y,b.y,k));
const dir=a=>vec(cos(a),sin(a)), normal=a=>vec(-a.y,a.x);
const mag=a=>Math.hypot(a.x,a.y), unit=a=>mul(a,1/(mag(a)||1));
const bez=(a,b,c,d,u)=>{const t=1-u;return add(add(mul(a,t**3),b,3*t*t*u),add(mul(d,u**3),c,3*u*u*t))};
const heading=a=>((Math.round(a/45)%8)+8)%8;
const names=['北','东北','东','东南','南','西南','西','西北'];
const arrows=['↑','↗','→','↘','↓','↙','←','↖'];
const metre=1/.02625, floorY=sin(34*rad);
const gameScale=810*.02625/(2*Math.tan(16*rad)*(18.8+.957*floorY));
const ground=a=>vec(sin(a*rad),-cos(a*rad)*floorY);
const times={walk:5200,turn:6400,echo:3530,pass:2350};
const E=[396,806,1219], release=[95,262,685], late=[345,485,662], castAt=1450, passAt=420, pullAt=2770;
const walkStop=2200;
const cards=['walk','turn','echo','pass'];
const pattern=['背剑行走','八向转身','听鸣松手','踏浪追斩'];
function travelAge(distance,i){
  // 取自 sword_waves.gd 的速度曲线，反求去程飞行时间。
  let a=0,b=1;
  for(let j=0;j<32;j++){
    const t=(a+b)*.5;
    const s=[14.8,14.05,13.45][i]*(t+[.77,.91,1.18][i]*Math.max(0,t-.053)**2/(t+.038));
    if(s<distance)a=t;else b=t;
  }
  return b*1000;
}
function shot(mode='walk',facing=0,near=false){
  const a=facing*45, aim=ground(a), wing=ground(a+90), pass=mode==='pass', echo=mode==='echo';
  const dist=pass?4.25:near?2.45:7.65;
  const post=mul(aim,dist*metre), start=pass?passAt:castAt;
  // 踏浪落在桩身另一侧，后续三锋只走一条可见回弧。
  const landing=add(post,aim,1.45*metre), side=Math.sign(aim.x)||1;
  const tracks=(pass||echo)?[0,1,2].map(i=>{
    let leave,hit,bend,dock,back;
    if(pass){
      hit=start+late[i];leave=hit-160;
      bend=hit+75;dock=bend+[408,457,496][i];
    }else{
      const origin=.388*smooth(0,144,95)+.51;
      const gap=dist-origin;
      leave=start+release[i];
      hit=leave+travelAge(gap-.57,i);
      bend=leave+travelAge(gap+.95,i);
      const advance=.388+.43*smooth(581,748,bend-start);
      const duration=clamp(257+32*(dist+.95-advance),320,640)+24*i;
      dock=bend+duration;
      back=bend+duration*clamp(.45/(dist+.95-advance),.035,.32);
    }
    const target=add(post,vec(0,[-30,-23,-26][i]));
    return {i,leave,hit,bend,dock,back,target};
  }):[];
  const note=mode==='walk'?[[0,names[facing]+'行'],[1640,'疾步'],[walkStop,'急停'],[pullAt,'起势'],...[0,1,2].map(i=>[pullAt+E[i],['一刃','二刃','满蓄'][i]])]:
    mode==='turn'?Array.from({length:8},(_,i)=>[i*800,names[(facing+i)%8]]):
    echo?[[0,'按住'],[E[2],'满蓄'],[start,'松手'],...tracks.map((h,i)=>[h.leave,['一出','二出','三出'][i]]),[tracks[2].dock,'归齐']]:
    [[0,'起步'],[start,'按 2'],[start+245,'接刀'],...tracks.map((h,i)=>[h.hit,['一斩','二斩','三斩'][i]]),[tracks[2].dock,'归齐']];
  return {mode,facing,a,near,aim,wing,side,pass,echo,start,post,landing,tracks,note,duration:times[mode]};
}
function pull(t){
  if(t<0)return ['ready',Math.floor((8000+t)/100)%8];
  if(t<157)return ['draw',Math.floor(t*.012)];
  if(t>=1219)return ['full',Math.floor((t-1219)/100)%2];
  let idx=t<396?3*norm(157,396,t):t<806?3+5*norm(396,806,t):8+4*norm(806,1219,t);
  let k=[0,-1,1,2,-2,-3,3,-4,4,-5,5,-6][Math.floor(idx)];
  return k>=0?['charge',k]:['tighten',-k-1];
}
function cleave(t){
  let i=t<48?0:t<95?1:t<168?2:t<262?3:t<685?4+Math.floor((t-262)*6/423):10+Math.min(2,Math.floor((t-685)/64));
  return ['cleave',i];
}
function walkPose(s,t){
  let a=s.a, trail=a, at=vec(), scroll=vec(), lift=0, charge=-1, fan=0, drag=0, pace=0, lean=0;
  let cel=['ready',Math.floor(t/100)%8], text='常态';
  if(s.mode==='walk'){
    const r=t-walkStop,b=t-1640,q=t-pullAt;
    charge=q<1660?q:1660-4.5*(q-1660);
    // 石坪向镜头下方移动，足尖落在移动方向。停步过冲与回弹衰减。
    const travelled=2.1*Math.min(t,1640)+4.56*(clamp(b,0,560)+78.5*(1-(1-clamp(r/157))**2));
    scroll=mul(s.aim,-metre*travelled*.001);
    if(r<0){
      pace=b<0?t*.012:20+b*.013;
      cel=[b<0?'walk_armed':'run_armed',Math.floor(pace)%8];
      text=b<0?'行走':'疾步';lean=b<0?.5:1;
    }else if(r<570){
      drag=Math.exp(-r/156)*sin(r*.026)*1.58;
      if(r<5e3/12)cel=['brake_armed',Math.floor(r*.012)];
      text='急停';
    }else if(q>=0){
      cel=pull(charge);
      fan=smooth(157,E[2],charge);
      text=q>1660?'收势':charge>=1219?'满蓄':charge<157?'起势':'蓄势';
    }
  }else if(s.mode==='turn'){
    // 方向角连续累加，跨过西北到正北时也不反向转圈。
    const turn=u=>{let k=Math.floor(u/800);return s.a+45*(k+smooth(475,800,u-k*800))};
    a=turn(t);trail=turn(t-48);
    pace=t*.0125;cel=['walk_armed',Math.floor(pace)%8];lean=.5;
    text=abs(a-trail)>.05?'转肩':'行走';
    for(let k=0;k<t;k+=25)scroll=add(scroll,ground(turn(k+12.5)),-2.1*metre*Math.min(25,t-k)/1000);
  }else if(s.echo){
    const u=t-castAt;
    charge=Math.min(t,castAt);
    fan=smooth(157,E[2],t)*(1-smooth(565,816,u));
    if(u<0){cel=pull(t);text=t<E[2]?'蓄势':'满蓄'}
    else{
      const advance=.388*smooth(0,144,u)+.43*smooth(581,748,u);
      at=mul(s.aim,metre*advance);
      cel=cleave(u);text='松手';
      const d=clamp(u-838,0,853);
      at=add(at,s.wing,-s.side*metre*2.1*d/1000);
      a-=s.side*90*smooth(782,1048,u);
      trail-=s.side*90*smooth(825,1091,u);
      if(u>=870&&u<1691){pace=d*.012;cel=['walk_armed',Math.floor(pace)%8];text='移步';lean=.48}
      if(u>=1691){cel=['ready',Math.floor((u-1691)/100)%8];text='常态'}
    }
  }else{
    const u=t-passAt, f=smooth(58,227,u), v=u-245;
    at=mul(s.landing,f);
    lift=metre*.21*cos(34*rad)*sin(PI*f);
    a-=s.side*180*smooth(161,270,u);
    trail-=s.side*180*smooth(183,300,u);
    if(u<0){text='起步'}
    else if(v<0){cel=['vault',Math.floor(u*.014)];text='踏浪'}
    else{
      at=add(at,s.aim,-.29*metre*smooth(0,133,v));
      cel=['rise',Math.min(7,Math.floor(v*.012))];text='接刀';
      const d=clamp(v-480,0,846);
      at=add(at,s.wing,-s.side*metre*2.1*d/1000);
      a+=s.side*90*smooth(368,642,v);
      trail+=s.side*90*smooth(402,676,v);
      if(v>=640&&v<1326){pace=d*.012;cel=['walk_armed',Math.floor(pace)%8];text='移步';lean=.48}
      if(v>=1326){cel=['ready',Math.floor((v-1326)/100)%8];text='常态'}
    }
    fan=.73*smooth(0,184,u)*(1-smooth(440,522,u));
  }
  return {a,trail,at,scroll,lift,charge,fan,drag,pace,lean,cel,text};
}
function actor(s,t,dye){
  const p=walkPose(s,t), [key,k]=p.cel;
  const front=-cos(p.a*rad), horiz=sin(p.a*rad);
  const side=abs(horiz)>.704, face=side?1:front>0?0:2;
  const flip=side&&horiz<0?-1:1;
  const m=ASSETS.marks[key][face][k];
  const pos=add(p.at,vec(0,-p.lift));
  const pt=([x,y])=>add(pos,vec((x+.5)*flip,y-1.5));
  const hip=pt(m.hip),neck=pt(m.neck),hand=pt(m.hands[dye]),tip=pt(m.hands[dye].slice(2));
  return {...p,face,flip,neck,hip,hand,tip,pos,slot:m.slot+dye};
}
// 阵型以背中为轴。只让剑长、悬浮与流光错开，左右剑的开角始终相同。
const swordSpan=54.5*.85;
const spirit=[
  {span:1.50, rise:-1.45, float:.43, cycle:2280, phase:.07, mist:3170},
  {span:-.24, rise:.80, float:.81, cycle:2010, phase:.39, mist:2730},
  {span:-1.26, rise:1.80, float:.69, cycle:2540, phase:.73, mist:2960}
];
function socket(s,p,t,i){
  const wing=[0,-1,1][i], side=sin(p.trail*rad), spec=spirit[i];
  const profile=side*side, spread=p.fan;
  const base=mix(p.hip,p.neck,.57);
  const bob=.4*p.lean*sin(p.pace*PI/2-.25)+p.drag*1.15;
  const phi=tau*(t/spec.cycle+spec.phase);
  const hover=spec.float*(.83*sin(phi)+.17*sin(phi*2+.46*i));
  const rear=side*(15.2+spread*5.7+1.1*p.lean+.5*p.drag);
  const root=vec(base.x-rear,base.y+bob-1.4-4.9*spread);
  // 侧身整组向行进方向的反侧后仰 12°，前后视图保留 0° / ±28° → ±38°。
  const rake=-12*side*profile;
  const open=lerp(28+10*spread,13+6*spread,profile);
  const angle=(rake+wing*open)*rad;
  const line=vec(sin(angle),-cos(angle));
  const gap=lerp(8.85+2*spread,4.65+spread,profile);
  const h=s.tracks[i], prep=h&&t<=h.leave?smooth(h.leave-77,h.leave,t):0;
  const anchor=add(root,vec(wing*gap*cos(rake*rad),wing*gap*sin(rake*rad)+spec.rise+hover));
  const extent=swordSpan+spec.span+.85*1.15*spread;
  const tip=add(anchor,line,extent*.8);
  const butt=add(anchor,line,-extent*.2);
  // 侧面把远翼藏在发束后，近翼与中剑只允许在肩后露出。
  const near=p.face===1 && wing*p.flip<=0 && cos(p.a*rad)>-.32
    && (p.neck.x-anchor.x)*p.flip>8;
  const depth=(p.face===2||near)?1:0;
  const lit=p.charge>=E[i]&&(!h||t<h.leave);
  const tail=(s.mode==='walk'&&t>pullAt+1660);
  const pulse=lit&&!tail?1-smooth(E[i],E[i]+207,p.charge):0;
  const dock=h&&t>=h.dock ? .14+.86*smooth(h.dock,h.dock+121,t) : 1;
  const strength=lit?(.53+.47*smooth(E[i],E[i]+81,p.charge)):0;
  const breath=.5+.5*sin(phi+.8+i*.41);
  return {i,anchor,tip,butt,line,extent,depth,lit,pulse:Math.max(pulse,prep),dock,
    strength:Math.max(strength,prep),phase:t/spec.mist+spec.phase,breath};
}
function status(s,t,i){
  const h=s.tracks[i];
  if(!h)return '在背';
  if(t<h.leave)return '待发';
  if(t<h.hit)return '离背';
  if(t<h.bend)return '命中';
  if(t<h.dock)return '回旋';
  return '在背';
}
function outside(h,t){return !!h&&t>=h.leave&&t<h.dock}

function plan(s,dye){
  if(s.dye===dye)return;
  s.dye=dye;
  for(const h of s.tracks){
    const {i,leave,hit,bend,dock,target}=h;
    h.root=socket(s,actor(s,leave-.001,dye),leave,i);
    const origin=h.root.tip;
    const gap=mag(sub(target,origin));
    let out, through, width, sign;
    if(s.echo){
      out=unit(s.aim);
      sign=Math.sign(out.x)||1;
      const cross=mul(normal(out),sign);
      const scale=clamp(gap*.37,29,88);
      // 一剑挑高，二剑贴地，第三剑从腕上方掠过。
      h.p1=add(add(origin,out,-14),cross,scale*[-1.35,.31,-.89][i]);
      h.p2=add(add(target,out,-gap*.37),cross,scale*[-.53,.17,-.21][i]);
      through=unit(sub(target,h.p2));width=clamp(mag(s.aim)*metre*.95,21,36);
    }else{
      sign=s.side;
      const cross=mul(normal(unit(s.aim)),sign);
      const forward=unit(s.aim);
      h.p1=add(add(origin,cross,[-67,44,-98][i]),forward,[68,26,-7][i]);
      h.p2=add(add(target,cross,[-61,26,-32][i]),forward,[28,43,61][i]);
      through=unit(sub(target,h.p2));width=[36,28,41][i];
    }
    h.through=through;
    const axis=unit(s.aim);
    const swing=mul(normal(axis),s.side);
    const direction=i===1?1:-1;
    if(s.pass){
      h.turn=add(add(target,through,width),axis,-13);
      h.handle2=add(add(h.turn,axis,-35),swing,direction*51);
      h.handle=add(h.turn,unit(sub(h.turn,h.handle2)),12);
      h.boost=add(mul(swing,direction*[110,57,74][i]),axis,[-44,29,58][i]);
    }else{
      h.turn=add(add(target,axis,width),swing,2*direction);
      h.handle=add(h.turn,swing,-direction*6);
      h.cross=add(target,swing,direction*3);
      h.handle2=add(h.cross,axis,-gap*.36);
      h.boost=add(mul(swing,direction*[102,46,72][i]),axis,[9,8,57][i]);
    }
    h.accent=add(target,through,Math.min(18,width*.51));
    // 按真实后肩位置建平滑采样，避免把角色离散换帧的位移带进旧光尾。
    // 两端都由实际动作决定，最后一帧精确落在当时的剑格。
    const begin=h.back??bend;
    h.homes=Array.from({length:33},(_,k)=>{
      const at=lerp(begin,dock,k/32),window=Math.min(89,dock-at);
      let c=vec();
      for(let j=-4;j<=4;j++){
        const u=at+window*j/4;
        c=add(c,socket(s,actor(s,u,dye),u,i).anchor,(5-abs(j))/25);
      }
      return c;
    });
  }
}
function jet(s,h,t,dye){
  const {i,leave,hit,bend,back,dock,target,root}=h;
  if(t<=hit)return bez(root.tip,h.p1,h.p2,target,norm(leave,hit,t));
  if(t<=bend)return bez(target,h.accent,h.handle,h.turn,norm(hit,bend,t));
  if(s.echo&&t<=back){
    return bez(h.turn,add(h.turn,sub(h.turn,h.handle)),add(h.cross,unit(s.aim),16),h.cross,norm(bend,back,t));
  }
  const part=norm(back??bend,dock,t);
  const idx=Math.min(31,Math.floor(part*32));
  const home=mix(h.homes[idx],h.homes[idx+1],part*32-idx);
  const from=h.cross??h.turn;
  const ctrl=add(home,h.boost);
  return mix(bez(from,h.handle2,ctrl,home,part),home,.32*smooth(.71,1,part));
}
