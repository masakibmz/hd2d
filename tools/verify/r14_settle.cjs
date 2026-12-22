// node tools/verify/r14_settle.cjs <before HDWORK> <after HDWORK>
const {join,resolve}=require('node:path');
const {readFileSync,writeFileSync,mkdirSync}=require('node:fs');
const assert=require('node:assert/strict');
const sharp=require('sharp');
const {createCanvas,loadImage}=require('@napi-rs/canvas');
const out=resolve(__dirname,'../../实机照片/R14_听鸣');
const folders=process.argv.slice(2);
assert.equal(folders.length,2);
mkdirSync(out,{recursive:true});
async function sequence(folder){
  const log=readFileSync(join(folder,'photos.log'),'utf8');
  assert.match(log,/SKY STUDY .* failures=0/);
  const data=[];
  for(const m of log.matchAll(/^POSE (\d+) (recover|ready) .* height48=([.\d]+) dist=([.\d]+)/gm)){
    const img=join(folder,'shots','pose'+String(data.length).padStart(2,'0')+'.png');
    const png=await sharp(img).extract({left:620,top:150,width:680,height:508}).png().toBuffer();
    data.push({tick:Number(m[1]),pixels:Number(m[3]),distance:Number(m[4]),img:'data:image/png;base64,'+png.toString('base64')});
  }
  assert.equal(data.at(-1).tick,64);
  return data;
}
(async()=>{
  const shots=await Promise.all(folders.map(sequence));
  const ticks=[...new Set(shots.flat().map(s=>s.tick))].sort((a,b)=>a-b);
  const page=readFileSync(join(__dirname,'r14_settle.html'),'utf8').replace('/*FRAMES*/',()=>JSON.stringify({shots,ticks}));
  writeFileSync(join(out,'收剑对照.html'),page);
  const w=980,h=400,canvas=createCanvas(w,h),ctx=canvas.getContext('2d');
  const frames=[],delays=[];
  for(const [i,tick] of ticks.entries()){
    ctx.fillStyle='#0d1b1d';ctx.fillRect(0,0,w,h);
    for(const [j,series] of shots.entries()){
      const im=await loadImage(series.findLast(s=>s.tick<=tick).img);
      ctx.fillStyle=j?'#98e3ce':'#ead1a4';ctx.font='bold 21px "Microsoft YaHei UI"';
      ctx.fillText(j?'调整后':'调整前',16+488*j,29);
      ctx.drawImage(im,6+488*j,41,480,358);
    }
    frames.push(Buffer.from(ctx.getImageData(0,0,w,h).data));
    delays.push(i===ticks.length-1?850:Math.max(30,Math.round((ticks[i+1]-tick)*2.5)*10)+(i===0?250:0));
  }
  const gif=join(out,'收剑对照.gif');
  await sharp(Buffer.concat(frames),{raw:{width:w,height:h*frames.length,channels:4,pageHeight:h}})
    .gif({loop:0,delay:delays,effort:3,dither:.1,keepDuplicateFrames:true}).toFile(gif);
  const meta=await sharp(gif,{animated:true}).metadata();
  assert.deepEqual(meta.delay,delays);
  console.log('R14',shots.map(s=>s.length),meta.pages);
})().catch(e=>{console.error(e);process.exitCode=1});
