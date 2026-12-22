/* 只输出看样，不进入引擎。NODE_PATH 指向本机 playwright，node 源/export.cjs。 */
const fs=require('node:fs'),path=require('node:path'),{pathToFileURL}=require('node:url');
const {chromium}=require('playwright');
const out=path.resolve(__dirname,'..');
const url=pathToFileURL(path.join(out,'听鸣蓄势·四向动态.html')).href;

function illustrate(){
  const {surface,scene,portrait,labels,seek}=window.study;
  seek(2000);
  const cream='#f6e8cb',gold='#e1be82',dim='#bac6ba',hair='#47554e';
  const hues=['#91e8d9','#f2cb87','#ff9e97'],names=['青萍','玄岳','残红'],keys=['W','E','S','N'];
  let c,g;
  const fill=(x,y,w,h,color)=>{g.fillStyle=color;g.fillRect(x,y,w,h)};
  const label=(x,y,text,size,color=cream,font='KaiTi',align='left',bold=false)=>{
    g.save();g.font=(bold?'bold ':'')+size+'px "'+font+'", sans-serif';g.textAlign=align;g.textBaseline='middle';g.fillStyle=color;g.fillText(text,x,y);g.restore();
  };
  function start(w,h,title,subtitle){
    c=surface(w,h);g=c.getContext('2d');fill(0,0,w,h,'#0d181b');
    fill(38,28,46,46,'#a74434');g.strokeStyle='#e3bd90';g.strokeRect(41.5,31.5,39,39);
    label(61,52,'槐',33,cream,'KaiTi','center');
    label(106,53,title,44,cream,'KaiTi','left',true);
    label(325,54,'槐 渡 问 剑',22,gold,'SimSun');
    fill(502,51,w-1048,1,'#826e4eaa');
    label(w-39,52,subtitle,20,dim,'Microsoft YaHei UI','right');
  }
  function well(x,y,w,h){
    const wash=g.createRadialGradient(x+w*.52,y+h*.51,h*.10,x+w*.52,y+h*.51,Math.max(w,h)*.64);
    wash.addColorStop(0,'#3b4c4c');wash.addColorStop(1,'#19292c');
    fill(x,y,w,h,wash);g.strokeStyle=hair;g.strokeRect(x+.5,y+.5,w-1,h-1);
  }
  const files={};
  const done=name=>files[name]=c.toDataURL('image/png').split(',')[1];
  start(1840,1196,'听鸣蓄势','独立看样   /   青萍    ·    角色原生像素放大 8 倍');
  for(const [i,key] of keys.entries()){
    const x=38+890*(i%2), y=101+532*(i>>1);
    well(x,y,874,516);
    fill(x+17,y+16,4,23,gold);
    label(x+34,y+29,labels[key],26,cream,'KaiTi','left',true);
    g.save();g.translate(x,y+18);
    portrait(g,874,495,key,0,12,8);g.restore();
  }
  done('01_听鸣蓄势_原生四向');
  start(1936,1186,'四向实剑','独立看样   /   满蓄帧    ·    三种兵器差分');
  for(let j=0;j<3;j++){
    const y=114+j*350;
    for(const [i,key] of keys.entries()){
      const x=38+i*468;
      well(x,y,456,336);
      label(x+16,y+24,names[j],23,hues[j],'KaiTi','left',true);
      label(x+437,y+24,labels[key],17,dim,'Microsoft YaHei UI','right');
      g.save();g.translate(x,y+27);portrait(g,456,291,key,j,12,4);g.restore();
    }
  }
  done('02_三种实剑_四向对照');
  // 同列共用同一时刻和机位。背剑在暗底放大，离背后三列保持石坪原位。
  const beats=[[320,'背剑','未蓄力'],[969,'一刃','396 毫秒起'],[1375,'二刃','806 毫秒起'],[1910,'三刃','1,219 毫秒起']];
  const back=402,w=561,h=417,gap=10;
  start(76+back+3*(w+gap),152+3*h+2*gap+38,'围剑蓄势','独立看样   /   朝北    ·    有盾逐刃点亮');
  for(const [i,[t,title,when]] of beats.entries()){
    const x=i?38+back+gap+(i-1)*(w+gap):38,width=i?w:back;
    fill(x,97,width,55,'#16272a');label(x+19,125,title,28,cream,'KaiTi','left',true);
    label(x+width-19,125,when,18,i?gold:dim,'Microsoft YaHei UI','right');
    for(const [id,ink] of window.study.hues.entries()){
      const y=152+id*(h+gap);
      g.save();g.translate(x,y);
      // 背剑特写给左侧伸出的实剑留出余量。
      g.beginPath();g.rect(0,0,width,h);g.clip();
      scene(g,i?w:back+48,h,'N',id,t,i?{}:{dark:true,zoom:4.2});
      g.restore();
      if(!i){
        label(x+19,y+30,ink.name,31,ink.sky,'KaiTi','left',true);
        label(x+width-19,y+30,ink.stone,20,ink.sky,'SimSun','right');
      }
      g.strokeStyle=hair;g.strokeRect(x+.5,y+.5,width-1,h-1);
    }
  }
  done('03_离背围剑_逐刃点亮');
  return files;
}
(async()=>{
  const b=await chromium.launch({channel:'chrome',headless:true,args:['--no-first-run','--disable-background-networking','--disable-gpu','--mute-audio']});
  try{
    const page=await b.newPage({viewport:{width:1440,height:900}});
    page.on('pageerror',e=>console.error(e));
    await page.goto(url);await page.waitForFunction(()=>window.study,null,{timeout:6000});
    const result=await page.evaluate(illustrate);
    for(const [name,png] of Object.entries(result)){
      const file=path.join(out,name+'.png');fs.writeFileSync(file,Buffer.from(png,'base64'));
      console.log(file);
    }
  }finally{await b.close()}
})().catch(e=>{console.error(e);process.exitCode=1});
