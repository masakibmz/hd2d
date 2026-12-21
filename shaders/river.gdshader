shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
global uniform float wind_clock;
global uniform float wetness;
global uniform float night;
global uniform float sunset;
uniform sampler2D mirror : source_color,filter_linear, repeat_disable;
uniform bool simple_sky=false;
uniform sampler2D rustle : filter_linear_mipmap,repeat_enable;
uniform vec4 lights[16];
uniform vec4 rings[8];
uniform vec2 axes[8];
uniform vec4 fish[4];
#include "res://shaders/tide.gdshaderinc"
uniform vec4 boat;
uniform vec3 waterline;
uniform vec4 mill;
uniform vec4 bead_hits[24];
uniform vec4 float_point;
varying vec3 wp;

float rain_circle(vec2 p, float t) {
    vec2 cell=floor(p);
    vec3 stamp=rain_clock(cell,t);
    vec3 hit=rain_at(cell,stamp.y);
    float dist=length(fract(p)-hit.xy);
    float phase=stamp.x;
    float line=dist-.312*phase;
    float rim=(1.-smoothstep(.008,.034,abs(line)));
    float wake=(1.-smoothstep(.007,.029,abs(line+.089)))*smoothstep(.27,.47,phase);
    return (rim+wake*.46)*(1.-phase)*smoothstep(.198,.53,hit.z);
}

void vertex() {
    vec2 xz=(MODEL_MATRIX*vec4(VERTEX,1.)).xz;
    VERTEX.y+=water_height(xz);
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}

