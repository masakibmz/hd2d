import {bake} from './currents.mjs';
import {pose} from './poses.mjs';
import {draw} from './paint.mjs';

// Sash x/y, spine dx, leading and trailing soles, tucked hand,
// guiding wrist, sword fingers, cloth pressure and signed shoulder roll.
export function rider(key,f,i,row,wind,settled=false){
 const [x,y,lean,lead,toe,back,heel,h,v,u,w,sign,flow,roll]=row;
 const slope=key.endsWith('_se')?1:key.endsWith('_ne')?-1:0;
 const d=pose('draw',0,f,false),side=f===1,rear=f===2,m=rear?-1:1;
 const neck=side?x+lean:.31*(x+lean);
 const hy=y-14+(settled?0:Math.max(0,lean-3)*.49);
 const guard=settled||h<=-7;
 Object.assign(d,{hip:[side?x:x*.44,y],collar:[neck,hy],a:[side?lead:lead*.56,toe+slope*3],b:[side?back:back*.56,heel-slope*3],
   hand:[side?h:m*(guard?-.7:h*.7-3),v],off:[side?u:m*(settled?4:Math.max(4,u*.64)),w],
   behind:guard,elbow:[side?Math.min(x-10,h-3):m*-10,v+1.3],freeElbow:[side?neck+(u-neck)*.5:m*9,Math.min(hy+12,w+8)],
   flow,wind,twist:roll,armed:false,noSheath:true,planted:settled,sign:rear?180-sign:side?sign:sign*.55-40});
 // The wrist leads the two fingers. The returning blade uses the other palm.
 const result=draw(key,i,f,false,null,d);
 if(key!=='receive'){
   result.marks.tip=[Math.round(d.hand[0]+(side?30:22*m)),Math.round(v+9)];
   return result;
 }
 const angle=[5,-21,-54][i]*Math.PI/180;
 result.marks.tip=[Math.round(d.hand[0]+(side?31:22*m)*Math.cos(angle)),Math.round(v+31*Math.sin(angle))];
 return result;
}
const rise=[
 [0,-19,1,6,0,-5,0,5,-19,5,-18,48,.18,0],
 [-1,-17,3,7,0,-6,0,0,-18,8,-20,8,.24,-.2],
 [-2,-15,5,8,0,-6,0,-6,-18,13,-24,-21,.37,-.5],
 [-1,-16,4,8,0,-6,0,-10,-19,16,-26,-35,.51,-.65],
 [0,-18,2,7,0,-6,0,-10,-20,15,-29,-54,.65,-.56],
 [0,-20,1,6,0,-6,0,-9,-21,13,-31,-76,.69,-.45],
 [0,-21,1,6,0,-6,0,-8,-22,11,-32,-85,.58,-.33],
 [0,-20,1,6,0,-6,0,-8,-22,11,-31,-82,.45,-.26]];
const sink=[
 [0,-20,1,6,0,-6,0,-8,-22,11,-31,-82,.39,-.3],
 [-1,-20,2,6,0,-6,0,-9,-22,13,-30,-69,.46,-.4],
 [-1,-19,3,6,0,-6,0,-10,-22,16,-28,-44,.6,-.56],
 [0,-18,4,7,0,-6,0,-11,-21,17,-26,-20,.73,-.4],
 [1,-16,5,8,0,-7,0,-9,-19,16,-23,11,.83,-.31],
 [1,-15,4,8,0,-7,0,-6,-18,14,-20,26,.69,-.13],
 [1,-16,3,8,0,-7,0,-2,-18,11,-19,42,.48,.12],
 [0,-18,2,7,0,-6,0,3,-18,7,-19,56,.29,.22],
 [0,-19,1,6,0,-5,0,6,-19,4,-18,67,.19,.06]];
const clips={};
for(const [name,path] of Object.entries({mount:rise,alight:sink})){
 clips[name]={times:path.map((_,i)=>i*37),paint:(_,f,i)=>rider(name,f,i,path[i],i*.54+.9,i===0&&name==='alight'||i>4&&name==='mount')};
}
for(const [key,pace,lean,drag] of [['float',90,1,.29],['glide',52,4,.93],['bank',45,3,.68]]){
 const times=Array.from({length:16},(_,i)=>i*pace);
 clips[key]={times,paint(_,f,i,suffix=""){
   const w=i*Math.PI/8;
   const chest=Math.sin(w),sway=Math.cos(w-.6);
   return rider(key+suffix,f,i,[0,-20+chest*.73,lean,6,0,-6,0,-8,-22+chest,lean+10+sway*.59,-31+chest,-81+sway*4,drag+.094*Math.sin(w+.5),key==='bank'?-.88:-.28+.12*sway],w,true);
 }};
}
for(const key of ['float','glide','bank']){
 for(const suffix of ['_se','_ne']){
  const source=clips[key];
  // Project the two contact points along the sword. A three pixel difference
  // on either side of the pivot is camera depth, not a lifted foot.
  clips[key+suffix]={times:source.times,paint(k,f,i){return source.paint(k,f,i,suffix)}};
 }
}
if(import.meta.main)bake('boarding',clips,1);
