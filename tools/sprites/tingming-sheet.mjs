/** Only exports the independent pixel study. Never runs the game's bake or import pipeline. */
import {mkdirSync,readFileSync,writeFileSync} from 'node:fs';
import {createRequire} from 'node:module';
import assert from 'node:assert/strict';
import {Sheet} from './raster.mjs';
import {SIZE,SOLE} from './paint.mjs';
import {directions,weapons,sequence,after,cutTimes,tingming} from './tingming.mjs';
import {frameAt,edges,departures} from './tingming-vfx.mjs';

const {PNG}=createRequire(import.meta.url)('pngjs');
const out=new URL('../../制作记录/听鸣蓄势/双手架剑帧/',import.meta.url);
mkdirSync(out,{recursive:true});
const cells=sequence.concat(after),columns=cells.length/2,rowsPerFace=cells.length/columns;
const start=[0];
for(let t=1;t<=1319;t++)if(frameAt(t)!==frameAt(t-1))start.push(t);
assert.equal(start.length,sequence.length);
const releases=[...cutTimes,1430],sheetNames=['qingping','xuanyue','canhong'];
const layout={
  version:2,unit:'px',time:'ms',size:[SIZE,SIZE],pivot:SOLE,columns,rows:rowsPerFace*directions.length,
  order:directions,mirror:false,
  tracks:{
    draw:{frames:[0,11],at:start.slice(0,12),end:1219},
    hold:{frames:[12,13],loop:true,at:[0,100],end:200},
    strike:{frames:[14,26],at:cutTimes.slice(0,13),end:cutTimes[13]},
    recover:{frames:[27,cells.length-1],at:cutTimes.slice(13).map(t=>t-cutTimes[13]),end:1430-cutTimes[13]}
  },
  events:{light:edges,chimes:[655,1215],launch:departures},
  weapons:[]
};
let count=0;
for(const [id,sheetName] of sheetNames.entries()){
  const sheet=new Sheet(SIZE*columns,SIZE*layout.rows);
  const file=sheetName+'.png', item={name:weapons[id],file,frames:{}};
  for(const [row,face] of directions.entries()){
    item.frames[face]=cells.map(([clip,frame],i)=>{
      const {pic,marks,pose}=tingming(face,i,id);
      const x=i%columns*SIZE,y=(row*rowsPerFace+Math.floor(i/columns))*SIZE;
      assert.equal(pic.outside,0);
      sheet.blit(pic,x,y);
      // Anchors are absolute positions inside the 128×128 cell. Sprite origin is the sole.
      const point=([u,v])=>[u+pic.ox,v+pic.oy];
      const j=i-sequence.length;
      const duration=j<0?(start[i+1]??1419)-start[i]:releases[j+1]-releases[j];
      return {index:row*cells.length+i,rect:[x,y,SIZE,SIZE],clip,frame,duration,
        right:point(marks.hand),left:point(marks.off),tip:point(marks.tip),
        rightElbow:point(pose.elbow),leftElbow:point(pose.freeElbow),hip:point(pose.hip),
        rightKnee:point(pose.rear),leftKnee:point(pose.lead),
        rightFoot:point(marks.feet[0]),leftFoot:point(marks.feet[1])};
    });
  }
  const path=new URL(file,out);sheet.save(path);
  const png=PNG.sync.read(readFileSync(path));
  assert.equal(png.width,sheet.w);assert.equal(png.height,sheet.h);
  for(const face of directions)for(const [i,{rect:[x,y]}] of item.frames[face].entries()){
    const original=Buffer.from(tingming(face,i,id).pic.data.buffer);
    for(let k=0;k<SIZE;k++){
      const offset=((k+y)*png.width+x)*4;
      assert(png.data.subarray(offset,offset+SIZE*4).equals(original.subarray(k*SIZE*4,(k+1)*SIZE*4)));
    }
    count++;
  }
  layout.weapons.push(item);
}
writeFileSync(new URL('layout.json',out),JSON.stringify(layout,null,2)+'\n');
writeFileSync(new URL('读我.txt',out),[
  '槐渡问剑 · 听鸣双手架剑（独立动作稿）',
  '',
  '青萍 qingping.png    玄岳 xuanyue.png    残红 canhong.png',
  '每张为 2560×1024 透明 PNG。按 20 列、8 行切分，每格 128×128，脚底基准 (64,93)。',
  '从上到下为左 W、右 E、南 S、北 N，各占连续两行。每个方向从左到右读完两行，共 40 帧。无需翻转。',
  '导入时使用最近邻过滤。画面内已含实剑与剑鞘。灵剑、轨迹、音效和场地由独立看样分层演示，没有压入人物帧。',
  '',
  '方向内编号从 0 开始。0–11 收剑蓄力，12–13 循环满蓄。松手后 14–26 三斩，27–39 收步落剑。',
  'layout.json 中 rect 是整张图内的像素矩形。各关节和剑尖坐标以单帧左上角为原点，向右、向下为正。duration 为本帧毫秒数。',
  'events.light、chimes 从按下算起，launch 从满蓄松手算起。轨道 at 各从本段开始计算。此稿没有战斗判定。',
].join('\r\n'),'utf8');
console.log('原帧与透明图集逐像素一致',count);
