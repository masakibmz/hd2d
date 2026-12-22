/** node 制作记录/听鸣蓄势/源/build.mjs · 仅输出离线 HTML，不生成导入资源。 */
import {readFileSync,writeFileSync,renameSync,rmSync} from 'node:fs';
import {crc32} from 'node:zlib';
import assert from 'node:assert/strict';
import {tingming,sequence,after,cutTimes,directions,weapons} from '../../../tools/sprites/tingming.mjs';
import {SIZE,SOLE} from '../../../tools/sprites/paint.mjs';
import {unit,sub,len} from '../../../tools/sprites/raster.mjs';

const path=name=>new URL(name,import.meta.url),read=name=>readFileSync(path(name),'utf8');
const stock=JSON.parse(read('../../../assets/sprites/hero/layout.json'));
assert.deepEqual(stock.size,[SIZE,SIZE]);assert.deepEqual(stock.pivot,SOLE);
const colors=[0],data={},cells=sequence.concat(after);
const hist={frames:0,shortest:99,longest:0,minShinHeight:99,legs:0};
// 双脚取画面上的固定落点。膝盖在髋踝连线的外侧，不能折向身后或与靴口齐平。
function checkStance(d,pic,feet,previous,msg){
  const knees=[d.rear,d.lead];
  if(d.clip==='recover'){
    assert.ok(feet.some((p,j)=>len(sub(p,previous.feet[j]))===0),msg+' 收步缺少支撑脚');
    assert.ok(feet.every((p,j)=>len(sub(p,previous.feet[j]))<4.5),msg+' 收步跳帧');
    assert.ok(len(sub(d.hand,previous.hand))<4.5&&len(sub(d.off,previous.off))<=6,msg+' 落腕跳帧');
  }else if(previous)assert.deepEqual(feet,previous.feet,msg+' 脚底滑动');
  for(const [j,foot] of feet.entries()){
    const knee=knees[j],s=Math.sign(foot[0]-d.hip[0]);
    const thigh=sub(knee,[d.hip[0]+s*2,d.hip[1]]),shin=sub([foot[0],foot[1]-4],knee);
    if(d.clip!=='recover')assert.ok(s*(thigh[0]*shin[1]-thigh[1]*shin[0])>0,msg+' 膝盖反折');
    assert.ok(shin[1]>=6&&len(shin)>=7&&len(shin)<=12,msg+' 小腿缩短或横置');
    const sole=(pic.oy+foot[1])*pic.w+pic.ox+foot[0];
    assert.ok(pic.data[sole],msg+' 脚底离地');
    if(previous){
      const step=len(sub(knee,previous.knees[j]));
      assert.ok(step<=(d.i<sequence.length?3:6),msg+' 膝盖跳帧');
    }
    hist.minShinHeight=Math.min(hist.minShinHeight,shin[1]);hist.legs++;
  }
  return {feet,knees,hand:d.hand,off:d.off};
}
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
  const last=[];
  data[key]=cells.map(([clip,frame],i)=>{
    let base;
    return weapons.map((name,id)=>{
      const cel=tingming(key,i,id);
      const {pic,marks,pose:d}=cel, {hand,tip,off,feet}=marks;
      const msg=[key,name,clip,frame].join('/');
      last[id]=checkStance(d,pic,feet,last[id],msg);
      assert.equal(pic.outside,0,msg);
      assert.equal(pic.data.slice(SIZE*SOLE[1]).some(Boolean),false,msg);
      assert.ok(pic.data.slice(SIZE*(SOLE[1]-1),SIZE*SOLE[1]).some(Boolean),msg);
      const v=unit(sub(tip,hand)), delta=sub(off,hand),length=len(sub(tip,hand));
      const grip=delta[0]*v[0]+delta[1]*v[1];
      if(!d.release){
        assert.ok(Math.abs(v[0]*delta[1]-v[1]*delta[0])<.9,msg+' 左手偏离剑柄');
        assert.ok(grip<=-6.3&&grip>=-8.8,msg+' 左手必须在右手后方');
      }
      assert.ok(length>=(clip==='recover'?12:15)&&length<=44,msg+' 剑身越界');
      if(i<sequence.length){
        if(key==='W'||key==='E')assert.ok(length>=29&&v[0]*(key==='W'?-1:1)>.87,msg);
        else assert.ok(v[1]*(key==='N'?-1:1)>.19,msg+' 纵深方向');
      }
      if(clip==='full'){
        assert.ok(d.elbow[1]>hand[1]+5&&d.freeElbow[1]<off[1]-2,msg+' 右肘下沉，左肘外架');
        assert.ok(hand[1]<d.hip[1]-6,msg+' 握柄收至上胸');
        if(key==='S')assert.ok(feet[0][1]-feet[1][1]>=7,msg);
        if(key==='N')assert.ok(feet[1][1]-feet[0][1]>=7,msg);
      }
      hist.frames++;hist.shortest=Math.min(hist.shortest,length);hist.longest=Math.max(hist.longest,length);
      seen[id].add(crc32(pic.data));
      const body=encode(cel,base);
      if(!base)base=pic.data;
      return {body,hand,tip,off,feet,hip:d.hip,neck:d.collar};
    });
  });
  for(const frames of seen)assert.equal(frames.size,cells.length);
}
for(let i=0;i<cells.length;i++){
  const {pic:l}=tingming('W',i,0),{pic:r}=tingming('E',i,0);
  let diff=0;
  for(let j=0;j<l.data.length;j++)if(l.data[j]!==r.data[j^127])diff++;
  if(cells[i][0]!=='recover')assert.ok(diff>360);
}
const palette=colors.map(c=>[c&255,c>>8&255,c>>16&255,c>>>24]);
const court='data:image/png;base64,'+readFileSync(path('../../../assets/tiles/slate.png')).toString('base64');
const source='../../背剑看样/源/';
const stone=read(source+'scene.js').split('function inkRing(')[0];
// 只带蓄力、剑鸣、出刃和回锋。离线看样没有判定，不放命中声。
const sounds=weapons.map((_,id)=>Object.fromEntries(
  ['charge','note0','note1','cut0','cut1','cut2','back0','back1','back2'].map(k=>
    [k,readFileSync(path('../../../assets/audio/pofeng/'+id+'_'+k+'.wav')).toString('base64')])
));
const js=[read(source+'steel.js'),stone,read('../../../tools/sprites/tingming-vfx.mjs'),read('page.js')].join('\n');
const page=read('index.html').replace('/*DATA*/',()=>JSON.stringify({data,palette,sequence,after,cutTimes,sounds,directions,weapons,court,SIZE,SOLE})).replace('/*CODE*/',()=>js);
// 浏览器可能仍在读取上次的看样。先写完新页，再原子替换。
const out=path('../听鸣蓄势·四向动态.html'),tmp=new URL(out.href+'.'+process.pid+'.tmp');
try{
  writeFileSync(tmp,page);
  renameSync(tmp,out);
}finally{
  rmSync(tmp,{force:true});
}
console.log('只读画帧检查',hist,'颜色含透明',colors.length);
