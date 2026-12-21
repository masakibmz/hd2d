const images={};
function surface(w,h){
  const c=document.createElement('canvas');c.width=w;c.height=h;return c;
}
function oval(g,p,x,y,color){
  g.save();g.translate(p.x,p.y);g.scale(x,y);
  const k=g.createRadialGradient(0,0,.07,0,0,1);
  k.addColorStop(0,color);k.addColorStop(1,color.slice(0,7)+'00');
  g.fillStyle=k;g.fillRect(-1,-1,2,2);g.restore();
}
function fiber(g,pts,width,color){
  g.strokeStyle=color;g.lineWidth=width;g.beginPath();
  pts.forEach((v,i)=>i?g.lineTo(v.x,v.y):g.moveTo(v.x,v.y));g.stroke();
}
function shape(g,pts,color){
  g.fillStyle=color;g.beginPath();
  for(const v of pts)g.lineTo(v.x,v.y);
  g.closePath();g.fill();
}
function spark(g,p,r,h,amount=1,angle=0){
  if(amount<.002)return;
  g.save();g.translate(p.x,p.y);g.rotate(angle);g.scale(r,r);g.globalAlpha*=amount;
  oval(g,vec(),2,1.1,h.hot+'7d');
  shape(g,[[-2,0],[-.13,-.1],[0,-1.15],[.08,-.1],[1.66,0],[.09,.1],[0,1.15],[-.14,.1]].map(([x,y])=>vec(x,y)),h.edge);
  g.restore();
}
function seeded(n){
  let v=n;return ()=>((v=Math.imul(v,1664525)+1013904223>>>0)/4294967296);
}
function createStone(){
  // 两片交错的树影随地面一起移动。
  const c=surface(1536,1536),g=c.getContext('2d'),rand=seeded(2789);
  g.fillStyle=g.createPattern(images.court,'repeat');g.fillRect(0,0,c.width,c.height);
  g.globalCompositeOperation='multiply';g.fillStyle='#658181';g.fillRect(0,0,c.width,c.height);
  g.globalCompositeOperation='source-over';
  const shade=surface(1536,1536),s=shade.getContext('2d');
  function bough(x,y,a,size,level){
    const p=vec(x,y),b=add(p,dir(a),size),m=add(mix(p,b,.52),dir(a+1.5),size*.08);
    s.beginPath();s.moveTo(x,y);s.quadraticCurveTo(m.x,m.y,b.x,b.y);s.strokeStyle='#061923';s.lineWidth=size*.07+level*1.1;s.stroke();
    if(level){
      for(let j=0;j<3;j++){
        let q=mix(p,b,j*.21+.55);
        bough(q.x,q.y,a+(.56+rand()*.5)*(j-1)+rand()*.45,size*(.53+rand()*.29),level-1);
      }
    }else{
      for(let i=0;i<22;i++){
        let q=add(b,vec((rand()-.5)*144,(rand()-.5)*115)),v=dir(a+rand()*2-1),w=normal(v),f=rand()*34+8;
        shape(s,[q,add(add(q,v,f*.54),w,8),add(q,v,f),add(add(q,v,f*.47),w,-4)],'#051a20');
      }
    }
  }
  bough(0,110,.69,324,4);bough(1550,1430,-2.05,260,4);
  g.save();g.filter='blur(12px)';g.globalAlpha=.44;g.drawImage(shade,0,0);g.restore();
  // 零星的竹叶和细小石屑。
  for(let i=0;i<132;i++){
    let p=vec(rand()*1536,rand()*1536),v=dir(rand()*tau),w=normal(v),f=3+rand()**3*43;
    shape(g,[p,add(add(p,v,f*.48),w,f*.18),add(p,v,f),add(add(p,v,f*.52),w,-f*.074)],i%3?'#b68942a1':'#b5bb5893');
    fiber(g,[p,add(p,v,f*.67)],1.3,'#2d321c65');
  }
  return c;
}
function groundLayer(g,w,h,x,y,z,dark){
  g.save();
  if(!dark){
    const tile=z*metre*4/512, sy=tile*floorY;
    g.save();g.translate(x,y);g.scale(tile,sy);
    g.fillStyle=g.createPattern(images.stone,'repeat');g.translate(-617,-826);
    g.fillRect(617-x/tile,826-y/sy,w/tile+1,h/sy+1);
    g.restore();
  }else{
    g.fillStyle='#0c171b';g.fillRect(0,0,w,h);
    oval(g,vec(w*.5,h*.48),w*.65,h*.61,'#31505480');
  }
  const k=g.createRadialGradient(w*.51,h*.47,h*.09,w*.5,h*.5,Math.hypot(w,h)*.54);
  k.addColorStop(0,'#071b2010');k.addColorStop(.65,'#0a191f43');k.addColorStop(1,'#031018ab');
  g.fillStyle=k;g.fillRect(0,0,w,h);
  g.restore();
}
function inkRing(g,point,r,opacity){
  const rand=seeded(236);
  g.save();g.translate(point.x,point.y);g.scale(1,floorY);g.globalAlpha*=opacity;
  for(let i=0;i<48;i++){
    const start=rand()*tau,len=.2+rand()*1.38;
    let radius=r+(i%5)*2.24+(rand()-.5)*1.8;
    g.beginPath();g.arc(0,0,radius,start,start+len);g.lineWidth=.16+rand()**2*1.27;
    g.strokeStyle=i%3?'#edbe7061':'#e29c4777';g.stroke();
  }
  g.restore();
}
function foot(g,p,size=1){
  g.save();g.translate(p.x,p.y);g.scale(size,size);
  oval(g,vec(),21,6,'#010812ef');oval(g,vec(),14,4,'#060911d5');oval(g,vec(12,-5),21,9,'#09122270');g.restore();
}
function body(g,p){
  const {stride,sz,pivot}=ASSETS, index=p.slot;
  g.save();g.imageSmoothingEnabled=false;
  g.translate(p.pos.x,p.pos.y);g.scale(p.flip,1);
  g.drawImage(images.hero,(index%stride)*sz,Math.floor(index/stride)*sz,sz,sz,-pivot[0],-pivot[1],sz,sz);
  g.restore();
}
function weapon(g,q,dye,portion=1){
  if(portion<.001||q.dock<=0)return;
  const h=Steel.hues[dye];
  g.save();g.globalAlpha*=portion;
  // 到肩后才从护手向剑尖重新凝出；回程的尾光本身从不画第二份剑。
  g.translate(q.anchor.x,q.anchor.y);g.rotate(Math.atan2(q.line.y,q.line.x));
  let size=q.extent/350;
  g.scale(size,size);
  if(q.dock<1){
    g.beginPath();g.rect(-76*q.dock,-30,364*q.dock,60);g.clip();
  }
  Steel.draw(g,dye,q.strength,q.phase,q.pulse,q.i,q.breath);
  if(q.dock<1)spark(g,vec(279*q.dock,0),16,h,1-q.dock*.58);
  g.restore();
}
function thread(g,p,list,dye,t){
  const h=Steel.hues[dye], active=list.filter(b=>b.lit);
  if(!active.length)return;
  for(const q of active){
    const a=mix(q.butt,q.anchor,.62), b=p.hand;
    const k=mix(a,b,.5), offset=sub(b,a), l=Math.max(1,mag(offset));
    const u=mul(offset,1/l), v=normal(u), rise=[0,-1,1][q.i]*2.35+sin(t*.012+q.i)*.33;
    const ctrl=add(add(k,v,rise),vec(p.face===0?-2:0,p.face===2?4:p.face===0?9:6));
    g.save();
    const gra=g.createLinearGradient(a.x,a.y,b.x,b.y);
    gra.addColorStop(0,h.hot+'9e');gra.addColorStop(.53,h.pale+'b4');gra.addColorStop(1,h.edge);
    g.beginPath();g.moveTo(a.x,a.y);g.quadraticCurveTo(ctrl.x,ctrl.y,b.x,b.y);
    g.strokeStyle=gra;g.lineWidth=.178+.075*q.pulse;g.stroke();
    const w=(t*.00185+q.i*.31)%1;
    spark(g,mix(mix(a,ctrl,w),mix(ctrl,b,w),w),.72,h,.48,Math.atan2(u.y,u.x));
    g.restore();
  }
  spark(g,p.hand,1.53+active.at(-1).pulse*.75,h,.91,-.16);
}
function carry(g,s,p,t,dye,list){
  // 北行看见整个剑阵，南行由身体遮挡。侧身时剑阵落在后肩，发梢在近翼后。
  for(const q of list)if(!q.depth)weapon(g,q,dye);
  body(g,p);
  for(const q of list)if(q.depth)weapon(g,q,dye);
  thread(g,p,list,dye,t);
}

