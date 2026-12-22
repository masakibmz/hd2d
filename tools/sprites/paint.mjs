/** Whole-cel artwork for 槐渡问剑. All marks are laid onto one indexed
 * silhouette. There are no limb textures, skinning, transform tracks or
 * rotated source images, in the export or in the tool.
 */
import {Sheet,add,sub,at,mul,dir,perp,unit,mix,len,lerp,round,xy,clamp,bezier,rgb} from "./raster.mjs";
import {pose} from "./poses.mjs";
export const SIZE=128,SOLE=[64,93];
const {sin,cos,PI,abs,round:R}=Math;
const ink="180f1d", seam="291924", claret="4c1222", blood="8d172c", red="d33032", verm="fd5942",
  blush="f7905d",bronze="895033",brass="cc8643",gold="fec567",glint="fff1b1",
  blush2="aa5140",skinShade="ca7450",skin="f9ae70",ivory="ffdc9c", bone="fff2ca",
  iron="4c687a",jade="46beac",silver="bde4ec",ice="f9ffff",frost="84b9cb";
const hero={deep:"221824",shadow:"372536",mid:"4b3645",lit:"74505a",rim:"b27b6b",
  hem:"9b1d2e",edge:"e34737",light:"f6dbae",collar:"b28673",fold:"74505a",
  hair:"291b28",strand:"492e39",shine:"84504d",tip:"d19068",lace:"eaaf5a"};
const rival={deep:"121925",shadow:"1e2b42",mid:"304263",lit:"496185",rim:"7792ab",
  hem:"477088",edge:"84b0b8",light:"bed3c8",collar:"7495a6",fold:"48677e",
  hair:"202030",strand:"323249",shine:"585068",tip:"937878",lace:"d8b889"};
