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
  if(ms<157)return 0;
  if(ms<396)return Math.floor(3*step(157,396,ms));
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

const fire={hot:'#ffc869',pale:'#ffe4a3',edge:'#fffde5'};
function beam(g,p,v,length,width,color){
  const n=normal(v);
  shape(g,[add(p,v,-length),add(p,n,width),add(p,v,length*.57),add(p,n,-width)],color);
}
function wash(g,p,rx,ry,color){
  oval(g,p,rx,ry,color);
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
  const line=[];
  for(let j=0;j<=26;j++){
    const age=166*(1-j/26);
    const past=t>=2550?heldTime(t-age):ms-age;
    line.push(placement(face,q.slot,past,t-age).pos);
  }
  g.save();g.globalCompositeOperation='lighter';g.globalAlpha*=sin(PI*q.travel)**.73;
  inkArc(g,line,2.58,Steel.hues[id].tone+'21');
  inkArc(g,line,.56,Steel.hues[id].pale+'90');
  inkArc(g,line.map((p,k)=>add(p,vec(.7*sin(k*.21),1.43))),.23,'#ffe3a698');
  g.restore();
}
export function formation(g,pack,ms,t,fore){
  if(ms<147)return;
  const gather=smooth(147,1164,ms),n=pack.filter(q=>q.lit).length;
  const pressure=Math.max(...pack.map(q=>q.flash));
  const rand=seeded(1921+Number(fore));
  const side=fore?0:PI;
  g.save();g.globalCompositeOperation='lighter';
  g.globalAlpha*=gather*(.41+n*.13);
  // 高低错开的残弧、流风和金屑只在人物外围走。留空正中和持剑手。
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
    if(pts.length>2)inkArc(g,pts,(.102+rand()*.158)*(1+.52*pressure),i%2?'#ffe6a58d':'#fff5d181');
  }
  for(let i=0;i<31;i++){
    const a=side+PI*rand(),v=(t*.00043+rand())%1;
    const r=67-v*15+rand()*6;
    const p=vec(cos(a)*r,-29+sin(a)*r*.67-v*4);
    const u=dir(a+1.5);
    g.save();g.globalAlpha*=sin(PI*v)**2;
    beam(g,p,u,.5+rand()*2,.13+rand()*.17,i%2?'#ffcf7a':'#fff0bb');
    g.restore();
  }
  g.restore();
}
export function suspended(g,q,t,id){
  const {grip,tip,u,length,phase,light,flash,slot,travel,breathing}=q;
  const n=normal(u),h=Steel.hues[id];
  g.save();
  g.translate(grip.x,grip.y);g.rotate((q.angle-90)*rad);
  g.scale(length/350,length/350);
  Steel.draw(g,id,light,t/[3170,2730,2960][slot]+phases[slot],flash,slot,breathing);
  g.restore();
  if(!q.lit)return;
  // 在原有剑种外形上点起金白剑心。保留三种护手和本色的轮廓。
  g.save();g.globalCompositeOperation='lighter';
  const shine=.78+.19*breathing+.32*flash;
  g.globalAlpha*=Math.min(1,shine*light);
  g.save();g.translate(q.pos.x,q.pos.y);g.rotate((q.angle-90)*rad);
  wash(g,vec(0,0),length*.73,8.1+2*flash,'#ffa82344');
  wash(g,vec(1,0),length*.56,3.7,'#ffe48580');
  g.restore();
  const body=vec(grip.x,grip.y);
  const core=[];
  for(let k=0;k<=28;k++){
    const p=k/28;
    let x=add(body,u,length*.8*p);
    if(id===2)x=add(x,n,.78*sin(PI*p)*sin(tau*p-.85));
    core.push(x);
  }
  inkArc(g,core,1.41+flash*.35,'#ffb82ecc');
  inkArc(g,core,.83+flash*.22,'#fff6d0');
  fiber(g,core,.51,'#fffbd1');
  const pommel=add(grip,u,-.16*length);
  g.save();g.lineCap='round';g.lineJoin='round';
  fiber(g,[pommel,grip],1.38,'#ffe9a1');
  fiber(g,[add(pommel,n,-1),add(pommel,n,1)],1.05,'#fff1a6');
  fiber(g,[add(add(grip,u,1),n,-3.25),grip,add(add(grip,u,1),n,3.25)],1.22,'#fff5bf');
  g.restore();
  wash(g,grip,7+flash*4,7+flash*4,'#fcb2437a');
  spark(g,tip,1.45+1.26*breathing+flash*2.3,fire,.88,(q.angle-90)*rad);
  if(flash>.001){
    const k=1-flash;
    spark(g,add(grip,u,k*length*.79),4.9,fire,flash,.28);
    g.save();g.globalAlpha*=flash;
    g.strokeStyle='#ffe6a8';g.lineWidth=.29;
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
    beam(g,spot,dir((q.angle-90)*rad+j*rand()*.94),.46+rand()*1.23,.14+rand()*.34,i%3?'#ffd97b':'#fffce5');
    if(i%8===0)spark(g,spot,1.03,fire,.84,.2);
    g.restore();
  }
  g.restore();
}

export function strings(g,pack,hand){
  g.save();g.globalCompositeOperation='lighter';
  for(const q of pack){
    if(!q.lit)continue;
    const start=add(q.grip,q.u,-3.3);
    const b=add(mix(start,hand,.45),vec(3-q.slot*2,9+q.slot));
    const c=add(mix(start,hand,.78),vec(2,4));
    const points=Array.from({length:30},(_,n)=>cubic(start,b,c,hand,n/29));
    g.save();g.globalAlpha*=.58+q.flash*.39;
    inkArc(g,points,.139,'#fadd97c0');
    g.restore();
    spark(g,hand,1.45+q.flash*1.74,fire,.62,.08);
  }
  g.restore();
}
