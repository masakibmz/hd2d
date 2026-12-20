/** Seamless fields for the 3-D ink brush shader. Source data only. */
import {Sheet,clamp,lerp} from "./raster.mjs";
import {mkdirSync} from "node:fs";
const S=512,pic=new Sheet(S,S);
let seed=0x6917;
const random=()=>((seed=(Math.imul(1664525,seed)+1013904223)>>>0) /4294967296);
const fields=Array.from({length:8},(_,i)=>{
  const n=4<<i,table=Float32Array.from({length:n*n},random);
  const read=(x,y)=>table[(x&(n-1))+(y&(n-1))*n];
  return (u,v)=>{
    let x=Math.floor(u*n),y=Math.floor(v*n),a=u*n-x,b=v*n-y;
    a=a*a*(3-2*a);b=b*b*(3-2*b);
    return lerp(lerp(read(x,y),read(x+1,y),a),lerp(read(x,y+1),read(x+1,y+1),a),b);
  };
});
function f(x,y,s=0,n=6,fall=.59){
  let a=1,sum=0,div=0;
  for(let i=0;i<n;i++){
    sum+=a*fields[i+s](x,y);div+=a;a*=fall;
  }
  return sum/div;
}
const channel=t=>Math.round(255*clamp(t));
for(let y=0;y<S;y++)for(let x=0;x<S;x++){
  const u=x/S,v=y/S;
  const a=f(u,v),b=f(u+.41,v+.39,0,5);
  const cloud=f(u+.28*(b-.5),v+.28*(a-.5),0,7,.63);
  const grain=f(u,v,3,5,.74);
  // Read just part of a large, nonrepeating paper field. Stretching a
  // small repeated tile would print a comb of parallel bars in the tail.
  const line=fields[7](u*.038,v)*.43+fields[6](u*.027,v)*.35+fields[5](u*.033,v)*.22;
  pic.data[y*S+x]=channel((cloud-.5)*1.72+.5)|(channel((grain-.5)*2+.5)<<8)|(channel((line-.5)*1.58+.5)<<16)|0xff000000;
}
mkdirSync("assets/vfx/brush",{recursive:true});
pic.save("assets/vfx/brush/xuan.png");
