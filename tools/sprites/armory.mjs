/**
 * Standalone equipment deltas. Run from the project root with Node 24.
 * Only writes assets/sprites/armory/. Neither character atlas, animation
 * resource nor source layout is rewritten. Diff after the fingers, cuffs,
 * back of the coat and scabbard have had their normal painter's order.
 */
import {mkdirSync,writeFileSync,readFileSync} from "node:fs";
import {createHash} from "node:crypto";
import {Sheet,xy,unit,sub,at,round,add,mul} from "./raster.mjs";
import {draw,SIZE,SOLE} from "./paint.mjs";
import {lowerGuard,faces,clips} from "./poses.mjs";
import {SKY,skyPose} from "./sky.mjs";
const dest="assets/sprites/armory";
const ink="180f1d", iron="3e4553",night="20232b",edge="f2f4dd";
const gold="f6cd79",old="c69755",bronze="805337",earth="47342c",silver="a5b9b9";
const wine="66172a",ruby="ad2634",red="e8513a",jade="48af9e",pine="184752";

function fitting(k,id){
  if(id===0){
    // A pair of reed tips, jade disc and a silk-wrapped handspan.
    k(ink,-8,-1,3,-1,3,1,-8,1);
    k.line(pine,-7,1,2,1);k.line("b0d0b6",-8,0,2,0);
    k.dot(edge,-6,-1,-4,-1,-2,0);
    k(old,-9,-1,-8,-2,-7,-1,-7,1,-8,2,-9,1);
    k.dot(gold,-9,-1,-8,-1);k.dot(jade,-8,0);
    k(earth,1,-3,5,-5,3,-2,5,0,3,2,5,5,1,3,2,0);
    k.line(old,4,-4,2,-2,3,0,2,2,4,4);
    k.dot(gold,5,-5,3,-3,2,-2,2,1,4,4,4,0);
    k.dot(jade,3,0,3,1);k.dot("cdfbe6",3,-1);
  }else if(id===1){
    // Longer leverage, rectangular counterweight, bronze stepped guard.
    k(earth,-12,-1,3,-1,3,1,-12,1);
    k.line(bronze,-11,-1,3,-1);
    for(let j=-10;j<3;j+=3)k.line(night,j,1,j+1,-1);
    k(old,-13,-2,-11,-2,-11,2,-13,2);
    k.line(earth,-12,-1,-12,2);k.dot(gold,-13,-2,-12,-2,-5,-1,-5,0);
    k(earth,1,-5,5,-5,5,-3,7,-2,7,2,5,3,5,5,1,5,2,3,2,-3);
    k(bronze,2,-5,4,-5,4,-2,6,0,4,2,4,5,2,5,3,2,3,-2);
    k.line(old,1,-5,4,-5,3,-3,5,0,3,3,4,5);
    k.line(gold,2,-4,3,-2,4,-1);k.dot("ffda89",2,-5,1,4,5,0);
    k.dot(ink,3,0,3,1,4,0);k.dot(ruby,4,0);
  }else{
    // Compact ring and an asymmetric silver swallow, swept forward.
    k.line(ink,-6,1,2,1);k.line(wine,-6,-1,3,-1);k.line(red,-6,0,2,0);
    k.line(silver,-7,0,-6,-1,-5,0,-6,1,-7,0);k.dot(ink,-6,0);
    k(wine,1,-2,5,-4,3,-1,5,1,2,2,-1,4,1,1);
    k.line(silver,5,-4,3,-3,1,-1,3,1,0,3,-1,3);
    k.dot(edge,4,-4,2,-2,1,2);k.dot(red,3,0,2,1);
  }
}
export function makeSword(id){
  return {
    stance:lowerGuard,
    point(hand,tip){
      const v=sub(tip,hand);
      let n=[1.037,1.163,.88][id];
      // Foreshortening and the contact point at the floor are per cel.
      if(v[0]>0)n=Math.min(n,(60-hand[0])/v[0]);
      if(v[0]<0)n=Math.min(n,(-61-hand[0])/v[0]);
      if(v[1]>0)n=Math.min(n,(-1-hand[1])/v[1]);
      if(v[1]<0)n=Math.min(n,(-89-hand[1])/v[1]);
      return round(add(hand,mul(v,n)));
    },
    sheath(k,l,armed,origin,u){
      const r=Math.min(l+[0,3,-4][id],u[1]>.01?(-origin[1]-3)/u[1]:l+4);
      const w=id===1?2.6:1.7;
      const col=[pine,earth,wine][id];
      k(ink,0,-w,r,-w,r+1,0,r,w,0,w);
      k(col,0,1-w,r-1,1-w,r,0,r-1,w-1,0,w-1);
      k.line([jade,bronze,ruby][id],3,1-w,r-2,1-w);
      for(const x of [0,5,r-3,r]){
        k.line(id===2?silver:old,x,-w+.6,x,w-.6);
        k.dot(id===2?edge:gold,x,-w+.6);
      }
      if(!armed){
        // An empty sheath has no second hilt in the hand.
        const h=(c,...a)=>k(c,...a.map((n,i)=>i%2===0?n-3:n));
        for(const kind of ["dot","line"])h[kind]=(c,...a)=>k[kind](c,...a.map((n,i)=>i%2===0?n-3:n));
        fitting(h,id);
      }
    },
    steel(k,l,hand,u,v){
      if(id===0){
        k(pine,3,-1.7,l-8,-1.5,l,0,l-6,1.43,3,1.67);
        k("75b6b2",5,-1,l-7,-1,l,0,l-7,0,5,1);
        k.line("d9f6ec",5,-1,l-8,-1,l,0);
        k.line("668e96",5,1,l-9,1,l-1,0);
        k.line("f8ffea",6,0,l*.61,0);k.line(jade,6,0,9,0);
        k.dot("c4f7ee",l-5,0,l-3,0,l-1,0);
        k.dot(gold,6,-1,7,0);
      }else if(id===1){
        // Heavy spine, matte fuller, two pale facets. The three steps in
        // the inlay echo the mountain ridge on the equipment painting.
        const w=Math.min(3.6,2+.058*l);
        const bevel=l-Math.min(6.3,.21*l);
        k(night,3,-w,bevel,-w+.57,l,0,bevel,w-.57,3,w);
        k(iron,5,-w+1,bevel,-w+1,l,0,bevel,w-1,5,w-1);
        k.line(silver,5,-w,bevel,-w+.32,l,0);
        k.line("e2e0cb",7,-w+.06,l*.65,-w+.38);
        k.line("829095",5,w,bevel,w-.57,l-.83,0);
        k.line(night,5,0,bevel,0,l-1,0);
        k.line(earth,5,2,9,-1,11,1,14,-1,17,1);
        k.line(old,6,1,8,-1,11,1,13,-1,14,0);
        k.dot(gold,7,0,8,-1,11,1,16,1);k.dot(silver,l-2,0);
      }else{
        // Fine scarlet fuller between a dark back and a moon-white lip.
        const a=Math.max(6,l*.46), b=Math.max(7,l*.76);
        k(wine,3,-1.7,a,-1.6,b,-.34,l,0,b,1.28,a,1.27,3,1.22);
        k.line("a5afb2",4,-1,a,-1,b,0,l,0);
        k.line("fff5e9",6,-1,a,-1,b,0,l,0);
        k.line(ruby,4,0,a,0,b,1,l-3,0);
        k.line(red,5,0,a-1,0);k.dot("ffad81",6,0,8,0);
        k.dot(edge,l-1,0,l-2,0,5,-1);
      }
      fitting(k,id);
    }
  };
}
// Drawing a preview may import the fittings. Only the command-line entry writes sockets.
if(import.meta.main) bakeEquipment();
function bakeEquipment(){
const hash=createHash("sha256").update(readFileSync("assets/sprites/hero/hero_wuxia.png")).digest("hex");
if(hash!=="04af2a807416e2cd2ab4d11c84643e8c071dd37b3614013d58f124967ad98ff0"){
  throw Error("This painter matches the shipped R9 poses. An external atlas needs its own socket masks.");
}
const block=16, groups=24, width=2048, header=clips.length*SIZE/block;
const cols=width/block, indexWidth=groups*SIZE/block;
const patches=[],indices=new Map(),tips=new Uint8Array(clips.length*groups*3*6);
const addresses=new Map();
const swords=[0,1,2].map(makeSword);
const V=block*block;
const start=Math.ceil(header/block)*cols;
let changed=0, cells=0, floorCount=0;
// Blank source cells are legal AtlasTexture addresses. Populate only
// the socket lookup for those cells; no edit to the original PNG or tres.
const blank=new Sheet(SIZE,SIZE),unused=[],extras=[];
function store(row,slot,id,key,pic,marks,source){
  if(pic.outside)throw Error(["outside",key,slot,id,pic.outside].join("/"));
  // A heavy guard can touch the ground during the kneeling exposure.
  // Limit the changed pixels to the original sole, never below it.
  for(let at=SIZE*SOLE[1];at<pic.data.length;at++)if(pic.data[at]){pic.data[at]=0;floorCount++}
  const ptr=(row*groups+slot)*3+id;
  tips.set([...marks.hand,...marks.tip,...marks.off].map(v=>v+128),6*ptr);
  if(key==="full"&&slot===8)console.log(id,"full",marks.hand,marks.tip,marks.off);
  const delta=new Map();
  for(let t=0;t<pic.data.length;t++){
    if(pic.data[t]===source.data[t])continue;
    const x=t%SIZE,y=Math.floor(t/SIZE),bx=x>>4,by=y>>4;
    const pos=(row*8+by)*width+id*indexWidth+slot*8+bx;
    if(!delta.has(pos))delta.set(pos,new Uint32Array(V));
    delta.get(pos)[(y%block)*block+x%block]=pic.data[t]||0x40000000;
    changed++;
  }
  for(const [pos,data] of delta){
    const bytes=Buffer.from(data.buffer).toString("base64");
    if(!addresses.has(bytes)){
      addresses.set(bytes,start+patches.length);
      patches.push(data);
    }
    indices.set(pos,addresses.get(bytes));
  }
  cells++;
}
for(let row=0;row<clips.length;row++){
  const [key,n]=clips[row];
  for(let j=n;j<8;j++)unused.push([row,j]);
  for(let face=0;face<faces.length;face++)for(let j=0;j<n;j++){
    const source=draw(key,j,face);
    for(const [id,gear] of swords.entries()){
      const {pic,marks}=draw(key,j,face,false,gear);
      if(!pic.data.slice(SIZE*(SOLE[1]-1),SIZE*SOLE[1]).some(Number))throw Error("lost footing");
      store(row,face*8+j,id,key,pic,marks,source.pic);
    }
  }
}
for(const key of Object.keys(SKY)){
  const count=SKY[key].length;
  const slots=unused.splice(0,count);
  if(slots.length!==count)throw Error("Not enough unused cells");
  for(let face=0;face<3;face++){
    const coords=[],anchors=[];
    for(const [j,[row,col]] of slots.entries()){
      const slot=face*8+col;
      coords.push(slot,row);
      for(const [id,gear] of swords.entries()){
        const {pic,marks:m}=draw(key,j,face,false,gear,skyPose(key,j,face));
        store(row,slot,id,key,pic,m,blank);
        if(id===0)anchors.push(...m.hand,...m.tip,...m.off,...m.feet.flat(),...m.hip);
      }
    }
    extras.push([key+"_"+faces[face],coords,anchors]);
  }
}
const sheet=new Sheet(width,Math.ceil((start+patches.length)/cols)*block);
if(sheet.h>4096)throw Error("8-bit tile coordinates overflowed");
for(const [at,k] of indices)sheet.data[at]=0xff000000|((k/cols|0)<<8)|(k%cols);
for(let i=0;i<patches.length;i++){
  const k=start+i,first=(k/cols|0)*block*width+(k%cols)*block;
  for(let y=0;y<block;y++)sheet.data.set(patches[i].subarray(y*block,(y+1)*block),first+y*width);
}
mkdirSync(dest,{recursive:true});
sheet.save(dest+"/sockets.png");
writeFileSync(dest+"/sockets.tres",[
  '[gd_resource type="Resource" format=3]',
  '',
  '[resource]',
  'metadata/sky = '+JSON.stringify(extras),
  'metadata/points = PackedByteArray('+tips.join(", ")+')',
  ''
].join("\n"));
console.log({cells,changed,tiles:patches.length,w:sheet.w,h:sheet.h,floorCount});
}
