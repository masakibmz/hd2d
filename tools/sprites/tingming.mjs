/**
 * 听鸣蓄势 · 原生四向试画。只构造内存中的 128×128 帧，无资源输出。
 * 以人物自己的左右记关节。左脚踏前，右脚后蹬，右手握剑，左手剑指。
 * 帧序沿用 fighter.gd 的 PULL：charge / tighten 十二张加 full 两张。
 */
import {draw} from './paint.mjs';
import {makeSword} from './armory.mjs';
import {add,at,mix,dir,mul,round,sub,len,unit,perp,bezier} from './raster.mjs';

export const directions=['W','E','S','N'];
export const weapons=['青萍','玄岳','残红'];
export const sequence=[0,-1,1,2,-2,-3,3,-4,4,-5,5,-6].map(k=>
  k>=0?['charge',k]:['tighten',-k-1]).concat([['full',0],['full',1]]);
const gear=weapons.map((_,i)=>makeSword(i));

// 从踏实左脚到拧腰沉腕。蓄满后的第二张只换衣风与呼吸，足底和视线不浮动。
const pull=[0,.095,.18,.30,.37,.46,.53,.60,.70,.77,.84,.92,1,1];
const wind=[.18,.46,.83,1.13,1.42,1.93,2.36,2.78,3.35,3.83,4.18,4.38,4.64,5.43];
// 每对坐标为起势、满蓄。右行可见握剑臂外侧，左行可见剑指臂外侧。
// 南北出剑分别向画面右下、左上延伸，与右手把剑横到左胸的投影一致。
const views={
  W:{
    view:1, hip:[[1,-18],[0,-14]], neck:[[-1,-32],[-5,-27]],
    lead:[[-11,0],[-18,0]], knee:[[-9,-10],[-18,-12]], brace:[20,-2],
    R:[[3,-29],[0,-25]], L:[[-4,-29],[-8,-24]],
    elbow:[[10,-25],[10,-30]], low:[[-10,-21],[-16,-14]],
    grip:[[-9,-20],[-11,-22]], angle:[164,184], guide:10, reach:36,
    hair:[32,9], scarf:[26,7], wrap:1, sheath:[5,-1], tail:[29,5]
  },
  E:{
    view:1, hip:[[-1,-18],[0,-14]], neck:[[2,-32],[5,-27]],
    lead:[[11,-2],[17,-2]], knee:[[10,-11],[17,-13]], brace:[-20,0],
    R:[[-2,-29],[1,-25]], L:[[5,-30],[9,-25]],
    elbow:[[-7,-22],[-7,-29]], low:[[13,-16],[17,-14]],
    grip:[[10,-20],[11,-22]], angle:[-16,-5], guide:10, reach:36,
    hair:[-33,8], scarf:[-26,7], wrap:-1, sheath:[-4,-1], tail:[-30,4]
  },
  S:{
    view:0, hip:[[-2,-20],[0,-17]], neck:[[-1,-34],[2,-29]],
    lead:[[8,0],[11,0]], knee:[[9,-11],[14,-12]], brace:[-20,-7],
    R:[[-7,-31],[-5,-27]], L:[[5,-30],[8,-26]],
    elbow:[[-15,-25],[-18,-31]], low:[[13,-15],[17,-16]],
    grip:[[-7,-20],[-8,-25]], angle:[9,10], guide:17, reach:35.5,
    hair:[-28,4], scarf:[-23,7], wrap:-1, sheath:[6,-1], tail:[24,5]
  },
  N:{
    view:2, hip:[[2,-20],[1,-18]], neck:[[0,-34],[-4,-30]],
    lead:[[-11,-5],[-16,-7]], knee:[[-9,-14],[-18,-18]], brace:[15,0],
    R:[[6,-31],[3,-28]], L:[[-6,-32],[-10,-29]],
    elbow:[[12,-26],[13,-32]], low:[[-13,-19],[-19,-19]],
    grip:[[-8,-22],[-13,-26]], angle:[199,195], guide:9, reach:34.5,
    hair:[34,8], scarf:[23,11], wrap:1, sheath:[-6,-1], tail:[17,7]
  }
};

