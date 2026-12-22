// Whole cels for the travelling sword and the long, airborne running step.
import {writeFileSync} from "node:fs";
import {Sheet} from "./raster.mjs";
import {pose} from "./poses.mjs";
import {draw,SIZE} from "./paint.mjs";

function windPose(key,i,f){
  const side=f===1,back=f===2;
  const d=pose("run",i,f,false);
  if(key==="soar"){
    const lift=[0,1,3,2,0,1,3,2][i];
    d.hip[1]-=lift;
    d.collar=[side?9:0,d.hip[1]-12];
    if(side){
      d.a[0]*=1.45; d.b[0]*=1.45;
      d.hand=[-10+Math.sin(d.wind)*5,d.hip[1]-3];
      d.off=[-9-Math.sin(d.wind)*6,d.hip[1]-5];
    }
    for(const foot of [d.a,d.b])foot[1]-=lift;
    d.flow=1.13;
  }else{
    const lean=key==="glide", rise=[0,1,1,0,0,-1,-1,0][i];
    const neck=side?(lean?5:1):0;
    Object.assign(d,{hip:[0,-20],collar:[neck,-34+rise],
      a:[side?9:5,-2],b:[-5,0],move:false,run:false,
      hand:[side?-9:0,-21+rise],elbow:[side?-13:back?11:-11,-23+rise],
      off:[side?neck+11:back?-4:4,-30+rise],
      freeElbow:[side?neck+7:back?-10:10,-21+rise],
      sign:side?-78:-90,behind:true,flow:(lean?.94:.43)+.08*Math.sin(d.wind)});
    if(key==="mount"){
      // Sink into the supporting leg, draw the seal up, then open the stance.
      const bend=[2,4,5,4,2,1,0,0][i], reach=[10,9,7,5,3,2,1,0][i];
      d.hip[1]+=bend; d.collar[1]+=bend;
      d.a[1]=-[0,0,1,4,6,5,3,2][i];
      d.off[1]+=reach; d.freeElbow[1]+=bend;
      d.hand[1]+=bend; d.elbow[1]+=bend;
      d.sign+=reach*5;
    }
  }
  return d;
}

const root="assets/sprites/hero/wind";
const sheet=new Sheet(8*SIZE,12*SIZE), points=[];
for(const [row,key] of ["soar","float","glide","mount"].entries()){
  for(let f=0;f<3;f++)for(let i=0;i<8;i++){
    const {pic,marks:m}=draw(key,i,f,false,null,windPose(key,i,f));
    if(pic.outside)throw Error([key,i,f].join(" "));
    sheet.blit(pic,i*SIZE,(row*3+f)*SIZE);
    points.push(...[m.hand,m.tip,m.off,...m.feet,m.hip].flat());
  }
}
sheet.save(root+".png");
writeFileSync(root+".tres",'[gd_resource type="Resource" format=3]\n\n[resource]\nmetadata/points = PackedInt32Array('+points.join(", ")+')\n');
