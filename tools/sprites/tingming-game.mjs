/** R14. From project root: node tools/sprites/tingming-game.mjs
 * Only writes the three standalone files in assets/sprites/tingming.
 * The main hero, rival and equipment atlases retain their original addresses.
 */
import {mkdirSync,readFileSync,writeFileSync} from 'node:fs';
import {createRequire} from 'node:module';
import assert from 'node:assert/strict';
import {Sheet} from './raster.mjs';
import {SIZE} from './paint.mjs';
import {sequence,after,weapons,tingming,recoverTimes} from './tingming.mjs';

const {chromium}=createRequire(import.meta.url)('playwright');
const dest='assets/sprites/tingming/';
mkdirSync(dest,{recursive:true});
const cells=sequence.concat(after),faces=['S','E','N','W'];
const columns=cells.length/2,body=new Sheet(columns*SIZE,24*SIZE),points=[];
assert.equal(cells.length,40);
for(const [style] of weapons.entries())for(const key of faces){
  for(const [index] of cells.entries()){
    const {pic,marks}=tingming(key,index,style);
    assert.equal(pic.outside,0);
    const slot=points.length/12;
    body.blit(pic,slot%columns*SIZE,Math.floor(slot/columns)*SIZE);
    points.push(...marks.hand,...marks.tip,...marks.off,...marks.feet.flat(),...marks.hip);
  }
}
const clips={};
for(const [i,[name,j]] of cells.entries())(clips[name]??=[])[j]=i;
// The first chapter has three faster contacts than the mountain trial.
clips.release=[14,16,18,24];
clips.settle=[25,26];
assert.equal(points.length,cells.length*weapons.length*faces.length*12);
const marks=['[gd_resource type="Resource" format=3]','','[resource]',
  'metadata/recover_at = PackedFloat32Array('+recoverTimes.map(t=>t/1000).join(', ')+')',
  'metadata/points = PackedInt32Array('+points.join(', ')+')',
  'metadata/clips = '+JSON.stringify(clips),''].join('\n');

const source='制作记录/背剑看样/源/';
const steel=readFileSync(source+'steel.js','utf8');
const scene=readFileSync(source+'scene.js','utf8').split('function inkRing(')[0];
const vfx=readFileSync('tools/sprites/tingming-vfx.mjs','utf8');
const browser=await chromium.launch({channel:'chrome',headless:true,args:['--disable-gpu','--disable-background-networking','--mute-audio']});
try{
  const page=await browser.newPage();
  await page.addScriptTag({type:'module',content:[steel,scene,vfx,`
    // 8 columns: four phases of clear steel, then four of lit steel.
    const atlas=surface(256*8,96*9),ctx=atlas.getContext('2d');
    for(let id=0;id<3;id++)for(let i=0;i<3;i++)for(let ix=0;ix<8;ix++){
      const t=1750+(ix%4)*234;
      const q=placement('E',i,ix>=4?1700:0,t);
      Object.assign(q,{pos:vec(),angle:90,u:vec(1,0),length:40,grip:vec(-12,0),tip:vec(20,0),breathing:.65});
      ctx.save();ctx.translate(256*ix,96*(id*3+i));
      ctx.beginPath();ctx.rect(0,0,256,96);ctx.clip();
      ctx.translate(128,48);ctx.scale(4.8,4.8);
      suspended(ctx,q,t,id);ctx.restore();
    }
    window.finished=atlas.toDataURL().split(',')[1];`].join('\n')});
  await page.waitForFunction(()=>window.finished!==undefined,null,{timeout:8000});
  const result=await page.evaluate(()=>window.finished);
  writeFileSync(dest+'lingjian.png',Buffer.from(result,'base64'));
}finally{await browser.close()}
body.save(dest+'tingming.png');
writeFileSync(dest+'points.tres',marks);
console.log('R14',points.length/12,'full cels, 72 blade exposures',clips);
