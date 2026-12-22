/**
 * 听鸣双手架剑。手、肘、脚位都按角色自身左右记录。四向分开画，不镜像。
 * 只在内存中构造独立的 128×128 帧，蓄势帧序沿用 fighter.gd 的 PULL。
 */
import {draw} from './paint.mjs';
import {pose} from './poses.mjs';
import {makeSword} from './armory.mjs';
import {add,at,mix,dir,mul,round,sub,len,unit,perp,bezier,lerp} from './raster.mjs';

export const directions=['W','E','S','N'];
export const weapons=['青萍','玄岳','残红'];
export const sequence=[0,-1,1,2,-2,-3,3,-4,4,-5,5,-6].map(k=>
  k>=0?['charge',k]:['tighten',-k-1]).concat([['full',0],['full',1]]);
const gear=weapons.map((_,i)=>makeSword(i));
const rearGrip=(hand,axis,id)=>round(add(hand,mul(axis,id===1?-8:-7)));

// 四个落点依次为低持、提剑、拧腰横架、沉肩蓄满。双足先站定，靠髋部的前后移重心。
// 朝左看见胸前，朝右看见肩背。沿剑轴看时压短剑身，保留双手之间的一截缠柄。
const views={
  W:{
    view:1,wrap:1,hip:[[-5,-19],[-2,-17],[1,-15],[1,-13]],neck:[[-6,-33],[-8,-32],[-6,-30],[-6,-28]],
    foot:[16,0],brace:[-19,-2],
    R:[[-10,-30],[-13,-30],[-13,-26],[-14,-23]],L:[[-1,-30],[1,-31],[1,-30],[0,-28]],
    elbow:[[-14,-19],[-14,-21],[-9,-17],[-6,-14]],high:[[6,-19],[9,-25],[16,-29],[22,-32]],
    grip:[[-13,-19],[-9,-26],[0,-26],[4,-24]],angle:[159,183,179,169],reach:[35,36,37,37],
    hair:[35,-1],scarf:[28,10],sheath:[3,-1],tail:[30,4]
  },
  E:{
    view:1,wrap:-1,hip:[[4,-19],[2,-17],[0,-15],[-1,-13]],neck:[[5,-33],[7,-32],[6,-30],[6,-28]],
    foot:[-16,-3],brace:[19,0],
    R:[[10,-31],[13,-28],[12,-27],[12,-25]],L:[[0,-30],[-1,-31],[-1,-30],[-1,-29]],
    elbow:[[14,-20],[14,-19],[10,-17],[7,-14]],high:[[-5,-20],[-10,-25],[-16,-29],[-21,-32]],
    grip:[[12,-19],[7,-26],[1,-26],[-3,-24]],angle:[21,-5,2,11],reach:[35,36,37,37],
    hair:[-34,-2],scarf:[-28,11],sheath:[-4,-1],tail:[-31,3]
  },
  S:{
    view:0,wrap:-1,hip:[[0,-21],[-1,-19],[-2,-17],[-3,-16]],neck:[[1,-35],[2,-34],[4,-32],[5,-31]],
    foot:[15,-7],brace:[-14,0],
    R:[[-5,-32],[-4,-30],[-2,-28],[0,-27]],L:[[6,-33],[7,-32],[9,-30],[10,-29]],
    elbow:[[-10,-22],[-7,-20],[0,-18],[4,-15]],high:[[10,-20],[14,-27],[19,-32],[21,-34]],
    grip:[[-4,-20],[2,-24],[9,-25],[14,-24]],angle:[128,142,131,121],reach:[20,26,24,21],
    hair:[-31,6],scarf:[-27,8],sheath:[3,-1],tail:[26,4]
  },
  N:{
    view:2,wrap:1,hip:[[1,-21],[2,-19],[3,-17],[4,-16]],neck:[[-1,-35],[-4,-33],[-6,-31],[-7,-30]],
    foot:[-13,0],brace:[17,-7],
    R:[[5,-32],[0,-31],[-6,-30],[-11,-28]],L:[[-5,-32],[-3,-32],[-2,-30],[-1,-29]],
    elbow:[[-1,-23],[-7,-21],[-13,-18],[-16,-16]],high:[[10,-22],[10,-28],[10,-31],[11,-32]],
    grip:[[-8,-21],[-13,-24],[-17,-26],[-17,-26]],angle:[201,213,206,198],reach:[25,25,21,18],
    hair:[34,9],scarf:[29,10],sheath:[-3,-2],tail:[22,4]
  }
};
const progress=[0,.26,.69,1,1.17,1.44,1.71,1.92,2,2.31,2.62,2.87,3,3];
const wind=[.18,.46,.83,1.13,1.42,1.93,2.36,2.78,3.35,3.83,4.18,4.38,4.64,5.43];
function posture(key,i,id){
  const v=views[key],stage=progress[i],k=Math.min(2,Math.floor(stage)),u=stage-k,t=stage/3;
  const sample=pair=>round(mix(pair[k],pair[k+1],u));
  const angle=lerp(v.angle[k],v.angle[k+1],u);
  const hand=sample(v.grip),bearing=dir(angle);
  const off=rearGrip(hand,bearing,id);
  return {
    clip:sequence[i][0],i,body:'charge',view:v.view,hip:sample(v.hip),collar:sample(v.neck),armed:true,
    a:v.brace,b:v.foot,hand,off,blade:angle,scale:lerp(v.reach[k],v.reach[k+1],u)/33,
    twist:v.wrap*(.25+.62*t),wind:wind[i],flow:.23,skirt:0,bow:t>.6?1:0,
    key,v,t,right:sample(v.R),left:sample(v.L),
    elbow:sample(v.elbow),freeElbow:sample(v.high),gear:id
  };
}