// A single-pixel face chart. Lower rows overlap the scarf. Light direction
// stays consistent in all poses; cloth folds pick up the light of the sky.
const profiles=[
 [
 "     HttttHH     ",
 "   HtttnnnnttH   ",
 "  HtnnsstttnttH  ",
 " HtnsttntnsntttH ",
 " HsnttnttnntntnH ",
 " HnttnHnttHtnntH ",
 "HtnntHNtHnnHntttH",
 "HttnHLoHSLnLHnttH",
 "HntHLSSSLSSSLHntH",
 "HttSHHHLSLLHHHttH",
 "HtHSHHLILLLHHLHtH",
 " HtSLHIILLLHLSntH",
 " HtnSLLLLLLLSntH ",
 "  HnHSLLSSLSHtH  ",
 "  HHtHSSSSSHtH   ",
 "    HHhsshHH     "
 ],
 [
 "     HttttHH     ",
 "   HtnnssnnttH   ",
 "  HtnsstttnntnH  ",
 " HtnsttnnntnsntH ",
 " HnsttnsttnttnntH",
 " HttnsttntnttnHH ",
 "HttnttntHntHntH  ",
 "HttttntHStnLHnH  ",
 "HttnttHSLSHSSLH  ",
 " HttnHSSLLLHHHH  ",
 " HtnnHoSLILHHLH  ",
 " HntttHSLILIHLLH ",
 "  HtttnHSLLLLLH  ",
 "  HntHntSLLSLH   ",
 "   HtHHtHSSSH    ",
 "    HHhsshH      "
 ],
 [
 "     HttttHH     ",
 "   HttnnnnnttH   ",
 "  HttnnssnntttH  ",
 " HtnssnttnnnnttH ",
 " HnsntttttttnntH ",
 " HnnttnntttttntH ",
 "HtnnttnttttnttntH",
 "HntntttnttnttnttH",
 "HtttntttntttntttH",
 "HttntntttttntnttH",
 " HnttntnttnttttH ",
 " HttntttntttnttH ",
 "  HtttHtttHtttH  ",
 "  HntttHHttntH   ",
 "   HttttttttH    ",
 "    HHHHHHHH     "
 ]
];
function chart(pic,p,rows,palette){
  const [x,y]=round(p);
  rows.forEach((row,j)=>[...row].forEach((v,i)=>{if(palette[v])pic.point(palette[v],x+i,y+j)}));
}
function painter(pic) {
  return (origin,ux=[1,0],uy=[0,1])=>{
    const pts=ps=>Array.from({length:ps.length/2},(_,i)=>xy(origin,ux,uy,ps[i*2],ps[i*2+1]));
    const area=(c,...ps)=>pic.fill(c,...pts(ps));
    area.line=(c,...ps)=>pic.line(c,...pts(ps));
    area.dot=(c,...ps)=>pts(ps).forEach(v=>pic.point(c,...v));
    return area;
  };
}
export function draw(clip,i,f,isRival=false,weapon=null,d=pose(clip,i,f,isRival),compose=null){
  if(weapon)weapon.stance(d);
  const {body,view,wind:t,flow,twist,armed,move,aiming,low}=d;
  const side=view===1,back=view===2,front=view===0,sitting=body==="sit";
  const pic=new Sheet(SIZE,SIZE,SOLE[0],SOLE[1]-2);
  const fill=pic.fill.bind(pic), line=pic.line.bind(pic), dot=pic.point.bind(pic);
  const brush=painter(pic),B=brush([0,0]);
  const P=isRival?rival:hero;
  const hip=round(d.hip),n=round(d.collar),hand=round(d.hand),off=round(d.off);
  const left=round(d.b),right=round(d.a);
  const tilt=n[0]-hip[0],swirl=sin(t),flick=cos(t+.6),bend=sin(t+.8);
  const head=at(n,side?R(tilt*.21)+1:0,(low||body==="dodge"?2:0)-(back?1:0));
  if(d.bow){head[1]+=d.bow;if(side)head[0]+=1}
  const drift=flow*(isRival?.94:1);
  const leftWing=-(side?1:back?.86:.71);
  const swirlX=(side?1:.77)*R(2.15*swirl+2*twist);
  const lift=R(drift*12);
  const blade=dir(d.blade),guard=perp(blade);
  let tip=round(add(hand,mul(blade,33*d.scale)));
  if(low)tip=at(hand,4,-1-hand[1]);
  if(weapon&&armed)tip=weapon.point(hand,tip);
  const armBase=at(n,side?R(-3+twist*4):hand[0]<0?-6:6,2);
  const freeBase=at(n,side?R(3-twist*3):hand[0]<0?6:-6,2);
  const motionInk=new Sheet(SIZE,SIZE,SOLE[0],SOLE[1]-2);
  const boost=body==="moon"||body==="execute"||body==="release"?1:0;
  function streamer(a,b,c,e,width,main,shade,rim,thread=false){
    const pts=bezier(a,b,c,e);
    const w=u=>width*(.76+.3*sin(5*u+.15))*(1-Math.pow(u,3));
    pic.stroke(ink,pts,u=>w(u)+.68);
    pic.stroke(shade,pts,w);
    pic.stroke(main,pts.slice(0,18),u=>w(u*.92)*.72);
    line(rim,...pts.slice(1,6));
    if(thread)line(main,pts[16],at(e,2,-1),e);
  }
  function looseHair(){
    const anchor=at(head,side?-6:back?-1:-5,-12);
    const sh=swirlX+R(drift*-8);
    const tail=at(anchor,R(leftWing*(9+18*drift))+sh,R(18-15*drift+2*bend));
    const turn=at(anchor,-9,-9);
    const arc=at(tail,7,R(-7+swirl*3));
    if(!isRival){
      streamer(anchor,turn,arc,tail,4.4,P.strand,P.hair,P.shine);
      streamer(at(anchor,-1,1),at(turn,1,4),at(arc,-2,6),at(tail,4,4-R(flick*4)),2.7,P.hair,ink,P.strand);
      line(P.shine,...bezier(at(anchor,-1,-2),at(turn,3,1),at(arc,-1,1),tail).slice(2,8));
      line(P.tip,at(anchor,-4,-4),at(anchor,-6,-4));
      const bow=at(anchor,-3,-1);
      const fly=at(anchor,-15-lift+swirlX, R((11-10*drift)+3.6*flick));
      streamer(bow,at(bow,-8,-1),at(fly,8,-4),fly,1.52,red,blood,verm,true);
      const fly2=at(anchor,-11-lift+swirlX,R(18-8*drift+3.1*swirl));
      streamer(at(bow,0,1),at(bow,-6,3),at(fly2,6,0),fly2,1.04,vermilion(),claret,red,true);
      const root=brush(anchor);
      root(blood,-3,-2,-1,-3,2,0,1,4,-3,3);
      root.line(red,-2,-2,-1,1,-2,3);
      root.dot(gold,-3,-2,-2,-2,-1,2);
    }else{
      streamer(anchor,at(anchor,-6,1),at(tail,6,-2),at(tail,2,5),3.8,P.strand,P.hair,P.shine);
      streamer(at(anchor,0,6),at(anchor,-7,10),at(tail,8,0),at(tail,10,7),1.6,P.hair,ink,P.strand);
    }
  }
  function vermilion(){return drift>.6?red:blood}
  function scarfEnds(){
    const origin=at(n,-5,1);
    const end=at(origin,R(-10-15*drift+swirlX*.76),R(10+flick*2-10*drift));
    const flap=at(end,2+R(3*swirl),R(4+4*cos(t-.7)));
    flap[1]=Math.min(-4,flap[1]);
    streamer(origin,at(origin,-6,6),at(flap,9,1),flap,1.65,red,claret,blood);
    streamer(origin,at(origin,-8,0),at(end,5,-5+2*swirl),end,isRival?3.1:2.39,red,blood,verm,true);
    line(verm,at(end,3,-1),at(end,1,0));
  }
  function face(){
    const p=brush(head);
    chart(pic,at(head,-8,-15),profiles[view],{H:ink,h:seam,t:P.hair,n:P.strand,s:P.shine,S:skinShade,L:ivory,I:bone,o:blush2,N:skin});
    if(!isRival){
      if(side){
        p.line(P.tip,-3,-13,-1,-13);p.dot(P.tip,4,-11,5,-10,0,-9);
        p.line(blood,-7,-9,-5,-8,-2,-8);
        p.line(red,-7,-8,-6,-7,-3,-7,-1,-8);
        p.dot(verm,-6,-8,-5,-7);
        p.dot(gold,0,-6,-1,-4);p.dot(skin,5,-3);
        p.line(P.hair,0,-7,0,-1,2,1);
        p.dot(P.shine,-1,-6,-1,-5);
      }else if(!back){
        p.dot(P.tip,-4,-12,-3,-12,-1,-11,4,-10);
        p.dot(skin,-4,-3,4,-3);
        p.line(blood,-8,-10,-6,-9,-5,-9);p.dot(red,-7,-10,-6,-10);
        p.dot(gold,-6,-5,6,-5,-6,-4);
      }else{
        p.line(blood,-7,-8,-4,-6,4,-6,7,-9);
        p.line(red,-7,-9,-4,-7,3,-7,6,-9);
        p.dot(verm,-6,-9,-5,-8,5,-9);
      }
    }else{
      // Woven bamboo: graded straw planes, ember cord, off-centre reed joins.
      const shift=side?(low?3:2):0;
      const h=brush(at(head,shift,-10),[1,side?(low?.16:.055):0],[0,1]);
      h(ink,-16,2,-11,-1,-3,-7,-2,-9,2,-9,3,-7,12,-1,16,2,11,4,0,5,-11,4);
      h(bronze,-15,2,-3,-6,1,-8,15,2,10,3,-8,4);
      h("b27244",-13,1,-3,-5,2,-6,13,1,2,2,-9,3);
      h("e6a85e",-10,1,-2,-5,2,-5,12,1,6,2,-5,2);
      h("ffcf81",-4,1,0,-5,3,-4,9,1,5,1,3,0);
      for(const j of [-11,-7,-3,2,6,10]){
        h.line(j<0?"915331":"b87b46",j*.25,-5,j,2);
        h.dot(glint,j+1,1);
      }
      h.line("f8c071",-14,2,-4,3,6,3,14,2);
      h.line(claret,-4,-6,-2,-5,2,-5,4,-6);
      h.dot(verm,-2,-6,0,-6,1,-6);
      h.line(bronze,-1,-7,1,-7);h.dot(glint,0,-8);
      h.dot(seam,-14,3,-12,3,12,3,9,4);
      p.line(bronze,-7,-6,-4,-1,1,1);
    }
  }
  function collar(){
    const a=brush(n);
    a(ink,-7,-1,-4,-2,3,0,7,-1,7,2,2,6,-5,4);
    a(claret,-6,-1,-2,0,6,0,6,2,2,5,-4,4);
    a(blood,-6,-1,-2,0,4,1,6,0,5,2,1,4,-4,2);
    a(red,-5,-1,-2,-1,2,1,5,1,1,3,-3,1);
    a.line(verm,-4,0,-2,0,0,1,2,1);
    a.dot(blush,3,1);a.dot(red,-4,3,-3,3,4,3);
    if(side&&!isRival){a.line(P.hair,0,-4,-1,0,0,3);a.dot(gold,-2,-2)}
  }

  function boot(sole,near,faceRight){
    const m=faceRight?1:-1;
    const toe=brush(sole,[m,0],[0,1]);
    const end=side?5:3;
    toe(ink,-2,-6,1,-6,2,-3,end,-2,end,0,-3,0,-3,-3);
    toe(P.shadow,-2,-5,1,-5,1,-3,end-1,-2,end-1,-1,-2,-1);
    toe.line(near?P.lit:P.mid,-2,-4,0,-4,1,-3,2,-3);
    toe.line(near?bronze:P.mid,-2,-2,2,-2,end-1,-1);
    toe.dot(near?P.lace:bronze,0,-2,1,-2,end-1,-1);
    if(near)toe.dot(bone,2,-2);
    toe.line(near?P.hem:claret,-2,-5,1,-5);
    toe.dot(near?gold:bronze,1,-5);
  }
  function trousers(sole,lead,near,knee=null){
    const mark=at(hip,(side?1.6:3)*(lead?1:-1),0);
    const heel=at(sole,0,-4);
    const bend=knee??(low&&!lead?at(hip,-2,6):
      at(mix(mark,heel,.6),(side?(sitting?5:lead?3.2:1.8)+(sole[1]<0?1.7:0):lead?1.4:-1.4),sitting?-3:-.4));
    const inner=lead?-1:1;
    const k=near?P.mid:P.shadow;
    const folds=[at(mark,-4,-1),at(mark,4,0),at(bend,4,-2),
      at(bend,4,1),at(heel,2,-1),at(heel,2,2),at(heel,-2,2),at(bend,-3,2),at(mark,-4,2)];
    fill(ink,...folds);
    fill(k,at(mark,-3,0),at(mark,3,0),at(bend,3,-2),at(bend,3,1),
      at(heel,1,0),at(heel,-1,0),at(bend,-2,1),at(mark,-3,1));
    fill(P.deep,at(mark,0,2),at(bend,1,0),at(heel,0,0),at(bend,-2,1));
    line(near?P.lit:P.mid,at(bend,3,-1),at(bend,2,0),at(bend,1,0));
    line(near?P.rim:P.lit,at(bend,3,-2),at(bend,2,-2));
    line(near?bronze:P.mid,at(heel,-1,-1),at(heel,1,-2));
    if(low&&!lead){
      fill(ink,at(hip,-4,0),at(hip,3,7),at(hip,1,8),at(sole,-2,0),at(sole,-3,-3));
      fill(P.mid,at(hip,-4,2),at(hip,1,6),at(sole,0,-1),at(sole,-2,-2));
      line(P.lit,at(hip,-3,5),at(hip,0,6),at(hip,1,6));
    }else boot(sole,near,side?(lead||move||!armed):lead);
  }
  function hem(){
    const flare=R(drift*13), reach=clamp(14-(low?8:sitting?4:0)-drift*4,5,14);
    const high=R(reach-2*bend+1);
    const delta=side?-flare:R(swirlX*.62);
    const tail=at(hip,-10+delta,R(reach+swirl*.94));
    const a=brush(hip);
    const tipA=at(hip,-10+delta+swirlX,Math.min(high,-hip[1]-3));
    const tipB=at(hip,side?-14+delta*1.15:-12+delta,Math.min(R(reach-4*drift+flick),-hip[1]-3));
    fill(ink,at(hip,-5,-3),at(hip,6,-2),at(hip,9,reach*.54),at(hip,5,reach),
      at(hip,1,reach*.62),tipA,at(tail,-1,-3),tipB,at(hip,-8+delta*.53,3));
    fill(P.hem,at(hip,-5,-2),at(hip,6,1),at(hip,6,reach-2),
      at(hip,-1,reach*.61),at(tipA,2,-1),at(tipB,2,-1));
    fill(P.shadow,at(hip,-5,-1),at(hip,1,1),at(tipA,4,-2),at(tipB,3,-1));
    line(P.mid,at(hip,-5,1),at(tipB,6,-2),at(tipB,2,-1));
    line(P.edge,at(tipA,2,-1),at(tipA,5,-1));
    line(P.lace,at(tipA,4,-2),at(tipA,6,-2));
    if(!side){
      a(P.deep,2,1,6,0,10+R(flow*3),reach-3,6,reach-1,3,5);
      a.line(P.hem,6,1,9+R(flow*3),reach-4,6,reach-2);
    }
  }

  function coat(){
    const b=brush(hip);
    const collar=brush(n);
    const hemDrop=Math.min(-hip[1]-3,R(12-4*flow));
    const corner=at(hip,-7-R(flow*7)+swirlX,hemDrop);
    const outer=at(hip,8+R(flow*3),hemDrop-2);
    const fold=at(hip,2+R(twist*4+d.skirt),6);
    const wide=side?6:7;
    // Shoulder-to-hem silhouette and bias-cut lapels follow the line of action.
    const a=at(n,-wide-1,3),c=at(n,wide+1,3),m=at(hip,-6,-1),z=at(hip,6,0);
    fill(ink,at(n,-4,0),at(n,5,0),c,at(c,0,4),z,outer,at(outer,-3,2),fold,at(corner,4,0),corner,
      at(m,-1,3),m,at(a,-1,4),a);
    fill(P.shadow,at(n,-4,1),at(n,4,1),at(c,-1,0),at(z,-1,0),at(outer,-1,0),at(outer,-3,1),
      fold,at(corner,2,-1),at(m,1,0),at(a,1,1));
    fill(P.mid,at(n,-4,2),at(n,5,1),at(c,-1,1),at(z,-1,1),
      at(outer,-2,-1),at(fold,1,-1),at(hip,-4,0),at(a,1,1));
    fill(P.deep,at(m,1,1),at(hip,0,0),at(fold,0,-1),at(corner,3,-1),at(corner,6,-4));
    line(P.lit,at(hip,-3,1),at(corner,4,-2),at(corner,2,-1));
    line(P.hem,at(corner,1,0),at(corner,5,-1),fold);
    line(P.edge,at(corner,2,-1),at(corner,4,-1));
    line(P.lace,at(corner,3,-2),at(corner,5,-2));
    fill(P.shadow,at(hip,3,1),at(outer,-3,0),at(fold,1,-1));
    line(P.lit,at(hip,5,1),at(outer,-2,-2));
    line(P.hem,at(outer,-3,0),at(outer,-1,-1));
    const join=at(hip,side?3+R(twist*2):R(twist),-2);
    if(!back){
      const start=at(n,-4,3),end=at(n,side?6:4,3);
      fill(P.deep,start,end,join);
      fill(P.collar,start,at(start,3,0),at(join,1,-2),at(join,-2,0));
      line(P.light,at(start,1,0),at(join,0,-1));
      fill(P.light,at(end,-2,0),at(end,1,0),at(join,0,1),at(join,-4,0));
      line(P.collar,at(end,1,1),join);
      line(isRival?P.light:bone,at(end,-1,1),at(join,-3,-1));
      line(P.hem,at(start,-1,1),at(join,-4,-1));
      line(P.lit,at(c,-1,1),at(z,-1,-3));
    }else{
      fill(P.lit,at(n,-5,3),at(n,4,3),at(n,6,5),at(n,0,6));
      collar.line(P.shadow,-4,5,-2,8,-3,10);
      collar.line(P.shadow,5,5,3,8,5,9);
      collar.line(P.lace,0,5,-2,7,0,9,2,7,0,5);
      collar.dot(P.light,0,6);collar.dot(P.hem,0,7);
    }
    b(ink,-6,-3,6,-3,6,1,-6,2);
    b(claret,-5,-2,5,-2,5,0,-5,1);
    b.line(red,-5,-1,-2,-1,2,-2,5,-2);
    b.line(P.hem,-5,0,4,-1);
    b.dot(gold,-5,0,-3,0,4,-1,5,-1);
    const buckle=brush(at(hip,back?-3:side?4:1,-1));
    buckle(ink,-2,-1,1,-2,2,0,0,2,-2,1);
    buckle(brass,-1,-1,1,-1,1,1,-1,1);
    buckle.dot(glint,-1,-1,0,-1);buckle.dot(bronze,0,0);
    buckle.dot(isRival?jade:verm,0,0);
    const start=at(hip,side?-4:-5,1);
    const end=at(hip,R(-9-13*drift+swirlX),Math.min(-hip[1]-3,R(12-8*drift+flick)));
    streamer(start,at(start,-1,3),at(end,3,1-R(4*drift)),end,1.13,red,blood,verm);
  }
  function sheath(){
    if(d.noSheath)return;
    const base=at(hip,side?5:back?-7:6,-1);
    const pitch=side?Math.min(25-2*sin(t),(-hip[1]-4)*1.75):Math.min(36,(-hip[1]-4)*2.1);
    const U=dir(back?pitch:180-pitch);
    const V=perp(U);
    const l=side?29:24;
    const s=brush(base,U,V);
    if(weapon)return weapon.sheath(s,l,armed,base,U);
    s(ink,0,-2,l,-2,l+1,0,l,2,0,2);
    s(P.deep,0,-1,l,-1,l,1,0,1);
    s.line(bronze,0,-1,l-1,-1);
    s.line(P.lit,4,1,16,1);
    for(const j of [1,5,l-4,l-1,l]){
      s.line(brass,j,-1,j,1);s.dot(gold,j,0);
    }
    s.dot(glint,l,-1,l-4,-1);
    if(!armed){
      s(ink,-8,-1,0,-1,0,1,-8,1);
      s.line(bronze,-8,0,-2,0);
      s.dot(gold,-8,-1,-8,0,-6,0,-3,0);
      s(ink,0,-4,1,-3,1,3,0,4,-1,3,-1,-3);
      s.line(brass,0,-3,0,3);
      s.dot(gold,0,-3,0,1,0,3);
      tie(xy(base,U,V,-8,0),.67);
    }
  }

  function sleeve(shoulder,wrist,near,guide=false){
    if(d.palmIn||d.behind){
      // Bent arms overlap when viewed down the blade. Use two separate
      // lengths of cloth so the dropped elbow cannot collapse into a cuff.
      const elbow=near?d.elbow:d.freeElbow;
      const fore=unit(sub(wrist,elbow)),v=perp(fore);
      const c=at(elbow,-1,2);
      const hem=at(elbow,near?-5:1,5);
      pic.stroke(ink,[shoulder,elbow],4.4);
      pic.stroke(P.shadow,[shoulder,elbow],3.5);
      pic.stroke(P.mid,[at(shoulder,0,-1),at(elbow,0,-1)],2.1);
      line(P.lit,at(shoulder,0,-3),at(elbow,0,-3));
      fill(ink,elbow,at(hem,-1,1),at(c,3,2),at(wrist,1,3));
      fill(P.hem,elbow,hem,c,at(wrist,-1,2));
      line(P.edge,hem,c);
      pic.stroke(ink,[elbow,wrist],3.7);
      pic.stroke(near?P.mid:P.shadow,[elbow,wrist],2.8);
      line(P.rim,add(elbow,mul(v,2)),xy(wrist,fore,v,-3,2));
      line(P.lit,add(elbow,mul(v,-2)),xy(wrist,fore,v,-3,-2));
      const cuff=brush(wrist,fore,v);
      cuff(P.deep,-5,-3,-2,-3,-1,2,-4,3);
      cuff.line(P.edge,-5,-2,-5,2);
      cuff.line(bronze,-3,-2,-3,2);cuff.dot(gold,-3,1,-3,2);
      palm(wrist,near);
      return;
    }
    // Both edges travel from shoulder to cuff. The long lower contour
    // sweeps backwards under acceleration, with an exposed crimson gusset.
    const reach=len(sub(wrist,shoulder));
    const still=reach<16&&abs(wrist[0]-shoulder[0])<7&&!aiming;
    const inward=aiming&&near;
    const e=(near?d.elbow:d.freeElbow)??at(mix(shoulder,wrist,.53),inward?-5.1:still?-1.7:-1.1*flow,
      inward?4:still?0:Math.max(0,4.8-reach*.15));
    const axis=unit(sub(wrist,e));
    let v=perp(axis);
    if(v[1]<-.06||(abs(v[1])<=.06&&v[0]>0))v=mul(v,-1);
    const c=add(wrist,mul(axis,-3));
    const width=near?3:2.8;
    const top=add(c,mul(v,-width)),base=add(c,mul(v,width));
    const flare=at(base,-flow*(3+2*boost)-1,2+flow*3);
    flare[1]=Math.min(flare[1],-3);
    const fold=at(e,-3-flow*3,3+flow*4+(inward?1:0));
    const cap=add(shoulder,mul(v,-3));
    const rim=add(shoulder,mul(v,3.7));
    const middle=add(e,mul(v,-3.6));
    const tone=near?P.mid:P.shadow,shade=near?P.shadow:P.deep,lit=near?P.lit:P.mid,light=near?P.rim:P.lit;
    const outline=[at(shoulder,-2,-2),cap,middle,top,base,flare,fold,rim,at(shoulder,-3,0)];
    fill(ink,...outline);
    const inside=outline.map((p,j)=>mix(p,e,j>=4&&j<=6?.13:.18));
    fill(shade,...inside);
    fill(tone,at(shoulder,-1,-1),inside[1],inside[2],inside[3],add(c,mul(v,1)),e,inside[7]);
    fill(lit,inside[1],inside[2],mix(inside[2],top,.7),e,at(shoulder,1,0));
    line(light,inside[1],mix(inside[1],inside[2],.64));
    line(shade,e,mix(middle,top,.78));
    line(P.deep,mix(e,rim,.38),mix(c,fold,.38),inside[6]);
    line(tone,mix(e,rim,.49),mix(c,fold,.29));
    if(near){
      const trim=mix(inside[5],inside[6],.29);
      fill(P.hem,inside[4],inside[5],trim,mix(c,fold,.52));
      line(P.edge,trim,inside[5],inside[4]);
      line(P.lace,mix(inside[5],inside[6],.43),mix(inside[4],fold,.09));
      dot(P.light,...inside[1]);
    }
    const b=brush(wrist,axis,v);
    b(ink,-5,-3,-2,-3,-1,-2,-1,2,-2,3,-5,3);
    b(near?P.deep:seam,-4,-2,-2,-2,-2,2,-4,2);
    b.line(near?P.edge:P.hem,-5,-2,-5,2);
    b.line(near?bronze:P.lit,-3,-2,-3,2);
    b.dot(near?gold:P.lit,-3,-2,-3,-1,-3,2);
    b.dot(near?bone:P.rim,-4,-1);
    if(guide){
      const s=brush(wrist,blade,guard);
      s(ink,-2,-2,2,-2,3,0,2,2,-2,1);
      s(skin,-1,-1,1,-1,1,1,-1,1);
      s.line(ivory,-1,-1,2,-1,4,-1);
      s.line(skin,0,0,3,0);
      s.dot(glint,4,-1);
    }else palm(wrist,near);
  }
  function palm(w,near){
    const a=brush(w);
    a(ink,-2,-2,1,-2,2,-1,2,1,1,2,-1,2,-2,1);
    a(near?skinShade:blush2,-1,-1,1,-1,1,1,-1,1);
    a.line(near?ivory:skin,-1,-1,1,-1,1,0);
    a.dot(near?skin:skinShade,0,0);
  }
  function tie(anchor,multiplier=1){
    const power=multiplier*(.75+.52*drift);
    const swing=(armed?drift*R(6+4*abs(twist)):0)+swirl*2;
    let end=at(anchor,R(-swing*power),Math.min(R(12*power),-anchor[1]-3));
    const center=at(mix(anchor,end,.58),R(2.8*flick-1),2);
    streamer(anchor,at(anchor,-1,2),center,end,1.18,red,blood,verm);
    const o=brush(anchor);
    o.line(brass,0,0,0,3);
    o.dot(gold,-1,2,0,3);o.dot(verm,0,4,-1,5);
    line(blood,at(end,0,-2),at(end,-2,0));
    line(red,at(end,1,-2),at(end,1,-1));
  }

  function steel(){
    const u=unit(sub(tip,hand)),v=perp(u);
    const l=len(sub(tip,hand));
    const k=brush(hand,u,v);
    if(weapon){
      weapon.steel(k,l,hand,u,v);
      palm(hand,true);
      if(d.smear){
        // Two broken strokes behind the cutting edge, only on the passing cel.
        for(const [j,a] of [.44,.81].entries()){
          const turn=dir(d.blade+d.smear*a*(back?-1:1));
          const end=add(hand,mul(turn,l-3-j*3));
          motionInk.line(j?silver:ice,add(hand,mul(u,l-7)),mix(tip,end,.61),end);
        }
      }
      return;
    }
    if(d.smear){
      // Inked-in action cel. The broad planes break up into tapered
      // ribbons, including three parallel foils for a foreshortened thrust.
      const thrust=body==="thrust"||body==="drive";
      const sweep=thrust?11:d.smear*(view===1?.68:body==="return"?-.51:.48);
      for(let j=0;j<(thrust?3:4);j++){
        const s=j%2?1:-1;
        if(thrust){
          const y=s*(3.4+j*.76);
          const x=[0,view===1?8:1,-2][j];
          motionInk.line([ice,silver,frost][j],xy(hand,u,v,x,y),xy(hand,u,v,Math.min(l-6,x+13+j),y-s*.14));
          if(!j&&view===1)motionInk.line(ice,xy(hand,u,v,16,y),xy(hand,u,v,23,y));
          continue;
        }
        const dst=xy(hand,u,v,l-2-j*3.1,Math.sign(sweep)*(1+j));
        const offset=mul(dir(d.blade+sweep*(.70+.103*j)),l-1-j*1.6);
        const a=add(at(hand,-8-j*3,1),offset);
        a[1]=Math.min(a[1],-4);
        const b=at(a,8,-1);
        const c=xy(hand,u,v,l-2-j*2.85,Math.sign(sweep)*(6+j*.95));
        const stroke=bezier(a,b,c,dst);
        if(!j)motionInk.stroke(ice,stroke,t0=>Math.pow(sin(PI*t0),1.3)*.61);
        else motionInk.line(j===1?silver:j===2?ice:frost,...stroke.slice([0,6,1,8][j],[0,19,9,15][j]));
      }
    }
    k(ink,-7,-1,2,-1,2,1,-7,1);
    k.line(bronze,-7,0,2,0);
    k.dot(gold,-7,-1,-7,0,-6,1,-5,0);
    tie(xy(hand,u,v,-7,0));
    // The steel changes length only with depth. Its ridge continues
    // through an asymmetric, one-pixel point beyond the shaded flat.
    k(ink,2,-2,l-9,-2,l+1,0,l-7,2,2,2);
    k(iron,4,-1,l-8,-1,l,0,l-7,1,4,1);
    k(silver,5,-1,l-10,-1,l-1,0,l-5,0,5,0);
    k.line(ice,5,-1,l-9,-1,l,0);
    k.line(frost,6,1,l-10,1);
    k.line(ice,7,0,l*.53,0);
    k.dot(ice,l-5,-1,l-4,0);
    k(ink,2,-4,4,-4,5,-2,4,0,5,2,4,4,2,4,1,2,1,-2);
    k(bronze,2,-3,4,-3,3,0,4,3,2,3,2,1);
    k.line(brass,3,-3,2,0,3,3);
    k.dot(gold,4,-3,3,-2,3,-1,2,1,4,3);
    k.dot(glint,3,-3,2,-1,4,0);
    k.dot(isRival?jade:red,3,0);
    palm(hand,true);
  }
  // Alternate whole-cel composition for isolated pose studies. The supplied
  // marks, native brushes, atlas scale and one-pixel outline stay identical.
  if(compose){
    const marks={hand,tip,off,feet:[right,left],hip};
    compose({pic,brush,P,marks,head,face,coat,collar,boot,streamer,
      trousers,hem,looseHair,scarfEnds,sleeve,armBase,freeBase,steel,sheath,
      colors:{ink,seam,claret,blood,red,verm,bronze,brass,gold,blush2,skinShade,skin,ivory,bone}});
    pic.border(ink);
    return {pic,marks};
  }
  if(!back)looseHair();
  scarfEnds();
  hem();
  const feet=d.near?[left,right]:[right,left];
  for(const foot of feet){
    const knee=d.planted?mix(at(hip,foot===right?2:-2,0),at(foot,side?2:0,-4),.55):null;
    trousers(foot,foot===right,foot===feet[1],knee);
  }
  if(side||front)sheath();
  const mudra=d.sign!=null;
  const reachAcross=aiming||mudra||body==="guard"||body==="parry"||body==="bind";
  if(!reachAcross)sleeve(freeBase,off,false);
  if(d.behind&&!back)sleeve(armBase,hand,true);
  if(back){
    // The sword travels in front of the chest. In a rear view the back
    // of the coat, the reed hat and the ponytail occlude that crossing.
    if(reachAcross)sleeve(freeBase,off,false,aiming);
    if(!d.behind)sleeve(armBase,hand,true);
    if(armed)steel();
  }
  coat();
  if(back)sheath();
  if(back&&d.behind)sleeve(armBase,hand,true);
  face();
  collar();
  if(back)looseHair();
  if(!back){
    if(reachAcross&&!aiming)sleeve(freeBase,off,false);
    if(aiming)sleeve(at(n,side?4:-4,3),off,false,!d.palmIn);
    if(!d.behind)sleeve(armBase,hand,true);
    if(armed)steel();
  }
  if(d.palmIn&&!back){
    const p=brush(off,[-1,0],[0,1]);
    p(ink,-3,-1,-2,-2,4,-2,5,-1,4,1,-1,2,-3,1);
    p(skin,-2,-1,3,-1,2,0,0,1,-1,1);
    p.line(ivory,-1,-1,3,-1,4,0);
    p.line(skin,1,1,3,1);
    p.dot(bone,4,0);p.dot(skinShade,0,1);
  }else if(aiming&&!back){
    const p=brush(off,blade,guard);
    p(ink,-2,-1,1,-2,4,-2,4,0,1,1,-2,1);
    p.line(skin,-1,0,3,0);p.line(ivory,-1,-1,4,-1);
    p.dot(bone,4,-1);p.dot(skinShade,-1,1,0,1);
  }
  if(mudra&&!(back&&d.behind)){
    const axis=dir(d.sign),p=brush(off,axis,perp(axis));
    p(ink,-2,-2,6,-2,6,1,1,1,0,3,-2,2);
    p(skinShade,-1,-1,1,-1,1,1,-1,2);
    p.line(ivory,0,-1,5,-1);p.line(skin,0,0,4,0);
    p.dot(bone,4,-1);p.dot(skin,0,1);
    if(d.behind){
      p.line(skinShade,2,0,5,0);
      p.line(skin,1,1,5,1);
      p.dot(ivory,5,1);
    }
  }
  if(sitting){
    const cup=brush(hand);
    cup(ink,-2,-3,2,-3,1,1,-1,1);
    cup(P.light,-1,-2,1,-2,0,0);cup.dot(ice,-1,-2,0,-2);
  }
  // One outline around the combined silhouette, never around moving cutouts.
  pic.border(ink);
  if(d.smear)for(let k=0;k<motionInk.data.length;k++){
    if(motionInk.data[k]&&!pic.data[k])pic.data[k]=motionInk.data[k];
  }
  const marks={hand,tip,off,feet:[right,left],hip};
  return {pic,marks};
}