function slash(g,points,color,radius,skew=0,fine=false){
  const a=[],b=[];
  let prev;
  for(let k=0;k<points.length;k++){
    const u=k/(points.length-1), p=points[k];
    const tangent=unit(sub(points[Math.min(k+1,points.length-1)],points[Math.max(0,k-1)]));
    const v=normal(tangent);
    if(prev&&prev.x*v.x+prev.y*v.y<0){v.x*=-1;v.y*=-1}
    prev=v;
    const w=radius*Math.pow(Math.max(0,sin(PI*u)),fine?.56:1.28)*(.35+.97*u);
    const s=skew*sin(u*PI)*(.56+sin(5.4*u)*.52);
    a.push(add(p,v,w+s));b.push(add(p,v,-w+s));
  }
  shape(g,a.concat(b.reverse()),color);
}
function wake(g,s,h,t,dye,focus){
  if(t<h.leave||t>h.dock+106)return;
  const end=Math.min(h.dock,t), age=end-h.leave, fade=1-smooth(h.dock,h.dock+106,t);
  const span=Math.min(age,(s.pass?157:219)*(end>h.bend?1.18:1));
  const n=42,points=[];
  const colors=Steel.hues[dye],{hot,pale,edge,tone}=colors;
  for(let i=0;i<=n;i++)points.push(jet(s,h,end-span*(1-i/n),dye));
  const head=points[n], dir0=unit(sub(head,points[n-1]));
  const mark=focus===h.i;
  g.save();g.globalAlpha*=fade*(focus===-1||mark?1:.21);
  const scale=mark?1.22:1;
  const home=smooth(h.dock-115,h.dock,end);
  const size=(end<h.bend?1.06:.74)*(1-.58*home)*scale;
  g.globalCompositeOperation='lighter';
  slash(g,points,hot+'17',size*3.84);
  slash(g,points,tone+'42',size*1.82,.47,true);
  slash(g,points,hot+'8b',size*.97,0,true);
  slash(g,points,edge+'ea',size*.38,0,true);
  slash(g,points.slice(3,37),pale+'a6',size*.24,-1.93,true);
  slash(g,points.slice(8),hot+'99',size*.21,2.75,true);
  for(let i=3;i<36;i+=5){
    let v=unit(sub(points[i+1],points[i])),off=normal(v),phase=i*1.86+t*.013;
    let p=add(points[i],off,(1.8+sin(i*3.64))*sin(phase)*1.67);
    const d=2.35+.87*sin(phase);
    shape(g,[add(p,v,-d),add(p,off,.33),add(p,v,d*.24),add(p,off,-.22)],pale+'b8');
  }
  const flare=(1-smooth(0,123,age));
  if(age<47){
    // 一缕亮线沿原剑身抽到起飞的锋尖，离背后不再显示原地的剑。
    const start=mix(h.root.butt,h.root.tip,smooth(0,47,age));
    const beam=Array.from({length:14},(_,j)=>mix(start,h.root.tip,j/13));
    slash(g,beam,hot+'87',1.6*flare);
    slash(g,beam,edge,.58*flare);
  }
  spark(g,h.root.tip,5.2,colors,flare,-.56);
  // 剑身离背后收为锋芒，回程只有沿原路采样的丝光。
  if(end<h.dock){
    const stretch=smooth(0,52,age)*(1-smooth(h.bend-12,h.bend+34,end));
    let pulse=(1-home*.55);
    const v=normal(dir0);
    if(stretch>.002){
      const tail=add(head,dir0,-20*stretch), k=mix(head,tail,.54);
      shape(g,[head,add(k,v,.93*stretch),tail,add(k,v,-.93*stretch)],edge);
    }
    spark(g,head,(stretch*1.85+2.65)*pulse,colors,1,Math.atan2(dir0.y,dir0.x));
  }
  g.restore();
  if(mark&&t<h.dock){
    g.save();g.beginPath();g.strokeStyle=colors.pale;g.lineWidth=.33;g.arc(head.x,head.y,6,0,tau);g.stroke();g.restore();
  }
}
function moments(s){
  let out=[];
  if(s.pass)out.push([passAt+180,0,.56],[passAt+245+1000/12,2,.39]);
  for(const h of s.tracks){
    out.push([h.hit,h.i,1]);
    if(h.back)out.push([h.back,h.i,.49]);
  }
  return out;
}
function puppet(g,s,t,events){
  g.save();foot(g,s.post,1.2);g.translate(s.post.x,s.post.y);
  let tilt=0,recent=0;
  for(const [k,i,a] of events){
    const dt=(t-k)*.001;
    if(dt>=0&&dt<.52){
      tilt+=Math.exp(-6*dt)*sin(dt*15)*a*(s.pass?-1:1)*.159*s.side;
      recent=Math.max(recent,a*(1-smooth(0,.157,dt)));
    }
  }
  g.rotate(tilt);g.imageSmoothingEnabled=false;
  const z=.02835*1.15/.02625;
  g.scale(z,z);g.drawImage(images.post,recent>.4?64:0,0,64,64,-32,-61,64,64);
  g.restore();
}
function hitInk(g,s,t,dye,events){
  const h=Steel.hues[dye];
  for(const [time,i,a] of events){
    const dt=t-time;
    if(dt<0||dt>364)continue;
    const pt=s.tracks[i].target;
    const strength=1-smooth(0,148,dt), rand=seeded(i+4481);
    g.save();g.globalAlpha*=a;
    g.translate(pt.x,pt.y);
    spark(g,vec(),12+smooth(0,54,dt)*7,h,strength,[-.73,.4,-.23][i]*s.side);
    for(let j=0;j<15;j++){
      const angle=rand()*tau,axis=dir(angle),v=normal(axis),length=rand()*26+11;
      if(j<9&&dt<147){
        let p=mul(axis,1+dt*.107);
        shape(g,[p,add(add(p,axis,length*.48*strength),v,.87*strength),add(p,axis,length*strength),add(add(p,axis,length*.48*strength),v,-.32*strength)],j%2?h.pale:h.edge);
      }
      const u=clamp(dt/340);
      const f=add(mul(axis,length*(1-(1-u)**2)),vec(0,42*u*u-10*u));
      if(f.y<22&&j>4){
        const stem=dir(angle+u*(i+2)), w=normal(stem), r=(1-u)*2.56;
        shape(g,[f,add(f,stem,r),add(add(f,stem,r*1.16),w,r*.5),add(f,w,r*.32)],j%2?'#e4b277':'#854123');
      }
    }
    g.restore();
  }
}
function swing(g,s,p,t,dye){
  const h=Steel.hues[dye];
  if(!s.pass&&!s.echo)return;
  const age=t-s.start;
  if(s.pass&&age>58&&age<387){
    const u=smooth(58,227,age), tail=smooth(137,387,age);
    const arc=Array.from({length:32},(_,k)=>{
      let f=lerp(tail,u,k/31);
      return add(mul(s.landing,f),vec(0,-18-12*sin(f*PI)));
    });
    slash(g,arc,h.hot+'3f',3.6);slash(g,arc,h.edge+'c2',.52);slash(g,arc,h.pale+'ad',.21,-4.8);
  }
  const cut=s.pass?[245+1000/12]:release;
  cut.forEach((k,j)=>{
    const u=age-k;
    if(u<0||u>152)return;
    const f=1-smooth(22,152,u);
    const arc=Array.from({length:29},(_,n)=>{
      const a=(n/28-1)*1.31*f*(j===1?-1:1)*(s.pass?-s.side:s.side);
      const off=sub(p.tip,p.hand);
      return add(p.hand,vec(off.x*cos(a)-off.y*sin(a),off.x*sin(a)+off.y*cos(a)));
    });
    slash(g,arc,h.hot+'5a',1.86*f);slash(g,arc,h.edge+'c5',.37*f);
  });
}
function frame(s,t,dye){
  plan(s,dye);
  const p=actor(s,t,dye);
  const list=[0,1,2].filter(i=>!outside(s.tracks[i],t)).map(i=>socket(s,p,t,i));
  return {p,list,count:list.length};
}
function camera(s,w,h,actual,t){
  if(s.tracks.length===0){
    const z=actual?Math.min(gameScale,h/92,w/112):Math.min(h/99,w/112);
    return [w*.5,h*.51+36.4*z,z];
  }
  if(!s.view){
    // 以完整轨迹定好一次构图，镜头不会随击中或转向来回跳动。
    let left=Infinity,right=-Infinity,top=Infinity,low=-Infinity;
    function include(p,f=0){
      left=Math.min(left,p.x-f);right=Math.max(right,p.x+f);
      top=Math.min(top,p.y-f);low=Math.max(low,p.y+f);
    }
    for(let t=0;t<s.duration;t+=16){
      const a=actor(s,t,1);include(a.pos,4);include(add(a.pos,vec(0,-57)),5);
      include(a.tip,4);include(a.hand,6);
      for(const track of s.tracks){
        if(outside(track,t))include(jet(s,track,t,1),7);
        else{
          const q=socket(s,a,t,track.i);include(q.tip,2);include(q.butt,2);
        }
      }
    }
    include(s.post,21);include(add(s.post,vec(0,-58)),8);
    s.view={left:left-12,right:right+12,top:top-8,low:low+8};
  }
  const {left,right,top,low}=s.view;
  const z=Math.min((w-10)/(right-left),(h-10)/(low-top),actual?gameScale:4.1);
  const cx=(left+right)*.5,cy=(top+low)*.5;
  // 踏浪落地后留出桩边回旋的空间，跟镜方向与人物一致。
  const pan=s.pass?smooth(passAt+145,passAt+554,t):0;
  const dx=clamp(s.post.x+s.aim.x*19-cx,-76,76)*abs(s.aim.x);
  const dy=clamp(s.post.y-30-cy,-27,27)*abs(s.aim.y);
  return [w*.5-(cx+dx*pan)*z,h*.5-(cy+dy*pan)*z,z];
}
function render(g,w,h,s,t,dye,options={}){
  const {p,list,count}=frame(s,t,dye);
  const [x,y,z]=camera(s,w,h,options.actual,t);
  g.save();
  g.beginPath();g.rect(0,0,w,h);g.clip();
  groundLayer(g,w,h,x+p.scroll.x*z,y+p.scroll.y*z,z,options.dark);
  g.translate(x,y);g.scale(z,z);
  if(!options.dark){
    if(s.tracks.length)inkRing(g,s.post,54,.64);
    else inkRing(g,add(p.scroll,vec(-106,12)),81,.81);
  }
  if(s.tracks.length){
    const ev=moments(s);
    puppet(g,s,t,ev);
    for(const track of s.tracks)wake(g,s,track,t,dye,options.focus??-1);
    hitInk(g,s,t,dye,ev);
  }
  foot(g,p.at,1-p.lift*.019);
  swing(g,s,p,t,dye);
  carry(g,s,p,t,dye,list);
  for(const track of s.tracks){
    if(t>=track.dock&&t<track.dock+166){
      const at=socket(s,p,t,track.i).anchor;
      spark(g,at,3.7,Steel.hues[dye],1-smooth(track.dock,track.dock+166,t),-.49);
    }
  }
  g.restore();return {p,list,count,z};
}
