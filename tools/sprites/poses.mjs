/** Drawings measured in texels relative to a shared sole. Negative y is up.
 * The hip, collar, steps, both hands and line of action are composed together.
 * A turn changes the overlap of the coat, sleeves and leading leg.
 */
import {add,sub,at,dir,mul,mix,lerp,len,unit,clamp} from "./raster.mjs";
const {sin,cos,PI}=Math;
const TAU=2*PI;
export const clips=[
  ["idle",8,true],["ready",8,true],["walk",8,true],["close",2],
  ["run",8,true],["brake",5],["reverse",5],
  ["walk_armed",8,true],["close_armed",2],["run_armed",8,true],
  ["brake_armed",5],["reverse_armed",5],
  ["rise",8],["return",8],["drive",8],["moon",8],
  ["draw",2],["charge",6],["tighten",6],["full",2,true],["release",4],["settle",2],
  ["dodge",4],["thrust",4],["parry",3],["guard",4,true],["bind",3],
  ["taiji",6],["hurt",3],["kneel",4,true],["sink",3],
  ["execute",8],["sheathe",3],["sit",8,true],["tell",6],
];
export const faces=["front","side","back"];
// x,y at sash, sweep of spine, lead and rear foot, grip x/y,
// counter-hand x/y, blade elevation, shoulders, drag of skirt, sword smear.
const REST=[0,-19, 0,-14, 5,-4, 7,-18,-5,-18, 24,0,.05];
const READY=[0,-19, 1,-14, 6,-5, 7,-18,-5,-19, 23,.06,.09];
const CUT_IN=[-3,-16, -2,-13, 8,-10,-6,-16, 10,-28, 157,-.91,.31];
const HIGH=[2,-18, 2,-14, 11,-8, 15,-40,-10,-19, -59,.56,.63];
const LOW=[0,-16, 5,-12, 12,-12, 15,-16,-12,-31, 23,.35,.73];
const LOW_PREP=[-3,-16, 2,-12, 6,-10, -2,-20, 13,-24, 42,-.9,.5];
const PIKE=[4,-14, 7,-11, 16,-13, 27,-21,-13,-30, 0,.92,.94,9];
const BIG=[-5,-15, -1,-13,7,-11, -11,-38,10,-31,-148,-1,.78];
const FINAL=[4,-14, 6,-12, 15,-13, 23,-20,-12,-31,19,.94,1.,-73];
const BLOCK=[-2,-17, 2,-14, 9,-8,11,-21,5,-23,-67,.36,.26];
const CRUSH=[-4,-14,3,-13, 12,-11, 13,-23,-12,-19,-59,.77,.61];
const REEL=[-2,-15,-4,-12, 9,-10, 9,-17,-14,-25,19,-.8,.39];
const DOWN=[-2,-10, 4,-12,10,-10,12,-20,3,-11,67,.47,.42];
const KNEE=[-3,-8, 6,-10, 9,-10,12,-17,3,-11,68,.59,.22];
const FORMS={
  rise:[
    CUT_IN,
    [2,-15,5,-13,12,-10, 21,-28,-10,-17,-23,1,.73,60],
    [3,-18,4,-14,12,-10, 20,-37,-11,-16,-45,.83,.92],
    HIGH,
    [1,-19,1,-14,10,-8, 14,-39,-10,-19,-57,.36,.5],
    [0,-19,1,-14,9,-7, 14,-34,-9,-19,-35,.27,.38],
    [0,-19,1,-14,7,-6, 11,-26,-7,-19,-8,.24,.21],
    READY
  ],
  return:[
    [1,-18,1,-14,10,-9, 13,-41,-10,-20,-67,.44,.54],
    [3,-15,6,-12,13,-10, 22,-24,-11,-34,16,.86,.79,-75],
    [2,-14,5,-12,13,-11, 11,-16,-10,-36,29,.07,1.],
    [0,-15,3,-12,12,-10, -4,-16,8,-32,155,-.78,.9],
    [-2,-16,2,-12,10,-10, -6,-17,11,-30,164,-.95,.73],
    [-1,-17,2,-13,9,-8, -2,-18,9,-27,142,-.65,.49],
    [0,-18,1,-13,7,-7, 7,-19,-7,-21,49,.06,.24],
    READY
  ],
  drive:[
    LOW_PREP,
    [6,-13,7,-11,16,-11,27,-17,-11,-32,2,1,.97,12],
    [6,-13,8,-11,17,-11,27,-16,-11,-31,3,.98,1.],
    [5,-14,6,-12,16,-10,24,-18,-11,-29,4,.86,.89],
    [2,-15,4,-13,13,-9,18,-21,-8,-26,-4,.62,.68],
    [0,-16,3,-13,10,-8,12,-22,-6,-22,2,.26,.55],
    [0,-18,2,-13,8,-7,9,-19,-6,-22,17,.13,.31],
    READY
  ],
  moon:[
    [-2,-16,0,-13,8,-9,10,-35,2,-25,-69,-.46,.49],
    [-5,-15,-2,-13,8,-10,-12,-39,11,-29,-153,-1,.73],
    [5,-14,7,-12,16,-11,24,-20,-11,-32,19,1,1.,-103],
    [6,-13,7,-11,17,-12,19,-15,-10,-36,21,.73,1.],
    [4,-14,5,-12,15,-12,12,-16,-12,-33,24,.37,.93],
    [1,-16,3,-13,12,-11,15,-22,-9,-26,-8,.42,.64],
    [0,-18,1,-14,10,-9,12,-25,5,-25,-54,.33,.49],
    [-1,-19,1,-14,7,-6,9,-21,3,-20,-38,.11,.24]
  ],
  draw:[
    [0,-19,1,-14,7,-6,9,-20,-4,-20,11,.1,.16],
    [0,-19,1,-14,8,-7,14,-22,8,-24,-8,.45,.23]
  ],
  release:[
    // Fold across the sash, open right, wrap back left, then drive through.
    // Each of the last three silhouettes has its own cut, not a held wrist.
    [-4,-14,-1,-13,10,-11, 0,-19,10,-25,-16,-.85,.54],
    [3,-18,4,-13,14,-10, 19,-37,-13,-24,-39,.99,.89,76],
    [0,-16,2,-13,14,-9, -6,-22,17,-34,168,-.98,.94,69],
    [6,-13,7,-11,17,-12, 25,-17,-10,-35,17,.98,1.,-91]
  ],
  settle:[[4,-14,6,-11,15,-12,19,-15,-12,-31,20,.71,.84],
          [1,-17,3,-13,11,-9,12,-18,-8,-24,18,.24,.49]],
  dodge:[
    [-3,-15,5,-12, 6,-8, 0,-17,11,-24,180,-.46,.58],
    [0,-13,7,-11, 7,-10, 1,-15,15,-21,188,-.22,1.],
    [1,-13,7,-11, 9,-10, 2,-16,14,-22,192,-.16,1.],
    [1,-16,5,-12, 9,-8, 5,-18,11,-24,186,-.07,.76]
  ],
  thrust:[
    [-4,-14, 5,-12, 7,-10, -2,-20,12,-20,-4,-.93,.72],
    PIKE,
    [5,-13,8,-11,17,-14,27,-21,-12,-31,-2,1,1.],
    [4,-15,6,-12,14,-12,21,-21,-12,-26,2,.86,.81]
  ],
  parry:[
    [-2,-18,1,-14,8,-7,9,-21,1,-19,-20,.15,.28],
    [-3,-16,2,-14,10,-9,12,-23,4,-23,-58,.48,.4],
    BLOCK
  ],
  bind:[CRUSH,[-4,-14,4,-13,12,-11,11,-21,-11,-21,-72,.74,.56],BLOCK],
  taiji:[
    [-2,-16,3,-13,10,-10,6,-18,12,-28,14,-.38,.36],
    [-4,-15,1,-13,11,-12,-9,-21,14,-26,161,-1,.62],
    [-2,-16,-1,-14,12,-11,-14,-36,11,-26,-161,-.83,.9],
    [1,-18,2,-14,12,-11,7,-42,-10,-21,-50,.28,.93,59],
    [2,-16,4,-13,12,-11,18,-29,-12,-24,-9,.85,.73,-34],
    [0,-17,1,-14,10,-9,12,-23,4,-22,-36,.33,.38]
  ],
  hurt:[[-3,-15,-4,-13,8,-11,7,-20,-14,-33,24,-.97,.82],REEL,
    [-1,-16,1,-13,9,-8,10,-19,-9,-23,15,.1,.31]],
  sink:[REEL,[-2,-13,3,-12,10,-11,13,-19,2,-15,49,.28,.54],DOWN],
  execute:[CUT_IN,BIG,
    [4,-15,6,-12,14,-12,22,-22,-10,-32,13,.87,.92,-57],
    [3,-16,4,-13,14,-13,17,-37,-12,-18,-47,.67,1.,69],
    [5,-13,7,-11,16,-13,24,-21,-12,-31,8,.96,1.,-68],
    LOW,[1,-18,2,-13,11,-9,12,-24,-7,-21,-21,.33,.52],READY],
  sheathe:[
    [0,-18,2,-14,7,-7,9,-22,1,-22,20,.33,.32],
    [-1,-18,2,-14,7,-7,13,-27,3,-21,154,-.45,.34],
    [0,-19,1,-14,6,-6,6,-22,1,-21,153,-.21,.18]
  ],
  tell:[CUT_IN,HIGH,LOW_PREP,BIG,[-4,-14,3,-12,7,-11,-5,-21,13,-22,-5,-.97,.62],
    [-3,-15,2,-13,11,-10,5,-23,13,-27,-34,-.44,.44]],
};