function posture(key,i,id){
  const v=views[key], t=pull[i], windPhase=wind[i];
  const sample=(pair,u=t)=>round(mix(...pair,u));
  const angle=v.angle[0]*(1-t)+v.angle[1]*t;
  const bearing=dir(angle), hand=sample(v.grip);
  const bladeTip=round(add(hand,mul(bearing,v.reach)));
  const off=round(add(hand,mul(bearing,v.guide+(id===1?1:0))));
  const n=sample(v.neck), hip=sample(v.hip);
  const step=Math.min(1,t*3.4),left=sample(v.lead,step);
  if((key==='E'||key==='N')&&(i===1||i===2))left[1]-=1;
  const lead=sample(v.knee,Math.max(t,.79*step));
  const rear=round(mix(at(hip,key==='W'||key==='N'?2:-2,0),at(v.brace,0,-4),.5));
  return {
    clip:sequence[i][0],i,body:'charge',view:v.view,hip,collar:n,armed:true,
    a:v.brace,b:left,hand,off,blade:angle,scale:len(sub(hand,bladeTip))/33,
    twist:v.wrap*(.26+.58*t),wind:windPhase,flow:key==='E'?.42:key==='W'?.12:.26,skirt:0,
    bow:t>.46?1:0, key,v,t,lead,rear,right:sample(v.R),left:sample(v.L),
    elbow:sample(v.elbow),freeElbow:sample(v.low),gear:id
  };
}

// 左向另画额发和眉眼。耳坠、碎发及高光在自己的像素位置。
const westHead=[
  '     HtttHHH     ',
  '   HttnnnnnttH   ',
  '  HttnnssnnsttH  ',
  ' HtnsttntntnsttH ',
  ' HtttnnttnnttttH ',
  ' HHntttnnttnnttH ',
  '  HtnHnttnntntttH',
  '  HnHLntHStnttttH',
  '  HLSSHSLSttnnttH',
  '  HHHHLLSSSHntttH',
  '  HLHHLILSoHnntH ',
  ' HLLHILLStHttntH ',
  '  HLLLLSHtntntH  ',
  '   HLSLLStnHttH  ',
  '    HSSSHtHtHH   ',
  '      HHhsHH     '
];
function faceAndGaze(a,d){
  const {pic,P,head,face,brush,colors:C}=a;
  const {ink,seam,ivory,bone,skin,skinShade,blush2,red,verm,blood,gold}=C;
  const b=brush(head);
  if(d.key==='W'){
    const palette={H:ink,h:seam,t:P.hair,n:P.strand,s:P.shine,S:skinShade,L:ivory,I:bone,o:blush2};
    westHead.forEach((row,y)=>[...row].forEach((mark,x)=>{
      if(palette[mark])pic.point(palette[mark],head[0]+x-8,head[1]+y-15);
    }));
    b.line(P.tip,-5,-11,-3,-12);b.dot(P.tip,1,-13,2,-13);
    b.line(blood,1,-8,5,-9,7,-9);
    b.line(red,1,-8,4,-7,7,-8);b.dot(verm,5,-8,6,-8);
    b.line(P.hair,0,-7,1,1);b.dot(P.shine,0,-5,0,-4);b.dot(gold,1,-5,1,-4);
    b.line(ink,-6,-5,-4,-5,-3,-6);
    b.dot(ink,-5,-4);b.dot(bone,-4,-4);b.dot(skin,-5,-3);
  }else{
    face();
    if(d.key==='E'){
      b.line(ink,3,-6,5,-5,6,-5);
      b.dot(ink,5,-4);b.dot(bone,4,-4);b.dot(skin,5,-3);
    }else if(d.key==='S'){
      // 左手在画面右边。两只眼均向右下的剑锋收，不直视镜头。
      b.line(ink,-5,-6,-3,-6,-2,-5);b.line(ink,2,-5,4,-6,5,-6);
      b.line(ivory,-5,-4,-2,-4);b.line(ivory,2,-4,5,-4);
      b.dot(bone,-4,-4,3,-4);
      b.dot(ink,-3,-4,-2,-4,-2,-3,4,-4,5,-4,5,-3);
      b.dot(skinShade,-5,-3,2,-3);b.dot(skin,1,-3);
    }else{
      // 能看到后脑和左侧极窄的脸缘，不把完整正脸贴到背面。
      b.line(ink,-8,-7,-8,-4,-6,-2);
      b.dot(skinShade,-7,-4,-6,-3);b.dot(ivory,-7,-3);b.dot(gold,-5,-4);
    }
  }
}

