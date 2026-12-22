// Independent pose study.  node tools/pose/build.cjs [reference.png]
const fs=require('node:fs'),path=require('node:path'),esbuild=require('esbuild');
const dest=path.resolve(__dirname,'../../制作记录/听鸣蓄势/听鸣蓄势·人偶.html');
const source=name=>fs.readFileSync(path.join(__dirname,name),'utf8');
const modules=[path.resolve(__dirname,'../../build/tingming-pose/node_modules'),...(process.env.NODE_PATH||'').split(path.delimiter)];
const files=['build.cjs','index.html','pose.js','stage.js','check.cjs'];
const resolve=name=>require.resolve(name,{paths:[__dirname,...modules.map(p=>path.dirname(p))]});
async function render(page){
  const browser=await require(resolve('playwright')).chromium.launch({channel:'chrome',headless:true,args:['--disable-background-networking','--mute-audio','--enable-unsafe-swiftshader']});
  try{
    const tab=await browser.newPage({viewport:{width:1440,height:930}});
    tab.on('pageerror',e=>console.error(e));
    await tab.setContent(page);
    await tab.waitForFunction(()=>window.study,null,{timeout:12000});
    return await tab.evaluate(()=>{
      const images={};
      for(const b of document.querySelectorAll('#views button')){
        b.click();study.draw();
        const a=study.renderer.domElement,c=document.createElement('canvas');
        c.width=a.width;c.height=a.height;
        const g=c.getContext('2d');g.fillStyle='#233739';g.fillRect(0,0,c.width,c.height);g.drawImage(a,0,0);
        images[b.textContent]=c.toDataURL('image/webp',.93);
      }
      return images;
    });
  }finally{await browser.close()}
}
async function bundle(){
  const result=await esbuild.build({
    entryPoints:[path.join(__dirname,'stage.js')],bundle:true,write:false,nodePaths:modules,
    target:'es2021',legalComments:'inline',charset:'utf8',minify:false,
    plugins:[{name:'standalone',setup(build){
      // The library's stock stage creates a full-screen WebGL context at import time.
      // Keep the articulated figure and supply only the scene for this offline viewer.
      build.onResolve({filter:/^\.\.\/scene\.js$/},a=>a.importer.includes('mannequin-js')?{path:'scene',namespace:'local'}:undefined);
      build.onLoad({filter:/.*/,namespace:'local'},()=>({contents:"import {Scene} from 'three';export const scene=new Scene()",resolveDir:__dirname}));
    }}]
  });
  const license=name=>fs.readFileSync(path.resolve(path.dirname(resolve(name==='three'?'three':'mannequin-js/src/mannequin.js')),'../LICENSE'),'utf8');
  const ref=process.argv[2]?'data:image/png;base64,'+fs.readFileSync(process.argv[2]).toString('base64'):
    fs.readFileSync(dest,'utf8').match(/class="ref" src="(data:image\/png;base64,[^"]+)"/)[1];
  const credits='Mannequin.js 5.2.3 • Pavel Boytchev • GPL-3.0\nhttps://github.com/boytchev/mannequin.js\n'+license('mannequin-js')+'\nThree.js r180\n'+license('three');
  const insert={APP:result.outputFiles[0].text.replace(/<\/script/gi,'<\\/script'),REF:ref,LICENSE:credits.replaceAll('&','&amp;').replaceAll('<','&lt;'),
    SOURCES:JSON.stringify(Object.fromEntries(files.map(f=>[f,source(f)]))).replaceAll('<','\\u003c')};
  const html=stills=>source('index.html').replace(/@@(APP|REF|LICENSE|SOURCES|STILLS)@@/g,(_,k)=>k==='STILLS'?JSON.stringify(stills):insert[k]);
  const page=html(await render(html({})));
  const tmp=dest+'.'+process.pid+'.tmp';
  try{fs.writeFileSync(tmp,page);fs.renameSync(tmp,dest)}finally{fs.rmSync(tmp,{force:true})}
  console.log(dest,fs.statSync(dest).size);
}
bundle().catch(e=>{console.error(e);process.exitCode=1});
