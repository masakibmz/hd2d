/* 在本目录用 Node 24 执行 node build.mjs。仅在看样目录内生成网页。 */
import {readFileSync,writeFileSync,mkdtempSync,unlinkSync,rmdirSync} from 'node:fs';
import {inflateSync} from 'node:zlib';
import {tmpdir} from 'node:os';
import {join} from 'node:path';
import {Sheet} from '../../../tools/sprites/raster.mjs';
import {pose,lowerGuard,faces} from '../../../tools/sprites/poses.mjs';
import {SKY,skyPose} from '../../../tools/sprites/sky.mjs';
const src = name => readFileSync(new URL(name,import.meta.url),'utf8');
const asset = name => new URL('../../../assets/'+name,import.meta.url);
const png = data => 'data:image/png;base64,'+data.toString('base64');

// 项目 raster.mjs 写出的非交错 RGBA，行过滤器固定为 0。
function unpack(name) {
  const b=readFileSync(asset('sprites/'+name)), w=b.readUInt32BE(16), h=b.readUInt32BE(20);
  if (b[24]!==8||b[25]!==6||b[28]!==0) throw Error('非原始精灵表格式');
  let blocks=[];
  for(let k=8;k<b.length;){
    const len=b.readUInt32BE(k);
    if(b.toString('ascii',k+4,k+8)==='IDAT') blocks.push(b.subarray(k+8,k+8+len));
    k+=len+12;
  }
  const raw=inflateSync(Buffer.concat(blocks)), pitch=w*4+1, data=new Uint32Array(w*h);
  const bytes=Buffer.from(data.buffer);
  for(let y=0;y<h;y++){
    if(raw[y*pitch]) throw Error('精灵表过滤方式有变');
    raw.copy(bytes,w*y*4,y*pitch+1,(y+1)*pitch);
  }
  return {w,h,data};
}
const layout=JSON.parse(readFileSync(asset('sprites/hero/layout.json')));
const base=unpack('hero/'+layout.image), gear=unpack('armory/sockets.png');
const socket=readFileSync(asset('sprites/armory/sockets.tres'),'utf8');
const extra=Object.fromEntries(JSON.parse(socket.match(/metadata\/sky = (.*)/)[1]).map(([key,xy])=>[key,xy]));
const points=socket.match(/metadata\/points = PackedByteArray\((.*)\)/)[1].split(',').map(v=>Number(v)-128);
const rows=['ready','walk_armed','run_armed','brake_armed','draw','charge','tighten','full','cleave','vault','rise'];
const cells=rows.map(name=>layout.clips.find(r=>r[1]===name)??[null,name,SKY[name].length]);
const total=cells.reduce((a,c)=>a+c[2]*9,0);
const [sz]=layout.size, stride=16, atlas=new Sheet(sz*stride,Math.ceil(total/stride)*sz), marks={};
let count=0;
// 与 weapon_socket.gdshaderinc 及 fighter.gd 同一寻址方式。只读原表和装备差分，
// 使用真实动作的衣领、胯和握点。朝左由浏览器翻一次，手里的实剑不进飞剑计数。
for(const [row,key,n] of cells){
  marks[key]=faces.map((face,f)=>Array.from({length:n},(_,i)=>{
    const d=row===null?skyPose(key,i,f):pose(key,i,f,false);
    lowerGuard(d);
    const [col,line]=row===null?extra[key+'_'+face].slice(i*2,i*2+2):[layout.columns[face]+i,row];
    const start=count, hands=[];
    for(let dye=0;dye<3;dye++,count++){
      const idx=6*((line*(base.w/sz)+col)*3+dye);
      hands.push(points.slice(idx,idx+4));
      const x0=count%stride*sz, y0=Math.floor(count/stride)*sz;
      let visible=0;
      for(let y=0;y<sz;y++)for(let x=0;x<sz;x++){
        const px=col*sz+x,py=line*sz+y;
        let color=base.data[py*base.w+px];
        const address=gear.data[(py>>4)*gear.w+(px>>4)+dye*(base.w>>4)];
        if(address>>>24){
          const k=(((address>>8)&255)*16+py%16)*gear.w+(address&255)*16+px%16;
          const patch=gear.data[k];
          if(patch>>>24) color=patch>>>31?patch:0;
        }
        atlas.data[(y0+y)*atlas.w+x0+x]=color;
        if(color) visible++;
      }
      if(visible<150) throw Error('空帧 '+[key,face,i,dye]);
    }
    return {slot:start,hip:d.hip.map(Math.round),neck:d.collar.map(Math.round),hands};
  }));
}
const temp=mkdtempSync(join(process.env.HDWORK||tmpdir(),'back-blades-'));
const path=join(temp,'cells.png');
atlas.save(path);
const assets={marks,stride,sz,pivot:layout.pivot,hero:png(readFileSync(path)),
  post:png(readFileSync(asset('actors/dummy.png'))),court:png(readFileSync(asset('tiles/slate.png')))};
unlinkSync(path);
rmdirSync(temp);
const page=src('page.html').replace('/*ASSETS*/',()=>JSON.stringify(assets))
  .replace('/*PROGRAM*/',()=>['steel.js','motion.js','scene.js','player.js'].map(src).join('\n'));
writeFileSync(new URL('../背剑看样.html',import.meta.url),page);
console.log(count+' 个角色帧，'+Math.round(Buffer.byteLength(page)/1024)+' KiB');
