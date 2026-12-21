/**
 * Three inventory paintings for the same equipment as armory.mjs.
 * Run with Node 24. Units are 1/2 texel. Chasing and hard highlights are
 * drawn separately from the folded steel; the outside is transparent.
 */
import {Sheet,bezier,rgb,mix} from "./raster.mjs";
const S=2,W=1024,H=192;
const plate=new Sheet(W*S,3*H*S);
const {sin,cos,exp,sqrt,pow,abs,round,min,max,PI}=Math;
let row=0;
const v=([x,y])=>[S*x,S*(y+row*H+H/2)];
const pts=a=>Array.from({length:a.length/2},(_,i)=>v([a[i*2],a[i*2+1]]));
const line=(col,...a)=>plate.line(col,...pts(a));
const poly=(col,...a)=>plate.fill(col,...pts(a));
const ring=(c,x,y,rx,ry=rx)=>plate.fill(c,...Array.from({length:50},(_,i)=>v([x+rx*cos(i*PI/25),y+ry*sin(i*PI/25)])));
const hole=(x,y,w,h=w)=>ring(0,x,y,w,h);
const curve=(c,w,...p)=>plate.stroke(c,bezier(...pts(p),32),t=>S*w*pow(max(0,sin(PI*t)),.61));
const fine=(c,...p)=>plate.line(c,...bezier(...pts(p),36));
const range=(n,a=0,b=1)=>max(a,min(n,b));
const parsed={};
function tone(hex,n=1,g=0,b=0){
  const [r,a,z]=parsed[hex]??=hex.match(/../g).map(s=>parseInt(s,16));
  return (0xff000000|range(round(r*n+g),0,255)|(range(round(a*n+g),0,255)<<8)|(range(round(z*n+g+b),0,255)<<16))>>>0;
}
let seed=813219;
const noise=()=>((seed=Math.imul(1664525,seed)+1013904223>>>0)/4294967296-.5);
const dark="211922",rim="eee9cd",iron="475353",bone="fdf5d7";
const brass=["291e1c","4f3324","865731","b88242","e2b970","ffe8ad","fff5ce"];
const nickel=["211e25","453f41","79746d","a6a49b","d5d1b9","fcf2d7","ffffec"];
const jade=["10242b","193d43","2a5b57","557d6c","91b798","cee3bf","e0f6e0"];
const red=["221724","491320","771c2a","a02c2f","c64c3c","fc8771","ffd6b9"];
const black=["15141b","211e23","3a2f2a","574438","886140","bb8660","d0945e"];
function glaze(x,y,r,p,ratio=1){
  ring(dark,x,y,r+1,(r+1)*ratio);
  for(let j=-r*S;j<=r*S;j++)for(let i=-r*S;i<=r*S;i++){
    const u=i/(r*S),a=j/(r*S*ratio),r2=u*u+a*a;
    if(r2>1)continue;
    const shine=.56+.26*sqrt(1-r2)-.24*u-.6*a;
    const index=range(round(1.3+2*shine+2*r2*r2),0,6);
    const z=.79+.34*shine-.34*r2+.15*sin(9*u-6*a+sin(a*10))+.13*noise();
    const P=v([x+i/S,y+j/S]);
    plate.point(tone(p[index],z),...P);
  }
  ring(p[6],x-r*.28,y-r*.42*ratio,r*.24,r*.096);
  ring(p[4],x+r*.15,y+r*.63*ratio,r*.35,r*.06);
}
function band(x,y,w,r,p=brass){
  const bottom=y+r;
  poly(p[0],x-1,y-r+1,x+1,y-r-1,x+w,y-r-1,x+w+1,y-r,x+w+1,bottom,x+w-1,bottom+1,x,bottom+1,x-1,bottom);
  for(let j=-r*S;j<=r*S;j++){
    const t=j/(r*S);
    const col=p[t<-.89?2:t<-.67?5:t<-.48?4:t<-.41?6:t<-.12?4:t<.18?3:t<.76?2:t<.89?4:1];
    line(tone(col,.981+noise()*.11),x,y+j/S,x+w,y+j/S);
  }
  line(p[5],x,y-r+1,x,bottom-3);line(p[1],x+w,y-r+2,x+w,bottom);
  if(w>8)for(let i=1;i<w;i+=3)line(p[2],x+i,y-r+1,x+i,y-r+4);
}
function braid(x1,x2,y,r,p,pitch){
  poly(p[0],x1,y-r-1,x2,y-r-1,x2,y+r+1,x1,y+r+1);
  for(let x=x1*S;x<=x2*S;x++)for(let z=-r*S;z<=r*S;z++){
    const u=(x/S-x1)/pitch,a=z/(r*S);
    const groove=u-.56*abs(a)+.03*sin(u*4);
    const fraction=groove-Math.floor(groove);
    const spec=exp(-pow((a+.55)*4,2));
    let i=fraction<.085?1:fraction<.18?2:fraction<.53?4:3;
    if(a>.45||a<-.79)i--;
    if(a>.9)i=0;
    const P=v([x/S,y+z/S]);
    plate.point(tone(p[i],.88+.35*spec+.2*noise()+.089*sin(groove*41)),...P);
  }
  line(p[1],x1,y+r,x2,y+r);
  line(p[4],x1,y-r,x2,y-r);
}
function floret(x,y,r,p=brass){
  for(let j=0;j<5;j++){
    const a=2*PI*j/5-.8;
    ring(p[2],x+cos(a)*r*.52,y+sin(a)*r*.52,r*.44);
    ring(p[4],x+cos(a)*r*.52,y+sin(a)*r*.52,r*.3);
  }
  ring(p[1],x,y,r*.22);
  ring(p[5],x-.5,y-.5,r*.14);
}
function facet(x,y,r,p=brass){
  for(const [d,id] of [[1,0],[.94,4],[.88,2],[.64,1],[.53,5],[.42,3],[.31,1]]){
    const s=d*r;
    poly(p[id],x-s,y,x,y-s,x+s,y,x,y+s);
  }
  line(p[6],x-r+1,y,x,y-r+1,x+r-1,y);
}
// The three different bevel profiles use the same bank of hand-chased
// nicks. The coarser grain runs down the blade, never across the flats.
function metal(id,x0,x1){
  const facets=[
    ["182d37","def1df","a0c9bc","506e70","b4d2cb","678d8e","2b585f","335658"],
    ["1c1c24","f0dfc3","a5aa9d","3e454c","525862","34343d","26242c","71654d"],
    ["261626","fff2d8","c1b6aa","733439","bdb6b0","645b65","69182b","9e352f"]
  ][id];
  const rows=Array.from({length:245},()=>noise());
  for(let x=x0*S;x<=x1*S;x++){
    const X=x/S,t=(X-x0)/(x1-x0),n=1-t;
    const half=[
      15.2-5.4*t+2.3*exp(-t*17),
      31.1-6.8*t+3.4*exp(-t*10)+1.48*exp(-pow((t-.865)*16,2)),
      13-5.4*t+6.4*exp(-t*18)+1.82*sin(t*PI*3)
    ][id];
    const taper=id===1?min(1,n/.094):id===2?min(1,n/.157):min(1,n/.069);
    const w=half*taper;
    const offset=id===2?5.6*sin(PI*t*1.49)*sin(t*PI)-2.6*t*t:0;
    for(let y=Math.floor((offset-w-1)*S);y<=Math.ceil((offset+w+1)*S);y++){
      const Y=y/S-offset;
      const m=abs(Y)/(max(.001,w));
      const cut=w-abs(Y);
      if(cut<-.93)continue;
      const a0=id===1?.243:.188;
      let index=cut<.1?0:cut<.98?1:m>1-a0?2:m>1-a0-.051?3:Y<0?4:5;
      if(id===1&&m<.521)index=m>.45?7:6;
      if(id===2&&m<.67)index=m>.61?3:Y<0?7:6;
      if(id===0&&m<.31&&t<.72)index=m<.043?2:6;
      const side=Y<0?-1:1;
      const f=sin(Y*2.6+X*.026+1.22*sin(X*.037+Y*.53))*.037;
      const reflect=.157*sin(X*.021+Y*.072+side*1.34)+.061*sin(X*.086+Y*.099);
      const glare=exp(-pow((X-483+Y*1.8)*.019,2))+.6*exp(-pow((X-831-Y*.74)*.028,2));
      const striae=.074*(rows[y+100]||0)+.042*sin(y*1.68+X*.038);
      let light=.94+reflect+f+striae+.12*noise()+.216*glare;
      if(index===6||index===7)light+=.146*cos(3*m+X*.01);
      if(m<.059&&index!==0)light*=id===1?1.47:1.21;
      if(index===1)light=1.08+.034*sin(X*.127);
      if(index===2)light+=Y<0?.097:-.264;
      if(index===0)light=.77;
      const col=tone(facets[index],light,.062*glare*255,(-side*.024+.018)*255);
      plate.point(col,...v([X,y/S]));
    }
  }
  const a=x1-[51,64,96][id];
  line(id===2?"ee9b82":id===0?"d5f0e3":"a4977e",x0,0,a,0,x1-1,id===2?-2.6:0);
  if(id!==2)line("30313c",a,-1,x1-1,-1);
  for(let i=0;i<230;i++){
    const x=x0+(noise()+.5)*(a-x0-8);
    const q=id===1?15:id===0?7:4;
    const y=noise()*q*1.84;
    const shade=id===0?"6c958b":id===1?"484244":"9b3640";
    const hi=id===0?"d1d9ba":id===1?"726659":"c55f44";
    if(i%3)line(i%5?shade:hi,x,y,x+2.6+noise()*4,y-.48);
  }
}
// 青萍. Bright blade, a dark green recess and a fine leaf in the flat.
metal(0,201,989);
for(let s of [-1,1]){
  fine("294747",224,s*11,303,s*8,327,s*2,512,s*.5);
  curve("9accbd",.85,252,s*6,325,s*3,354,s*3,487,s*.5);
  curve("ece8b0",.59,229,s*9,288,s*5,291,s*1,358,0);
  for(let i=0;i<4;i++){
    const x=244+i*13;
    curve("204a4d",1.62,x,0,x+15,s*3,x+15,s*8,x+43,s*9);
    fine("f2e8ba",x+2,s,x+16,s*6,x+24,s*7,x+41,s*9);
  }
}
braid(60,210,0,10,jade,6);
for(const x of [61,85,175,191,198])band(x,0,x===85?3:6,11.5);
for(const s of [-1,1]){
  poly(dark,197,0,194,11*s,201,20*s,215,29*s,237,37*s,248,44*s,242,32*s,226,21*s,221,10*s,227,0);
  poly(brass[3],198,3*s,197,11*s,204,20*s,220,29*s,240,38*s,227,24*s,218,9*s);
  curve(brass[5],1.9,198,6*s,194,28*s,234,29*s,247,43*s);
  curve(brass[1],3.6,198,4*s,211,19*s,224,12*s,243,39*s);
  curve(jade[2],2.63,204,7*s,210,19*s,225,17*s,236,33*s);
  fine(brass[5],205,13*s,210,23*s,230,23*s,241,36*s);
  fine(brass[2],199,10*s,205,27*s,232,26*s,245,42*s);
  ring(brass[1],206,s*18,2.8);
  ring(brass[4],205,s*17,1.7);
}
facet(220,0,20);glaze(215,0,10,jade,1.22);
ring(dark,50,0,19.5);ring(brass[4],50,0,18);ring(brass[2],50,0,16.5);
for(let j=0;j<23;j++)ring(brass[4],50+15*cos(j*PI*2/23),15*sin(j*PI*2/23),1.3);
glaze(50,0,12.5,jade);ring(jade[1],50,0,3);ring(jade[5],49,-1,1.5);
band(68,0,7,14);band(191,0,5,14);
// 玄岳. Stepped bronze guard. The inset is an engraved mountain scene
// with broken contour strokes whose spacing opens towards the point.
row++;
metal(1,270,997);
braid(68,276,0,14.5,black,10);
for(const x of [76,89,165,172,247,255])band(x,0,5,15);
for(let i=0;i<8;i++){
  const x=315+i*23, a=15-.5*i;
  line("5d5141",x,-a,x+19,0,x,a,x-19,0,x,-a);
  line("7a6342",x,-a+3,x+15,0,x,a-3);
}
let mx=311,my=7;
for(const [x,y] of [[329,1],[343,4],[362,-1],[372,-7],[388,-3],[413,-11],[420,-8],[429,-10],[448,-1],[463,5],[482,0],[493,3],[506,-2],[517,0],[535,6],[548,4],[562,6],[581,3],[594,5],[619,7]]){
  poly("373233",mx,my,x,y,x,10,mx,10);
  line(brass[3],mx,my,x,y);
  if(y<my)line(brass[5],mx,my+1,x,y+1);
  for(let z=0;z<5;z++){
    const p=mix([mx,my],[x,y],.21*z);
    line(z%3?"645744":"95815a",p[0],p[1]+1,p[0]-3+noise()*5,min(10,p[1]+8+noise()*11));
  }
  mx=x;my=y;
}
curve(brass[4],.44,368,8,493,6,540,11,714,3);
curve(brass[2],.77,441,12,638,5,634,10,767,2);
fine("9c8157",301,-16,498,-10,794,-15,911,-10);
fine("8f6a47",302,16,553,8,834,17,909,10);
line("d7b373",531,-7,605,-6,650,-8);
for(const s of [-1,1]){
  poly(dark,261,0,253,43*s,258,49*s,278,49*s,278,45*s,294,45*s,293,36*s,311,27*s,320,0);
  poly(brass[2],265,0,256,43*s,260,47*s,276,47*s,276,43*s,292,43*s,290,35*s,308,25*s,317,0);
  poly(brass[1],269,2*s,258,40*s,265,42*s,287,39*s,286,29*s,305,24*s,313,1*s);
  line(brass[5],256,43*s,265,0,310,0,306,24*s,290,32*s);
  line(brass[4],262,43*s,273,43*s,274,38*s,287,38*s,286,31*s,295,26*s);
  line(brass[2],265,38*s,266,26*s,275,26*s,274,34*s,270,34*s,270,30*s);
  line(brass[4],264,37*s,265,25*s,276,25*s,275,35*s,269,35*s,269,29*s);
  line(brass[6],260,45*s,273,45*s);
  facet(287,17*s,9);
  glaze(310,18*s,4,brass);
  line(brass[4],313,14*s,322,10*s,330,0);
}
facet(286,0,18);facet(315,0,9);
glaze(285,0,5.5,black);band(251,0,7,18);
poly(dark,26,-14,42,-26,68,-26,81,-16,81,16,68,26,42,26,26,14);
poly(brass[2],28,-13,43,-24,67,-24,78,-15,78,15,67,24,43,24,28,13);
poly(brass[1],30,-9,41,-17,67,-18,72,-14,72,14,67,18,41,17,30,9);
line(brass[5],28,-13,44,-24,66,-24,76,-16);
line(brass[4],31,14,43,22,66,22);
facet(52,0,17);facet(52,0,9,black);band(73,0,7,17);
// 残红. The two sides of the guard are offset like the wings of a
// turning swallow. The crimson channel contracts into a cold point.
row++;
metal(2,192,981);
braid(69,189,0,9.5,red,6);
for(const x of [72,81,155,165,173])band(x,0,x===155?2:5,11,nickel);
curve(wine(),3.34,194,0,261,-9,322,13,437,-2);
curve("c75049",1.68,193,1,291,-8,304,11,409,-1);
fine("fa9a70",187,3,272,-5,317,12,385,0);
fine("e09064",235,-1,309,5,335,-8,416,-3);
floret(256,-3,5.7,nickel);floret(283,1,4.4,nickel);floret(304,-2,3.4,nickel);
for(const x of [225,238,314,339,512,778])curve("ffbb85",1.29,x,0,x+2,-3,x+7,-3,x+10,-4);
for(let s of [-1,1]){
  const turn=s===-1?-1:.77,base=187;
  const path=(c,w,...p)=>curve(c,w,...p.map((n,i)=>i%2?n*s:base+turn*n));
  path(dark,10,0,0,39,7,39,38,-15,44);
  path(nickel[2],8.3,0,1,38,9,39,36,-15,44);
  path(nickel[5],1.91,-2,4,44,10,42,39,-15,44);
  path(red[1],3.35,2,4,29,9,30,33,-9,42);
  path(red[3],1.36,3,5,34,9,29,33,-9,42);
  path(nickel[0],4.1,-8,0,-14,14,9,31,33,31);
  path(nickel[4],2.95,-8,0,-12,14,8,29,33,31);
  path(nickel[6],.75,-8,3,-10,16,13,29,33,31);
}
facet(189,0,16,nickel);glaze(190,0,7.5,red,1.26);
ring(dark,54,0,20);ring(nickel[2],54,0,18.7);ring(nickel[5],54,-1,17.1);
ring(nickel[1],54,0,15.3);ring(red[2],54,0,13);ring(dark,54,0,10.9);hole(54,0,9.6);
floret(68,0,6,nickel);band(72,0,6,12,nickel);
function wine(){return "571829"}
// Fine wear cuts across fittings; leave gaps and alpha untouched.
for(let j=0;j<plate.h;j++){
  const stria=noise()*.032;
  for(let x=0;x<plate.w;x++){
    const i=j*plate.w+x,c=plate.data[i];
    if(!c)continue;
    const z=1+noise()*.105+stria+.022*sin(.131*x+.273*j);
    plate.data[i]=(0xff000000|range(round((c&255)*z),0,255)|range(round((c>>8&255)*z),0,255)<<8|range(round((c>>16&255)*z),0,255)<<16)>>>0;
  }
}
plate.save("assets/ui/armory.png");
