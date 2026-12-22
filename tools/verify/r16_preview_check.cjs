const {chromium}=require('playwright-core'),path=require('node:path'),assert=require('node:assert/strict');
const {pathToFileURL}=require('node:url');
(async()=>{
 const browser=await chromium.launch({channel:'chrome',headless:true,args:['--disable-gpu','--mute-audio']});
 try{
 const page=await browser.newPage({viewport:{width:1380,height:860}});
 const errors=[];
 page.on('pageerror',e=>{errors.push(String(e));console.error(e)});
 await page.goto(pathToFileURL(path.resolve('实机照片/R16_教学/教学试看.html')).href);
 await page.waitForFunction(()=>!loading);
 // Review the composited lens separately from the six untouched lite stills.
 const folder=path.join(process.env.HDWORK,'proofs');
 require('node:fs').mkdirSync(folder,{recursive:true});
 for(const [tabIndex,form,ms] of [[0,'trio',2920],[1,'parry',2000],[1,'reflect',2410],[0,'blade',202],[2,'trio',2930],[3,'array',800]]){
  await page.evaluate(([sectionIndex,form,ms])=>{
   section(sectionIndex);choose(list[sectionIndex].indexOf(form));
   if(form==='blade')ghost=false;
   run=false;jumpTo(ms);
  },[tabIndex,form,ms]);
  const uri=await page.locator('#scene').evaluate(canvas=>canvas.toDataURL());
  require('node:fs').writeFileSync(path.join(folder,tabIndex+'-'+form+'.png'),Buffer.from(uri.split(',')[1],'base64'));
 }
 // Export a loop from the exact stamp renderer used in the interactive page.
 await page.click('#gestures');
 assert(await page.evaluate(()=>$('gestureDialog').open&&!run));
 const frames=await page.evaluate(()=>{
  const out=[];
  for(let ms=0;ms<period;ms+=40){
   compareSeals(ms);
   out.push($('pairView').toDataURL().split(',')[1])
  }
  return out
 });
 await page.click('#back');
 const sharp=require('sharp');
 const pixels=[];
 for(const png of frames)pixels.push(await sharp(Buffer.from(png,'base64')).ensureAlpha().raw().toBuffer());
 assert.equal(frames.length,65);
 for(const [i,j] of [[5,8],[8,14],[16,33],[42,48]])assert(!pixels[i].equals(pixels[j]));
 const gif=path.join(folder,'press.gif');
 await sharp(Buffer.concat(pixels),{raw:{width:560,height:208*frames.length,pageHeight:208,channels:4}})
  .gif({loop:0,delay:frames.map(()=>40),dither:0,effort:4,keepDuplicateFrames:true}).toFile(gif);
 const meta=await sharp(gif,{animated:true}).metadata();
 assert.equal(meta.pages,65);
 assert.equal(meta.pageHeight,208);
 assert.equal(meta.loop,0);
 const counts=await page.evaluate(()=>{
  section(0);
  const check=(v,name)=>{if(!v)throw Error(name)};
  const total=D.course.length;
  check(total===12&&D.moves.length===13,'coverage');
  for(const [i,form] of D.course.entries()){
   seen.clear();choose(i);
   check(ghost&&take.done>0,'missing lesson '+form);
   for(const f of take.frames){
    for(const p of [f[1],f[2]])check(D.cels[p[0]]&&p.length===4,'cel '+form);
   }
   jumpTo(take.done*.6);
   accept(keys[beats[0].key]);
   check(!ghost&&seen.has(id),'skip '+id);
   accept(keys.review);check(ghost,'review '+id);
   replay(false);manualInput=false;
   // All 12 actions must advance in real milliseconds, including during a cue.
   for(const hz of [8,30,60,144]){
    for(const camera of [false,true]){
     following=camera;resetTime();
     for(let frame=1;t<end&&frame<1000;frame++){
      advance(1000/hz);cameraStep(1000/hz);
      check(Math.abs(t-Math.min(end,frame*1000/hz))<.001,form+' clock '+hz)
     }
     check(t===end,form+' duration')
    }
   }
   following=true;replay(false);manualInput=true;
   for(const b of beats){
    jumpTo(b.to);
    update(10);check(waiting&&beatAt()===b&&lensDelta===10*D.rate,'camera hold '+form);
    accept(keys[b.key],b.verb==='松开');
    check(!waiting&&resolved.has(b),'continue '+form);
   }
   manualInput=false;run=false;jumpTo(take.done+230)
  }
  for(const [form,n] of [['trio',3],['single',1]]){
   const take=D.takes[form],sounds=take.sounds.filter(e=>e[1].includes('_note'));
   check(new Set(take.order.slice(0,n)).size===n,'distinct slots');
   check(sounds.length===(n===3?2:1),'authored note count');
   sounds.forEach(([at],i)=>check(Math.abs(at-take.draw-(n===3?D.notes[i]:D.edges[0])*1000)<18,'note time'));
   D.edges.slice(0,n).forEach((at,i)=>{
    const f=frameAt(take.frames,take.draw+at*1000+26);
    check(f[5]===i+1&&f[3][take.order[i]+1].length===5,'live blade '+i);
   })
  }
  section(1);
  for(const opt of [0,1,2]){
   mode=opt;choose(0);jumpTo(beats[0].from);
   check(hints()===(opt!==2)&&isFull()===(opt===0),'settings');
   check((wash>0)===(opt===0),'desaturation');
   accept(keys.parry);for(let i=0;i<14;i++)update(16);
   check(wash===0,'restore')
  }
  mode=0;section(2);manualInput=true;
  for(const form of ['single','trio']){
   choose(list[2].indexOf(form));replay(false);
   const hold=beats.at(-2),lift=beats.at(-1);
   jumpTo(hold.to);accept(keys.attack_alt);
   update(10);check(beatAt()===lift&&Math.abs(t-hold.to-10)<.001,'normal hold speed');
   const ready=take.draw+D.edges[form==='trio'?2:0]*1000;
   const duration=form==='trio'?1785:396;
   check(Math.abs(ready-hold.to-duration)<1,'hold duration '+form);
   advance(duration-11);check(t<ready&&!waiting,'before final edge');
   advance(1);check(t===ready&&!waiting,'release edge '+form);
   jumpTo(ready-150);accept(keys.attack_alt,true);
   check(t===hold.from,'early lift');
   jumpTo(ready+20);accept(keys.attack_alt,true);
   check(t===lift.to&&resolved.has(lift),'release on closed circle')
  }
  manualInput=false;section(3);
  for(let i=0;i<D.moves.length;i++){choose(i);jumpTo((end+start)/2)}
  run=false;
  return {courses:total,skills:D.moves.length,frames:Object.values(D.takes).reduce((n,k)=>n+k.frames.length,0)}
 });
 await page.click('#keys');await page.locator('#bindings button').nth(3).click();
 await page.keyboard.press('K');await page.click('#close');
 assert.equal(await page.evaluate(()=>keys.parry),'K');
 await page.keyboard.press('ArrowRight');assert.equal(await page.evaluate(()=>row),0);
 await page.locator('nav button').nth(2).click();
 const n=await page.evaluate(async()=>{await Promise.all(Object.values(sounds));return Object.keys(sounds).length});
 assert(n>=30);
 await page.click('#try');await page.waitForFunction(()=>waiting);
 await page.keyboard.press('Space');assert(await page.evaluate(()=>resolved.size===1));
 await page.waitForFunction(()=>waiting&&beatAt()?.key==='art');
 await page.keyboard.press('5');
 await page.waitForFunction(()=>waiting&&beatAt()?.key==='attack_alt');
 await page.keyboard.down('r');
 await page.waitForFunction(()=>t>=releaseAt());
 assert(await page.evaluate(()=>voices.every(v=>v.playbackRate.value===1)));
 await page.keyboard.up('r');
 assert(await page.evaluate(()=>resolved.has(beats.at(-1))&&!waiting));
 await page.click('#compare');assert(await page.evaluate(()=>!hints()));
 await page.click('#compare');await page.click('#camera');assert(await page.evaluate(()=>!following));
 await page.click('summary');
 for(const link of await page.locator('#refs a').evaluateAll(xs=>xs.map(x=>x.href))){
  assert(require('node:fs').existsSync(require('node:url').fileURLToPath(link)))
 }
 for(const [width,height] of [[1280,720],[390,844]]){
  await page.setViewportSize({width,height});
  assert(await page.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+1))
 }
 assert.deepEqual(errors,[]);
 console.log('R16 PREVIEW',counts,n,'sounds, failures=0');
 }finally{await browser.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