// 松手后两次连切，第三次顺肩举剑下劈。收式时让腰先回，袖、穗和马尾晚一拍。
// 侧身按出剑轴记录握点与锋角；纵向单画透视压缩和回身的横扫。
export const recoverTimes=[0,46,90,132,170,208,246,284,322,360,400,442,484];
export const cutTimes=[0,48,95,168,262,333,403,474,544,615,685,749,813,...recoverTimes.map(ms=>902+ms)];
export const after=cutTimes.map((_,i)=>i<13?['cleave',i]:['recover',i-13]);
const sideCut=[
  [-2,-23,18],[8,-19,13],[22,-30,-25],[18,-39,-55],
  [22,-22,6],[13,-16,13],[0,-14,165],[-13,-20,188],[-13,-36,226],[1,-47,273],
  [23,-25,9],[21,-17,17],[18,-16,15]
];
const northCut=[
  [-16,-25,191],[-20,-23,176],[-22,-33,214],[-8,-44,256],
  [18,-29,342],[20,-26,345],[16,-23,5],[12,-23,327],[9,-36,290],[0,-47,265],
  [-13,-37,229],[-17,-29,201],[-17,-24,187]
];
const southCut=[
  [14,-24,121],[11,-20,134],[-15,-20,154],[-22,-31,192],
  [14,-19,35],[18,-21,25],[20,-24,3],[17,-28,-8],[10,-39,-38],[6,-46,-78],
  [-6,-24,113],[-11,-19,133],[-12,-17,143]
];
const hipDrive=[0,2,6,5,7,5,1,-3,-5,-1,8,9,8];
const rise=[-1,-1,3,6,1,0,1,3,5,6,-1,-1,0];
function strokePose(key,index,id){
  const j=index-sequence.length,side=key==='W'||key==='E',sign=key==='W'?-1:1;
  const d=posture(key,12,id),home=posture(key,0,id);
  const recover=Math.min(1,Math.max(0,(j-11)/6));
  const turn=[0,.25,.82,.71,1,.65,.31,-.35,-.62,.18,1,1,.92][j];
  const [x,y,pitch]=side?sideCut[j]:key==='S'?southCut[j]:northCut[j];
  const hand=[side?x*sign:x,y],angle=side&&sign===-1?180-pitch:pitch;
  const axis=dir(angle),off=rearGrip(hand,axis,id);
  const strong=side?sign:key==='S'?1:-1;
  const drive=hipDrive[j]*(1-recover),h=rise[j]*(1-recover);
  const shift=side?drive*sign:turn*strong*3*(1-recover);
  const joint=(name,f=1)=>round(at(mix(d[name],home[name],recover),shift*f,-h*f));
  const hip=joint('hip'),collar=joint('collar',1.13);
  if(side){
    // 剑过头顶前髋部先回中。第三斩靠双足推地，避免膝盖跟着剑尖横跳。
    hip[0]=Math.round(lerp(d.hip[0],home.hip[0],recover)+shift*.54);
    if(j===9)hip[0]=sign;
    hip[1]=Math.max(hip[1],j===9?-15:-18);
  }
  const right=joint('right',.8),left=joint('left',.8);
  const low=[-1,2,3,4,5,7,6,3,3,-1,4,6,7][j];
  const elbow=round(at(mix(right,hand,.56),-strong*3,low));
  const freeElbow=round(at(mix(left,off,.54),-strong*5,low-2));
  if(!side){
    elbow[0]-=5;freeElbow[0]+=7;
    if(j>=8&&j<=10){elbow[0]-=3;freeElbow[0]+=3}
  }
  // 让高肘带动剑柄，落地那张画保留弯曲，避免两个肘同时绷直。
  const transition=(p,k)=>round(mix(d[k],p,Math.min(1,.16+j*.53)));
  const reach=side?35:([2,4,6,7,8].includes(j)?29:23);
  const safe=axis[1]>.001?Math.min(reach,(-hand[1]-3)/axis[1]):reach;
  return {...d,i:index,clip:after[j][0],hip,collar,hand,off,right,left,
    elbow:transition(elbow,'elbow'),freeElbow:transition(freeElbow,'freeElbow'),
    blade:angle,scale:safe/33,bow:j>=10&&j<=13?2:0,wind:4.7+6.3*j/17,
    t:1-recover,twist:-strong*turn,flow:.3+.58*Math.abs(turn)};
}