function hair(a,d){
  const {head,streamer,brush,P,colors:C}=a;
  const {t,v,wind:w}=d, s=v.wrap;
  const root=at(head,d.key==='W'?5:d.key==='E'?-6:d.key==='N'?1:-4,-12);
  const reach=.67+.33*t;
  const tip=at(root,Math.round(reach*v.hair[0]+1.4*s*Math.cos(w)),
    v.hair[1]+Math.round(6*(1-t)+2*Math.sin(w)));
  const arch=at(root,10*s,-9),fall=at(tip,-7*s,-9);
  streamer(root,arch,fall,tip,4.4,P.strand,P.hair,P.shine);
  streamer(at(root,s,1),at(arch,-s,4),at(fall,-2*s,5),at(tip,-4*s,4),2.7,P.hair,C.ink,P.strand);
  a.pic.line(P.shine,...bezier(at(root,s,-2),at(arch,-s,1),at(fall,0,1),tip).slice(1,8));
  const knot=at(root,2*s,-1);
  const fly=at(tip,-s,-4+Math.round(1.85*Math.sin(w+.8)));
  streamer(knot,at(knot,s*9,-1),at(fly,-9*s,-5),fly,1.52,C.red,C.blood,C.verm,true);
  streamer(at(knot,0,1),at(knot,7*s,2),at(tip,-9*s,2),at(tip,-3*s,4),1.04,C.red,C.claret,C.red,true);
  const k=brush(root,[s,0],[0,1]);
  k(C.blood,-2,0,1,-3,3,-2,3,3,-1,4);
  k.line(C.red,2,-2,1,1,2,3);k.dot(C.gold,2,-2,3,-1,1,2);
}

function streamers(a,d){
  const {streamer,colors:C}=a,{v,t,wind:w}=d,s=v.wrap;
  const A=at(d.collar,4*s,1),B=at(A,v.scarf[0]*(.64+.36*t),v.scarf[1]+2*Math.cos(w));
  streamer(A,at(A,7*s,0),at(B,-5*s,-6),B,2.4,C.red,C.blood,C.verm);
  streamer(A,at(A,5*s,3),at(B,-6*s,2),at(B,-3*s,4),1.37,C.red,C.claret,C.blood);
}

function leg(a,d,lead){
  const {P,pic,boot,colors:C}=a;
  const foot=lead?d.b:d.a, knee=lead?d.lead:d.rear;
  const out=Math.sign(foot[0]-d.hip[0]), upper=at(d.hip,out*2,0), ankle=at(foot,0,-4);
  const near=lead===(d.key==='S'||d.key==='W');
  const cloth=near?P.mid:P.shadow,lit=near?P.lit:P.mid;
  // 后蹬腿是一条不断的斜线。前腿由大腿和弯膝小腿两段构成。
  if(lead){
    pic.stroke(C.ink,[upper,knee],4.18);
    pic.stroke(cloth,[upper,knee],3.28);
    pic.stroke(C.ink,[knee,ankle],3.7);
    pic.stroke(cloth,[knee,ankle],2.62);
    pic.fill(cloth,at(upper,0,-2),at(knee,-out,-3),at(knee,2*out,-2),at(knee,2*out,1),at(knee,-out,2),at(upper,0,2));
    pic.line(lit,at(upper,out,-2),at(knee,-out,-3),at(knee,2*out,-2));
    pic.line(near?P.rim:P.lit,at(knee,out,-3),at(knee,2*out,-2));
    pic.line(P.deep,at(upper,out,2),at(knee,-2*out,1),at(ankle,-out,1));
    pic.line(P.shadow,at(knee,2*out,0),at(knee,0,1),at(knee,-out,1));
  }else{
    pic.stroke(C.ink,[upper,ankle],4.25);
    pic.stroke(cloth,[upper,ankle],u=>3.52-u);
    const u=unit(sub(ankle,upper)),v=mul(perp(u),-out);
    pic.line(lit,add(upper,mul(v,2)),add(knee,mul(v,2)),add(ankle,mul(v,1.7)));
    pic.line(P.deep,add(upper,mul(v,-2)),add(knee,mul(v,-2)),add(ankle,mul(v,-1.7)));
    pic.line(P.deep,add(knee,mul(v,-1)),add(knee,u));
  }
  pic.line(near?C.bronze:P.mid,at(ankle,-1,-2),at(ankle,1,-1));
  boot(foot,near,d.key==='E'||(d.key!=='W'&&out>0));
  if(!near&&d.view!==1){
    const b=a.brush(foot,[out,0],[0,1]);
    b.line(P.lit,-2,-4,0,-4,2,-3);b.line(C.bronze,-1,-2,2,-2);
    b.dot(P.lace,0,-2,2,-1);
  }
}

