/* 独立看样。坐标用角色的原生像素，时间用按住后的毫秒。无输入、判定或游戏资源写入。 */
export const edges=[396,806,1219];
export const cycle=4040;
const {cos,sin,PI,abs}=Math,tau=2*PI, rad=PI/180;
const metre=1/.02625,floorY=sin(34*rad);
const vec=(x=0,y=0)=>({x,y});
const mul=(a,t)=>vec(a.x*t,a.y*t), add=(a,b,k=1)=>vec(a.x+b.x*k,a.y+b.y*k);
const dir=a=>vec(cos(a),sin(a)),normal=a=>vec(-a.y,a.x);
const clamp=n=>Math.max(0,Math.min(n,1)),lerp=(a,b,t)=>a+(b-a)*t;
const mix=(a,b,t)=>vec(lerp(a.x,b.x,t),lerp(a.y,b.y,t));
const step=(a,b,t)=>clamp((t-a)/(b-a));
const smooth=(a,b,t)=>{const p=step(a,b,t);return p*p*(3-2*p)};
const ease=p=>p*p*p*(10+p*(-15+6*p));
function cubic(a,b,c,d,t){
  const x=mix(a,b,t),y=mix(b,c,t),z=mix(c,d,t);
  return mix(mix(x,y,t),mix(y,z,t),t);
}

// 先展示背剑，随后演示一次按住。最后一段只为看样回放，逆向移回原位。
export function heldTime(t){
  if(t<400)return 0;
  if(t<2550)return t-400;
  return 2149.999*(1-smooth(2550,3920,t));
}
export function frameAt(ms){
  if(ms<396)return ms<105?0:ms<237?1:2;
  if(ms<806)return 3+Math.floor(5*step(396,806,ms));
  if(ms<1219)return 8+Math.floor(4*step(806,1219,ms));
  return 12+Math.floor((ms-1219)/100)%2;
}
// 各行给出剑身中心相对脚底的位置、投向、起转与停转切线的控制点及近远景。
// 正北视图：中央悬于高处，两翼移到两肋以外，剑尖内扣。南向前景从脚边绕入。
const paths={
  N:[
    [1,-78,0,  -8,-64,  6,-82,1],
    [-65,-19,25, -52,-65,-77,-38,1],
    [59,-22,-29, 54,-59,71,-31,1]
  ],
  S:[
    [-48,-42,151, -34,-75,-60,-67,0],
    [0,13,177, -72,-14,-54,17,1],
    [49,-37,-151, 48,-65,62,-56,0]
  ],
  E:[
    [11,-64,103, -21,-72,-11,-72,0],
    [-58,-24,83, -59,-61,-75,-38,0],
    [14,10,69, -67,-8,-39,30,1]
  ],
  W:[
    [-10,-64,-103, 25,-72,12,-72,0],
    [-14,10,-69, 67,-8,39,30,1],
    [58,-24,-83, 59,-61,75,-38,0]
  ]
};
const rest={
  N:[0,-28,0,28,8.85], S:[-.5,-28,0,28,8.85],
  E:[-15,-28,-12,13,4.65], W:[15,-28,12,13,4.65]
};
const periods=[2280,2010,2540], phases=[.07,.39,.73];
// 变换取连续曲线，不随像素人选帧重设起点。剑柄、剑身、锋芒始终只共用这一个实例。
export function placement(face,slot,ms,time){
  const [x,y,rake,open,gap]=rest[face];
  const [tx,ty,ta,bx,by,cx,cy,front]=paths[face][slot];
  const wing=[0,-1,1][slot], startAngle=rake+open*wing;
  const phase=tau*(time/periods[slot]+phases[slot]);
  const hover=sin(phase)*[.46,.82,.72][slot];
  const long=[47.82,46.08,45.07][slot];
  const root=vec(x+wing*gap*cos(rake*rad),y+wing*gap*sin(rake*rad)+[-1.45,.8,1.8][slot]);
  const start=add(root,dir((startAngle-90)*rad),.30*long);
  const end=vec(tx,ty);
  const launch=[64,132,218][slot], seat=[543,891,1219][slot];
  const path=step(launch,seat,ms), travel=smooth(0,1,path);
  const pos=cubic(start,vec(bx,by),vec(cx,cy),end,travel);
  const breathing=.5+.5*cos(phase+.43*slot);
  const drift=travel*(.38+1.5*smooth(seat,seat+420,ms));
  pos.x+=sin(phase*.89+slot)*drift;
  pos.y+=hover*(1+travel*.68)-sin(PI*travel)*1.2;
  const angle=lerp(startAngle,ta,ease(step(.04,.99,path)))+sin(PI*travel)*wing*6;
  const u=dir((angle-90)*rad);
  const length=lerp(long,face==='N'&&slot===0?37.5:39.5,travel);
  const grip=add(pos,u,-length*.30),tip=add(pos,u,length*.5);
  const wasNear=face==='N'||(face==='W'&&slot!==1)||(face==='E'&&slot!==2);
  const lit=ms>=edges[slot], age=ms-edges[slot];
  const light=lit?.59+.41*smooth(0,80,age):0;
  const flash=lit?1-smooth(0,193,age):0;
  // 换层只在轮廓外，相机近侧的剑沿外弧行进。
  const switchAt=ty>0&&face!=='S'?.76:.62;
  const inFront=travel<switchAt?wasNear:!!front;
  return {slot,pos,grip,tip,angle,u,length,lit,light,flash,age,travel,phase,breathing,inFront};
}

