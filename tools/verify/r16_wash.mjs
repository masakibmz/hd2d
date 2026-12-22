// Keep the fibres fixed on the sheet as the vellum absorbs the landscape.
// Bake the spatial filters once, outside the viewer's animation loop.
import {createRequire} from 'node:module';
const sharp=createRequire(import.meta.url)('sharp');
const clamp=x=>Math.min(1,Math.max(0,x));
const smooth=x=>clamp(x)**2*(3-2*clamp(x));
const blend=(x,y,k)=>x+(y-x)*k;
const texture=await sharp('assets/vfx/brush/xuan.png').removeAlpha().raw().toBuffer();
const fibre=(x,y,n=0)=>texture[((y&511)*512+(x&511))*3+n]/255-.5;
const W=2560,H=1080,raw={width:W,height:H,channels:3};
const ramp=[[12,24,25],[23,38,38],[50,66,64],[97,110,100],[160,160,136],[208,199,169],[245,233,203]];
export async function paint(file){
 const image=sharp(file).resize(W,H).removeAlpha();
 const src=await image.clone().raw().toBuffer();
 const blur=await image.clone().blur(14).raw().toBuffer();
 const soft=await image.clone().blur(3).raw().toBuffer();
 const normal=Buffer.alloc(W*H*3),print=Buffer.alloc(W*H*3);
 const mono=(p,i)=>(p[i]*.29+p[i+1]*.61+p[i+2]*.1)/255;
 for(let y=0;y<H;y++)for(let x=0;x<W;x++){
  const i=(y*W+x)*3,u=2*x/W-1,v=2*y/H-1;
  const radius=Math.hypot(u,v*.87);
  const grain=fibre(x,y,1),dry=fibre(x,y,0),cloud=fibre(x>>2,y>>2,0);
  const ink=cloud*.65+dry*.35;
  const field=smooth((radius-.32+ink*.1)/.98);
  const depth=smooth((Math.abs(v+.045)-.14+u*.08)/.68);
  const fade=clamp(depth*.86+field*.64);
  const light=Math.exp(-((u+.18)**2*4+(v+.12)**2*1.8));
  const base=mono(src,i),avg=mono(blur,i),near=mono(soft,i);
  const body=blend(base,near,.39+fade*.51);
  const bleed=blend(body,avg,.11+.75*fade);
  const edge=Math.max(-.13,Math.min(.08,body-avg));
  const broken=Math.max(0,near-base-.017);
  const rawTone=.44+(bleed-.35)*.99+edge*(.81-.6*fade)-broken*.57+light*.225;
  const slope=(v+.13*u+ink*.46+grain*.06);
  const rim=smooth((Math.abs(slope)-.41)*4.5+field*.61);
  const value=clamp(rawTone*(1-.66*rim-.35*field)+.047+ink*(.061+rim*.2)+grain*.035);
  const t=6*value,j=Math.min(5,t|0),frac=t-j;
  for(let q=0;q<3;q++){
   const tone=blend(src[i+q],soft[i+q],depth*.78+field*.18);
   const col=(tone-92)*(1.07-.23*field)+86+(light-.32)*18+grain*7;
   const shadow=[8,19,21][q];
   normal[i+q]=Math.max(0,Math.min(255,blend(col,shadow,field*.55+rim*.16)+[6,1,-5][q]*light));
   const b=blend(ramp[j][q],ramp[j+1][q],frac);
   print[i+q]=Math.max(0,Math.min(255,b+grain*10+dry*5));
  }
 }
 const webp=img=>sharp(img,{raw}).webp({quality:93,smartSubsample:true}).toBuffer();
 return Promise.all([webp(normal),webp(print)]);
}