function scabbard(a,d){
  const base=at(d.hip,...d.v.sheath), end=at(d.hip,...d.v.tail);
  const u=unit(sub(end,base));
  gear[0].sheath(a.brush(base,u,perp(u)),len(sub(end,base)),true,base,u);
}

function sleeve(a,shoulder,elbow,wrist,near){
  const {pic,P,colors:C,brush}=a;
  const shade=near?P.shadow:P.deep,mid=near?P.mid:P.shadow,lit=near?P.lit:P.mid;
  const along=unit(sub(wrist,elbow)), across=perp(along);
  const outer=unit(sub(elbow,mix(shoulder,wrist,.5)));
  const cap=add(elbow,mul(outer,2));
  pic.stroke(C.ink,[shoulder,elbow],4.04);
  pic.stroke(shade,[shoulder,elbow],3.36);
  pic.stroke(mid,[at(shoulder,0,-1),at(elbow,0,-1)],2.15);
  pic.line(lit,at(shoulder,0,-3),at(elbow,0,-3));
  const pad=brush(elbow);
  pad(C.ink,-4,0,-2,-4,2,-4,4,-1,3,2,1,4,-2,3);
  pad(mid,-3,0,-2,-3,1,-3,3,-1,2,2,1,3,-2,2);
  pad.line(lit,-2,-2,0,-3,2,-2);
  pad.line(shade,-2,1,0,2,2,1);
  pic.stroke(C.ink,[elbow,wrist],3.43);
  pic.stroke(mid,[elbow,wrist],u=>2.89-.85*u);
  const alongSleeve=brush(elbow,along,across), l=len(sub(elbow,wrist));
  alongSleeve.line(lit,0,-2,l-4,-2);
  alongSleeve.line(shade,1,1,l-4,2);
  pic.line(near?P.rim:P.lit,cap,mix(add(elbow,mul(across,-2)),add(wrist,mul(across,-2)),.36));
  const cuff=brush(wrist,along,across);
  cuff(C.ink,-6,-3,-2,-3,-1,-2,-1,2,-2,3,-6,3);
  cuff(shade,-5,-2,-2,-2,-2,2,-5,2);
  cuff.line(near?P.edge:P.hem,-6,-2,-6,2);
  cuff.line(near?C.brass:C.bronze,-3,-2,-3,2);
  cuff.dot(C.gold,-3,-2,-3,-1,-3,2);
  cuff.dot(near?C.bone:P.rim,-4,-1);
  if(l>10){
    alongSleeve.line(near?P.rim:P.lit,1,-2,l*.37,-2);
    alongSleeve.line(P.deep,l*.37,-2,l*.37+1,0,l*.37,2);
    alongSleeve.dot(near?C.brass:C.bronze,l*.37+1,-2,l*.37+1,2);
  }
}

// 右手四指包柄。左掌有折回的无名指与小指，食指和中指并立，根部贴着剑身。
// 指尖从甲面越过刃背，画面左右两侧分别处理近手和远手的遮挡。
function grip(a,d){
  const s=d.key==='W'||d.key==='N'?-1:1;
  const r=a.brush(d.hand,[s,0],[0,1]),C=a.colors;
  r(C.ink,-3,-1,-2,-2,1,-2,2,-1,2,1,1,2,-2,2);
  r(C.skinShade,-2,-1,1,-1,1,1,-2,1);
  r.line(C.ivory,-2,-1,0,-1,1,0);
  r.dot(C.skin,-2,0,0,1,1,1);
  r.dot(C.blush2,-1,0,-1,1);
  r.dot(C.bone,0,-1);
  r.line(C.skin,1,-1,1,0);
}
function fingers(a,d,near){
  const {colors:C}=a,s=d.key==='W'||d.key==='N'?-1:1;
  const b=a.brush(d.off,[s,0],[0,1]);
  b(C.ink,-2,2,-1,-2,2,-2,3,1,1,3,-1,3);
  b(C.skinShade,-1,0,1,-1,2,1,1,2,-1,2);
  b.line(C.skin,-1,0,-1,1,1,1);
  b.dot(C.ivory,0,1);b.dot(C.blush2,1,1,2,1);
  // 两根直指在同一掌上。远侧的掌根可被剑面局部盖住。
  const top=d.key==='E'&&d.gear===1?-9:-7;
  b(C.ink,-2,0,-2,top,-1,top-1,0,top-1,2,top,2,0);
  b.line(C.ivory,-1,top,-1,-1);b.line(C.skin,1,top+1,1,-1);
  b.line(C.skinShade,0,-3,0,-1);b.line(C.blush2,0,top+2,0,-4);
  b.dot(C.ink,0,top,0,top+1);
  b.dot(C.bone,-1,top,-1,top+1);b.dot(C.ivory,1,top+1,1,top+2);
  if(near){
    b.line(C.skin,0,-1,0,1,-1,1);
    b.line(C.ivory,-1,0,0,0);b.dot(C.skinShade,1,0);
  }
}