// 从第三斩末帧收回到 ready。先移重心收远脚，再换支撑脚，最后手腕和发带垂下。
// 横向用整把剑；南北向压短透视，在身前/背后绕过剑尖，避免一帧内换边。
const settleBlade={
  E:[[17,-19,12],[16,-20,9],[15,-21,7],[15,-22,6],[14,-22,7],[13,-21,10],[12,-20,14],[11,-19,18],[10,-18,21],[9,-18,23],[8,-18,25],[7,-18,25],[7,-18,24]],
  W:[[-17,-19,169],[-16,-20,172],[-16,-21,174],[-15,-22,174],[-14,-22,172],[-13,-21,169],[-12,-20,165],[-11,-19,162],[-10,-18,159],[-9,-18,157],[-8,-18,155],[-8,-18,155],[-8,-18,156]],
  S:[[-11,-19,142],[-10,-20,138],[-9,-21,132],[-7,-22,122],[-4,-22,110],[-1,-21,94],[2,-20,78],[5,-19,61],[7,-19,46],[8,-18,34],[9,-18,27],[9,-18,24],[9,-18,23]],
  N:[[-16,-25,190],[-15,-25,196],[-13,-25,205],[-10,-25,219],[-7,-24,235],[-3,-23,255],[1,-22,275],[4,-21,297],[6,-20,314],[8,-19,327],[9,-18,336],[9,-18,340],[9,-18,341]]
};
function relax(key,i,id){
  const j=i-27,west=key==='W',south=key==='S',side=west||key==='E';
  const first=stance(strokePose(key,26,id));
  const goal=pose('ready',0,first.view,false);
  const toward=([x,y])=>[west?-1-x:x,y];
  const pivot=toward(goal.hip);
  const from=first.hip[0];
  const [x,y,angle]=settleBlade[key][j],hand=[x,y],axis=dir(angle);
  const release=[0,0,0,0,0,.13,.39,.68,.86,.98,1,1,1][j];
  const off=round(mix(rearGrip(hand,axis,id),toward(goal.off),release));
  if(j>=5&&j<=9)off[1]+=[1,2,3,2,1][j-5];
  const hipU=[0,.04,.13,.27,.48,.73,.94,1.13,1.19,1.14,1.06,1,1][j];
  const hip=[Math.round(lerp(from,pivot[0],hipU)),side?[-17,-18,-18,-19,-19,-19,-19,-18,-18,-19,-19,-19,-19][j]:[-18,-18,-19,-19,-19,-19,-19,-18,-18,-19,-19,-19,-19][j]];
  const unwind=[.06,.15,.24,.34,.47,.57,.69,.78,.86,.93,.98,1,1][j];
  const collar=round(mix(first.collar,toward(goal.collar),unwind));
  const step=(start,end)=>{
    const behind=start[1]<0;
    const u=(behind?[0,0,.12,.35,.65,.89,1,1,1,1,1,1,1]:[0,0,0,0,0,0,0,.14,.38,.66,.9,1,1])[j];
    const p=round(mix(start,toward(end),u));
    p[1]-=Math.round(1.6*Math.sin(u*Math.PI));
    return p;
  };
  const a=step(first.a,south?goal.b:goal.a),b=step(first.b,south?goal.a:goal.b);
  const endRight=toward(at(goal.collar,side?-3:6,2)),endLeft=toward(at(goal.collar,side?3:-6,2));
  const right=round(mix(first.right,endRight,unwind)),left=round(mix(first.left,endLeft,unwind));
  const elbow=round(mix(first.elbow,at(mix(right,hand,.52),0,2),unwind));
  const freeElbow=round(mix(first.freeElbow,at(mix(left,off,.52),0,2),unwind));
  const reach=side?lerp(35,33,unwind):[23,22,21,19,17,15,15,16,18,20,22,24,24.75][j];
  const fall=[0,.01,.04,.09,.18,.30,.44,.58,.72,.84,.93,.98,1][j];
  const d={...first,i,clip:'recover',hip,collar,a,b,right,left,elbow,freeElbow,hand,off,blade:angle,
    scale:reach/33,wind:lerp(first.wind,4*Math.PI,fall),flow:lerp(first.flow,.09,fall),
    twist:lerp(first.twist,goal.twist,unwind),t:(1-fall)*first.t,bow:j<2?2:j<5?1:0,fall,release};
  for(const [f,k] of [[a,'rear'],[b,'lead']]){
    const front=(k==='rear')!==south;
    const fromFoot=k==='rear'?first.a:first.b,toFoot=toward(front?goal.a:goal.b);
    const plant=(f[0]-fromFoot[0])/(toFoot[0]-fromFoot[0]);
    const root=at(pivot,(side?1.6:3)*(front?1:-1)*(west?-1:1),0);
    const target=at(mix(root,at(toFoot,0,-4),.6),side?(west?-1:1)*(front?3.2:1.8):front?1.4:-1.4,-1);
    d[k]=round(mix(first[k],target,plant));
    d[k][1]=Math.min(d[k][1],f[1]-11);
  }
  return d;
}

