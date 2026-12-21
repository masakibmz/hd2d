/* 从页面同一绘制源输出透明剑身和看样图。 */
const {chromium}=require('playwright');
const fs=require('node:fs'),path=require('node:path'),{pathToFileURL}=require('node:url');
const root=path.resolve(__dirname,'..'),out=path.join(root,'剑身');
async function capture(){
  const b=await chromium.launch({channel:'chrome',headless:true,args:['--disable-gpu','--mute-audio','--disable-background-networking','--no-first-run']});
  try{
    const p=await b.newPage();
    await p.goto(pathToFileURL(path.join(root,'背剑看样.html')).href);
    await p.waitForFunction(()=>window.loaded);
    const files=await p.evaluate(()=>{
      jump(0);
      const files={};
      const save=(name,c)=>files[name]=c.toDataURL('image/png').split(',')[1];
      // 透明母版三个剑位都验一次。残红的脊线随刃身弯曲，逐列量取实际覆盖率。
      for(let i=0;i<3;i++)for(let on of [false,true])for(let slot=0;slot<3;slot++){
        const c=Steel.sheet(i,on,slot);
        const pixels=c.getContext('2d').getImageData(0,0,c.width,c.height).data;
        const tail=[];
        let mist=0,core=0;
        for(let x=0;x<c.width;x++){
          let coverage=0,peak=0;
          for(let y=0;y<c.height;y++){
            const a=pixels[4*(x+y*c.width)+3];
            if(!a)continue;
            if(!x||!y||x===c.width-1||y===c.height-1)throw Error('母版触边');
            if(a>72)coverage++;
            peak=Math.max(peak,a);
            if(x>450&&x<1100&&a>=75&&a<175)mist++;
          }
          if(x>450&&x<1100&&peak>192)core++;
          if([1160,1220,1300,1380,1420].includes(x))tail.push(coverage);
        }
        if(tail.some((v,j)=>j>0&&v>=tail[j-1]))throw Error('末段应连续收锋 '+[i,slot,tail]);
        if(core<610||mist<18500)throw Error('中脊或刃面覆盖率异常 '+[i,slot,core,mist]);
        if(slot===0)save(Steel.hues[i].name+'_'+(on?'点亮':'收拢'),c);
      }
      const w=1920,h=1330,c=surface(w,h),g=c.getContext('2d');
      const cream='#f2e4bf',gold='#ccae7f',jade='#91daca',dim='#b0c1ba',hair='#3b4b47';
      const type=(x,y,txt,size,color=cream,font='KaiTi',align='left',bold=false)=>{
        g.save();g.textAlign=align;g.textBaseline='middle';g.fillStyle=color;
        g.font=(bold?'bold ':'')+size+'px "'+font+'",sans-serif';g.fillText(txt,x,y);g.restore();
      };
      const fill=(x,y,w,h,col)=>{g.fillStyle=col;g.fillRect(x,y,w,h)};
      function rule(x1,y,x2,col){fill(x1,y,x2-x1,1,col)}
      function shotBox(x,y,bw,bh,s,t,dye,dark=false){
        g.save();g.translate(x,y);
        render(g,bw,bh,s,t,dye,{dark});
        g.strokeStyle=hair;g.lineWidth=1;g.strokeRect(.5,.5,bw-1,bh-1);g.restore();
      }
      fill(0,0,w,h,'#0d171a');oval(g,vec(155,76),1054,845,'#18312fab');
      fill(40,28,46,46,'#a74434');g.strokeStyle='#e9bf92';g.strokeRect(43.5,31.5,39,39);
      type(63,52,'槐',34,cream,'KaiTi','center');
      type(108,53,'背剑图录',48,cream,'KaiTi','left',true);
      type(338,54,'槐 渡 问 剑',22,gold,'SimSun');
      rule(510,51,1616,'#826e4eaa');shape(g,[vec(499,51),vec(505,46),vec(511,51),vec(505,56)],gold);
      type(1880,52,'独 立 预 览  ·  叁',23,dim,'SimSun','right');
      const cases=[[0,304,'北行','背面  ·  ±28°'],[4,455,'南行','正面  ·  ±28°'],[2,455,'右行','侧面  ·  后倾 12°'],[0,4126,'满蓄','背面  ·  ±38°']];
      for(const [i,[face,t,title,sub]] of cases.entries()){
        const x=40+464*i;
        fill(x,99,448,55,'#142529');
        type(x+18,127,title,28,cream,'KaiTi','left',true);
        type(x+429,127,sub,18,i===3?jade:dim,'Microsoft YaHei UI','right');
        shotBox(x,154,448,452,shot('walk',face),t,0,i%2===1);
      }
      const tags=['柳叶长锋','卷云宽刃','燕尾曲刃'];
      const columns=[[56,'剑式'],[222,'常态 · 剑身放大'],[1264,'点亮'],[1717,'背面 · 约 1×']];
      for(const [x,title] of columns)type(x,650,title,18,dim,'Microsoft YaHei UI');
      const phases=[.31,.72,.46];
      for(let i=0;i<3;i++){
        const y=678+i*208, a=Steel.hues[i];
        fill(40,y,1840,201,'#101e21');
        rule(40,y,1880,hair);
        g.save();g.translate(40,y);g.beginPath();g.rect(0,0,1840,201);g.clip();
        oval(g,vec(347,90),800,240,a.tone+'0c');
        oval(g,vec(1736,118),141,117,a.tone+'10');
        g.restore();
        type(58,y+74,a.name,36,a.sky,'KaiTi','left',true);
        type(59,y+122,tags[i],21,dim,'SimSun');
        g.save();g.translate(431,y+101);g.scale(2.72,2.72);
        Steel.draw(g,i,0,phases[i],0);g.restore();
        fill(1241,y+33,1,135,hair);fill(1662,y+33,1,135,hair);
        g.save();g.translate(1340,y+101);g.scale(1.04,1.04);
        Steel.draw(g,i,1,(phases[i]+.23)%1,0);g.restore();
        const s=shot('walk',0),t=4140;
        const {list,p}=frame(s,t,i);
        g.save();g.translate(1765,y+164);g.scale(gameScale,gameScale);
        foot(g,p.at);carry(g,s,p,t,i,list);g.restore();
      }
      rule(40,1295,1880,hair);
      save('背剑看样',c);
      return files;
    });
    fs.mkdirSync(out,{recursive:true});
    for(const [name,bytes] of Object.entries(files)){
      const file=path.join(name==='背剑看样'?root:out,name+'.png');
      fs.writeFileSync(file,Buffer.from(bytes,'base64'));console.log(name,fs.statSync(file).size);
    }
  }finally{await b.close()}
}
capture().catch(e=>{console.error(e);process.exitCode=1});