void fragment() {
    vec2 p=wp.xz;
    float t=wind_clock;
    vec3 swell=texture(rustle,p*vec2(.039,.211)+vec2(.009,-.026)*t).rgb;
    vec3 wave=texture(rustle,p*vec2(.082,.426)+vec2(-.019,.026)*t).rgb;
    vec3 glow=texture(rustle,p*vec2(.063,.085)-vec2(.008,.017)*t).rgb;
    vec3 swells=cos(AX*p.x+AZ*p.y+wave_phase.xyz)*AMPLITUDE*wave_phase.w;
    vec2 tilt=vec2(dot(swells,AX),dot(swells,AZ));
    vec2 dr=vec2(swell.g+wave.g,swell.r+wave.g)-1.;
    vec2 pulse=dr*vec2(.0046,.0104)+tilt*vec2(.038,.082);
    pulse+=vec2(.0034*(glow.r-.5),.0017*sin(p.y*28.+t*2.+dr.x*4.7));
    float foam=0.;
    float edge=p.y-11.361;
    if (p.x>7.84 && p.x<12.66) {
        edge=length(vec2(min(p.x-7.914,12.587-p.x),max(0.,edge)));
    }
    float steps=length(max(vec2(abs(p.x-.25)-1.579,p.y-13.046),vec2(0.)));
    edge=min(edge,steps);
    // Transform to moving boat coordinates. Its true waterline narrows
    // towards the ends and responds to pitching and rolling of the keel.
    vec2 local=p-boat.xy;
    vec2 hull=vec2(dot(local,vec2(boat.z,-boat.w)),dot(local,boat.wz));
    float u_hull=min(1.,abs(hull.x)/2.387);
    float rise=.162+.394*pow(u_hull,3.713)+waterline.y;
    rise+=hull.x*waterline.z-hull.y*waterline.x-(wp.y+2.04);
    float width=max(.061,.729*(1.-.834*pow(u_hull,2.433))-.345*rise);
    vec2 gunwale=vec2(max(rise-.461,abs(hull.x)-2.287),abs(hull.y)-width);
    float against=length(max(gunwale,vec2(0.)))+min(0.,max(gunwale.x,gunwale.y));
    float piling=min(length(p-vec2(2.03,11.764)),length(p-vec2(2.48,11.917)));
    piling=min(piling,min(length(p-vec2(-2.39,11.53)),length(p-vec2(-4.604,11.609))));
    float dist=max(.0,edge)+swell.r*.064;
    float shore=1.-smoothstep(.0,3.74,dist);
    float tide=.102+.065*sin(t*1.536+p.x*3.7)+.051*wave.x+.465*(wp.y+2.04);
    float wear=.143+.714*smoothstep(.32,.71,swell.g);
    foam+=(1.-smoothstep(.011,.063,abs(dist-tide)))*wear*.611;
    foam+=(1.-smoothstep(.01,.041,abs(piling-tide-.118)))*wear*.563;
    foam+=smoothstep(.69,.94,wave.g)*exp(-dist*3.56)*.471;
    float along_hull=abs(against-.049-.032*dr.y);
    foam+=exp(-along_hull*13.7)*(.49+.51*cos(against*49.-t*2.533))*wear*.393;
    foam+=exp(-steps*3.97)*(.5+.5*cos(steps*38.-t*2.74+dr.x*3.51))*wear*.434;
    // The leading and trailing arcs follow the real wheel, including load
    // and bearing drag. Each shed bead reaches its own point on the stream.
    vec2 race=p-mill.xy;
    if(abs(race.y)<2.56 && abs(race.x)<2.71){
        float stroke=mill.z*16.;
        float lip=1.918*sin(mill.w);
        float impact=length(vec2(abs(race.x)-lip,max(abs(race.y)-.427,0.))+.15*dr);
        float outflow=length((race+vec2(1.219,.0))*vec2(.982,.842)+.168*dr);
        float fleck=texture(rustle,race*vec2(.667,.836)+vec2(.147*t,-.092*t)).r;
        float crest=1.-smoothstep(.047,.471,impact);
        float broken=smoothstep(.441,.719,fleck+wave.g*.13);
        foam+=crest*(.067+.766*broken)*(.515+.485*cos(impact*24.35-stroke));
        foam+=(1.-smoothstep(.25,1.291,outflow))*(.046+.349*broken)*(.59+.41*cos(outflow*26.21-stroke*2.));
        pulse+=dr*crest*.014;
        if(race.x<-.18 && abs(race.y)<1.32){
            for(int i=0;i<24;i++){
                vec4 impact_ring=bead_hits[i];
                float age=impact_ring.z;
                vec2 delta=p-impact_ring.xy;
                if(age<.647 && dot(delta,delta)<.189){
                    float r=length(delta+dr*.017)-.538*age;
                    float weight=(1.-smoothstep(.02,.621,age))*impact_ring.w;
                    float line=1.-smoothstep(.004,.022,abs(r));
                    foam+=line*weight*(.329+.251*broken);
                    pulse+=.0027*delta/max(.017,length(delta))*line*weight;
                }
            }
        }
    }
    vec2 float_d=p-float_point.xy;
    if(dot(float_d,float_d)<.307){
        float clock=float_point.z;
        float f=fract(.344*clock+.064*sin(.749*clock));
        float d=length(float_d)-.027;
        float loop=1.-smoothstep(.005,.019,abs(d-f*.409+.016*dr.x));
        float tug=exp(-abs(d-.041)*19.)*(.5+.5*sin(d*55.-clock*8.1))*float_point.w;
        foam+=loop*(1.-f)*.833+tug*.576;
    }
    float rain=0.;
    if(wetness>.005)rain=wetness*rain_circle(p*CELLS_PER_METRE,t)*(.529+.721*wave.g);
    float wake=0.;
    for(int i=0;i<8;i++){
        vec4 r=rings[i];
        if(r.w<.009)continue;
        vec2 drift=axes[i];
        vec2 delta=p-r.xy-drift*min(.281,r.z*.411);
        float head=dot(delta,drift);
        delta-=drift*.139*head;
        float radius=length(delta);
        float u=r.z-radius;
        if(u>-.034 && u<.387){
            vec2 slope=delta/max(.019,radius);
            float amplitude=r.w*max(.226,1.+.582*dot(slope,drift));
            float s=cos(u*48.1);
            float fade=exp(-max(.0,u)*7.14)*smoothstep(-.034,.0,u);
            wake+=max(0.,s)*amplitude*fade;
            pulse+=slope*s*amplitude*vec2(.0041,.0087)*fade;
        }
    }
    pulse+=rain*.006;
    vec2 uv=clamp(SCREEN_UV+pulse,vec2(.002),vec2(.998));
    vec3 reflection;
    if(simple_sky){
        // Use the sky and wave colours in place of a second render of the town.
        vec3 sky=mix(vec3(.24,.36,.42),vec3(.52,.29,.14),sunset);
        reflection=mix(sky,vec3(.028,.045,.083),night)*(.72+.36*wave.g+.2*swell.r);
    }else{
        reflection=texture(mirror,vec2(uv.x,1.-uv.y)).rgb;
    }
    // The sheltered shallows lean towards celadon. Midstream blue-green
    // grows deeper as the reflected sky is broken by the wind.
    float detail=clamp(.46+.36*(glow.r-.5)+.20*(swell.z-.5)+.24*(wave.r-.5),0.,1.);
    vec3 jade=mix(vec3(.0024,.066,.078),vec3(.0085,.281,.162),clamp(shore*.763+detail*.491,0.,1.));
    // Refracted bands of sunlight run over a mottled gravel bed, fading
    // where the channel drops. Use unperturbed world space for the bed.
    vec2 bed_uv=(p+tilt*.331+dr*.081)*vec2(.146,.217);
    vec3 bed=texture(rustle,bed_uv).rgb;
    vec3 bed_grain=texture(rustle,bed_uv*3.623-vec2(.23,.173)).rgb;
    float pool=smoothstep(.303,.738,.41*bed.z+.59*bed.x);
    float shallows=clamp(shore*.801+pool*.244,0.,1.);
    jade*=.651+.581*pool+.183*shore;
    jade+=vec3(.088,.077,.031)*smoothstep(.524,.808,bed_grain.x*.71+bed.y*.29)*shallows;
    vec2 lensing=p*vec2(.237,.391)+dr*.071+tilt*.477;
    vec2 mesh0=texture(rustle,lensing+vec2(.013,-.065)*t).gr;
    vec2 mesh1=texture(rustle,lensing*1.15+vec2(-.046,.026)*t).gr;
    vec2 veins=max(vec2(0.),1.-abs(mesh0+.634*mesh1-vec2(.91,.811))*12.);
    float network=(veins.x*.327+veins.y*.41+veins.x*veins.y*.46)*(.28+.72*bed.g);
    jade+=vec3(.101,.138,.076)*network*shallows*shallows*(1.-.859*wetness);
    jade+=vec3(.006,.023,.028)*swell.r;
    vec3 dapple=texture(rustle,p*vec2(.82,1.6)+pulse*5.+dr*.041).rgb;
    float sand=smoothstep(.36,.79,dapple.g*.77+glow.b*.32);
    float caustic=1.-smoothstep(.003,.036,abs(dapple.r+wave.b*.32-.824));
    jade=mix(jade,vec3(.159,.307,.137),shore*shore*sand*.318);
    jade+=vec3(.038,.093,.061)*shore*caustic*(1.-wetness*.83);
    jade*=1.+(swell.b+wave.b-1.)*.417-(tilt.x+tilt.y)*.632;
    jade*=.71+.29*smoothstep(.0,.422,against);
    jade=mix(jade,jade*vec3(.805,.817,.763),sunset);
    jade=mix(jade,vec3(.0016,.0124,.024)+jade*vec3(.031,.091,.152),night);
    // submerged carp: tapered body, forked tail and alternating pale spots
    for(int i=0;i<4;i++) {
        vec4 k=fish[i];
        vec2 d=p-k.xy+dr*.038;
        float u=dot(d,k.zw);
        float v=dot(d,vec2(-k.w,k.z));
        if(abs(u)<.408 && abs(v)<.221) {
            float phase=t*(5.397+.341*float(i))+float(i)*2.57;
            float t1=phase+.48*sin(.238*phase);
            float tailbeat=clamp((.188-u)*2.027,0.,1.);
            v+=(.008+.084*tailbeat*tailbeat)*sin(10.6*u+t1);
            float width=.076*(.56+.42*smoothstep(-.164,.049,u));
            float r=length(vec2((u-.013)*4.527,v/width));
            float body=1.-smoothstep(.778,1.029,r);
            float fin=length(vec2((u-.007)*24.,(abs(v)-.075+u*.428)*41.));
            float tail=length(vec2((u+.237)*14.27,(abs(v)-.027+(u+.237)*.526)*32.));
            float alpha=max(body,.714*(1.-smoothstep(.591,1.303,min(fin,tail))));
            float scallop=sin(u*49.+v*19.+float(i)*.784)+.555*cos(v*74.-u*32.);
            float patch=smoothstep(.063,.359,scallop);
            vec3 dye=mix(vec3(.727,.093,.011),vec3(.883,.753,.508),patch);
            if(i==3)dye=mix(vec3(.786,.389,.061),vec3(.966,.733,.263),patch);
            if(i==0)dye=mix(dye,vec3(.161,.086,.047),smoothstep(.733,1.18,-scallop));
            dye*=.643+.571*(1.-smoothstep(.063,1.194,r));
            float shadow=1.-smoothstep(.53,1.314,length(vec2((u+.049)*4.426,(v-.061)/width)));
            float depth=.473+.094*cos(t*.656+float(i));
            jade*=1.-.246*shadow*(1.-night);
            jade=mix(jade,dye,alpha*depth*(1.-.957*night));
        }
    }
    float view_angle=1.-clamp(normalize(CAMERA_POSITION_WORLD-wp).y,.0,1.);
    float fresnel=.279+.212*view_angle+.106*(1.-shore)-.047*night;
    vec3 color=mix(jade,reflection*vec3(.334,.487,.489),fresnel);
    float daylight=(1.-night)*(1.-.727*sunset);
    float glint=smoothstep(.543,.887,swell.z*.29+wave.x*.418+glow.g*.371);
    float catches=smoothstep(.633,.911,.44*swell.x+.41*wave.g+.263*glow.y);
    vec2 silk=texture(rustle,p*vec2(.573,2.351)+vec2(-.039,.21)*t+tilt*.758).gr;
    float gleam=smoothstep(.547,.842,silk.r*.62+silk.g*.57+dr.x*.076);
    color+=vec3(.058,.124,.096)*(glint*.556+.336*catches)*daylight*(.237+.787*gleam);
    color+=vec3(.217,.249,.204)*glint*catches*daylight*(1.-.679*wetness)*gleam*gleam;
    float flash=smoothstep(.817,.976,wave.g*.61+swell.g*.61+smoothstep(.6,.88,swell.r)*.036-.063)*(.758+.287*dapple.b);
    float glitter=pow(max(0.,1.-abs(swell.r-.488)*13.),5.)*smoothstep(.66,1.,wave.g);
    color+=(flash*.083+glitter*.332+foam*.447+wake*.311+rain*.273)*vec3(.858,1.,.962)*(1.-night*.694-sunset*.211);
    // Reflect the virtual source below the local waterline. A narrow
    // broken highlight sits inside a substantially softer amber tail.
    vec3 rip=texture(rustle,p*vec2(.611,2.017)+vec2(.031,-.192)*t+dr*.061).rgb;
    float wavelet=smoothstep(.458,.774,rip.g*.598+wave.g*.571);
    float foil=smoothstep(.596,.829,rip.b*.639+wave.r*.453+tilt.x*.729);
    float dusk=min(1.,night+sunset*.681+.037);
    for(int j=0;j<16;j++){
        vec4 l=lights[j];
        if(l.w<.003)continue;
        vec2 dest=l.xz;
        float height=max(.181,l.y-wp.y);
        vec2 to_eye=CAMERA_POSITION_WORLD.xz-dest;
        vec2 q=dest+to_eye*(height/(CAMERA_POSITION_WORLD.y-wp.y+height));
        vec2 d=p-q;
        if(dot(d,d)>25.)continue;
        vec2 view=normalize(to_eye+vec2(.0001));
        vec2 s=vec2(dot(d,vec2(view.y,-view.x)),dot(d,view));
        float widen=1.+min(2.3,height)*.272;
        s.x+=(dr.r*.224+tilt.x*.901+(rip.x-.5)*.144)*widen;
        s.y+=dr.y*.438+tilt.y*.947;
        vec2 narrow=s*vec2(4.198/widen,1.39/widen);
        float a=dot(narrow,narrow);
        float core=exp(-a*1.532)*(.071+.711*wavelet+.589*foil);
        float tail=exp(-a*.389)*(.039+.181*foil+.144*wavelet);
        float halo=exp(-a*.197)*.096;
        float warm=dusk*l.w;
        color+=warm*(vec3(1.,.463,.093)*core+vec3(1.,.304,.044)*tail+vec3(1.,.249,.039)*halo);
        if(j<8){
            float r=length(p-dest);
            float lifted=1.-smoothstep(.003,.021,abs(r-.237-.034*sin(t*2.372+float(j))-.043*dr.y));
            color+=vec3(.214,.109,.027)*lifted*warm*wear;
        }
    }
    ALBEDO=color;
}