// 末段已经松开柄尾，逐渐接回常规持剑的衣袖、发带和步幅。
// 左向在这时才转入 ready 的作画坐标。输出仍为独立整帧和实际朝向的定位点。
function readyBridge(d){
  const west=d.key==='W',south=d.key==='S';
  const local=([x,y])=>[west?-1-x:x,y];
  const dest={...pose('ready',0,d.view,false),hip:local(d.hip),collar:local(d.collar),
    a:local(south?d.b:d.a),b:local(south?d.a:d.b),hand:local(d.hand),off:local(d.off),
    blade:west?180-d.blade:d.blade,scale:d.scale,flow:d.flow,twist:d.twist,wind:d.wind};
  const trail={...d,hip:dest.hip,collar:dest.collar,key:west?'E':d.key,v:west?views.E:d.v};
  const {pic,marks}=draw('ready',0,d.view,false,gear[d.gear],dest,d.fall===1?null:a=>{
    const back=d.key==='N';
    if(!back)hair(a,trail);
    streamers(a,trail);
    a.hem();
    const feet=dest.near?[dest.b,dest.a]:[dest.a,dest.b];
    for(const foot of feet){
      const knee=local((foot===dest.a)!==south?d.rear:d.lead);
      a.trousers(foot,foot===dest.a,foot===feet[1],knee);
    }
    if(!back)scabbard(a,trail);
    a.sleeve(a.freeBase,dest.off,false);
    if(back){a.sleeve(a.armBase,dest.hand,true);a.steel()}
    a.coat();
    if(back)scabbard(a,trail);
    a.face();a.collar();
    if(back)hair(a,trail);
    else{a.sleeve(a.armBase,dest.hand,true);a.steel()}
  });
  if(west){
    for(let y=0;y<pic.h;y++)pic.data.subarray(y*pic.w,(y+1)*pic.w).reverse();
    marks.tip=local(marks.tip);
  }
  return {pic,marks:{...marks,hip:d.hip,hand:d.hand,off:d.off,feet:[d.a,d.b]},pose:d};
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
    b.dot(ink,-5,-4,-4,-4);b.dot(bone,-3,-4);b.dot(skin,-5,-3);
  }else{
    face();
    if(d.key==='E'){
      b.line(ink,3,-6,5,-5,6,-5);
      b.dot(ink,5,-4,4,-4);b.dot(bone,3,-4);b.dot(skin,5,-3);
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

// 发根随头先回正，发梢、绳结和围巾随后才垂下。北向从背后扫过，不在换层时翻边。
function settlingHair(a,d){
  const {head,streamer,brush,P,colors:C}=a,{v,key,fall:f}=d,s=v.wrap;
  if(f>=.98)return a.looseHair();
  const back=key==='N',west=key==='W',side=d.view===1;
  const dir=west?1:-1;
  const startX=west?5:side?-6:back?1:-4;
  const base=at(head,Math.round(lerp(startX,side?6*dir:back?-1:-5,f)),-12);
  const follow=(from,to)=>round(add(base,mix(from,to,f)));
  const tip=follow([v.hair[0]*.94-s,v.hair[1]+2],[dir*(side?11:9),18]);
  const arch=follow([10*s,-9],[9*dir,-9]);
  const end=at(tip,Math.round(lerp(-7*s,-7*dir,f)),-8);
  streamer(base,arch,end,tip,4.4,P.strand,P.hair,P.shine);
  streamer(at(base,s,1),at(arch,-s,4),at(end,0,5),at(tip,-4*s,4-3*f),2.7,P.hair,C.ink,P.strand);
  a.pic.line(P.shine,...bezier(at(base,s,-2),at(arch,-s,1),end,tip).slice(1,8));
  const knot=at(base,Math.round(lerp(2*s,3*dir,f)),-1);
  const fly=follow([v.hair[0]*.94+s,v.hair[1]-2],[16*dir,13]);
  const end2=follow([v.hair[0]*.94-5*s,v.hair[1]+6],[12*dir,17]);
  streamer(knot,follow([11*s,-2],[11*dir,-2]),at(fly,Math.round(lerp(-9*s,-8*dir,f)),-4),fly,1.52,C.red,C.blood,C.verm,true);
  streamer(at(knot,0,1),follow([9*s,1],[9*dir,2]),at(end2,Math.round(lerp(-5*s,-6*dir,f)),-3),end2,.98,C.red,C.claret,C.red,true);
  const k=brush(base,[s,0],[0,1]);
  k(C.blood,-2,0,1,-3,3,-2,3,3,-1,4);
  k.line(C.red,2,-2,1,1,2,3);k.dot(C.gold,2,-2,3,-1,1,2);
}

function hair(a,d){
  if(d.fall!==undefined)return settlingHair(a,d);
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
  const fly=at(tip,2*s,-3+Math.round(2.8*Math.sin(w+.8)));
  streamer(knot,at(knot,s*9,-1),at(fly,-9*s,-5),fly,1.52,C.red,C.blood,C.verm,true);
  streamer(at(knot,0,1),at(knot,7*s,2),at(tip,-9*s,2),at(tip,-5*s,4),.91,C.red,C.claret,C.red,true);
  const k=brush(root,[s,0],[0,1]);
  k(C.blood,-2,0,1,-3,3,-2,3,3,-1,4);
  k.line(C.red,2,-2,1,1,2,3);k.dot(C.gold,2,-2,3,-1,1,2);
}

function streamers(a,d){
  const {streamer,colors:C}=a,{v,t,wind:w}=d,s=v.wrap;
  if(d.fall!==undefined){
    if(d.fall>=.95)return a.scarfEnds();
    const dest=d.key==='W'?1:-1;
    const A=at(d.collar,Math.round(lerp(4*s,5*dest,d.fall)),1);
    const B=at(A,Math.round(lerp(v.scarf[0]*.94,12*dest,d.fall)),Math.round(lerp(v.scarf[1]-2,11,d.fall)));
    const cur=lerp(s,dest,d.fall);
    streamer(A,at(A,7*cur,1),at(B,-5*cur,-5),B,2.4,C.red,C.blood,C.verm);
    streamer(A,at(A,5*cur,4),at(B,-6*cur,1),at(B,-2*cur,5),1.37,C.red,C.claret,C.blood);
    return;
  }
  const A=at(d.collar,4*s,1),B=at(A,v.scarf[0]*(.64+.36*t),v.scarf[1]+2*Math.cos(w));
  streamer(A,at(A,7*s,0),at(B,-5*s,-6),B,2.4,C.red,C.blood,C.verm);
  streamer(A,at(A,5*s,3),at(B,-6*s,2),at(B,-3*s,4),1.37,C.red,C.claret,C.blood);
}


// 双脚落点决定支撑面，膝盖由髋踝反解。侧向看完整腿长，南北向计入纵深缩短。
// 靴底始终沿地面，膝盖取朝脚尖一侧的交点，蓄满也留出独立的小腿轮廓。
function stance(d){
  const side=d.view===1;
  const lift=side?2:1;
  for(const part of ['hip','collar','hand','off','right','left','elbow','freeElbow']){
    d[part]=at(d[part],0,-lift);
  }
  function solve(foot){
    const s=Math.sign(foot[0]-d.hip[0]);
    const root=at(d.hip,2*s,0),ankle=at(foot,0,-4);
    const line=sub(ankle,root),span=len(line),axis=unit(line);
    const thigh=side?13:11.5,shin=side?9.4:8;
    const along=(span*span+thigh*thigh-shin*shin)/(2*span);
    // 伸腿时仍留一点弯度，消除像素取整把膝盖挤向反面的情况。
    const bend=thigh*thigh-along*along;
    const height=Math.sqrt(1.25+(bend+Math.hypot(bend,10))*.5);
    const knee=round(add(add(root,mul(axis,along)),mul(perp(axis),-s*height)));
    knee[0]=foot[0]+s*Math.min(2,(knee[0]-foot[0])*s);
    knee[1]=Math.min(ankle[1]-5,knee[1]);
    return knee;
  }
  d.lead=solve(d.b);d.rear=solve(d.a);
  return d;
}
function leg(a,d,lead){
  const {P,pic,boot,colors:C}=a;
  const foot=lead?d.b:d.a,knee=lead?d.lead:d.rear;
  const s=Math.sign(foot[0]-d.hip[0]),hip=at(d.hip,s*2,0),ankle=at(foot,0,-4);
  const near=lead===(d.key==='N'||d.key==='W');
  const base=near?P.mid:P.shadow;
  const thigh=unit(sub(knee,hip)),outer=mul(perp(thigh),-s);
  const shin=unit(sub(ankle,knee)),edge=mul(perp(shin),-s);
  const up=(p,n)=>add(p,mul(outer,n)),out=(p,n)=>add(p,mul(edge,n));
  // 裤管外线先联成一片，再用一个膝头收住大腿和小腿的交界。
  pic.stroke(C.ink,[hip,knee],t=>4.35-.55*t);
  pic.stroke(C.ink,[knee,ankle],t=>3.74-.78*t);
  pic.stroke(base,[hip,knee],t=>3.46-.52*t);
  pic.stroke(base,[knee,ankle],t=>2.93-.94*t);
  pic.line(P.lit,up(hip,2),up(mix(hip,knee,.76),2),at(knee,s,-2));
  pic.line(P.deep,up(hip,-2),up(mix(hip,knee,.76),-2),at(knee,-2*s,1),out(ankle,-1.6));
  const pad=a.brush(knee,[s,0],[0,1]);
  pad(C.ink,-2,-3,1,-4,3,-3,4,-1,3,2,1,2,-2,1);
  pad(base,-3,-2,1,-3,3,-1,2,2,-2,1);
  pad.line(near?P.rim:P.lit,-1,-2,1,-3,2,-2);
  pad.line(P.lit,2,-1,1,0,-1,0);
  pad.line(P.deep,-2,1,0,2,2,1);
  pic.line(P.lit,out(at(knee,0,2),1.6),out(ankle,1));
  boot(foot,near,d.view===1?d.key==='E':s>0);
  if(!near){
    const b=a.brush(foot,[d.view===1?-d.v.wrap:s,0],[0,1]);
    b.line(P.lit,-2,-4,0,-4,2,-3);
    b.line(C.bronze,-1,-2,2,-2);b.dot(P.lace,0,-2,2,-1);
  }
}

function scabbard(a,d){
  const base=at(d.hip,...d.v.sheath), end=at(d.hip,...d.v.tail);
  if(d.fall!==undefined){
    const f=Math.min(1,d.fall*1.6);
    if(f>=1)return a.sheath();
    const side=d.view===1,west=d.key==='W',back=d.key==='N';
    const root=at(d.hip,side?(west?-5:5):back?-7:6,-1);
    const axis=dir(back?32:west?25:side?155:148);
    const start=round(mix(base,root,f)),delta=sub(mix(end,add(root,mul(axis,side?29:24)),f),start);
    if(len(delta)<6)return;
    const u=unit(delta);
    gear[d.gear].sheath(a.brush(start,u,perp(u)),len(delta),true,start,u);
    return;
  }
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
  if(near)pic.line(P.rim,at(elbow,0,-2),at(mix(elbow,wrist,.58),0,-2));
  const cuff=brush(wrist,along,across);
  cuff(C.ink,-6,-3,-2,-3,-1,-2,-1,2,-2,3,-6,3);
  cuff(shade,-5,-2,-2,-2,-2,2,-5,2);
  cuff.line(near?P.edge:P.hem,-6,-2,-6,2);
  cuff.line(near?C.brass:C.bronze,-3,-2,-3,2);
  cuff.dot(C.gold,-3,-2,-3,-1,-3,2);
  cuff.dot(near?C.bone:P.rim,-4,-1);
  cuff.line(P.lit,-2,-2,-1,-1,-1,1);
  cuff.dot(C.skinShade,0,-1,1,0);
  if(l>10){
    alongSleeve.line(near?P.rim:P.lit,1,-2,l*.37,-2);
    alongSleeve.line(P.deep,l*.37,-2,l*.37+1,0,l*.37,2);
    alongSleeve.dot(near?C.brass:C.bronze,l*.37+1,-2,l*.37+1,2);
  }
}

// 一只手从下向上扣住格后，另一只手从上方包住柄尾。
// 手背、指节、拇指分成三个明度，掌心间露出缠柄。近景保留两拳的不同轮廓。
function grip(a,d,left){
  const C=a.colors,s=Math.cos(d.blade*Math.PI/180)>0?1:-1;
  const center=left?d.off:d.hand;
  const b=a.brush(center,[s,0],[0,1]);
  if(left){
    b(C.ink,-3,-2,-1,-3,1,-3,3,-1,2,2,0,3,-2,2);
    b(C.blush2,-2,-1,-1,-2,1,-2,2,0,1,2,-1,1);
    b(C.skin,-2,-1,0,-2,2,-1,1,0,-2,0);
    b.line(C.ivory,-2,-1,0,-2,1,-1);
    b.dot(C.skin,0,1,-2,1,2,0);b.dot(C.blush2,-1,0,1,1);b.dot(C.bone,-1,-2);
    b.line(C.skinShade,1,-1,0,1);
    b.dot(C.ivory,2,-1,1,0);b.dot(C.blush2,-1,0,1,1);b.line(C.skinShade,-1,-2,-2,-2);
  }else{
    b(C.ink,-3,0,-2,-2,1,-3,2,-2,3,1,1,3,-2,3);
    b(C.blush2,-2,-1,1,-2,2,0,1,2,-2,2);
    b(C.skin,-2,-1,0,-2,1,-1,2,0,0,2,-1,1);
    b.line(C.ivory,-2,-1,0,-2,1,-2);
    b.line(C.skinShade,-2,0,0,1,1,1);
    b.line(C.ivory,1,-1,2,0,1,1);b.dot(C.bone,0,-2);
    b.dot(C.blush2,-1,-1,-1,2,0,0);b.line(C.skin,-1,1,-1,2);
  }
}
function steel(a,d){
  const u=unit(sub(a.marks.tip,d.hand)),v=mul(perp(u),u[0]<0?-1:1);
  const brush=a.brush(d.hand,u,v),extension=[4,1,6][d.gear];
  // 按各剑柄尾配重的位置延长缠柄。剑格和刃面沿用实剑母版。
  const extend=p=>p.map((n,k)=>k%2===0&&n<0?n-extension*Math.min(1,-n/6):n);
  const k=(color,...p)=>brush(color,...extend(p));
  for(const kind of ['line','dot'])k[kind]=(color,...p)=>brush[kind](color,...extend(p));
  gear[d.gear].steel(k,len(sub(a.marks.tip,d.hand)),d.hand,u,v);
  grip(a,d,false);
  if(d.release){grip(a,d,true);return}
  grip(a,d,true);
  // 中间露出一段皮缠，分清前拳、后拳和两边的袖口。
  const seam=mix(d.hand,d.off,.5);
  a.pic.line(a.colors.bronze,round(add(seam,mul(u,-.62))),round(add(seam,mul(u,.62))));
  a.pic.point(a.colors.brass,...round(seam));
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
  const {key}=d,west=key==='W',east=key==='E',back=key==='N';
  const nearLeft=west||back;
  const wrist=(joint,elbow)=>round(add(joint,mul(unit(sub(elbow,joint)),1.65)));
  const drawRight=()=>sleeve(a,d.right,d.elbow,wrist(d.hand,d.elbow),true);
  const drawLeft=()=>sleeve(a,d.left,d.freeElbow,wrist(d.off,d.freeElbow),true);
  const face=()=>{faceAndGaze(a,d);a.collar()};
  if(west)a.head[0]-=3;
  if(!back)hair(a,d);
  streamers(a,d);
  if(d.fall>=.3&&!west)a.hem();
  const behind=back&&d.i>=30;
  if(behind){drawRight();drawLeft();steel(a,d)}
  if(west||key==='S')scabbard(a,d);
  leg(a,d,!nearLeft);leg(a,d,nearLeft);
  if(d.fall>=.3&&!west)a.coat();else shortCoat(a,d);
  if(back||east)scabbard(a,d);
  if(key==='S')drawLeft();
  face();
  if(back)hair(a,d);
  if(behind)return;
  if(east)drawLeft();
  drawRight();
  if(west||back)drawLeft();
  steel(a,d);
}

export function tingming(key,i=12,id=0){
  if(!views[key]||!(sequence[i]||after[i-sequence.length])||!gear[id])throw Error('听鸣帧索引越界');
  const d=i>=27?relax(key,i,id):stance(i<sequence.length?posture(key,i,id):strokePose(key,i,id));
  if(i>=34)return readyBridge(d);
  const {pic,marks}=draw(d.clip,i,d.view,false,gear[id],d,a=>compose(a,d));
  return {pic,marks,pose:d};
}
