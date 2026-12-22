// Build a standalone file:// preview from the isolated Godot take, no server.
import {createRequire} from 'node:module';
import {join} from 'node:path';
import {readFileSync as read,writeFileSync as write,mkdirSync,copyFileSync} from 'node:fs';
const sharp=createRequire(import.meta.url)('sharp');
import {paint} from './r16_wash.mjs';
const [work,shots,lens=shots]=process.argv.slice(2);
const root='实机照片/R16_教学', dir=join(root,'流畅档');
mkdirSync(dir,{recursive:true});
const data=JSON.parse(read(join(work,'forms.json')));
const raw=async path=>sharp(path).ensureAlpha().raw().toBuffer({resolveWithObject:true});
const uri=(b,type='image/png')=>'data:'+type+';base64,'+b.toString('base64');
const art={},audio={};
const width=2048,height=128*Math.ceil(data.cels.length/16);
const sheet=Buffer.alloc(width*height*4);
const sockets=await raw('assets/sprites/armory/sockets.png');
// Apply the same 16 px sparse lookup as weapon_socket.gdshaderinc.
for(const path of new Set(data.cels.map(x=>x[0]))){
 const {data:src,info}=await raw(path);
 data.cels.forEach(([file,x,y,style],id)=>{
  if(file!==path)return;
  if(x+128>info.width||y+128>info.height)throw Error('Bad cel '+id);
  for(let j=0;j<128;j++)for(let i=0;i<128;i++){
   const u=x+i,v=y+j,out=((128*(id>>4)+j)*width+128*(id%16)+i)*4;
   let pix=src,at=(v*info.width+u)*4;
   if(style>=0){
    const s=sockets.data,w=sockets.info.width;
    const ptr=((v>>4)*w+(u>>4)+style*(info.width>>4))*4;
    if(s[ptr+3]>=128){
     const p=((s[ptr+1]*16+v%16)*w+s[ptr]*16+u%16)*4;
     if(s[p+3]>2){if(s[p+3]<128)continue;at=p;pix=s}
    }
   }
   if(pix[at+3]<128)continue;
   for(let c=0;c<4;c++)sheet[out+c]=pix[at+c];
  }
 });
}
art.sheet=uri(await sharp(sheet,{raw:{width,height,channels:4}}).png().toBuffer());
const refs={blade:'换剑',parry:'卸势',evade:'闪避',reflect:'回送',trio:'三刃',folio:'剑谱'};
for(const id of ['ridge','cliff']){
 const file=join(lens,'lens-'+id+'-'+(id==='ridge'?1:0)+'.png');
 const [color,ink]=await paint(file);
 art['plate-'+id]=uri(color,'image/webp');
 art['ink-'+id]=uri(ink,'image/webp');
}
for(const id of Object.keys(refs)){
 const path=join(shots,id+'.png');
 const m=await sharp(path).metadata();
 if(m.width!==1280||m.height!==540)throw Error('Expected lite plate');
 art[id]=uri(await sharp(path).webp({quality:95,smartSubsample:true}).toBuffer(),'image/webp');
 if(refs[id])copyFileSync(path,join(dir,refs[id]+'.png'));
}
for(const [id,path] of Object.entries({chop:'ui/lacquer/chop',rouge:'ui/lacquer/vermillion',silk:'ui/lacquer/silk',
 spark:'vfx/pixelfx/hit-spark',bind:'vfx/pixelfx/parry',steel:'sprites/r15/steel',spirits:'sprites/tingming/lingjian'}))
 art[id]=uri(read('assets/'+path+'.png'));
for(const take of Object.values(data.takes))for(const [,id] of take.sounds){
 if(!audio[id])audio[id]=uri(read('assets/audio/'+(id.includes('/')?id:'sfx/'+id+'_01')+'.wav'),'audio/wav');
}
const face='MaShanZheng';
const font=uri(read('assets/fonts/'+face+'-Regular.ttf'),'font/ttf');
const license=read('assets/fonts/'+face+'-OFL.txt','utf8')+'\n'+read('assets/vfx/pixelfx/LICENSE.txt','utf8');
const page=read('tools/verify/r16_preview.html','utf8')
 .replace('BRUSH_URI',()=>font).replace('/*DATA*/null',()=>JSON.stringify({...data,art,audio,license}));
write(join(root,'教学试看.html'),page);
console.log('R16',Object.keys(data.takes).length,'takes,',data.cels.length,'cels,',Object.keys(audio).length,'sounds,',page.length,'chars');
