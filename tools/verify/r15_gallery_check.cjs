// Headless smoke test. No window and no user browser profile.
const {chromium}=require("playwright-core");
const {pathToFileURL}=require("node:url");
const assert=require('node:assert/strict');
const path=require('node:path');
(async()=>{
 const browser=await chromium.launch({channel:'chrome',headless:true,args:['--disable-gpu']});
 try{
 const page=await browser.newPage({viewport:{width:1300,height:1020}});
 const errors=[];
 page.on('pageerror',e=>errors.push(e.message));
 await page.goto(pathToFileURL(path.resolve('实机照片/R15_凌风/御剑图录.html')).href);
 await page.waitForFunction(()=>document.getElementById('total').textContent.length>0);
 await page.click('#play');
 await page.click('#next');
 const checked=await page.evaluate(()=>{
  if(playing)throw Error('pause');
  if(move()!=='aegis'||$('dir').value!=='0')throw Error('open on real 5 chain');
  seek(47);
  if(!$('status').textContent.includes('真气盾'))throw Error('third strike');
  $('move').value='three';$('dir').value=2;load();
  seek(108);
  if(!$('status').textContent.includes('悬剑 3'))throw Error('three spirits ready');
  if(!$('shots').value.startsWith('holdS'))throw Error('south photo');
  seek(0);
  let n=0;
  for(const name of Object.keys(data.takes)){
   const [action,k,d]=name.split('_');
   $('move').value=action;$('school').selectedIndex=+k;
   load();$('dir').value=d;load();
   if(take!==data.takes[name])throw Error(name);
   for(const r of take){
    const [key,id]=cel(r);
    if(!art[key]||id<0||id>=art[key].height/128*32)throw Error(name+' '+id);
   }
   if(['one','two','three','aegis'].includes(action)){
    const n=action==='aegis'?3:['','one','two','three'].indexOf(action);
    const lit=r=>r.slice(8,11).filter(v=>v[4]&2).length;
    if(!take.every(r=>r[7].length===5)||Math.max(...take.map(lit))!==n)throw Error('invalid blade ownership '+name);
    if(take.at(-1)[13]?.[1]||lit(take.at(-1)))throw Error('not home '+name);
   }
   seek(23);$('cel').click();
   if(!$('art').disabled){$('art').click();paint();$('art').click()}
   n++;
  }
  return n;
 });
 assert.equal(checked,288);
 await page.selectOption('#school',{index:1});
 await page.selectOption('#move','chain');
 await page.selectOption('#dir','0');
 await page.selectOption('#rate','.25');
 await page.evaluate(()=>seek(28));
 await page.waitForFunction(()=>$('photo').naturalWidth===1920);
 await page.screenshot({path:path.join(process.argv[2],'gallery.png')});
 await page.click('#play');await page.waitForFunction(()=>index>29);
 assert.deepEqual(errors,[]);
 console.log('R15 gallery',checked,'takes OK');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
