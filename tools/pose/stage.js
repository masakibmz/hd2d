// Listening stance study, GPL-3.0. No network access or game resources.
import * as T from 'three';
import {OrbitControls} from 'three/addons/controls/OrbitControls.js';
import {createRig,defaults,v,rad} from './pose.js';
const $=s=>document.getElementById(s);
const config={...defaults};
const canvas=$('viewer'),box=$('space');
const scene=new T.Scene(),camera=new T.PerspectiveCamera(28,1,.1,800);
const renderer=new T.WebGLRenderer({canvas,alpha:true,antialias:true,preserveDrawingBuffer:true});
renderer.shadowMap.enabled=true;renderer.shadowMap.type=T.PCFSoftShadowMap;
const controls=new OrbitControls(camera,canvas);
controls.minDistance=8;controls.maxDistance=300;
controls.maxPolarAngle=Math.PI*.61;controls.screenSpacePanning=true;
const {pose,m,blade,editorPose}=createRig(scene);
const sun=new T.DirectionalLight(0xffefd5,2.45);
sun.position.set(20,74,-33);sun.target.position.set(0,18,0);sun.castShadow=true;
sun.shadow.mapSize.set(2048,2048);
Object.assign(sun.shadow.camera,{left:-57,right:57,top:57,bottom:-57,near:.1,far:155});
sun.shadow.bias=-.0002;sun.shadow.normalBias=.055;sun.shadow.radius=3;
const rim=new T.DirectionalLight(0xc0edff,1.55);rim.position.set(-33,25,18);
const fill=new T.DirectionalLight(0xffd8ba,.6);fill.position.set(-10,18,-35);
scene.add(sun,sun.target,rim,fill,new T.HemisphereLight(0xfff5e3,0xa5bcbb,1.4));
const floor=new T.Mesh(new T.PlaneGeometry(500,500),new T.ShadowMaterial({opacity:.36}));
floor.rotation.x=-Math.PI/2;floor.receiveShadow=true;scene.add(floor);
const grid=new T.GridHelper(95,19,0x94b8aa,0x88b2ad);
grid.material.opacity=.12;grid.material.transparent=true;grid.material.depthWrite=false;scene.add(grid);
function contact(){
  const c=document.createElement('canvas');c.width=c.height=128;const g=c.getContext('2d'),r=g.createRadialGradient(64,64,0,64,64,64);
  r.addColorStop(0,'#05080bbd');r.addColorStop(.45,'#04070b61');r.addColorStop(1,'#04070b00');
  g.fillStyle=r;g.fillRect(0,0,128,128);
  const mesh=new T.Mesh(new T.PlaneGeometry(17,9),new T.MeshBasicMaterial({map:new T.CanvasTexture(c),transparent:true,depthWrite:false}));
  scene.add(mesh);return mesh;
}
const contactL=contact(),contactR=contact();
let marks,focus='left',pending=false;
function draw(){renderer.render(scene,camera)}
function dirty(){if(!pending){pending=true;requestAnimationFrame(()=>{pending=false;draw()})}}
const views={
  left:['胸前',.25,.08,-1],rear:['原图方向',-1,.145,-.425],front:['迎剑',1,.08,0],right:['背后',.04,.08,1],
  top:['俯视',-.04,1,0],hands:['看双手',-.25,.17,-1],match:['对照',-1,.145,-.425]
};
const ref=document.querySelector('.ref');
$('refLayer').src=ref.src;
function reference(show){
  $('mixRow').hidden=$('refLayer').hidden=!show;
  $('refLayer').style.width=Math.min(box.clientWidth,box.clientHeight*127/60)+'px';
}
$('mix').oninput=()=>{
  $('mix').nextElementSibling.value=$('mix').value+'%';
  $('refLayer').style.opacity=$('mix').value/100;
};
ref.style.cursor='pointer';ref.title='与人偶叠放对照';
ref.onclick=()=>{setView('match');$('mix').value=50;$('mix').oninput()};
function setView(name){
  const [title,x,y,z]=views[name],close=name==='hands',cmp=name==='match',side=['left','right','top'].includes(name);
  focus=name;
  const center=close?marks.hand.clone().add(v(0,.35,0)):cmp?v(0,35.3,-2.7):v(side?5:1,21,-1);
  const h=close?19:cmp?42:name==='top'?84:side?58:69;
  const width=close?24:cmp?42*127/60:side?76:59;
  reference(cmp);
  const d=Math.max(h,width/camera.aspect)/(2*Math.tan(camera.fov*rad*.5));
  controls.target.copy(center);camera.position.copy(center).add(v(x,y,z).setLength(d));camera.up.copy(Y);
  controls.update();
  for(const b of $('views').children)b.setAttribute('aria-pressed',String(b.dataset.name===name));
  $('viewName').textContent=cmp?'原图 · 近看':title;dirty();
}
const Y=v(0,1);
function apply(){
  const last=marks;marks=pose(config);
  if(focus==='hands'&&last){
    const delta=marks.hand.clone().sub(last.hand);controls.target.add(delta);camera.position.add(delta);
  }
  for(const [shadow,pos,angle] of [[contactL,marks.leftFoot,113],[contactR,marks.rightFoot,108]]){
    shadow.position.set(pos.x+2*Math.cos(angle*rad),-.02,pos.z-2*Math.sin(angle*rad));
    shadow.rotation.set(-Math.PI/2,angle*rad,0,'YXZ');
  }
  dirty();
}
for(const [name,[title]] of Object.entries(views)){
  const b=document.createElement('button');b.dataset.name=name;b.textContent=title;b.onclick=()=>setView(name);$('views').append(b);
}
controls.addEventListener('change',dirty);
controls.addEventListener('start',()=>{focus='';reference(false);$('viewName').textContent='自由视角';for(const b of $('views').children)b.setAttribute('aria-pressed','false')});
canvas.ondblclick=()=>setView('rear');
$('blade').onclick=()=>{blade.visible=!blade.visible;$('blade').textContent=blade.visible?'藏剑':'显剑';dirty()};
const knobs=[
  ['lean','身躯前倾',12,45],['tilt','压右肩',-5,24],['turn','转腰',-12,24],
  ['low','沉胯',-2,5,''],['elbow','架左肘',-12,30],['open','右肘外展',-35,30],
  ['height','抬握柄',-4,3,''],['angle','剑尖高低',-19,9],['yaw','剑锋偏向',-12,24],['gap','双手间距',24,36,'']
];
for(const [i,[key,label,low,high,unit='°']] of knobs.entries()){
  const el=document.createElement('label');
  el.innerHTML='<span>'+label+'</span><input id="'+key+'" type="range" min="'+low+'" max="'+high+'" step="1"><output></output>';
  const input=el.querySelector('input');
  input.oninput=()=>{config[key]=+input.value;el.lastChild.value=input.value+unit;apply()};
  $(i<6?'mainKnobs':'gripKnobs').append(el);
}
function populate(params){
  for(const [key,,lo,hi,unit='°'] of knobs){
    config[key]=T.MathUtils.clamp(Number.isFinite(params[key])?params[key]:defaults[key],lo,hi);
    $(key).value=config[key];$(key).nextElementSibling.value=config[key]+unit;
  }
  apply();
}
$('reset').onclick=()=>{populate(defaults);blade.visible=true;$('blade').textContent='藏剑';$('mix').value=0;$('mix').oninput();setView('left');$('status').textContent=''};
function resize(){
  const w=box.clientWidth,h=box.clientHeight;
  renderer.setPixelRatio(Math.min(2,devicePixelRatio));renderer.setSize(w,h,false);camera.aspect=w/h;camera.updateProjectionMatrix();
  if(focus)setView(focus);else dirty();
}
function save(name,data){
  const url=URL.createObjectURL(data instanceof Blob?data:new Blob([data],{type:'text/plain;charset=utf-8'}));
  const a=document.createElement('a');a.href=url;a.download=name;a.click();setTimeout(()=>URL.revokeObjectURL(url),30000);
}
$('save').onclick=()=>{
  draw();const c=document.createElement('canvas');c.width=canvas.width;c.height=canvas.height;
  const g=c.getContext('2d');g.fillStyle='#24373a';g.fillRect(0,0,c.width,c.height);g.drawImage(canvas,0,0);
  c.toBlob(blob=>save('听鸣人偶·'+$('viewName').textContent+'.png',blob));
};
$('keep').onclick=()=>save('听鸣姿势.json',JSON.stringify({settings:config,camera:camera.position.toArray(),target:controls.target.toArray(),showSword:blade.visible,posture:editorPose()},null,2));
$('load').onclick=()=>$('file').click();
$('file').onchange=async()=>{
  try{
    const o=JSON.parse(await $('file').files[0].text());
    if(!o.settings||![o.camera,o.target].every(a=>Array.isArray(a)&&a.length===3&&a.every(Number.isFinite)))throw Error();
    populate(o.settings);camera.position.fromArray(o.camera);controls.target.fromArray(o.target);controls.update();
    if(blade.visible!==o.showSword)$('blade').click();
    controls.dispatchEvent({type:'start'});$('status').textContent='已载入保存的姿势和视角';
  }catch{$('status').textContent='请选择由本页保存的参数文件'}
  $('file').value='';
};
$('poseText').onclick=()=>{$('text').value=JSON.stringify(editorPose());$('out').showModal();$('text').select();$('copy').textContent='复制'};
$('copy').onclick=async()=>{try{await navigator.clipboard.writeText($('text').value);$('copy').textContent='已复制'}catch{$('text').select();$('copy').textContent='按 Ctrl+C 复制'}};
populate(config);resize();new ResizeObserver(resize).observe(box);
window.study={m,blade,config,setView,populate,draw,marks:()=>marks,renderer,camera,scene,controls};