// Six main drawings and their intermediate exposures. The three accents
// begin at entries 3, 8 and full[0]. Sleeve compression lags the hands.
const PULL=[
  // grip, pitch, collar height, guiding fingertips measured along steel
  [20,-24,-28,34,11], [19,-24,-29,34,11], [18,-24,-30,33,10.5],
  [15,-24,-31,32,10], [15,-23,-32,32,9.5], [14,-23,-33,32,9.2],
  [13,-23,-34,31,9], [12,-22,-34,31,8.8], [9,-22,-35,30,8.5],
  [8,-22,-36,30,8.2], [7,-22,-36,29,8], [6,-21,-37,29,7.5],
  [3,-21,-39,28,7], [3,-21,-39,28,7]
];
const KEY=[0,2,3,6,8,10], BETWEEN=[1,4,5,7,9,11];
// Right elbow drops under the sword hand as the hilt rises to the
// jaw. The free elbow stays high; two fingers close back over the guard.
// Fold the waist and sink into the rear leg without moving either foot.
export function lowerGuard(d){
  if(!d.aiming)return;
  const j=d.clip==="full"?12+d.i:d.clip==="charge"?KEY[d.i]:BETWEEN[d.i];
  const t=Math.min(1,j/12),side=d.view===1,back=d.view===2;
  const x=[19,18,17,15,15,14,13,12,9,8,7,6,3,3][j];
  const y=[-26,-29,-31,-31,-31,-31,-30,-30,-29,-29,-28,-28,-26,-26][j];
  const pitch=[-59,-49,-35,-22,-20,-18,-16,-13,-9,-7,-5,-3,-1,-1][j];
  const fold=[2,4,5,5,5,5,4,4,2,1,0,-1,-3,-3][j];
  d.collar=[side?fold:back?-2:0, d.hip[1]-14+Math.round(t)];
  d.twist=.61-1.27*t;
  d.bow=Math.round(t);
  d.flow=.27+.48*t;
  d.hand=side?[x,y]:[back?12-2*t:-13+5*t,y+3];
  d.blade=side?pitch:back?180-pitch*.56:pitch*.59+5;
  d.scale=side?1:.86;
  const faceSign=back?-1:1;
  const reach=side?14-3*t:17-4*t;
  d.off=at(d.hand,reach*faceSign,[12,6,1,-1,-1,-2,-2,-3,-3,-3,-3,-3,-3,-3][j]);
  d.elbow=at(d.hand,side?-4:back?4:-4,11);
  d.freeElbow=side?at(d.off,4*t,-8+4*t):at(d.collar,17*faceSign,-3);
  d.guide=reach;
  d.palmIn=true;
}
const liftWalk=[0,0,0,0,0,1,2,1];
const strideWalk=[5,3,0,-3,-5,-3,0,3];
const liftRun=[0,0,0,0,3,5,4,2];
const strideRun=[9,4,-3,-8,-10,-7,-1,6];
function travel(key,i,view,armed){
  const run=key==="run",move=key==="walk"||run,brake=key==="brake"||key==="reverse";
  const θ=i*TAU/8,phi=θ+.7;
  const sign=view===2?-1:1;
  const step=run?strideRun:strideWalk, lift=run?liftRun:liftWalk;
  const lean=run?6:move?2:0;
  let hip=[0,-19],tilt=lean, shoulder=14,arms=move?sin(phi)*(run?5:3):0;
  let flow=run?.89:move?.4:.09, twist=move?.42*cos(θ):.03;
  let a=[5,0],b=[-4,0],blade=armed?23:154,skirt=0;
  const vertical=view!==1;
  if(move){
    hip[1]+=run?[1,0,0,2,1,0,0,2][i]:[0,0,-1,0,0,0,-1,0][i];
    shoulder=run?13:14;
    tilt+=run?Math.round(Math.sin(θ*2)):0;
    if(vertical){
      a=[4+Math.round(sin(θ)), -lift[i]-(step[i]*sign<0?1:0)];
      b=[-4+Math.round(sin(θ)), -lift[(i+4)%8]-(step[(i+4)%8]*sign<0?1:0)];
      if(a[1]<0&&b[1]<0){if(lift[i])b[1]=0;else a[1]=0}
      tilt=0;
      skirt=cos(θ)*2;
    }else{
      a=[step[i],-lift[i]]; b=[step[(i+4)%8],-lift[(i+4)%8]];
    }
    blade=armed?(run?191+cos(θ)*3:21+cos(θ)*4):154+cos(θ)*3;
  }else if(brake||key==="close"){
    const stop=key==="close";
    const rev=key==="reverse";
    const spread=stop?[4,4][i]:[9,10,8,6,5][i];
    a=[spread,0];b=[1-spread,stop?[-1,0][i]:[-2,0,0,-1,0][i]];
    hip[1]+=stop?[1,0][i]:[1,3,2,1,0][i];
    hip[0]+=vertical||stop?0:[1,1,-1,-1,0][i];
    flow=stop?[.27,.17][i]:[.93,.79,.51,.33,.14][i];
    arms=stop?[1.8,.5][i]:[4.5,3,1,-1,.6][i];
    tilt=vertical?0:stop?[1,0][i]:[4,2,-1,-1,0][i];
    twist=stop?.1:rev?[-.4,-.91,-.62,.59,.26][i]:[.61,.39,-.16,-.22,.06][i];
    if(vertical){a[0]=Math.round(a[0]*.75);b[0]=Math.round(b[0]*.75)}
    if(armed&&!stop)blade=[188,178,161,54,23][i];
  }else{
    shoulder+=(i>=2&&i<=4)?1:0;
    if(armed){a=[6,0];b=[-5,0];tilt=vertical?0:1;blade=22+2*cos(θ)}
  }
  const collar=at(hip,tilt,-shoulder);
  let hand=at(hip,(armed?7:5)+arms,1-Math.abs(arms)*.4);
  let off=at(hip,-5-arms,1-Math.abs(arms)*.5);
  if(vertical){
    hand=at(hip,9,1-arms*sign);off=at(hip,-9,1+arms*sign);
    if(armed)blade=(run?sign*31:sign*21)+2*cos(θ);
  }else if(run||brake){
    hand=at(hip,armed?3+arms:2+arms, -2-.41*Math.abs(arms));
    off=at(hip,3-arms*1.27, -4-.41*Math.abs(arms));
  }
  if(!armed&&view===1&&!move&&!brake)hand=at(hip,3,1);
  let scale=vertical?.75:1;
  if(dir(blade)[1]>0)scale=Math.min(scale,(-hand[1]-3)/(33*dir(blade)[1]));
  return {hip,collar,a,b,hand,off,blade,flow,twist,skirt,scale,
    move,run,near:vertical?(sign*step[i]>=0):true,wind:θ,view,armed};
}

