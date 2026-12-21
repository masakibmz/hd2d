/* 只测离线 HTML。无头 Chrome，每次测试使用独立进程和用户目录。 */
const {chromium}=require('playwright');
const {pathToFileURL}=require('node:url');
const fs=require('node:fs'),path=require('node:path'),assert=require('node:assert/strict');
const file=pathToFileURL(path.join(__dirname,'..','背剑看样.html')).href;
async function test(){
  const work=fs.mkdtempSync(path.join(require('node:os').tmpdir(),'huaidu-check-'));
  process.env.APPDATA=path.join(work,'profile');
  process.env.HDWORK=work;process.env.HDSHOTS=path.join(work,'shots');
  for(const dir of [process.env.APPDATA,process.env.HDSHOTS])fs.mkdirSync(dir,{recursive:true});
  const browser=await chromium.launch({channel:'chrome',headless:true,args:['--disable-background-networking','--disable-gpu','--mute-audio','--no-first-run']});
  try{
    const p=await browser.newPage({viewport:{width:1440,height:900}});
    p.setDefaultTimeout(6000);
    const errors=[];
    p.on('pageerror',e=>errors.push(e.message));
    p.on('console',m=>{if(m.type()==='error')errors.push(m.text())});
    p.on('request',r=>{if(/^https?:/i.test(r.url()))errors.push(r.url())});
    await p.goto(file);await p.waitForFunction(()=>window.loaded);
    await p.waitForFunction(()=>model.t>100);
    await p.keyboard.press('Space');
    assert(await p.evaluate(()=>model.face===0&&model.mode==='walk'&&!model.playing));
    const frames=await p.evaluate(()=>{
      function ok(test,name){if(!test)throw Error(name)}
      const c=surface(648,314),ctx=c.getContext('2d');
      let count=0,renders=0,paths=0;
      for(let d=0;d<3;d++){
        for(let f=0;f<8;f++){
          for(const m of ['walk','turn','echo','near','pass']){
            const s=shot(m==='near'?'echo':m,f,m==='near');
            plan(s,d);
            let empty=false;
            let times=Array.from({length:Math.floor(s.duration*.06)+1},(_,i)=>i*1000/60);
            times.push(s.duration);
            if(m==='walk'){
              for(let i=0;i<3;i++){
                const a=pullAt+E[i];
                ok(!frame(s,a-.01,d).list[i].lit&&frame(s,a,d).list[i].lit,'点亮');
              }
            }
            for(const h of s.tracks){
              const {i,leave,hit,bend,dock}=h;
              ok(leave<hit&&hit<bend&&bend<dock,'飞行次序');
              ok(s.pass?hit-passAt===[345,485,662][i]:leave-castAt===[95,262,685][i],'拍点');
              ok(mag(sub(jet(s,h,leave,d),h.root.tip))<1e-5,'离背起点');
              ok(mag(sub(jet(s,h,hit,d),h.target))<1e-5,'命中落点');
              const home=socket(s,actor(s,dock,d),dock,i).anchor;
              ok(mag(sub(jet(s,h,dock,d),home))<1e-5,'未到当帧剑格');
              ok(s.pass?h.back==null:h.back>bend&&h.back<dock,'回击');
              ok(!outside(h,leave-.01)&&outside(h,leave)&&outside(h,dock-.01)&&!outside(h,dock),'在外区间');
              times.push(leave-.01,leave,hit,bend,dock-.01,dock);
              paths++;
            }
            if(m==='near')ok(s.tracks[0].dock<s.tracks[2].leave,'近处应先归位');
            for(const t of times){
              const {list,p,count:n}=frame(s,t,d);
              const flying=s.tracks.filter(h=>outside(h,t));
              ok(n+flying.length===3&&new Set([...list,...flying].map(q=>q.i)).size===3,'重影或缺刃');
              if(n===0)empty=true;
              if(n===3){
                const [mid,l,r]=list;
                ok(abs(l.anchor.x+r.anchor.x-2*mid.anchor.x)<1e-7,'左右偏心');
                ok(abs(l.anchor.y-r.anchor.y)<5,'两翼高度差过大');
                ok(mid.extent>l.extent&&l.extent>r.extent,'剑长没有错落');
                ok(abs((mid.extent+l.extent+r.extent)/3-(54.5+1.15*p.fan)*.85)<1e-6,'长度');
                ok(mid.tip.y<l.tip.y&&mid.tip.y<r.tip.y,'中锋未抬高');
                ok(mid.phase!==l.phase&&l.phase!==r.phase,'气丝同步');
                if(m==='walk'&&(f===0||f===4)){
                  const spine=mix(p.hip,p.neck,.57);
                  ok(abs(mid.anchor.x-spine.x)<1e-7,'偏离脊背');
                }
              }
              for(const q of list){
                ok(q.tip.y<q.anchor.y&&q.anchor.y<q.butt.y,'剑尖方向错误');
                const a=Math.atan2(q.line.x,-q.line.y)*180/Math.PI;
                const tilt=-12*sin(p.trail*rad)**3;
                if(q.i===0)ok(abs(a-tilt)<1e-7,'中剑俯仰错误');
                if(q.i===1)ok(a<tilt,'左翼朝向错误');
                if(q.i===2)ok(a>tilt,'右翼朝向错误');
                if(p.face===0)ok(q.depth===0,'正面穿胸');
                if(p.face===2)ok(q.depth===1,'背面遮挡');
                if(p.face===1&&q.depth)ok((p.neck.x-q.anchor.x)*p.flip>8,'侧向穿胸');
                if(m==='walk'&&f%2===0){
                  const side=f===2||f===6;
                  const target=side?13+6*p.fan:28+10*p.fan;
                  const center=f===2?-12:f===6?12:0;
                  ok(abs(a-center-[0,-1,1][q.i]*target)<1e-7,'朝向与翼角错误');
                  if(side)ok((q.anchor.x-p.neck.x)*p.flip<0,'侧面剑柄跑前');
                }
              }
              const points=[p.hand,p.tip,p.pos,add(p.neck,vec(0,-22)),...list.flatMap(q=>[q.butt,q.tip]),...flying.map(h=>jet(s,h,t,d))];
              for(const [w,h] of [[870,420],[320,306],[960,317]]){
                const [x,y,z]=camera(s,w,h,false,t);
                for(const pt of points)ok(pt.x*z+x>=0&&pt.x*z+x<=w&&pt.y*z+y>=0&&pt.y*z+y<=h,'出界 '+[m,t,f,d,w]);
              }
              count++;
            }
            if(m==='pass'||m==='echo')ok(empty,'应有三锋在外');
            for(const t of [...s.note.map(n=>n[0]),...s.tracks.flatMap(h=>[h.leave,h.hit,h.bend,h.dock])]){
              render(ctx,c.width,c.height,s,t,d,{dark:!!(renders%2)});renders++;
            }
          }
        }
      }
      return {count,renders,paths};
    });
    console.log('动画',frames);
    for(const mode of ['walk','turn','echo','pass']){
      await p.click('[data-mode="'+mode+'"]');await p.click('#beats button:nth-child(2)');
      await p.click('#speed button:first-child');
      await p.click('#light button:nth-child(2)');await p.click('#size button:nth-child(2)');
      assert(await p.evaluate(()=>!model.playing&&model.speed===.25&&model.dark&&model.actual));
      const before=await p.evaluate(()=>model.t);
      await p.click('#next');
      assert(Math.abs((await p.evaluate(()=>model.t))-before-1000/60)<.001);
      await p.keyboard.press('ArrowLeft');
      assert(Math.abs((await p.evaluate(()=>model.t))-before)<.001);
      for(let i=0;i<3;i++){
        await p.locator('.blade').nth(i).click();
        assert.equal(await p.evaluate(()=>model.dye),i);
      }
      await p.click('#size button:first-child');await p.click('#light button:first-child');
      if(mode==='turn')for(let f=0;f<8;f++){
        await p.locator('.dir').nth(f).click();assert.equal(await p.evaluate(()=>seq.facing),f);
      }
      if(mode==='echo'){
        await p.click('#distance button:nth-child(2)');
        assert(await p.evaluate(()=>seq.near&&seq.tracks[0].dock<seq.tracks[2].leave));
        await p.click('#distance button:first-child');
      }
      if(['echo','pass'].includes(mode)){
        for(let i=0;i<3;i++){
          const line=p.locator('.track').nth(i);
          await line.locator('button[data-time]').first().click();
          assert(await p.evaluate(i=>model.focus===i&&model.t===seq.tracks[i].leave&&!model.playing,i));
          await line.locator('button[data-time]').last().click();
          assert(await p.evaluate(i=>model.t===seq.tracks[i].dock,i));
        }
      }
      await p.click('#zoom');await p.click('#choose button:first-child');await p.keyboard.press('Escape');
      assert(await p.evaluate(()=>model.dye===0&&!$('detail').open));
    }
    await p.click('#loop');await p.click('#speed button:last-child');
    await p.evaluate(()=>jump(seq.duration-5,true));await p.waitForFunction(()=>!model.playing);
    assert(await p.evaluate(()=>!model.loop&&model.t===seq.duration));
    await p.click('#loop');await p.evaluate(()=>jump(seq.duration-12,true));
    await p.waitForFunction(()=>model.playing&&model.t<500);
    await p.keyboard.press('3');await p.keyboard.press('Space');
    await p.locator('#time').fill('1570');
    assert(await p.evaluate(()=>model.t===1570&&!model.playing));
    for(const width of [320,390,490,500,660,768,960,971,1080,1280,1440,1920]){
      await p.setViewportSize({width,height:820});
      await p.evaluate(()=>{paintPlayer()});
      assert(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth&&$('controls').scrollWidth<=$('controls').clientWidth+1),width+' 页面溢出');
    }
    assert.deepEqual(errors,[]);console.log('PASS · 交互、朝向、往返和离线加载');
  }finally{await browser.close()}
}
test().catch(err=>{console.error(err);process.exitCode=1});