function beam(g,p,v,length,width,color){
  const n=normal(v);
  shape(g,[add(p,v,-length),add(p,n,width),add(p,v,length*.57),add(p,n,-width)],color);
}
function inkArc(g,points,width,color){
  let inner=[],outer=[];
  for(let j=0;j<points.length;j++){
    const p=points[j],prev=points[Math.max(0,j-1)],next=points[Math.min(j+1,points.length-1)];
    let dx=next.x-prev.x,dy=next.y-prev.y;
    const d=Math.hypot(dx,dy)||1;
    const w=width*Math.pow(sin(PI*j/(points.length-1)),.78)/d;
    outer.push(add(p,vec(-dy,dx),w));inner.push(add(p,vec(dy,-dx),w));
  }
  shape(g,outer.concat(inner.reverse()),color);
}
// 轨迹按历史时刻重采样，拖回任意时刻也不会出现停留在肩上的第二把剑。
export function trail(g,face,q,ms,t,id){
  if(q.travel<=0||q.travel>=1)return;
  const line=[],h=Steel.hues[id];
  for(let j=0;j<=26;j++){
    const age=166*(1-j/26);
    const past=t>=2550?heldTime(t-age):ms-age;
    line.push(placement(face,q.slot,past,t-age).pos);
  }
  g.save();g.globalCompositeOperation='lighter';g.globalAlpha*=sin(PI*q.travel)**.73;
  inkArc(g,line,2.58,h.shade+'27');
  inkArc(g,line,.56,h.hot+'92');
  inkArc(g,line.map((p,k)=>add(p,vec(.7*sin(k*.21),1.43))),.23,h.pale+'82');
  g.restore();
}
export function formation(g,pack,ms,t,fore,id){
  if(ms<147)return;
  const h=Steel.hues[id];
  const gather=smooth(147,1164,ms),n=pack.filter(q=>q.lit).length;
  const pressure=Math.max(...pack.map(q=>q.flash));
  const rand=seeded(1921+Number(fore));
  const side=fore?0:PI;
  g.save();g.globalCompositeOperation='lighter';
  g.globalAlpha*=gather*(.41+n*.13);
  // 高低错开的残弧、流风和光屑只在人物外围走。留空正中和持剑手。
  for(let i=0;i<7;i++){
    const q=i%3, a=t*.00049+2.12*q+Math.floor(i/3)*2.59;
    const span=(.68+rand()*.93)*(1+.1*pressure);
    let pts=[];
    for(let k=0;k<=26;k++){
      let r=a+span*k/26;
      const radius=57+7*sin(a*1.5+i)+3*cos(r*2.14+t*.0016);
      if((sin(r)>0)!==fore)continue;
      pts.push(vec((radius+3)*cos(r),-30+(radius*.73)*sin(r)+4*sin(r+1.6*i)));
    }
    if(pts.length>2)inkArc(g,pts,(.102+rand()*.158)*(1+.52*pressure),i%2?h.hot+'a3':h.sky+'89');
  }
  for(let i=0;i<31;i++){
    const a=side+PI*rand(),v=(t*.00043+rand())%1;
    const r=67-v*15+rand()*6;
    const p=vec(cos(a)*r,-29+sin(a)*r*.67-v*4);
    const u=dir(a+1.5);
    g.save();g.globalAlpha*=sin(PI*v)**2;
    beam(g,p,u,.5+rand()*2,.13+rand()*.17,i%2?h.hot:h.pale);
    g.restore();
  }
  g.restore();
}
export function suspended(g,q,t,id){
  const {grip,tip,u,length,phase,light,flash,slot,travel,breathing}=q;
  const n=normal(u),h=Steel.hues[id];
  const power=clamp((.78+.19*breathing+.32*flash)*light);
  // 先映亮周围，再画原剑。外晕不叠在刃面上，避免三种剑都过曝成白色。
  if(power>0){
    g.save();g.globalAlpha*=power;
    g.translate(q.pos.x,q.pos.y);g.rotate((q.angle-90)*rad);
    oval(g,vec(),length*.73,8.1+2*flash,h.tone+'68');
    g.globalCompositeOperation='lighter';
    oval(g,vec(1,0),length*.56,3.7,h.hot+'a0');
    oval(g,vec(-length*.30,0),6+flash*4,6+flash*4,h.hot+'80');
    g.restore();
  }
  g.save();
  g.translate(grip.x,grip.y);g.rotate((q.angle-90)*rad);
  g.scale(length/350,length/350);
  // 叶格、云头、燕尾和柄首直接用母版的轮廓。
  Steel.draw(g,id,light,t/[3170,2730,2960][slot]+phases[slot],flash,slot,breathing);
  g.restore();
  if(!power)return;
  g.save();g.globalAlpha*=power;
  const spine=p=>{
    const x=add(grip,u,length*.8*p);
    return id===2?add(x,n,length/350*6.95*sin(PI*p)*sin(tau*p-.85)):x;
  };
  const core=Array.from({length:29},(_,i)=>spine(i/28));
  inkArc(g,core,.82+flash*.16,h.hot);
  inkArc(g,core,.34+flash*.08,h.pale);
  g.globalCompositeOperation='lighter';
  spark(g,tip,1.45+1.26*breathing+flash*2.3,h,.88,(q.angle-90)*rad);
  if(flash>.001){
    const k=1-flash;
    spark(g,spine(k),4.9,h,flash,.28);
    g.save();g.globalAlpha*=flash;
    g.strokeStyle=h.hot;g.lineWidth=.29;
    g.beginPath();g.ellipse(grip.x,grip.y,5+9*k,3+9*k,phase*.21,1.1,5.73);g.stroke();
    g.restore();
  }
  const rand=seeded(761+slot*183);
  for(let i=0;i<31;i++){
    const a=(t*(.00048+rand()*.00045)+rand())%1;
    const origin=rand(),j=i%2?1:-1;
    const r=j*(1.46+a*(3+rand()*7))*sin(PI*(.1+.8*origin));
    const spot=add(add(grip,u,(origin-.09)*length*.85-6*a),n,r);
    g.save();g.globalAlpha*=sin(PI*a)*(.62+.38*travel);
    beam(g,spot,dir((q.angle-90)*rad+j*rand()*.94),.46+rand()*1.23,.14+rand()*.34,i%3?h.hot:h.pale);
    if(i%8===0)spark(g,spot,1.03,h,.84,.2);
    g.restore();
  }
  g.restore();
}

