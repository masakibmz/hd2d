// Compare two HD_DEPARTURE captures from the same hidden game lens.
import {createRequire} from 'node:module';
import {join} from 'node:path';
import {writeFileSync} from 'node:fs';
const sharp=createRequire(import.meta.url)('sharp');
const images=[];
for(const path of process.argv.slice(2,4)){
 const tiles=[];
 for(let i=0;i<33;i++){
  const file=join(path,'draw'+String(i).padStart(2,'0')+'.png');
  const input=await sharp(file).extract({left:780,top:164,width:360,height:324}).png().toBuffer();
  tiles.push({input,left:(i%6)*360,top:Math.floor(i/6)*324});
 }
 const sheet=await sharp({create:{width:2160,height:1944,channels:3,background:'black'}}).composite(tiles).webp({quality:92}).toBuffer();
 images.push('data:image/webp;base64,'+sheet.toString('base64'));
}
if(images.length!==2)throw Error('Specify both HDSHOTS paths');
writeFileSync('实机照片/R15_凌风/离背对照.html',`<!doctype html><html lang="zh-CN"><meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1">
<title>凌风 · 残红离背</title>
<style>body{background:#10191b;color:#eae2cc;max-width:1120px;margin:5vh auto;padding:0 3vw;font:16px/1.6 "Microsoft YaHei",sans-serif}
h1{font:normal 30px KaiTi,serif}section{display:flex;gap:12px}figure{width:50%;margin:0}canvas{width:100%;image-rendering:pixelated}
figcaption{color:#dfc08b;text-align:center;padding-bottom:8px}nav{display:flex;gap:8px;flex-wrap:wrap;align-items:center}input{flex:1;accent-color:#cfab72}
button,select{background:#1e3130;color:inherit;font:inherit;padding:6px 12px;border:1px solid #54615a;border-radius:3px}
p{color:#a1b9b3}a{color:#dfc08b}</style>
<h1>槐渡问剑　·　残红离背</h1>
<p>观察左肩的灵剑。按住普攻后 150 至 683 毫秒，同一剑位、同一镜头的实机裁切。</p>
<section><figure><figcaption>改前</figcaption><canvas width="360" height="324"></canvas></figure>
<figure><figcaption>改后</figcaption><canvas width="360" height="324"></canvas></figure></section>
<nav><button id="play">暂停</button><button id="prev">上帧</button><button id="next">下帧</button>
<input type="range" min="0" max="32" value="0" aria-label="当前帧"><span></span>
<select aria-label="速度"><option value="1">原速</option><option value=".5">半速</option><option selected value=".25">四分之一速</option></select></nav>
<p>空格播放或暂停，左右键逐帧。原速每秒 60 个战斗采样。　<a href="御剑图录.html">完整图录</a></p>
<script>
const images=${JSON.stringify(images)}.map(src=>{const im=new Image();im.src=src;return im});
const panes=Array.from(document.querySelectorAll('canvas')),slider=document.querySelector('input'),speed=document.querySelector('select');
let pos=0,last=0,running=true;
function paint(){
 const frame=Math.floor(pos);
 panes.forEach((c,i)=>c.getContext('2d').drawImage(images[i],frame%6*360,Math.floor(frame/6)*324,360,324,0,0,360,324));
 document.querySelector('span').textContent=Math.round(150+frame*1000/60)+' ms';slider.value=frame
}
function play(v){running=v;document.querySelector('#play').textContent=v?'暂停':'播放'}
function step(n){play(false);pos=(Math.floor(pos)+n+33)%33;paint()}
function tick(t){if(last&&running){pos=(pos+Math.min(100,t-last)*.06*Number(speed.value))%33;paint()}last=t;requestAnimationFrame(tick)}
document.querySelector('#play').onclick=()=>play(!running);
document.querySelector('#prev').onclick=()=>step(-1);document.querySelector('#next').onclick=()=>step(1);
slider.oninput=()=>{pos=Number(slider.value);step(0)};
window.onkeydown=e=>{if([' ','ArrowLeft','ArrowRight'].includes(e.key)){e.preventDefault();if(e.key===' ')play(!running);else step(e.key==='ArrowLeft'?-1:1)}};
Promise.all(images.map(i=>i.decode())).then(()=>{paint();requestAnimationFrame(tick)})
</script></html>`);
