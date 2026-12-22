// node tools/verify/r14_gallery.cjs <quality HDSHOTS> <lite HDSHOTS>
const {readFileSync,writeFileSync,mkdirSync}=require('node:fs');
const {resolve,join}=require('node:path');
const sharp=require('sharp');
const dirs=process.argv.slice(2);
if(dirs.length!==2)throw Error('Pass both capture directories');
const out=resolve(__dirname,'../../实机照片/R14_听鸣');
mkdirSync(out,{recursive:true});
const stages=['背剑','起势','一刃','二刃','满蓄'];
function hold(d){return ['rest','draw','one','two','full'].map((id,i)=>[id+'_'+d,stages[i]])}
const groups={
  '朝右蓄势':hold('E'),'朝左蓄势':hold('W'),
  '剑色':[['color0','青萍'],['color1','玄岳'],['color2','残红']],
  '八向满蓄':['N','NE','E','SE','S','SW','W','NW'].map((d,j)=>['full_'+d,['北','东北','东','东南','南','西南','西','西北'][j]]),
  '背剑':[['rest_N','北'],['rest_E','东'],['rest_S','南'],['rest_W','西']],
  '出剑回锋':[['full_E','满蓄'],...Array.from({length:13},(_,i)=>['cut'+String(i).padStart(2,'0'),String(i+1).padStart(2,'0')]),['back','归背']],
  '练习场':[['game','常规视角'],['target','听鸣出剑'],['chase','踏浪追斩'],['return','踏浪回锋']]
};
async function run(){
  const images=[];
  for(const dir of dirs){
    const layer={};
    for(const [key] of Object.values(groups).flat()){
      if(layer[key])continue;
      const file=join(dir,key+'.png');
      const webp=await sharp(file).webp({quality:91,effort:3,smartSubsample:true}).toBuffer();
      layer[key]='data:image/webp;base64,'+webp.toString('base64');
    }
    if(Object.keys(layer).length!==39)throw Error('Incomplete gallery');
    images.push(layer);
  }
  const page=readFileSync(join(__dirname,'r14_gallery.html'),'utf8')
    .replace('/*SHOTS*/',()=>JSON.stringify({groups,images}));
  writeFileSync(join(out,'听鸣实机.html'),page);
  const shots=['full_W','full_E','full_S','full_N'];
  const panels=[];
  for(const [i,k] of shots.entries()){
    const input=await sharp(join(dirs[0],k+'.png')).extract({left:480,top:0,width:960,height:810}).toBuffer();
    panels.push({input,left:966*(i%2),top:816*(i>>1)});
  }
  await sharp({create:{width:1926,height:1626,channels:3,background:'#152627'}}).composite(panels).png().toFile(join(out,'四向满蓄.png'));
  console.log('R14 · 78 frames',out);
}
run().catch(e=>{console.error(e);process.exitCode=1});