// 仅在全招看样中使用。三次发射沿用山中听鸣的时点，飞行弧线只用于演示。
export const releaseAt=2550, departures=[95,262,685];
export const outbound=262,flightMs=688;
const turnPoints={
  W:[[-77,-48],[-72,6],[-80,-26]],E:[[77,-48],[80,-26],[72,6]],
  N:[[-20,-88],[-49,-83],[46,-83]],S:[[-46,22],[3,28],[48,22]]
};
function flyPoint(face,i,t){
  const launch=releaseAt+departures[i],u=clamp((t-launch)/flightMs),turn=outbound/flightMs;
  const a=placement(face,i,2150,launch),b=placement(face,i,0,launch+flightMs);
  const [x,y]=turnPoints[face][i],end=vec(x,y);
  const side=face==='W'||face==='E',sign=side?Math.sign(x):Math.sign(y);
  const crossing=side&&i!==0&&a.pos.y<0;
  const curve=side?vec(0,crossing?29:i===0?13:-16):vec(x<0?-19:19,0);
  const pass=side?vec(x*.52,i===0?-72:(face==='W'?i===1:i===2)?17:-57):vec(x*1.25,-27+sign*36);
  if(u<turn){
    const p=u/turn;
    const first=crossing?vec(-sign*28,-95):mix(add(a.pos,a.u,20),pass,.42);
    return cubic(a.pos,first,add(end,curve,-.67),end,p*p*(1.62-.62*p));
  }
  const p=(u-turn)/(1-turn);
  const bend=side?vec(sign*49,crossing?12:i===0?-8:-69):vec(x<0?-65:66,-61);
  return cubic(end,add(end,curve,1.08),bend,b.pos,1-(1-p)**1.36);
}
export function flying(face,i,t){
  const age=t-releaseAt-departures[i];
  if(age<=0)return placement(face,i,2150,t);
  if(age>=flightMs)return placement(face,i,0,t);
  const q=placement(face,i,2150,t),home=placement(face,i,0,t);
  const p=age/flightMs,returning=age>=outbound;
  const pos=flyPoint(face,i,t),tangent=add(flyPoint(face,i,t+31),flyPoint(face,i,t-31),-1);
  const aim=Math.atan2(tangent.y,tangent.x)/rad+90;
  // 各自沿离背的那一侧转弯。连续展开角度，跨越正负 180° 时不能反向跳帧。
  const center={N:[-110,-110,110],S:[285,70,-285],W:[-180,0,-175],E:[180,175,0]}[face][i];
  const turns={N:[-1,-1,1],S:[1,0,-1],W:[-1,0,-1],E:[1,1,0]}[face][i];
  const direction=aim+360*Math.round((center-aim)/360);
  const angle=lerp(lerp(q.angle,direction,smooth(0,.15,p)),home.angle+360*turns,smooth(.51,.95,p));
  const u=dir((angle-90)*rad),length=lerp(q.length,home.length,smooth(.70,1,p))*(1-.44*smooth(.05,.33,p)*(1-smooth(.59,.95,p)));
  const light=1-smooth(.38,.84,p);
  return {...q,pos,u,angle,length,travel:1,grip:add(pos,u,-.3*length),tip:add(pos,u,.5*length),
    inFront:returning?home.inFront:q.inFront,light,lit:light>0,flash:1-smooth(0,92,age),flying:true};
}
export function returnTrail(g,face,q,t,id){
  if(!q.flying)return;
  const age=t-releaseAt-departures[q.slot],h=Steel.hues[id],pts=[];
  const tail=Math.min(age,age<outbound?96:124);
  for(let k=0;k<=18;k++)pts.push(flyPoint(face,q.slot,t-tail*(1-k/18)));
  g.save();g.globalCompositeOperation='lighter';
  g.globalAlpha*=smooth(0,52,age)*(1-smooth(480,680,age))*(1-.65*smooth(outbound-15,outbound+36,age));
  inkArc(g,pts,3.1,h.shade+'74');inkArc(g,pts,1.22,h.hot+'b6');inkArc(g,pts,.36,h.pale);
  g.restore();
}
export function bladeGlint(g,cel,ms,id){
  const age=ms-(ms>=1215?1215:655);
  if(age<0||age>=190)return;
  const h=Steel.hues[id],hand=cel.hand,tip=vec(cel.tip[0]+.5,cel.tip[1]-1.5);
  const p=age/190,axis=add(tip,hand,-1);
  g.save();g.globalCompositeOperation='lighter';
  const at=mix(hand,tip,.17+.83*smooth(0,1,p));
  const scale=ms>=1215?1.28:1;
  spark(g,at,3.5*scale,h,sin(PI*p)*.84,Math.atan2(axis.y,axis.x));
  g.restore();
}
export function cutArc(g,face,id,age){
  const h=Steel.hues[id],side=face==='E'||face==='W';
  for(let i=0;i<3;i++){
    const p=(age-departures[i]+42)/187;
    if(p<0||p>=1)continue;
    const sweep=i===0?-1:1;
    const pts=[],cut=.08+.92*smooth(0,.56,p),fade=smooth(.30,1,p);
    const r=i===2?57:51;
    for(let j=0;j<=32;j++){
      const a=lerp(-.94+fade*1.56,-.87+cut*1.96,j/32)*sweep;
      const x=r*cos(a),y=(i===1?18:34)*sin(a);
      if(side)pts.push(vec((face==='E'?1:-1)*x,-26+y+(i===1?-.26*x:0)));
      else pts.push(vec(r*sin(a),-29+(face==='S'?1:-1)*x*.65));
    }
    g.save();g.globalCompositeOperation='lighter';g.globalAlpha*=Math.pow(sin(PI*p),.7);
    inkArc(g,pts,4.1,h.tone+'38');inkArc(g,pts,1.6,h.hot+'b5');inkArc(g,pts,.62,h.pale);
    inkArc(g,pts.map(v=>vec(v.x*1.07,-29+(v.y+29)*1.07)),.24,h.hot+'a2');
    g.restore();
  }
}
