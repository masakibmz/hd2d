/* 清透剑身母版，无外部依赖。剑格 (0,0)，柄端 (-70,0)，上阵时将剑尖 (280,0) 转向上方。
 * 采用非预乘 RGBA。刃面、冷白中脊、格与雾尾分别计算覆盖率，保留底色和明暗层次。
 * Steel.sheet(色号, 点亮, 剑位 0..2) 可直接导出透明 PNG。Steel.draw 用同一张母版叠加动态游光。
 */
const Steel=(()=>{
  const hues=[
    {name:'青萍',stone:'青玉灵光',shade:'#2197bc',tone:'#3ce5dc',pale:'#9cfff0',hot:'#45fced',sky:'#8ce8d8',edge:'#efffff'},
    {name:'玄岳',stone:'淡金琉璃',shade:'#ea9b47',tone:'#ffda7a',pale:'#fff5bd',hot:'#ffd872',sky:'#fbe0a2',edge:'#fffef5'},
    {name:'残红',stone:'绯红霞气',shade:'#d92d5e',tone:'#ff6374',pale:'#ffb2a8',hot:'#ff606f',sky:'#ff9e9f',edge:'#fff8f9'}
  ];
  const lo=-80,top=-32,width=372,height=64,scale=4;
  const clip=x=>Math.min(1,Math.max(0,x)),mix=(a,b,t)=>a+(b-a)*t;
  const soft=(a,b,t)=>{const v=clip((t-a)/(b-a));return v*v*(3-2*v)};
  const bell=x=>Math.exp(-x*x);
  const rgb=c=>[1,3,5].map(i=>parseInt(c.slice(i,i+2),16));
  const cache=new Map(),tau=Math.PI*2, sin=Math.sin,cos=Math.cos;
  // 左右翼各有自己的飞白、肩宽和悬停。剑种决定整条外形曲线、剑格与用笔。
  const roots=[
    {scale:1,   shift:0, seed:3.79, torn:.83},
    {scale:.97, shift:6, seed:13.5, torn:1.02},
    {scale:.984,shift:-4,seed:26.8,torn:.95}
  ];
  const shapes=hues.map((h,id)=>roots.map(q=>({...q,id,seed:q.seed+id*5.2})));
  // 同一条曲线从剑肩延到锋末。末段只收窄，不接额外的尖片。
  function breadth(x,q){
    if(x<0||x>280)return 0;
    const u=x/280;
    switch(q.id){
      case 0:{ // 青萍 · 叶腹在前半段，细长锋顺着两道叶缘自然相合。
        const leaf=4.6+6.78*soft(1,52+q.shift,x)+.9*sin(Math.PI*u);
        return q.scale*leaf*(1-Math.pow(u,2.4))*(1+.036*sin(x*.046));
      }
      case 1:{ // 玄岳 · 平宽长直，肩头圆厚，最后一段内收为较短的圆弧锋。
        const width=8.03+4.13*soft(0,21+q.shift,x)-1.03*u;
        const end=Math.max(0,1-Math.pow(u,8.3));
        return q.scale*width*Math.pow(end,.91);
      }
      default:{ // 残红 · 收腰、偏脊，靠近末端的刃腹再舒展一次。
        const arc=6.4+5.15*soft(0,28+q.shift,x)-3.75*soft(31,106,x)+3.52*soft(107,184+q.shift,x);
        return q.scale*arc*(1-Math.pow(u,5.4))*(.976+.041*cos(x*.061-.74));
      }
    }
  }
  function spineY(x,q){
    if(x<=0||x>=280||q.id!==2)return 0;
    const u=x/280;
    return (6.95-.036*q.shift)*sin(Math.PI*u)*sin(tau*u-.85);
  }
  function edge(x,sign,q){
    const k=q.seed+sign*3.75;
    const wav=1.18*sin(x*.131+k)+.54*sin(x*.368+k*.81)+.27*sin(x*.751+2*k);
    const cut=soft(.2,.87,sin(.093*x-k)*.58+sin(.216*x+2*k)*.39+sin(1.384*x+k)*.19);
    const rag=[.77,.63,1.26][q.id];
    return q.torn*rag*soft(6,29,x)*soft(249,185,x)*(.61*wav-1.16*cut);
  }
  function sheet(id,on,slot=0){
    const key=(slot*3+id)*2+Number(on);
    if(cache.has(key))return cache.get(key);
    const c=document.createElement('canvas');c.width=width*scale;c.height=height*scale;
    const g=c.getContext('2d'), bitmap=g.createImageData(c.width,c.height);
    const {shade,tone,pale,edge:ice}=hues[id],deep=rgb(shade),body=rgb(tone),lit=rgb(pale);
    const spine=on?[249,255,255]:[221,248,255],power=Number(on),q=shapes[id][slot],seed=q.seed;
    for(let col=0;col<c.width;col++){
      const x=lo+(col+.5)/scale;
      const u=clip(x/280), axis=spineY(x,q), face0=breadth(x,q), end=soft(280,265,x);
      const amp=soft(7,28,x)*soft(245,174,x);
      const crest=.5+.25*sin(x*.049+seed)+.19*sin(x*.081-seed);
      const skew=id===2?.18*sin(u*7.9-.5):0;
      const widthPlus=face0*(1+skew)+edge(x,1,q),widthMinus=face0*(1-skew)+edge(x,-1,q);
      for(let row=0;row<c.height;row++){
        const y=top+(row+.5)/scale-axis, a=Math.abs(y), k=4*(row*c.width+col);
        let alpha=0, gleam=0, tint=.5, white=0;
        if(x>=0&&x<280&&a<23){
          const r=y<0?widthMinus:widthPlus;
          const v=y/Math.max(.05,r), b=Math.abs(v), d=a-r;
          const crisp=.29+.52*amp;
          const covered=1-soft(-crisp,crisp,d);
          // 墨痕只在外沿局部断开，收锋由刃宽和脊光同步控制。
          const brush=x*.24+y*3.63+seed+.95*sin(.16*x+y*.46);
          const tooth=sin(brush)*.62+sin(brush*2.47)*.24+sin(1.1*x-y*5.2)*.25;
          const breakage=amp*soft(.67,1.04,b)*soft(.08,.78,tooth)*[.64,.42,.93][id];
          const wash=.037*sin(x*.056+v*2.4+seed)+.027*cos(x*.16-v*3.6+seed);
          const bevel=soft(.7,.95,b);
          const ridge=bell(y/(1.62+.32*power))*end;
          const topFace=y<0;
          const side=topFace?.043:-.044;
          const rim=bell((d+.53)/.42)*(.45+.47*crest)*end;
          let line,shadeBand,lightBand;
          if(id===0){
            line=bell((v-.38*sin(10*u+seed)-.19)/.26);
            shadeBand=.16*sin(12*u+seed+v)+.1*line;
            lightBand=.15*line+.21*bell((v+.52-.14*sin(11*u))/.085);
          }else if(id===1){
            line=bell((b-.47)/.077)*soft(240,130,x);
            shadeBand=.1*cos(u*25+v+seed)-.18*bell((b-.23)/.15);
            lightBand=.23*line+.09*bell((b-.71)/.2);
          }else{
            line=bell((v-.38*sin(18*u)-.1)/.24);
            shadeBand=.23*sin(19*u+v+seed)+.17*v;
            lightBand=.22*line+.27*bell((v+.6-.23*cos(14*u+seed))/.093);
          }
          const value=.435+side+.056*power+wash+.032*line+.08*bevel+.13*rim;
          const haze=(.053+.035*power)*bell((d-.22)/2.28)*end;
          const run=amp*(.055+.23*soft(.1,.72,tooth))*bell((d-1.25)/1.65);
          const veil=clip(value*covered*(1-breakage)+haze+run);
          const coreWidth=Math.min(.87+.16*power,face0*.66);
          const core=(1-soft(coreWidth*.42,coreWidth+.07,a))*(.75+.14*crest+.15*power);
          alpha=(veil+(1-veil)*(.14*ridge+core*(1-.14*ridge)))*soft(280,278.3,x);
          tint=clip(.61+shadeBand+(topFace?.15:-.22));
          gleam=clip(.07+.14*power+lightBand+.2*ridge+.26*bevel+.31*rim+(topFace?.19:-.04)+.28*soft(226,279,x));
          white=clip(core*1.08+ridge*.14+rim*.15+.22*soft(241,280,x));
        }else if(x<0&&x>=-71&&a<12){
          const grip=soft(-68,-20,x);
          const w=[2.4+.58*grip,3.9+.23*cos(x*.19),2.3+.6*sin(.087*x+2)][id];
          const shape=1-soft(.72,1.07,a/w),strand=bell(y/.65);
          const vapour=bell((y-.95*sin(.13*x+seed))/(4.53-1.9*grip));
          const fray=clip(.57+.35*sin(5.7*y+x*.16+seed)+.19*sin(13.4*y+x*.42));
          alpha=(.47*shape+.118*strand+.066*vapour+.056*power*shape)
            *mix(fray,1,grip)*(.48+.52*grip)*soft(-70,-42,x);
          tint=.63;gleam=.16+.22*strand+.18*power+.15*soft(0,-3,y);white=.26*strand*grip;
        }
        if(alpha<.002)continue;
        for(let j=0;j<3;j++){
          const color=mix(mix(deep[j],body[j],tint),lit[j],gleam);
          bitmap.data[k+j]=mix(color,spine[j],white);
        }
        bitmap.data[k+3]=255*clip(alpha);
      }
    }
    g.putImageData(bitmap,0,0);
    g.setTransform(scale,0,0,scale,-lo*scale,-top*scale);
    g.lineCap='round';g.lineJoin='round';
    function pen(d,color,w){
      const path=new Path2D(d);
      if(w){g.strokeStyle=color;g.lineWidth=w;g.stroke(path)}
      else{g.fillStyle=color;g.fill(path)}
    }
    const grad=g.createLinearGradient(-4,-18,4,20);
    grad.addColorStop(0,pale+'8c');grad.addColorStop(.29,ice+'b1');
    grad.addColorStop(.51,tone+'b5');grad.addColorStop(.76,shade+'b3');grad.addColorStop(1,pale+'af');
    function line(d,w=1,col=pale){pen(d,col,w)}
    function bead(x,y,r,c){
      g.beginPath();g.arc(x,y,r,0,tau);g.fillStyle=c;g.fill();
    }
    if(id===0){
      // 青萍。两道叶脉从剑根一气牵出，玉格是两片错落的浮叶。
      pen('M5 1 C21 -4 29 -8 63 -7 Q42 -6 25 -1 Q16 1 5 1',pale+'70');
      pen('M9 3 C27 10 46 9 78 6 C43 13 23 10 9 3',tone+'87');
      line('M9 2 Q26 11 66 6 T139 4.8',.61,pale+'ae');
      pen('M26 -3 Q46 -9.5 75 -8.5 Q115 -6 139 -2.6 Q60 -12 26 -3',ice+'77');
      line('M45 -3 Q61 -6 69 -5.6 M122 -5 Q150 -1 166 -2.8',.53);
      line('M63 6 Q80 3 93 3.5 M99 5 Q122 4 147 1.4',.48,ice+'99');
      pen('M-6 -1 C-3 -11 2 -15 16 -17 C8 -14 12 -4 0 -3 Z',grad);
      pen('M-5 1 C-2 12 8 17 19 15 C9 14 13 4 1 3 Z',grad);
      pen('M-1 -4 Q1 -12 13 -16 Q4 -12 4 -6Z M1 6Q6 10 9 14 Q2 12 1 6',shade+'bf');
      line('M-5 -1Q-3 -14 15 -17 M-5 2 Q2 18 19 15',1.04,ice+'e4');
      line('M-1 0 Q3 -11 11 -14 M-1 0Q3 8 12 13',.66,ice+'de');
      pen('M-6 0 Q0 -10 17 0 Q0 9 -6 0',shade+'cd');
      line('M-6 0 Q0 -10 17 0 Q0 9 -6 0',1.12,pale+'dc');
      pen('M-2 0Q3 -5 11 0Q3 4 -2 0',tone+'d8');
      line('M-2 0Q3 -5 10 0',.87,ice);
      line('M-10 -3.6Q-6 -.2 -10 3.6 M-13 -3 Q-10 .5 -13 3 M-43 -2 Q-40 .2 -43 2',1,pale+'c9');
      pen('M-42 0C-48 -6 -55 -6 -61 0C-55 5 -46 5 -42 0',grad);
      line('M-60 0Q-52 -6 -45 -2.7',.84);
      pen('M-46 0Q-52 -3 -57 0Q-51 4 -46 0',shade+'ae');
      for(const [x,y,r] of [[23,-5,1.05],[37,6,.63],[51,-4,.73],[86,-6,.38],[-17,-.9,.61]]){
        bead(x,y,r,ice+'d3');
      }
    }else if(id===1){
      // 玄岳。云头横格的内卷与叠山相应，宽身中留两道浅槽，金砂收在剑根。
      const flute=g.createLinearGradient(10,0,225,0);
      flute.addColorStop(0,ice+'4a');flute.addColorStop(.22,pale+'d0');flute.addColorStop(.76,pale+'72');flute.addColorStop(1,pale+'00');
      for(const s of [-1,1]){
        g.save();g.scale(1,s);
        pen('M10 5Q50 4 84 4.7 T167 4.37 Q204 4 227 3.38 Q126 6 10 5',flute);
        pen('M16 2.65Q32 3 69 2.86 T183 3.1 Q47 4.95 16 2.65',shade+'98');
        g.restore();
      }
      pen('M5 6 Q15 6 22 1 C34 -9 36 -10 48 -3 Q63 6 81 1 Q66 7 48 2 Q35 -3 32 0 Q16 11 5 6',shade+'bc');
      pen('M6 6 Q22 2 28 -4 Q37 -12 47 -5 Q58 2 79 1 Q59 4 46 -3 Q36 -9 30 -2 Q22 6 6 6',pale+'a8');
      line('M45 6 Q56 6 64 2 Q77 -4 87 .2 Q95 3 118 1 M96 -6 Q109 -4 123 -5',.65,ice+'91');
      pen('M-6 -4 C-3 -9 -10 -15 -3 -18 Q4 -21 6 -14 Q6 -9 13 -7 Q17 -5 18 0 Q17 5 13 7 Q6 9 6 14 Q4 21 -3 18 C-10 15 -3 9 -6 4Z',grad);
      for(const s of [-1,1]){
        g.save();g.scale(1,s);
        pen('M-4 6 Q-1 10 -4 13C-6 18 4 19 3.7 13 Q3 8 11 6L0 4Z',shade+'c6');
        line('M-6 4 C-3 8 -10 15 -3 18 Q4 20.6 6 14 Q6 9 13 7 Q18 5 18 .3',1.04,pale);
        line('M11 6 Q1 6 0 10C-5 19 6 16 2 12',1.12,ice+'d8');
        line('M-7 4Q-2 7 4 4 T14 3',.86,shade);
        g.restore();
      }
      pen('M-9 -3 Q-4 -7 5 -4 T15 0 Q10 4 3 4 T-9 3Z',shade+'d7');
      line('M-9 -3Q-4 -6 4 -4 Q13 -2.6 13 0 Q13 3 0 4',.98,ice+'d2');
      line('M-6 -3Q-4 0 -6 3 M-11 -3Q-9 0 -11 3 M-2 -1H8',1.05,pale);
      for(let k=0;k<5;k++){
        const x=-16-5.7*k;line('M'+x+' -3.5q2.1 3.5 .15 7',1.06,k%2?pale+'6b':pale+'a1');
      }
      pen('M-43 -3Q-47 -4 -48 -6Q-54 -8 -56 -4Q-58 0 -56 4Q-54 8 -48 6Q-47 4 -43 3Z',grad);
      line('M-45 -3Q-52 -9 -55 -5 Q-58 -.5 -55 5Q-52 7 -48 5',1.05,pale);
      line('M-51 -6Q-49 0 -51 6 M-46 -3Q-44 0 -46 3',.93,shade);
      for(let i=0;i<17;i++)bead(19+((i*16.62)%90),7.35*sin(i*1.81),.22+.41*cos(i*2.6)**4,ice+'9b');
    }else{
      // 残红。一明一暗两股绯烟沿偏脊相缠，长短燕尾分向两侧，柄首留系绦的空环。
      pen('M0 0 Q16 -6 37 -7 Q57 -8 80 3 Q53 -5 32 -3 Q14 0 0 0',pale+'6a');
      pen('M5 4Q26 15 60 7 Q91 3 116 4 C74 -1 50 19 5 4',pale+'8b');
      line('M9 1 C25 -11 49 -9 73 .7 M39 -5 Q59 -6 81 5',.67,ice+'a6');
      line('M29 8Q55 9 77 5 Q96 2 117 4 M130 10Q151 11 163 6',.76,pale+'af');
      pen('M93 1 Q119 4 134 1 Q157 -4.5 174 -2 Q158 -3 134 1.9 T93 1 M160 1Q179 -6 200 -5Q180 -4.3 160 1',ice+'8f');
      pen('M-10 2 C-2 -14 12 -6 26 -21 C21 -11 19 -7 8 -4 Q1 -1 -3 6Z',grad);
      pen('M4 -2 C-3 12 -11 16 -24 17 C-14 14 -10 8 -9 4 Q-5 -3 4 -2',grad);
      pen('M-7 0 C5 -5 16 -1 27 -6 Q16 2 4 3 Q-7 4 -7 0',shade+'e8');
      line('M-8 .8C-1 -12 12 -5 26 -21 M7 -3C19 -6 20 -12 23 -14 M-23 17 Q-2 14 3 .4',1.2,ice+'e2');
      line('M-19 15Q-6 11 -6 3 M-3 1 Q7 0 18 -3',.8,pale);
      pen('M-9 0 Q-4 -4 10 -2 Q2 6 -9 0',tone+'ee');
      line('M-8 0Q-3 -4 8 -1',1.09,ice);
      line('M-12 -3.8L-11 3.4 M-15 -3L-14 3 M-41 -3Q-39 -.4 -41 2.7',1.13,pale);
      for(let k=0;k<4;k++)line('M'+(-20-k*5)+' -2.4q3.4 2 4 4.7',.72,pale+'ae');
      line('M-42 -.8Q-54 -9 -56 -.5Q-54 6 -42 .8',1.9,tone+'d6');
      line('M-43 -.7Q-51 -8 -55 -2',.88,pale);
      pen('M-49 2C-57 9 -52 15 -73 17 Q-60 16 -57 9 Q-56 3 -49 2',tone+'bb');
      pen('M-50 1 Q-58 7 -75 3 Q-63 11 -50 1',pale+'90');
    }
    for(let j=0;j<5;j++){
      const yy=(j-2)*1.12,dy=sin(seed+j*7.3)*6.6+yy*1.6;
      const tail=-63-11*cos(seed*.3+j*.79);
      pen('M-25 '+yy+' Q-50 '+(yy*1.07-dy*.4)+' '+tail+' '+dy+
        ' Q-50 '+(yy*1.24-dy*.28)+' -38 '+(yy+.36)+'Z',j%2?pale+'59':tone+'71');
    }
    cache.set(key,c);return c;
  }
  function paint(g,id,on,slot=0){g.drawImage(sheet(id,!!on,slot),lo,top,width,height)}
  function mist(g,x,y,len,size,color,alpha){
    g.save();g.translate(x,y);g.scale(len,size);g.globalAlpha*=alpha;
    const v=g.createRadialGradient(0,0,0,0,0,1);
    v.addColorStop(0,color);v.addColorStop(.46,color+'61');v.addColorStop(1,color+'00');
    g.fillStyle=v;g.fillRect(-1,-1,2,2);g.restore();
  }
  // 用收尖的面片代替固定宽度的线。气丝从柄向锋游走，间或绕到刃面之后。
  function stroke(g,points,ink,amount){
    if(amount<.002||points.length<2)return;
    g.save();g.globalAlpha*=amount;g.fillStyle=ink;g.beginPath();
    for(const [x,y,w] of points)g.lineTo(x,y-w);
    for(let k=points.length-1;k>=0;k--){const [x,y,w]=points[k];g.lineTo(x,y+w)}
    g.closePath();g.fill();g.restore();
  }
  function fleck(g,x,y,l,r,color,amount,lean=0){
    g.save();g.translate(x,y);g.rotate(lean);g.globalAlpha*=amount;
    g.fillStyle=color;g.beginPath();g.moveTo(-l,0);g.lineTo(-.07*l,-r);
    g.lineTo(l*.58,0);g.lineTo(-.1*l,r);g.closePath();g.fill();g.restore();
  }
  // 气丝沿各自的剑脊上行。青萍是水纹，玄岳是云带与金沙，残红是绯烟与落瓣。
  function vapor(g,h,q,t,light,sc,slot){
    const seed=q.seed,px=Math.min(3.3,1/sc),id=q.id;
    const density=[13,11,17][id];
    for(let j=0;j<density;j++){
      const sign=j%2?1:-1, phi=seed+j*17.767;
      const u=(t*[.76,.54,.86][id]+j*.381966+seed*.23)%1;
      const fading=sin(Math.PI*u);
      const len=12+22*(1+sin(phi))*.5;
      const at=7+u*202;
      const w=(.65+px*.36)*(.94+.34*sin(phi*3.2))*[.83,.69,1.12][id];
      const line=[];
      for(let k=0;k<=10;k++){
        const v=k/10,x=at+len*v;
        const base=breadth(x,q)+edge(x,sign,q);
        const wave=Math.sin(v*Math.PI);
        const y=spineY(x,q)+sign*(base+wave*(1.15+sin(phi+t*tau)*1.65+u*1.4)+sin(phi+v*5.8)*.46);
        line.push([x,y,w*wave*(.21+.76*v)]);
      }
      stroke(g,line,j%3?h.tone:h.pale,(.32+.16*light)*fading);
    }
    for(let j=0;j<2;j++){
      const phi=t*tau*(j?1.15:.97)*[1,.68,1.26][id]+seed+j*1.92;
      const path=[],start=j?36+24*sin(phi*.5):4, length=j?154:253;
      const weight=(.24+.27*px+.08*light)*[1,1.04,1.21][id];
      const segments=sc>1.1?180:64;
      for(let k=0;k<=segments;k++){
        const u=k/segments,x=start+u*length;
        const angle=x*(j?.026:.031)-phi+.52*sin(x*.043-phi*.71);
        let y,w;
        if(id===0){
          y=(16.7+1.8*sin(.05*x+phi)+light*2.1)*sin(angle)+3.1*cos(6*u-phi*.45);
          w=.89+.43*sin(angle*1.51+.8);
        }else if(id===1){
          const sway=sin(.057*x-phi);
          y=(j?1:-1)*(8.7+4.4*sway+3.3*cos(x*.11-phi*1.69)+light*.69)+4.4*sin(angle*.93);
          w=.91+.48*sin(.051*x+.41*phi);
        }else{
          y=(j?8:-9)+7*sin(angle*1.83)+4*cos(x*.063-phi)+1.56*sin(x*.19-phi*.66);
          w=.85+.61*cos(1.22*angle);
        }
        const gate=sin(u*Math.PI);
        const depth=id===0?1-.76*soft(.26,.86,cos(angle)):1;
        path.push([x,spineY(x,q)+y*(.55+.45*gate),weight*gate**.68*w*depth]);
      }
      const gain=(j?.41:.66)+.15*light;
      stroke(g,path.map(([x,y,w])=>[x,y,w*(id===1?5.6:3.6)]),h.hot,.155*gain);
      stroke(g,path,j?h.sky:h.pale,gain);
      const spark=(t*(j?1.19:.97)+.21*slot+.44*j)%1;
      const [x,y]=path[Math.round(spark*segments)];
      mist(g,x,y,6,2.5,h.hot,.39*sin(Math.PI*spark));
    }
    for(let j=0;j<4;j++){
      const y=(j-1.5)*1.25, phi=seed+t*tau+j*1.3;
      const end=-64-10*sin(phi*.68+j);
      const path=[];
      for(let k=0;k<=14;k++){
        const u=k/14;
        path.push([mix(-32,end,u),y+u*([4.6,3.4,7.1][id]*sin(3.7*u-phi)+1.46*y),
          (.41+.11*px)*sin(u*Math.PI)*(.97-.33*u)]);
      }
      stroke(g,path,j%2?h.pale:h.hot,.36+.14*light);
    }
    for(let j=0;j<[17,23,15][id];j++){
      const f=seed+11.21*j,sign=j%2?1:-1;
      const u=(t*(.68+.19*sin(f*3))+.618034*(j+1)+.09*seed)%1;
      const gate=sin(u*Math.PI)**1.42;
      const x=12+u*238+13*sin(f+u*4.2);
      const y=spineY(x,q)+sign*(breadth(x,q)+1+u*(13.4+5*sin(f))+2.72*sin(3.8*u+f));
      const r=(.39+.35*px+light*.24)*(1+.49*sin(2*f));
      const strength=gate*(.56+.21*light+.12*sin(t*9+f));
      g.save();g.translate(x,y);g.globalAlpha*=strength;g.fillStyle=j%3?h.sky:h.edge;
      if(id===2&&j%2){
        g.rotate(.5*sin(t*5+f));g.scale(r,r);
        g.fill(new Path2D('M-3 0Q-1 -2.2 2 -.1 Q1 1.7 -3 0'));
      }else{
        g.beginPath();g.ellipse(0,0,r*(id===1?1.05:1.48),r*.78,-sign*.22,0,tau);g.fill();
      }
      g.restore();
      if(j%6===1){
        mist(g,x,y,r*5.4,r*4.38,h.hot,.46*strength);
        fleck(g,x,y,r*4.1,r*.41,h.edge,strength);
        fleck(g,x,y,r*3.2,r*.31,h.edge,strength,Math.PI/2);
      }
    }
  }
  function draw(g,id,light,phase,pulse=0,slot=0,breath=.5+.5*sin(tau*phase)){
    const h=hues[id],q=shapes[id][slot],p=phase-Math.floor(phase),x=280*p;
    g.save();g.imageSmoothingEnabled=true;g.imageSmoothingQuality='medium';
    const transform=g.getTransform(),sc=Math.hypot(transform.a,transform.b)||1;
    if(light>.005)mist(g,125,0,159,21,h.hot,.159*light);
    paint(g,id,light>=.5,slot);
    // 透亮的中脊跟随各自的弧线，末段和刃面一起收尖。
    if(sc<.9){
      const trail=[];
      for(let k=0;k<=60;k++){
        const xx=4+275*k/60;
        trail.push([xx,spineY(xx,q),Math.max(.48,.32/sc)*soft(281,255,xx)]);
      }
      stroke(g,trail,'#ecffff',.71*(1-.42*sc)+.2*light);
      g.save();g.globalAlpha*=.69+.19*light;
      g.lineWidth=Math.max(1.31,.82/sc);g.strokeStyle=h.pale;
      g.stroke(new Path2D([
        'M15 -17Q-4 -13 -5 0Q2 15 18 16',
        'M3 -15 C1 -23 -8 -18 -5 -12 Q-2 -2 -8 0 Q-2 2 -5 12 C-8 18 1 23 3 15',
        'M-16 15 Q-8 10 -6 3C0 -6 15 -6 26 -21'
      ][id]));
      g.lineWidth=Math.max(.8,.44/sc);g.strokeStyle=h.sky;
      g.stroke(new Path2D('M-47 0H-4'));g.restore();
    }
    vapor(g,h,q,phase,light,sc,slot);
    const flare=sin(p*Math.PI)**2*(.33+.5*light),y=spineY(x,q);
    mist(g,x,y,31,6,h.hot,flare*.69);
    mist(g,1,0,12,10,h.hot,.16+.11*light);
    mist(g,x,y,17,1.35,h.edge,flare*.89);
    if(light>.1)fleck(g,x,y,6,.63,h.edge,flare,Math.PI/2);
    // 末端只留一口呼吸的光，取消独立尖片、折面和对角亮边。
    const strength=clip(.23+.66*breath+.15*light);
    mist(g,276,spineY(276,q),9+breath*7,3.5+breath*3.7,h.hot,.39*strength);
    mist(g,278,0,5+breath*7,.84+.47*breath,h.edge,.85*strength);
    if(pulse>.001){
      mist(g,1,0,24,16,h.hot,pulse*.54);
      fleck(g,0,0,18,1.46,h.edge,pulse);
      fleck(g,0,0,19,1.27,h.edge,pulse,Math.PI/2);
      const ray=[];
      for(let k=0;k<=48;k++){
        const xx=12+5.5*k;ray.push([xx,spineY(xx,q),sin(k*Math.PI/48)*1.55]);
      }
      stroke(g,ray,h.edge,pulse*.8);
    }
    g.restore();
  }
  return {hues,paint,draw,sheet,rect:[lo,top,width,height]};
})();
