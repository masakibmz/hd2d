// Bake the approved preview's round seals and replay just its live hero track.
// Run from the repository root after regenerating 教学试看.html.
const fs = require('node:fs');
const {chromium} = require('playwright-core');
const page = fs.readFileSync('实机照片/R16_教学/教学试看.html','utf8');
const data = JSON.parse(page.match(/^const D=(.*);$/m)[1]);
const moves = JSON.parse(page.match(/^const manual=(.*);$/m)[1].replaceAll("'",'"'));
const tracks = {};
for (const id of new Set(moves)) {
  const frames = data.takes[id].frames;
  tracks[id] = frames.filter((f,i)=>i===0 || i===frames.length-1 || i%3===0)
    .map(([time,[cel,flip,x,y],,blades,,,lift,,,,style]) =>
      [time,cel,flip,lift,style,blades.map(b=>b.length?[b[0]-x,b[1]-y,...b.slice(2)]:[])]);
}
fs.writeFileSync('data/剑谱演示.json',JSON.stringify({moves,tracks}));
fs.writeFileSync('assets/ui/lesson_cels.png',Buffer.from(data.art.sheet.split(',')[1],'base64'));
async function seals(){
  const browser=await chromium.launch({executablePath:process.env.CHROME || '/usr/bin/chromium'});
  try {
    const tab=await browser.newPage();
    const source=[page.match(/^const paper=.*$/m)[0],page.match(/^function buffer.*$/m)[0],
      page.match(/const seals=new Map\(\);[\s\S]*?return stamp\n}/)[0]].join('\n');
    await tab.addScriptTag({content:source+`
      const art={rouge:new Image()};
      art.rouge.src=${JSON.stringify(data.art.rouge)};
      function txt(){} // Leave the third seal blank for user bindings.
      async function bake(){
        await art.rouge.decode();
        const out=buffer(768,256), ctx=out.getContext('2d');
        ctx.imageSmoothingQuality='high';
        ['R','E',''].forEach((key,i)=>ctx.drawImage(stamp(key),128,0,528,528,i*256,0,256,256));
        return out.toDataURL();
      }`});
    const uri=await tab.evaluate(()=>bake());
    fs.writeFileSync('assets/ui/lesson_seals.png',Buffer.from(uri.split(',')[1],'base64'));
  } finally {await browser.close()}
}
seals().catch(e=>{console.error(e);process.exitCode=1});
