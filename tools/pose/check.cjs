const {chromium}=require('playwright'),assert=require('node:assert/strict');
const fs=require('node:fs'),path=require('node:path'),{pathToFileURL}=require('node:url');
const file=path.resolve(__dirname,'../../制作记录/听鸣蓄势/听鸣蓄势·人偶.html');
const shots=process.env.HDSHOTS;
if(!shots)throw Error('Set an isolated HDSHOTS before running.');
async function verify(){
  const b=await chromium.launch({channel:'chrome',headless:true,args:['--mute-audio','--disable-background-networking','--enable-unsafe-swiftshader']});
  try{
    const p=await b.newPage({viewport:{width:1440,height:930}}),errors=[];
    p.on('pageerror',e=>errors.push(e.message));p.on('request',r=>{if(/^https?:/.test(r.url()))errors.push(r.url())});
    p.setDefaultTimeout(7500);await p.goto(pathToFileURL(file).href);await p.waitForFunction(()=>window.study);
    const data=await p.evaluate(()=>{
      const {m,blade,config,marks,populate,setView,draw,renderer}=study,start={...config};
      const d=(j,k)=>j.getWorldPosition(m.position.clone()).distanceTo(k.getWorldPosition(m.position.clone()));
      const controls=[...document.querySelectorAll('aside input[type=range]')];
      let poses=0;
      function check(){
        const a=marks();
        if(!Object.values(a).every(v=>v.toArray().every(Number.isFinite)))throw Error('invalid vertex');
        for(const key of ['l','r']){
          const arm=m[key+'_arm'],elbow=m[key+'_elbow'],wrist=m[key+'_wrist'];
          if(Math.abs(d(arm,elbow)-11)>1e-5||Math.abs(d(elbow,wrist)-11)>1e-5)throw Error('arm length');
          const palm=wrist.imageWrapper.localToWorld(m.position.clone().set(-.68,1.85,0));
          const handle=blade.worldToLocal(palm);
          if(Math.hypot(handle.y,handle.z)>1e-4||Math.abs(handle.x-(key==='r'?0:-config.gap/10))>1e-4)throw Error('手掌离柄 '+key+' '+JSON.stringify(config));
          for(let i=1;i<5;i++)if(m[key+'_finger_'+i].mid.bend<65)throw Error('手指未合拢');
          const foot=m[key+'_ankle'].image,vertices=foot.geometry.attributes.position;
          let minY=Infinity;
          const point=m.position.clone();
          for(let i=0;i<vertices.count;i++)minY=Math.min(minY,point.fromBufferAttribute(vertices,i).applyMatrix4(foot.matrixWorld).y);
          if(Math.abs(minY)>1e-5)throw Error('foot height');
        }
        poses++;
      }
      check();
      for(const s of controls)for(const val of [s.min,s.max]){populate({...start,[s.id]:Number(val)});check()}
      for(let i=0;i<2**controls.length;i++){
        populate(Object.fromEntries(controls.map((s,j)=>[s.id,Number((i>>j)&1?s.max:s.min)])));check();
      }
      populate(start);
      const a=marks();
      if(a.head.z>=-4||a.left.y<=a.right.y+8||a.left.y<=a.grip.y||a.right.y>=a.grip.y||a.tip.y>=a.grip.y)throw Error('elbow or lean');
      const frames=[];
      for(const k of ['rear','front','left','right','top','hands','match']){
        setView(k);draw();
        if(renderer.info.render.triangles<1000)throw Error('no render');
        frames.push(renderer.domElement.toDataURL('image/webp',.75).length);
      }
      return {poses,frames};
    });
    console.log('双手握柄、脚底接地、滑块端点与组合 / 七个视角',data);
    await p.click('.ref');assert.equal(await p.locator('#refLayer').evaluate(x=>x.style.opacity),'0.5');
    await p.locator('#mix').fill('85');await p.locator('#space').screenshot({path:path.join(shots,'overlay.png')});
    await p.click('[data-name=left]');assert(await p.locator('#refLayer').isHidden());
    await p.click('#blade');assert.equal(await p.evaluate(()=>study.blade.visible),false);
    await p.locator('#lean').fill('40');await p.click('#poseText');
    const posture=JSON.parse(await p.locator('#text').inputValue());assert.equal(posture.version,7);assert.equal(posture.data.length,26);
    await p.keyboard.press('Escape');
    const dl=p.waitForEvent('download');await p.click('#keep');
    const saved=path.join(shots,'test-pose.json');await (await dl).saveAs(saved);await p.click('#reset');
    await p.locator('#file').setInputFiles(saved);await p.waitForFunction(()=>study.config.lean===40&&!study.blade.visible);
    await p.click('#reset');const img=p.waitForEvent('download');await p.click('#save');
    assert(fs.statSync(await (await img).path()).size>10000);
    for(const width of [390,768,900,1280,1440]){
      await p.setViewportSize({width,height:930});
      assert(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth+2),String(width));
    }
    await p.click('[data-name=match]');await p.locator('#mix').fill('0');
    await p.screenshot({path:path.join(shots,'pose-screen.png')});
    const board=await p.evaluate(()=>{
      const c=document.createElement('canvas');c.width=1560;c.height=858;
      const g=c.getContext('2d');g.fillStyle='#101f22';g.fillRect(0,0,c.width,c.height);
      const ref=document.querySelector('.ref');
      for(const [i,key] of ['reference','match','left','hands'].entries()){
        const x=16+(i%2)*770,y=12+Math.floor(i/2)*420;
        g.fillStyle='#efddbb';g.font='bold 23px KaiTi';g.fillText(['原图','同向对照','转身架剑','右手近剑格　左手握柄尾'][i],x+8,y+25);
        const w=758,h=358;
        g.fillStyle='#273c3e';g.fillRect(x,y+36,w,h);
        if(key==='reference'){g.drawImage(ref,x,y+36,w,h);continue}
        const cam=study.camera;
        cam.aspect=w/h;cam.updateProjectionMatrix();study.setView(key);
        study.renderer.setSize(w*2,h*2,false);study.draw();
        g.drawImage(study.renderer.domElement,x,y+36,w,h);
      }
      return c.toDataURL().split(',')[1];
    });
    fs.writeFileSync(path.join(shots,'pose-views.png'),Buffer.from(board,'base64'));
    await p.addInitScript(()=>{const ctx=HTMLCanvasElement.prototype.getContext;HTMLCanvasElement.prototype.getContext=function(k,...args){return k==='webgl2'?null:ctx.call(this,k,...args)}});
    await p.reload();await p.click('#views button:last-child');
    await p.waitForFunction(()=>document.querySelector('#still')?.naturalWidth>0);
    assert.equal(await p.locator('#views button').count(),7);
    assert.deepEqual(errors,[]);console.log('PASS · 叠图、藏剑、复制数据、保存图片、回读、适屏、无 WebGL 静帧');
  }finally{await b.close()}
}
verify().catch(e=>{console.error(e);process.exitCode=1});
