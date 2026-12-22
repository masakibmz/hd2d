// node tools/verify/r15_book.mjs <HDWORK with tracks.json> <HDSHOTS>
import {readFileSync,writeFileSync,mkdirSync} from 'node:fs';
import {createRequire} from 'node:module';
import {join} from 'node:path';
import {Sheet} from '../sprites/raster.mjs';
import {clips} from '../sprites/poses.mjs';
import {draw} from '../sprites/paint.mjs';
import {makeSword} from '../sprites/armory.mjs';
import {SKY,skyPose} from '../sprites/sky.mjs';
const sharp=createRequire(import.meta.url)('sharp');
const [work,shots]=process.argv.slice(2);
const root='实机照片/R15_凌风',src='assets/sprites/r15/';
mkdirSync(root+'/图',{recursive:true});
const json=JSON.parse(readFileSync(join(work,'tracks.json')));
const art={},meta={},legacy={},pics=[];
const png=p=>'data:image/png;base64,'+readFileSync(p).toString('base64');
for(const name of ['air','boarding','currents']){
 art[name]=png(src+name+'.png');
 const table=JSON.parse(readFileSync(src+name+'.tres','utf8').split('metadata/clips = ')[1].split('\n')[0]);
 for(const [key,[offset,stamps,views]] of Object.entries(table)){
  meta['cel_'+key]=[name,offset,stamps.length];
  if(views===5)for(const [i,suffix] of ['_se','_ne'].entries())
   meta['cel_'+key+suffix]=[name,offset+(2+i)*stamps.length,stamps.length];
 }
}
art.steel=png(src+'steel.png');
art.spirits=png('assets/sprites/tingming/lingjian.png');
const extra=[];
for(const key of new Set([...json.legacy,'vault','seal','dive','cross','lift','divide'])){
 const count=SKY[key]?.length??clips.find(([k])=>k===key)?.[1];
 if(!count)throw Error(key);
 legacy[key]=['legacy',extra.length,count];
 for(let k=0;k<3;k++)for(let f=0;f<3;f++)for(let i=0;i<count;i++){
  const {pic}=draw(key,i,f,false,makeSword(k),SKY[key]?skyPose(key,i,f):undefined);
  pic.data.fill(0,93*128);
  extra.push(pic);
 }
}
const sheet=new Sheet(4096,128*Math.ceil(extra.length/32));
extra.forEach((v,i)=>sheet.blit(v,(i%32)*128,(i>>5)*128));
sheet.save(join(work,'legacy.png'));
art.legacy=png(join(work,'legacy.png'));
const draws={
 wardFirst:'闻砚 · 御剑起手',wardSecond:'闻砚 · 第二击',wardThird:'闻砚 · 第三击得盾',
 wardDraw:'闻砚 · 盾下蓄满',wardRelease:'闻砚 · 三刃出击',wardHome:'闻砚 · 回锋归背',
 draw:'一刃 · 独悬',wave:'一刃 · 点指',pair:'二刃 · 并起',split:'二刃 · 分送',
 trio:'三刃 · 满蓄',press:'三刃 · 沉腕',home:'回锋归背',
 firstS:'南 · 第一刃',secondS:'南 · 第二刃',holdS:'南 · 三刃齐',holdE:'东 · 三刃齐',
 holdW:'西 · 三刃齐',holdN:'北 · 三刃齐',pointS:'南 · 起指',sweepS:'南 · 横分',pressS:'南 · 压腕'
};
const labels={ride0:'青萍',ride1:'玄岳',ride2:'残红',bearingSE:'东南',bearingS:'南',bearingSW:'西南',bearingW:'西',bearingNW:'西北',bearingN:'北',bearingNE:'东北',glide:'加速',landing:'收剑',slip:'踏剑移形',ward:'回剑护身',...draws,rush:'踏浪惊鸿',relay:'迟剑',array:'起阵',rain:'落阵'};
for(const [k,title] of ['青萍','玄岳','残红'].entries())for(const [code,text] of Object.entries({depart:'离剑',hit:'破阵',receive:'接剑',link:'第二段'}))labels[code+k]=title+' · '+text;
for(const [code,label] of Object.entries(labels)){
 const file=join(shots,code+'.png');
 const dest=root+'/图/'+code+'.webp';
 const info=process.env.HD_GESTURES && !(code in draws)
    ?await sharp(dest).metadata()
    :await sharp(file).webp({quality:91,smartSubsample:true}).toFile(dest);
 if(info.width!==1920||info.height!==810)throw Error(code);
 pics.push([code,label]);
}
if(Object.keys(json.takes).length!==288)throw Error('incomplete sampler');
const payload=JSON.stringify({...json,meta:{...legacy,...meta},art,pics});
const page=readFileSync('tools/verify/r15_book.html','utf8').replace('/*BOOK*/null',()=>payload);
writeFileSync(root+'/御剑图录.html',page);
console.log(Object.keys(json.takes).length,pics.length,json.legacy,page.length);
