// Independent Mannequin.js reference study • GPL-3.0. World +X along the attack, +Y up.
import * as T from 'three';
import {Male} from 'mannequin-js/src/bodies/Male.js';

export const v=(x=0,y=0,z=0)=>new T.Vector3(x,y,z),rad=Math.PI/180;
const q=()=>new T.Quaternion(),rot=(axis,angle)=>q().setFromAxisAngle(axis,angle*rad);
const X=v(1),Y=v(0,1),Z=v(0,0,1),at=(obj,x=0,y=0,z=0)=>obj.localToWorld(v(x,y,z));
const frame=(x,y,z)=>q().setFromRotationMatrix(new T.Matrix4().makeBasis(x,y,z));
const cross=(a,b)=>v().crossVectors(a,b).normalize();
function orient(joint,world){
  joint.quaternion.copy(joint.parent.getWorldQuaternion(q()).invert()).multiply(world).multiply(joint.imageWrapper.quaternion.clone().invert());
}
// Keep measured upper/lower segment lengths. Pole direction selects the side of the bend.
function reach(root,hinge,goal,pole){
  const a=at(root),axis=goal.clone().sub(a),l=root.yVal,r=hinge.yVal;
  const d=T.MathUtils.clamp(axis.length(),Math.abs(l-r)+.01,l+r-.001);
  axis.normalize();
  const along=(l*l-r*r+d*d)/(2*d),away=Math.sqrt(Math.max(0,l*l-along*along));
  const bend=pole.clone().addScaledVector(axis,-pole.dot(axis)).normalize();
  const up=axis.clone().multiplyScalar(along).addScaledVector(bend,away).normalize();
  const n=cross(bend,axis);
  orient(root,frame(cross(up,n),up,n));
  hinge.rotation.set(0,0,Math.acos(T.MathUtils.clamp((d*d-l*l-r*r)/(2*l*r),-1,1)));
}
function sword(){
  const group=new T.Group();
  const metal=c=>new T.MeshStandardMaterial({color:c,metalness:.32,roughness:.42});
  const gold=metal(0xc89850),jade=metal(0x27565a),binding=metal(0x483435);
  function rod(x,length,r1,r2,mat,sz=1){
    const m=new T.Mesh(new T.CylinderGeometry(r2,r1,length,16),mat);
    m.rotation.z=-Math.PI/2;m.position.x=x;m.scale.z=sz;group.add(m);
  }
  rod(-1.53,7,.36,.33,binding);
  for(let i=0;i<14;i++)rod(-4.66+i*.48,.11,.365,.365,jade);
  rod(-5.06,.55,.5,.54,gold);rod(-5.54,.52,.29,.5,jade);
  rod(1.78,.45,.48,.53,gold);rod(2.28,.64,.48,.48,jade,4.4);rod(2.63,.18,.38,.39,gold,4.7);
  rod(2.9,.66,.33,.3,gold,2.5);
  const coords=[],shades=[];
  const sections=[[3,.67],[5,.78],[22,.68],[28,.5],[32,0]];
  const pt=(x,w,i)=>[x,[0,.17,0,-.17][i]*Math.min(1,w*3),[1,0,-1,0][i]*w];
  for(let j=1;j<sections.length;j++)for(let i=0;i<4;i++){
    const a=sections[j-1],b=sections[j],k=(i+1)%4;
    coords.push(...pt(...a,i),...pt(...b,i),...pt(...b,k),...pt(...a,i),...pt(...b,k),...pt(...a,k));
    const c=new T.Color([0xd1f5f3,0x72babf,0x48888e,0xd8f5f4][i]);
    for(let t=0;t<6;t++)shades.push(...c.toArray());
  }
  const geo=new T.BufferGeometry();
  geo.setAttribute('position',new T.Float32BufferAttribute(coords,3));
  geo.setAttribute('color',new T.Float32BufferAttribute(shades,3));geo.computeVertexNormals();
  group.add(new T.Mesh(geo,new T.MeshStandardMaterial({vertexColors:true,side:T.DoubleSide,roughness:.35,metalness:.12,emissive:0x396370,emissiveIntensity:.48})));
  return group;
}
function curled(hand,side){
  const finger=i=>hand[side+'_finger_'+i];
  const sign=side==='r'?1:-1;
  for(let i=1;i<=4;i++){
    finger(i).posture=[0,0,66+i*3,0,81,0,52];
  }
  finger(0).posture=[20*sign,-115*sign,-6,0,48,0,38];
}
export const defaults={lean:32,tilt:17,turn:-5,low:3,elbow:18,open:-20,height:0,angle:-10,yaw:13,gap:29};
export function createRig(scene){
  const m=new Male(),blade=sword();
  const editorFloor=(-.7-m.position.y)/m.scale.y;
  scene.add(m,blade);m.scale.setScalar(1);m.position.set(0,0,0);
  m.recolor('#e4c9a1','#63483b','#786251','#986647','#ddbd96','#dfc19e','#f1d5b7');
  for(const key of ['arm','elbow','wrist','fingers']){
    m['l_'+key].recolor('#88c4bc','#3e7976');m['r_'+key].recolor('#db8c6e','#984834');
  }
  for(const name of ['l_leg','r_leg','l_knee','r_knee'])m[name].recolor('#c6a984','#936b4f');
  for(const foot of [m.l_ankle,m.r_ankle]){
    const shoe=foot.image;
    const mesh=new T.SphereGeometry(1,36,22),points=mesh.attributes.position;
    for(let i=0;i<points.count;i++){
      const x=points.getX(i),y=points.getY(i),z=points.getZ(i);
      const toe=T.MathUtils.smoothstep(x,-.55,.72);
      points.setXYZ(i,x*4.1+1.72,Math.min(3,1.22+toe*.9+y*(2.45-toe*1.08)),z*1.8);
    }
    mesh.computeVertexNormals();
    shoe.geometry=mesh;shoe.rotation.set(0,0,0);
  }
  for(const obj of [m,blade])obj.traverse(a=>{
    if(!a.isMesh)return;
    a.castShadow=true;a.receiveShadow=true;
    for(const mat of [].concat(a.material))mat.map=null;
  });
  curled(m,'r');curled(m,'l');
  // 后脚抬跟，按实际鞋底最低点反算踝高。
  const sole=rot(X,180);
  const frontFootQ=rot(Y,113).multiply(sole);
  const rearFootQ=rot(Y,108).multiply(rot(Z,-52)).multiply(sole);
  const shoe=m.r_ankle.image.geometry.attributes.position;
  let rearHeight=0;
  for(let i=0;i<shoe.count;i++)rearHeight=Math.max(rearHeight,-v().fromBufferAttribute(shoe,i).applyQuaternion(rearFootQ).y);
  function pose(p){
    m.body.position.set(0,22-p.low,0);
    // 躯干侧对剑锋，左腿深屈，右腿支撑。视线再随剑锋转回。
    m.body.quaternion.copy(rot(Y,82));
    m.torso.quaternion.copy(rot(Y,p.turn)).multiply(rot(Z,-p.lean)).multiply(rot(X,p.tilt));
    m.head.posture=[-p.tilt*.1,-Math.min(45,(82+p.turn+p.yaw)*.46),p.lean*.13];
    const rightHip=at(m.r_leg);
    const rightFoot=rightHip.clone().add(v(15.5,rearHeight-rightHip.y,14));
    reach(m.l_leg,m.l_knee,v(-12.5,3,-10),v(-.65,.32,-1));
    reach(m.r_leg,m.r_knee,rightFoot,v(.6,-1,-.92));
    orient(m.l_ankle,frontFootQ);orient(m.r_ankle,rearFootQ);
    const grip=at(m.neck).add(v(-7.6,p.height-.4,-6.55));
    const forward=v(Math.cos(p.yaw*rad)*Math.cos(p.angle*rad),Math.sin(p.angle*rad),Math.sin(p.yaw*rad)*Math.cos(p.angle*rad));
    const lateral=cross(forward,Y),up=cross(lateral,forward);
    // 偏转剑锋时沿胸前法向让出头和肩的位置，双手整组移动。
    function leaveRoom(point,clearance){
      const delta=point.sub(grip),t=T.MathUtils.clamp(delta.dot(forward),-5.8,32);
      delta.addScaledVector(forward,-t);
      const side=delta.dot(lateral),other=delta.lengthSq()-side*side;
      return other<clearance*clearance?Math.max(0,Math.sqrt(clearance*clearance-other)-side):0;
    }
    grip.addScaledVector(lateral,-Math.max(leaveRoom(at(m.head),4.8),leaveRoom(at(m.r_arm),3.9),leaveRoom(at(m.l_arm),3.9)));
    // 两个掌心先锁在同一根剑柄上，反算腕和肘。右手靠格、左手在柄尾。
    function closeHand(side,point,knuckles,pole){
      const across=forward.clone().multiplyScalar(side==='r'?1:-1);
      const back=cross(knuckles,across);
      // 握柄从虎口斜穿掌心，让腕部顺着前臂收拢。
      const cant=(side==='r'?-14:-8)*rad;
      knuckles.applyAxisAngle(back,cant);
      across.applyAxisAngle(back,cant);
      const wrist=point.clone().addScaledVector(knuckles,-1.85).addScaledVector(back,.68);
      reach(m[side+'_arm'],m[side+'_elbow'],wrist,pole);
      orient(m[side+'_wrist'],frame(back,knuckles,across));
    }
    const shoulder=at(m.r_arm);
    for(let pass=0;pass<6;pass++){
      closeHand('r',grip,up.clone().addScaledVector(lateral,-.30).normalize(),v(Math.sin(p.open*rad),-1,-.76));
      const elbow=at(m.r_elbow);
      let shift=0;
      for(let k=1;k<=10;k++)shift=Math.max(shift,leaveRoom(shoulder.clone().lerp(elbow,k/10),2.7));
      if(shift<.01||pass===5)break;
      grip.addScaledVector(lateral,-shift);
    }
    blade.position.copy(grip);blade.quaternion.copy(frame(forward,up,lateral)).multiply(rot(X,72));
    const rear=grip.clone().addScaledVector(forward,-p.gap/10);
    closeHand('l',rear,lateral.clone().negate().addScaledVector(up,.12).normalize(),v(-1,Math.sin(p.elbow*rad),.65));
    m.updateMatrixWorld(true);blade.updateMatrixWorld(true);
    return {grip:blade.position.clone(),chest:at(m.torso,0,10),head:at(m.head),
      left:at(m.l_elbow),right:at(m.r_elbow),lw:at(m.l_wrist),rw:at(m.r_wrist),tip:at(blade,32),
      leftFoot:at(m.l_ankle),rightFoot:at(m.r_ankle),rear,hand:grip.clone().lerp(rear,.5)};
  }
  function editorPose(){
    const output=m.posture;
    output.data[0][1]=Math.round((output.data[0][1]+editorFloor)*10)/10;
    return output;
  }
  return {m,blade,pose,editorPose};
}