export function pose(clip,i,f,rival){
  const body=clip.replace("_armed","");
  if(["idle","ready","walk","close","run","brake","reverse"].includes(body)){
    const armed=clip.endsWith("_armed")||body==="ready"||rival;
    const view=body==="reverse"&&[1,2].includes(i)?(f===1?2:1):f;
    const pose=travel(body,i,view,armed);
    return {...pose,clip,body,i};
  }
  let data=FORMS[body]?.[i];
  let aiming=false,guide=0,armed=true,wind=(i+1)*.86;
  const vertical=f!==1, back=f===2;
  if(["charge","tighten","full"].includes(body)){
    const idx=body==="full"?12+i:body==="charge"?KEY[i]:BETWEEN[i];
    const [u,v,angle,height,d]=PULL[idx];
    const t=Math.min(1,idx/12);
    const hx=Math.round(-4*t),hy=14-height,reach=Math.round(2*(1-t));
    data=[hx,hy,reach, -14,10,-11, u,v,0,0,angle,lerp(.68,-.55,t),.17+.34*t];
    wind=(idx+1)*.66;
    if(body==="full"){
      wind=1.6+i*.91;
      data[12]-=i*.042;
      guide-=i*.44;
    }
    aiming=true;guide=d;
  }else if(body==="guard"){
    data=BLOCK.slice();data[10]+=[0,1,0,-1][i];
    wind=i*PI/2;
  }else if(body==="kneel"){
    data=KNEE.slice();data[3]-=(i===1||i===2)?1:0;
    wind=i*PI/2;
  }else if(body==="sit"){
    armed=false;wind=i*TAU/8;
    data=[0,-13,1,-13-(i>=2&&i<=4?1:0),9,-6,5,-18,10,-19,-23,.18,.08];
  }else if(body==="sheathe")armed=i<2;
  const [x,y,s,h,a,b,u,v,l,r,angle,twist,flow,smear=0]=data;
  let hip=[x,y],collar=[x+s,y+h],hand=[u,v],off=[l,r];
  let lead=[a,0],rear=[b,0],blade=angle,scale=1;
  let low=body==="kneel"||body==="sink"&&i===2;
  if(body==="dodge")rear[1]=[0,-3,-2,0][i];
  if(body==="rise")rear[1]=[0,-1,-2,-1,0,0,0,0][i];
  if(body==="return")rear[1]=[0,-1,-1,0,0,0,0,0][i];
  if(body==="drive"){
    if(i===0){lead[1]=-3;scale=.56}
    if(i===1||i===2)rear[1]=-2;
  }
  if(body==="moon"&&i===1)lead[1]=-2;
  if(body==="release"){
    rear[1]=[0,-2,0,-2][i];
    wind=[2.7,3.28,4.32,5.6][i];
  }
  if(body==="settle")wind=6.41+.74*i;
  if(body==="sit"){lead=[8,0];rear=[-3,0]}
  if(vertical){
    const sign=back?-1:1;
    hip=[Math.round(x*.48),y];
    collar=at(hip,s*.28,h+(body==="dodge"||body==="thrust"?1:0));
    lead=[Math.round(a*.66),0];rear=[Math.round(b*.66),0];
    const motion=body==="dodge"||body==="thrust"||body==="drive";
    hand=[u*.61+(aiming?1:3),v+sign*Math.max(0,u)*.17];
    off=[l*.64-3,r+sign*l*.13];
    scale=.88;
    if(aiming){
      hand=[Math.round(u*.62)+(back?4:0),v+sign*2.1];
      blade=back?angle-7:angle+7;
      scale=.83;
    }else if(body==="release"){
      // Rear view is the clearest read of the alternating sword arm.
      // Reflect the lateral reach when looking into the cut from the front.
      const lateral=back?1:-1;
      const [px,py,qx,qy,tilt,width,dip]=[
        [-5,-21,8,-28,-19,.81,-2],
        [16,-37,-13,-24,-38,.96,4],
        [-16,-26,14,-31,174,.95,-4],
        [14,-20,-14,-34,24,.93,5]
      ][i];
      hand=[px*lateral,py+sign*1.4];
      off=[qx*lateral,qy];
      blade=back?tilt:180-tilt;
      collar[0]=hip[0]+dip*lateral;
      scale=width;
    }else if(body==="dodge"){
      hand=at(hip,7,0);off=at(hip,-8,-5);blade=back?14:-28;scale=.79;
      lead=[5,0];rear=[-5,-[0,2,3,0][i]];
      collar=at(hip,1,-10);
    }else if(motion){
      // Keep enough length on a foreshortened point to read the fuller.
      // The returning point stays clear of the hat in the rear view.
      const thrust=body==="thrust";
      hand=[back?10:5,back?v-5:Math.min(v-1,thrust?-22:-19)];
      off=at(hip,-11,-11);
      blade=back?-61:54;
      scale=back?.8:thrust?.74:.64;
      if(i===0||i>=4){
        const recovery=i===0?.82:(i-3)/4;
        hand=mix(hand,at(hip,9,1),recovery);
        blade=lerp(blade,back?-21:21,recovery);
        scale=lerp(scale,.75,recovery);
      }
    }else if(low){
      hand=[9,-17];off=[-6,-10];blade=68;
    }else if(["parry","guard","bind"].includes(body)){
      hand=at(hip,back?10:-6,-5);off=at(hip,back?6:-2,-6);blade+=back?10:19;
    }else if(body==="sit"){
      hand=[-4,-19];off=[4,-19];lead=[5,0];rear=[-5,0];
    }else if(body==="return"&&i>=1&&i<5){
      hand=[(back?-2:9)-i*(back?2:4),Math.min(-16,v+2)];
      blade=back?159:151;
    }else if(back&&angle< -120){
      hand=[-12,Math.min(-23,v-3)];
      blade=Math.max(angle,-153);
      scale=.98;
    }else if(body==="rise"&&i===0){
      hand=[-7,-15];blade=156;
    }
  }
  if(aiming)off=add(add(hand,mul(dir(blade),guide)),mul(dir(blade-90),2.5));
  if(body==="dodge"&&!vertical)blade=[158,161,163,157][i];
  if(body==="sheathe"&&i===1)scale=.55;
  if(body==="dodge")scale*=.92;
  const depth=dir(blade)[1];
  if(depth>0)scale=Math.min(scale,(-hand[1]-2)/(33*depth));
  return {clip,body,i,hip,collar,a:lead,b:rear,hand,off,blade,scale,flow,twist,smear,view:f,
    wind,armed,low,aiming,guide,skirt:0,near:true,move:false,run:false};
}
