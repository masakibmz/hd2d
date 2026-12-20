/** Offline integer rasterizer for the sprite source. No canvas or art packages. */
import {deflateSync, crc32} from "node:zlib";
import {writeFileSync} from "node:fs";

export const add = ([x,y], [a,b]) => [x+a,y+b];
export const sub = ([x,y], [a,b]) => [x-a,y-b];
export const mul = ([x,y], f) => [x*f,y*f];
export const lerp = (a,b,t) => a*(1-t)+b*t;
export const mix = (a,b,t) => [lerp(a[0],b[0],t),lerp(a[1],b[1],t)];
export const len = v => Math.hypot(...v);
export const unit = v => mul(v,1/Math.max(0.00001,len(v)));
export const perp = ([x,y]) => [-y,x];
export const dir = a => [Math.cos(a*Math.PI/180), Math.sin(a*Math.PI/180)];
export const at = (p,x,y) => [p[0]+x,p[1]+y];
export const xy = (p,U,V,x,y) => [p[0]+x*U[0]+y*V[0],p[1]+x*U[1]+y*V[1]];
export const round = p => p.map(Math.round);
export const clamp = (t,a=0,b=1) => Math.max(a,Math.min(t,b));
export function bezier(p,q,r,s,n=20){
  const out=[];
  for(let i=0;i<=n;i++){
    const t=i/n;
    out.push(mix(mix(mix(p,q,t),mix(q,r,t),t),mix(mix(q,r,t),mix(r,s,t),t),t));
  }
  return out;
}
const NUM = new Map();
export function rgb(value){
  if(typeof value==="number")return value;
  if(!NUM.has(value)){
    const v=parseInt(value,16);
    NUM.set(value,(0xff000000 | (v&255)<<16 | v&0xff00 | v>>>16)>>>0);
  }
  return NUM.get(value);
}
function u32(v){const b=Buffer.alloc(4);b.writeUInt32BE(v);return b}
function chunk(k,v){
  const payload=Buffer.concat([Buffer.from(k),v]);
  return Buffer.concat([u32(v.length),payload,u32(crc32(payload))]);
}
export class Sheet {
  constructor(w,h,x=0,y=0,bg=0){
    this.w=w;this.h=h;this.ox=x;this.oy=y;
    this.data=new Uint32Array(w*h).fill(rgb(bg));
    this.outside=0;
  }
  point(c,x,y){
    x=Math.round(x)+this.ox;y=Math.round(y)+this.oy;
    if(x<0||y<0||x>=this.w||y>=this.h){ this.outside++;return }
    this.data[y*this.w+x]=rgb(c);
  }
  line(c,...points){
    for(let i=1;i<points.length;i++){
      let [x,y]=round(points[i-1]), [u,v]=round(points[i]);
      const a=Math.abs(u-x),b=-Math.abs(v-y),dx=x<u?1:-1,dy=y<v?1:-1;
      let e=a+b;
      while(true){
        this.point(c,x,y);
        if(x===u&&y===v)break;
        const q=e*2;
        if(q>=b){e+=b;x+=dx}
        if(q<=a){e+=a;y+=dy}
      }
    }
  }
  fill(c,...points){
    const ps=points.map(round);
    const ys=ps.map(p=>p[1]);
    const bottom=Math.max(...ys);
    const pigment=rgb(c);
    for(let y=Math.min(...ys);y<bottom;y++){
      const scan=[];
      for(let i=0;i<ps.length;i++){
        const [x0,y0]=ps[i], [x1,y1]=ps[i?i-1:ps.length-1];
        if((y0>y)!==(y1>y))scan.push(x0+(y-y0)*(x1-x0)/(y1-y0));
      }
      scan.sort((a,b)=>a-b);
      for(let j=1;j<scan.length;j+=2){
        for(let x=Math.round(scan[j-1]);x<=Math.round(scan[j]);x++)this.point(pigment,x,y);
      }
    }
    this.line(pigment,...ps,ps[0]);
  }
  // Tapered, double-curved planes of cloth, steel and flyaway hair.
  stroke(c,pts,width,left=1,right=1){
    const a=[],b=[];
    for(let j=0;j<pts.length;j++){
      const tangent=unit(sub(pts[Math.min(j+1,pts.length-1)],pts[Math.max(0,j-1)]));
      const w=typeof width==="function"?width(j/(pts.length-1)):width;
      const d=mul(perp(tangent),w);
      a.push(add(pts[j],mul(d,left)));b.push(add(pts[j],mul(d,-right)));
    }
    this.fill(c,...a,...b.reverse());
  }
  border(c){
    const copy=this.data.slice(),w=this.w;
    for(let i=w;i<copy.length-w;i++){
      if(!copy[i]&&(copy[i-1]||copy[i+1]||copy[i-w]||copy[i+w]))this.data[i]=rgb(c);
    }
  }
  blit(src,x,y,scale=1,x0=0,y0=0,width=src.w,height=src.h){
    for(let j=0;j<height;j++)for(let i=0;i<width;i++){
      const v=src.data[(y0+j)*src.w+i+x0];
      if(!v)continue;
      for(let r=0;r<scale;r++){
        const idx=(y+j*scale+r)*this.w+x+i*scale;
        this.data.fill(v,idx,idx+scale);
      }
    }
  }
  save(path){
    const pitch=this.w*4;
    const stream=Buffer.alloc((pitch+1)*this.h);
    const pixels=Buffer.from(this.data.buffer);
    for(let y=0;y<this.h;y++)pixels.copy(stream,y*(pitch+1)+1,y*pitch,(y+1)*pitch);
    const info=Buffer.concat([u32(this.w),u32(this.h),Buffer.from([8,6,0,0,0])]);
    writeFileSync(path,Buffer.concat([Buffer.from("89504e470d0a1a0a","hex"),chunk("IHDR",info),chunk("IDAT",deflateSync(stream,{level:9})),chunk("IEND",Buffer.alloc(0))]));
  }
}
