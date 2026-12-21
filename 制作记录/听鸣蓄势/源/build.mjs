/** node 制作记录/听鸣蓄势/源/build.mjs · 仅输出离线 HTML，不生成导入资源。 */
import {readFileSync,writeFileSync} from 'node:fs';
import {crc32} from 'node:zlib';
import assert from 'node:assert/strict';
import {tingming,sequence,directions,weapons} from '../../../tools/sprites/tingming.mjs';
import {SIZE,SOLE} from '../../../tools/sprites/paint.mjs';
import {unit,sub,len} from '../../../tools/sprites/raster.mjs';

const path=name=>new URL(name,import.meta.url),read=name=>readFileSync(path(name),'utf8');
const stock=JSON.parse(read('../../../assets/sprites/hero/layout.json'));
assert.deepEqual(stock.size,[SIZE,SIZE]);assert.deepEqual(stock.pivot,SOLE);
const colors=[0],data={};
const hist={frames:0,shortest:99,longest:0};
// 以青萍全帧为底，按遮挡完成后的像素记录装备差分（包括清除旧刃的透明像素）。
function encode(cel,base){
  const d=cel.pic.data;
  const stream=[],copy=base?base.slice():new Uint32Array(d.length);
  for(let k=0;k<d.length;k++){
    if(d[k]===copy[k])continue;
    let at=colors.indexOf(d[k]);
    if(at<0)at=colors.push(d[k])-1;
    stream.push(k&255,k>>8,at);
    copy[k]=colors[at];
  }
  assert.deepEqual(copy,d);assert.ok(colors.length<256);
  return Buffer.from(stream).toString('base64');
}
for(let key of directions){
  const seen=weapons.map(()=>new Set());
  data[key]=sequence.map(([clip,frame],i)=>{
    let base;
    return weapons.map((name,id)=>{
      const cel=tingming(key,i,id);
      const {pic,marks,pose:d}=cel, {hand,tip,off,feet}=marks;
      const msg=[key,name,clip,frame].join('/');
      assert.equal(pic.outside,0,msg);
      assert.equal(pic.data.slice(SIZE*SOLE[1]).some(Boolean),false,msg);
      assert.ok(pic.data.slice(SIZE*(SOLE[1]-1),SIZE*SOLE[1]).some(Boolean),msg);
      const v=unit(sub(tip,hand)), delta=sub(off,hand),length=len(sub(tip,hand));
      assert.ok(Math.abs(v[0]*delta[1]-v[1]*delta[0])<1.1,msg+' 剑指离开剑面');
      assert.ok(delta[0]*v[0]+delta[1]*v[1]>7&&len(sub(tip,off))>=12,msg);
      assert.ok(length>=29&&length<=43,msg+' 长剑长度异常');
      assert.ok(v[0]*(key==='N'||key==='W'?-1:1)>.87,msg+' 剑锋偏向');
      assert.equal(Math.sign(d.v.wrap),-Math.sign(v[0]),msg+' 发带方向');
      if(i>=12){
        assert.ok(d.elbow[1]<hand[1]&&d.freeElbow[1]>off[1],msg+' 肘位');
        if(key==='S')assert.ok(feet[1][1]-feet[0][1]>=7,msg);
        if(key==='N')assert.ok(feet[0][1]-feet[1][1]>=7,msg);
      }
      hist.frames++;hist.shortest=Math.min(hist.shortest,length);hist.longest=Math.max(hist.longest,length);
      seen[id].add(crc32(pic.data));
      const body=encode(cel,base);
      if(!base)base=pic.data;
      return {body,hand,tip,off,feet,hip:d.hip,neck:d.collar};
    });
  });
  for(const frames of seen)assert.equal(frames.size,sequence.length);
}
for(let i=0;i<sequence.length;i++){
  const {pic:l}=tingming('W',i,0),{pic:r}=tingming('E',i,0);
  let diff=0;
  for(let j=0;j<l.data.length;j++)if(l.data[j]!==r.data[j^127])diff++;
  assert.ok(diff>360);
}
const palette=colors.map(c=>[c&255,c>>8&255,c>>16&255,c>>>24]);
const court='data:image/png;base64,'+readFileSync(path('../../../assets/tiles/slate.png')).toString('base64');
const source='../../背剑看样/源/';
const stone=read(source+'scene.js').split('function inkRing(')[0];
const js=[read(source+'steel.js'),stone,read('../../../tools/sprites/tingming-vfx.mjs'),read('page.js')].join('\n');
const page=read('index.html').replace('/*DATA*/',()=>JSON.stringify({data,palette,sequence,directions,weapons,court,SIZE,SOLE})).replace('/*CODE*/',()=>js);
writeFileSync(path('../听鸣蓄势·四向动态.html'),page);
console.log('只读画帧检查',hist,'颜色含透明',colors.length);
