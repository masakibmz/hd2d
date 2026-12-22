const fs=require('node:fs'),assert=require('node:assert/strict'),path=require('node:path'),{pathToFileURL}=require('node:url');
const {chromium}=require('playwright');
const {PNG}=require('pngjs');
const root=path.resolve(__dirname,'../../..');
const read=name=>{
  const {data}=PNG.sync.read(fs.readFileSync(path.join(root,'assets/sprites',name)));
  return new Uint32Array(data.buffer,data.byteOffset,data.length/4);
};
async function native(){
  const {draw}=await import('../../../tools/sprites/paint.mjs');
  const {makeSword}=await import('../../../tools/sprites/armory.mjs');
  const {tingming,directions,sequence,after}=await import('../../../tools/sprites/tingming.mjs');
  const base=read('hero/hero_wuxia.png'),gear=read('armory/sockets.png');
  const layout=JSON.parse(fs.readFileSync(path.join(root,'assets/sprites/hero/layout.json'),'utf8'));
  const colors=new Set([...new Set(base),...new Set(gear)]);
  let original=0;
  for(const [row,name,n] of layout.clips)for(let f=0;f<3;f++)for(let j=0;j<n;j++){
    const {pic}=draw(name,j,f);
    for(let k=0;k<pic.data.length;k++){
      const at=(row*128+(k>>7))*3072+(8*f+j)*128+(k%128);
      if(pic.data[k]!==base[at])throw Error('原画帧差异 '+[name,f,j,k]);
    }
    original++;
  }
  const n=sequence.length+after.length;
  for(const face of directions)for(let id=0;id<3;id++)for(let j=0;j<n;j++){
    const {pic,pose}=tingming(face,j,id);
    for(const p of pic.data)assert(colors.has(p));
    if(j===n-1){
      const ready=draw('ready',0,pose.view,false,makeSword(id)).pic;
      for(let k=0;k<pic.data.length;k++){
        if(pic.data[k]!==ready.data[face==='W'?k^127:k])throw Error('落剑未接上待机 '+[face,id,k]);
      }
    }
  }
  console.log('原主角逐像素比对',original,'新帧调色板一致，四向三剑收式末帧吻合待机');
}
// 在点亮瞬间及稳定后，沿刃面中段取样。避开可泛白的锋尖与剑格。
function bladeColors(){
  const {scene,surface}=window.study,z=4,w=187*z,h=139*z;
  const g=surface(w,h).getContext('2d',{willReadFrequently:true});
  let frames=0,lit=0,dim=0;
  for(const [face,offset] of Object.entries({N:37,E:30,S:22,W:30})){
    for(const dark of [false,true])for(const t of [796,969,1206,1375,1619,2140])for(let id=0;id<3;id++){
      const {blades}=scene(g,w,h,face,id,t,{dark});
      const pixels=g.getImageData(0,0,w,h).data;
      frames++;
      for(const {slot,pos,u,lit:on} of blades){
        const cx=w/2+z*pos.x,cy=h/2+z*(offset+pos.y);
        let peak=0,tinted=0,count=0;
        for(let a=-24;a<=24;a+=2)for(let b=-6;b<=6;b++){
          const x=Math.floor(cx+u.x*a-u.y*b),y=Math.floor(cy+u.y*a+u.x*b);
          const k=4*(y*w+x),r=pixels[k],green=pixels[k+1],blue=pixels[k+2];
          // 青绿、淡金、绯红分别应有明显的红通道低差、蓝通道低差、红通道高差。
          const contrast=[Math.min(green,blue)-r,Math.min(r,green)-blue,r-Math.max(green,blue)][id];
          if(contrast>40)tinted++;
          peak+=Math.max(r,green,blue);count++;
        }
        const where=[face,dark?'暗底':'石坪',t,id,slot].join('/');
        if(on&&tinted/count<.75)throw Error('剑色丢失或过曝 '+where);
        if(on?peak/count<195:peak/count>185)throw Error('点亮与未亮不分明 '+where);
        if(on)lit++;else dim++;
      }
    }
  }
  return {frames,lit,dim};
}
async function verify(){
  await native();
  const b=await chromium.launch({channel:'chrome',headless:true,args:['--disable-gpu','--disable-background-networking','--mute-audio']});
  try{
    const url=pathToFileURL(path.resolve(__dirname,'../听鸣蓄势·四向动态.html')).href;
    const p=await b.newPage({viewport:{width:1440,height:930}});
    p.setDefaultTimeout(6000);
    const errors=[];
    p.on('pageerror',e=>errors.push(e.message));
    p.on('requestfailed',r=>errors.push(r.url()));
    for(const link of (process.argv[2]?[url,process.argv[2]]:[url])){
      await p.goto(link);await p.waitForFunction(()=>window.study&&study.state.t>120);
      await p.keyboard.press('Space');
      assert(await p.evaluate(()=>!study.state.playing));
    }
    const timings=await p.evaluate(()=>{
      const {population}=study;
      let samples=0,changes=0,largest=0,minMargin=Infinity;
      for(let id=0;id<3;id++)for(const face of ['N','E','S','W']){
        const previous=[null,null,null];
        for(let t=0;t<=4040;t++){
          const {blades,lit,ms,cel}=population(face,id,t);
          if(blades.length!==3||new Set(blades.map(q=>q.slot)).size!==3)throw Error('多画或漏画');
          if(lit!==[396,806,1219].filter(n=>ms>=n).length)throw Error('点亮时刻有误');
          samples++;
          for(const q of blades){
            const prev=previous[q.slot];
            if(prev){
              const distance=Math.hypot(q.pos.x-prev.pos.x,q.pos.y-prev.pos.y);
              largest=Math.max(largest,distance);
              if(distance>.62)throw Error('非连续位移 '+[id,face,t,q.slot,distance]);
              if(prev.inFront!==q.inFront){
                const bytes=cel.image.getContext('2d').getImageData(0,0,128,128).data;
                changes++;
                for(let k=0;k<=80;k++){
                  const f=(k/80-.5)*q.length;
                  const X=Math.floor(64+q.pos.x+q.u.x*f),Y=Math.floor(93+q.pos.y+q.u.y*f);
                  for(let m=-1;m<=1;m++)for(let n=-1;n<=1;n++){
                    if(X+m<0||X+m>=128||Y+n<0||Y+n>=128)continue;
                    if(bytes[4*((Y+n)*128+X+m)+3])throw Error('换层时仍在人物轮廓内 '+[id,face,t,q.slot,k]);
                  }
                }
              }
            }
            for(const sign of [-1,1]){
              const x=q.pos.x+sign*q.u.x*q.length*.5, y=q.pos.y+sign*q.u.y*q.length*.5;
              const d=Math.min(93.5-Math.abs(x),69.5-Math.abs(y+({N:37,E:30,S:22,W:30})[face]));
              minMargin=Math.min(minMargin,d);
              if(d<2)throw Error('剑阵出画 '+[id,face,t,q.slot,d]);
            }
            previous[q.slot]=q;
          }
        }
      }
      return {samples,changes,largest,minMargin};
    });
    console.log('剑阵检查',timings);
    const release=await p.evaluate(()=>{
      let frames=0,returned=0;
      for(const face of ['W','E','S','N'])for(let id=0;id<3;id++){
        let prev,wasFlying=[false,false,false];
        const used=new Set();
        for(let t=2549;t<=4040;t++){
          const a=study.population(face,id,t,t,true);
          if(a.lit!==[2645,2812,3235].filter(n=>t<n).length)throw Error('出剑时序');
          if(new Set(a.blades.map(q=>q.slot)).size!==3)throw Error('重剑或漏剑');
          if(t>=2550&&t<3980)used.add(a.index);
          for(const q of a.blades){
            const last=prev?.[q.slot];
            if(last){
              if(Math.hypot(q.pos.x-last.pos.x,q.pos.y-last.pos.y)>1.05)throw Error('剑位跳变');
              if(q.u.x*last.u.x+q.u.y*last.u.y<.9989)throw Error('折返跳角');
            }
            for(const sign of [-1,1]){
              if(Math.abs(q.pos.x+sign*q.u.x*q.length*.5)>93.5||
                Math.abs(q.pos.y+sign*q.u.y*q.length*.5+({N:37,E:30,S:22,W:30})[face])>69.5)throw Error('飞剑出画');
            }
            if(wasFlying[q.slot]&&!q.flying)returned++;
            wasFlying[q.slot]=q.flying;
          }
          prev=a.blades;frames++;
        }
        if(used.size!==26||prev.some(q=>q.travel!==0||q.light))throw Error('收式或回锋未完成');
      }
      return {frames,returned};
    });
    assert.equal(release.returned,36);console.log('三斩回锋',release);
    console.log('石坪与暗底逐刃取色',await p.evaluate(bladeColors));
    for(let i=0;i<3;i++){
      await p.locator('#gear button').nth(i).click();
      for(let j=0;j<4;j++){
        await p.locator('#dirs button').nth(j).click();
        assert(await p.evaluate(([i,j])=>study.state.face===['W','E','S','N'][j]&&study.state.dye===i,[i,j]));
      }
    }
    for(let i=0;i<3;i++){
      await p.locator('#points button').nth(i+2).click();
      assert.equal(await p.locator('#count i.on').count(),i+1);
      await p.click('#prev');assert.equal(await p.locator('#count i.on').count(),i);
      await p.click('#next');assert.equal(await p.locator('#count i.on').count(),i+1);
    }
    await p.click('#mode button:last-child');assert(await p.locator('#count').isHidden());
    await p.click('#mode button:first-child');await p.click('#bg button:last-child');
    await p.keyboard.down('r');await p.waitForFunction(()=>study.state.t>1900);
    await p.keyboard.up('r');assert(await p.evaluate(()=>!study.state.manual&&study.state.playing&&study.state.t>=2550));
    await p.waitForFunction(()=>study.state.t===4040&&!study.state.playing);
    await p.click('#mode button:nth-child(2)');
    await p.keyboard.down('r');await p.waitForFunction(()=>study.state.t>1760);
    await p.keyboard.up('r');assert(await p.evaluate(()=>!study.state.manual&&!study.state.playing));
    const point=await p.locator('#hold').boundingBox();
    await p.mouse.move(point.x+10,point.y+10);await p.mouse.down();
    await p.waitForFunction(()=>study.state.t>=1100);await p.mouse.up();
    assert(await p.evaluate(()=>!study.state.manual&&!study.state.playing));
    await p.locator('#time').fill('2100');await p.locator('#speed button').first().click();
    assert(await p.evaluate(()=>study.state.t===2100&&study.state.speed===.25));
    await p.click('#mode button:first-child');
    await p.click('#sound');await p.waitForFunction(()=>document.querySelector('#sound').getAttribute('aria-pressed')==='true');
    await p.click('#replay');await p.waitForFunction(()=>study.state.t>45);await p.click('#play');
    await p.click('#sound');
    for(const width of [320,375,390,480,530,728,930,1010,1280,1440,1920]){
      await p.setViewportSize({width,height:840});
      assert(await p.evaluate(()=>document.documentElement.scrollWidth<=innerWidth&&['transport','dirs','panel'].every(k=>{
        let e=document.getElementById(k);return e.scrollWidth<=e.clientWidth+1;
      })),width+' width');
    }
    assert.deepEqual(errors,[]);console.log('PASS · 四向与三兵器、按住试蓄、定格、点亮、慢放、拖动、逐帧、适屏');
  }finally{await b.close()}
}
verify().catch(e=>{console.error(e);process.exitCode=1});
