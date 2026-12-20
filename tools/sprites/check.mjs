import {Sheet} from "./raster.mjs";
import {crc32} from "node:zlib";
import {draw,SOLE} from "./paint.mjs";
import {clips,faces} from "./poses.mjs";
import {join} from "node:path";

const rows=process.argv.slice(2);
const folder=process.env.HDWORK||".";
function bounds(pic){
  let box=[128,128,0,0],n=0;
  pic.data.forEach((p,k)=>{if(p){
    n++;const x=k%128,y=k>>7;
    box=[Math.min(x,box[0]),Math.min(y,box[1]),Math.max(x,box[2]),Math.max(y,box[3])];
  }});
  return [box,n];
}
if(rows.length){
  const w=128,h=80;
  const previews=rows.map(v=>v.split(":"));
  const columns=Math.max(...previews.map(([k,j])=>j!==undefined&&j!==""?1:clips.find(([c])=>c===k)[1]));
  const scale=Math.min(5,Math.floor(1900/(columns*w)),Math.floor(1800/(h*rows.length)))||1;
  const pic=new Sheet(columns*w*scale,h*scale*previews.length,0,0,"a8a498");
  previews.forEach(([k,j,f,r],y)=>{
    const count=j!==undefined&&j!==""?1:clips.find(([c])=>c===k)[1];
    for(let x=0;x<count;x++){
      const cel=draw(k,count===1?Number(j):x,Number(f??1),r==="r");
      const left=x*w*scale,top=y*h*scale;
      pic.line("6c7467",[left,top+(SOLE[1]-22)*scale],[left+w*scale-1,top+(SOLE[1]-22)*scale]);
      pic.blit(cel.pic,left,top,scale,0,22,w,h);
    }
  });
  pic.save(join(folder,"inspect.png"));
}else{
  const faults=[],metrics=[];
  for(const rival of [false,true])for(let f=0;f<3;f++)for(const [name,n] of clips){
    const drawn=new Set();
    for(let j=0;j<n;j++){
      const cel=draw(name,j,f,rival),[b,size]=bounds(cel.pic);
      const key=[rival?"rival":"hero",faces[f],name,j].join("/");
      if(b[3]!==SOLE[1]-1||b[0]<1||b[2]>126||cel.pic.outside>0)faults.push([key,b,cel.pic.outside].join(" "));
      const hash=crc32(cel.pic.data);
      if(drawn.has(hash))faults.push(key+" repeated exposure");
      drawn.add(hash);
      metrics.push([key,b.join(","),size]);
    }
  }
  console.log(metrics.length,"cels;",faults.length,"faults.");console.log(faults.slice(0,40).join("\n"));
  if(faults.length)process.exitCode=1;
}