// 低身时衣摆被弓起的大腿顶开。腰线上保留原画衣领、交襟、后背纹与腰带。
function shortCoat(a,d){
  const {P,pic,colors:C,coat}=a;
  const first=(pic.oy+d.hip[1]+3)*pic.w;
  const legs=pic.data.slice(first,first+pic.w*16);
  coat();
  pic.data.set(legs,first);
  const side=d.key==='E'||d.key==='W',s=side?d.v.wrap:d.key==='N'?1:-1;
  const b=a.brush(d.hip,[s,0],[0,1]);
  const high=side?7:10;
  b(C.ink,-6,1,6,0,10,5,5,high,1,high-2,-3,high+1,-7,6,-10,3);
  b(P.shadow,-5,1,5,0,9,5,5,high-1,0,high-3,-3,high,-6,6,-9,3);
  b(P.mid,-5,2,3,1,7,5,4,high-2,0,high-4,-3,high-2,-8,3);
  b(P.deep,0,1,3,2,5,high-2,1,high-3,-2,high-2);
  b.line(P.lit,-5,2,-7,3,-4,5,-3,high-2);
  b.line(P.hem,8,5,5,high-1,2,high-2);
  b.line(P.hem,-8,3,-6,6,-3,high);
  b.line(P.edge,-7,4,-6,6);b.dot(P.lace,-8,3,-5,6,6,high-3);
  const cloth=at(d.hip,3*s,0);
  a.streamer(cloth,at(cloth,4*s,5),at(cloth,11*s,4+Math.cos(d.wind)),at(cloth,s*(side?19:8),side?4:5),1.28,C.red,C.blood,C.verm);
}

function compose(a,d){
  const {key}=d,front=key==='S',back=key==='N',west=key==='W',east=key==='E';
  const nearLeft=west||front;
  const drawRight=()=>sleeve(a,d.right,d.elbow,d.hand,!west);
  const drawLeft=()=>sleeve(a,d.left,d.freeElbow,at(d.off,0,1),nearLeft);
  const sword=()=>{
    const u=unit(sub(a.marks.tip,d.hand)),v=mul(perp(u),u[0]<0?-1:1);
    gear[d.gear].steel(a.brush(d.hand,u,v),len(sub(a.marks.tip,d.hand)),d.hand,u,v);
    grip(a,d);
  };
  const face=()=>{faceAndGaze(a,d);a.collar()};
  if(west)a.head[0]-=3;
  if(!back)hair(a,d);
  streamers(a,d);
  leg(a,d,!nearLeft);
  leg(a,d,nearLeft);
  if(east||front)scabbard(a,d);
  if(back){
    drawRight();drawLeft();sword();fingers(a,d,true);
    shortCoat(a,d);scabbard(a,d);face();hair(a,d);
  }else{
    if(east)drawLeft();
    shortCoat(a,d);
    if(west)scabbard(a,d);
    face();
    drawRight();
    if(!east)drawLeft();
    if(east)fingers(a,d,false);
    sword();
    if(!east)fingers(a,d,true);
    else{
      const k=a.brush(d.off);
      const c=d.gear===1?4:2;
      k.line(a.colors.skinShade,-2,c,-1,c+1,1,c+1,2,c);
      k.line(a.colors.skin,-1,c,1,c);
      k.dot(a.colors.ivory,-1,c,0,c-1);
      k.line(a.colors.skinShade,2,c-2,2,c);
    }
  }
}

export function tingming(key,i=12,id=0){
  if(!views[key]||!sequence[i]||!gear[id])throw Error('听鸣帧索引越界');
  const d=posture(key,i,id);
  const {pic,marks}=draw(d.clip,i,d.view,false,gear[id],d,a=>compose(a,d));
  return {pic,marks,pose:d};
}
