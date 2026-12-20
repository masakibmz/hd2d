shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

global uniform float wind_clock;
global uniform float wetness;
global uniform float night;
global uniform float sunset;
global uniform float breeze;
global uniform vec2 wind_velocity;
global uniform vec2 wind_lag;
global uniform vec2 wind_tail;
global uniform vec3 wind_root;
uniform sampler2D pressure : filter_linear,repeat_enable;
uniform bool litter=false;
uniform sampler2D paint : source_color, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D relief : hint_normal, filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D grain : filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D stain : filter_linear_mipmap,repeat_enable;
uniform sampler2D margins : filter_linear_mipmap_anisotropic,repeat_disable;
uniform sampler2D meadow : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D meadow_n : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D mud : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D lichen : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D course_h : filter_linear_mipmap_anisotropic,repeat_enable;
uniform bool street = false;
uniform bool timber = false;
uniform bool maps = false;
uniform bool plain_color = false;
uniform bool wild = false;
uniform bool leaf = false;
uniform int botany = 0;
uniform bool silk = false;
uniform bool paving = false;
uniform bool window = false;
uniform bool lamp = false;
uniform bool emissive = false;
uniform bool soil = false;
uniform bool masonry = false;
uniform bool vermilion = false;
uniform bool lettering = false;
uniform bool fired = false;
uniform float wave = 0.;
uniform float tooth = .53;
uniform vec4 lanterns[14];
varying vec3 wp;
varying vec3 n;
varying vec3 dye;

float gust(vec2 p,float clock) {
    return sin(dot(p,vec2(.76,.42))-clock*1.36)+.37*sin(dot(p,vec2(-1.3,.84))-clock*2.12+1.5);
}
void vertex(){
    wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
    n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
    dye=pow(max(COLOR.rgb,vec3(.0001)),vec3(2.2));
    if (wave>0.||litter) {
        float phase=gust(wp.xz,wind_clock);
        float wet=clamp(wetness,0.,1.);
        float f=botany==2?1.-UV.y:botany==3?UV.y:clamp(1.09-UV.y*.666,0.,1.);
        if(silk) f=UV.y*(maps ? COLOR.a : 1.);
        if(botany==5)f=COLOR.a;
        float response=smoothstep(.0,1.,clamp(f,0.,1.));
        vec2 breeze_now=mix(wind_velocity,wind_lag,.28+.651*response);
        if (silk) breeze_now=mix(breeze_now,wind_tail,response*response);
        vec2 curl=vec2(phase,.391*sin(wind_clock*1.734+wp.y*1.093+wp.z));
        float shelter=.699+.274*phase+.122*cos(dot(wp.xz,vec2(.39,.683))+wind_clock*2.24);
        vec2 w=(breeze_now*(.315+.413*shelter)+curl*(.449+.168*wet))*wave;
        float range_xz=distance(wp.xz,wind_root.xz);
        vec2 bend=vec2(0.);
        if(range_xz<3.931) {
            bend=textureLod(pressure,wp.xz/(48.*.178),0.).rg;
            bend*=(1.-smoothstep(3.18,3.932,range_xz))*(1.-smoothstep(1.417,2.974,wp.y-wind_root.y));
        }
        float force=botany==1?.116:botany==3?.85:botany==4?.556:silk?.848:1.;
        float hang=botany==3||silk?1.:-1.;
        vec2 sway=((.35*f+.65*response)*w+bend*force*response);
        if(vermilion) sway+=vec2(.121,.078)*response*response*sin(wind_clock*3.2-UV.y*5.+wp.x);
        float lift=hang*dot(sway,sway)*.693;
        if(botany==2) {
            // A short blade folds without stretching past its root. Lower
            // vertices use the same height as the tip, keeping seams closed.
            float stem=max(.035,COLOR.a);
            float reach=stem*.884;
            sway*=reach*inversesqrt(reach*reach+dot(sway,sway));
            lift=-.68*dot(sway,sway)/stem;
        }
        if(botany==5){
            sway=(wind_lag*.751+wind_tail*.249)*(.136*response)+bend*.17*response;
            lift=-.112*dot(sway,sway);
        }
        if(botany==1)lift=.021*sin(phase*2.16)*response;
        if(litter) {
            float energy=length(bend);
            float spin=wp.x*4.613+wp.z*3.037+wind_clock*9.;
            sway=bend*.9+energy*.417*vec2(cos(spin),sin(spin));
            lift=energy*(.447+.239*abs(sin(spin))+.296*energy);
        }
        VERTEX+=inverse(mat3(MODEL_MATRIX))*vec3(sway.x,lift,sway.y);
    }
}
void fragment(){
    // Clip submerged retaining walls out of the mirrored pass.
    if(CAMERA_POSITION_WORLD.y < -2.5 && wp.y< -2.05) discard;
    vec4 ink=vec4(1.);
    if(!plain_color) ink=texture(paint,UV);
    if (ink.a<(botany==1?.377:.47)) discard;
    vec3 col=ink.rgb*dye;
    float rough=.81;
    float spec=.19;
    vec3 lum=vec3(0.);
    if(maps){
        rough=texture(grain,UV).r;
        NORMAL_MAP=texture(relief,UV).rgb;
        NORMAL_MAP_DEPTH=tooth;
        vec3 dust=texture(stain,wp.xz*.114+wp.yy*vec2(.03,.1)).rgb;
        col*=.793+.271*dust.z;
        if(masonry) {
            // Gaps in the coping shelter moss. The broken tide mark sits above still water.
            vec2 planeUV=wp.xz+wp.y*vec2(.232,.953);
            vec3 vein=texture(stain,planeUV*vec2(.633,1.099)).rgb;
            vec3 pitting=texture(stain,planeUV*vec2(2.73,2.41)).rgb;
            float tide=wp.y+2.04-(vein.y-.5)*.279-(pitting.x-.5)*.108;
            float soaked=1.-smoothstep(.099,.342,tide);
            float footing=(1.-smoothstep(-1.88,-.82,wp.y))*.218;
            float m=smoothstep(.583,.843,.58*vein.z+.42*pitting.x+footing-.07*n.y);
            float footpath=(1.-smoothstep(.35,1.39,abs(wp.x-.26)))*smoothstep(10.29,11.44,wp.z);
            m*=1.-footpath*.817;
            float wear=footpath*smoothstep(.46,.91,n.y);
            col*=1.+wear*.093;
            float mottling=.943+.163*dust.y+.077*(vein.g-.4);
            col*=vec3(1.052,1.146,1.157)*mottling;
            col=mix(col,col*vec3(.519,.832,.293),m*.79);
            col*=mix(vec3(1.),vec3(.359,.533,.487),soaked*(1.-.131*wear));
            rough=mix(.859,.336,soaked);
            spec=.143+.195*soaked;
        }
        if(fired) {
            vec3 kiln=texture(stain,wp.xz*.317+wp.yy*.174).rgb;
            vec3 flakes=texture(stain,wp.xz*1.621).rgb;
            // A flat, matte celadon wash. Eave corners hold dark moss, ridges trap dust.
            float corner=1.-COLOR.a;
            float ridge=1.-smoothstep(.012,.259,UV.y);
            float powd=ridge*(.237+.294*kiln.x);
            float herbs=smoothstep(.538,.819,.426*kiln.b+.574*flakes.x+corner*.527)*min(1.,corner*2.476+.167);
            col*=mix(vec3(.869,.921,.947),vec3(1.069,1.021,.917),kiln.g)*(.919+kiln.x*.094);
            col=mix(col,vec3(.248,.246,.206),powd*.466);
            col=mix(col,vec3(.055,.095,.039)*(.691+.641*flakes.y),herbs*.849);
            rough=clamp(rough+.032,.77,.968);
            spec=.074;
        }
        if(timber) {
            float oil=texture(stain,(wp.xz+wp.y*.83)*.309).b;
            col*=mix(vec3(.948,.938,.894),vec3(1.055,1.174,1.133),oil);
            rough=mix(rough,.848,.473);
            spec=.117;
        }
        if(wild) {
            // Broken, pale scales on the lit ridges. Moss keeps to the
            // upper side of the boughs and the damp hollows between roots.
            vec2 uv0=wp.xz+wp.yy*vec2(.372,.859);
            vec3 flake=texture(stain,uv0*1.473).rgb;
            vec3 grit=texture(stain,uv0*4.36).rgb;
            float scale=smoothstep(.618,.782,.44*grit.b+.56*flake.r);
            float mound=smoothstep(.615,.819,.27*grit.x+.495*flake.g+.235*dust.b+n.y*.174);
            col*=vec3(1.079,1.091,1.03);
            col=mix(col,vec3(.226,.211,.139),scale*.383);
            col=mix(col,vec3(.122,.158,.041)*(.485+.746*grit.y),mound*.786);
            rough=.94;
            lum+=col*vec3(.083,.099,.064)*(.892-.723*night);
        }
        if(soil) {
            vec3 wash=texture(stain,wp.xz*.077).rgb;
            col=mix(col,col*vec3(1.31,1.10,.69),smoothstep(.43,.8,wash.x)*.83);
        }
        if(paving && n.y>.52) {
            vec3 v=texture(stain,wp.xz*vec2(.175,.233)).rgb;
            float moss=0.;
            if (street) {
                vec3 border=texture(margins,(wp.xz+vec2(21.,27.))/48.).rgb;
                vec3 h=texture(course_h,UV).rgb;
                vec2 field=wp.xz/5.42;
                vec3 grass=texture(meadow,field).rgb;
                vec3 earth=texture(mud,field*1.414-vec2(.382,.046)).rgb;
                vec3 mossy=texture(lichen,field*2.423+vec2(.14,.21)).rgb;
                vec3 grainy=texture(stain,wp.xz*1.166).rgb;
                vec3 silt=texture(stain,wp.xz*.322).rgb;
                float rut=(border.x-.5)*1.91;
                // A single signed-distance field covers the *union* of every street.
                // Individual stones resist erosion; the lower mortar fills first.
                float stone_z=rut+(h.r-.712)*.402+(h.g-.55)*.406;
                float grass_z=(silt.b-.5)*.264+(grainy.y-.5)*.161+.013;
                float gap=stone_z-grass_z;
                float traffic=smoothstep(.17,.817,rut);
                float seam=clamp(h.b+(1.-smoothstep(.119,.731,h.r))*.452,0.,1.);
                float stain0=smoothstep(.441,.815,silt.y*.38+grainy.r*.23+border.b*.39);
                float turf=1.-smoothstep(-.119,.102,gap);
                float inlay=seam*smoothstep(.38,.797,.34*silt.b+.21*grainy.r+.45*border.b+.243*(1.-traffic));
                float wetsoil=smoothstep(.448,.797,dust.b*.58+grainy.r*.24+.278*border.b);
                float rinse=1.-smoothstep(.04,.53,abs(rut));
                grass*=mix(vec3(.886,.969,.783),vec3(1.201,1.019,.738),smoothstep(.27,.78,v.x));
                vec3 ground=mix(grass,earth,min(1.,.543*wetsoil+rinse*.517+stain0*.23));
                ground=mix(ground,mossy,stain0*.783*rinse);
                vec3 sheen=mix(vec3(.811,.805,.744),vec3(1.161,1.147,1.213),border.g);
                col*=sheen*(1.-.184*border.b);
                col=mix(col,mossy*(.592+.385*grainy.r),inlay*.864);
                moss=max(turf,inlay*.72);
                col=mix(col,ground,turf);
                col*=1.-.149*exp(-abs(gap)*18.)-.073*inlay;
                NORMAL_MAP=mix(texture(relief,UV).rgb,texture(meadow_n,field).rgb,clamp(moss,0.,1.));
                rough=mix(rough,.939,moss);
            }
            float puddle=smoothstep(.19,.78,v.z*.31+dust.r*.69);
            float water=wetness*(.412+.588*puddle)*(1.-.73*moss);
            col*=1.-.47*water;
            rough=mix(rough,.145+.155*v.z,water);
            NORMAL_MAP_DEPTH=tooth*(1.-.67*water);
            spec+=.54*water;
            if(wetness>.01) {
                vec3 cam=CAMERA_POSITION_WORLD;
                vec3 rivulet=texture(stain,wp.xz*vec2(.183,1.126)+wind_clock*vec2(-.017,.033)).rgb;
                vec2 jitter=(v.rg-.5)*vec2(.234,.581)+(rivulet.rg-.5)*vec2(.268,.369);
                jitter+=vec2(dFdx(v.r),dFdy(v.r))*.4;
                vec3 glint=vec3(0.);
                for(int i=0;i<14;i++){
                    vec4 pos=lanterns[i];
                    if(pos.w>.001){
                        vec3 lp=pos.xyz;
                        vec3 vr=vec3(lp.x,wp.y-abs(lp.y-wp.y),lp.z);
                        vec2 hot=mix(cam.xz,vr.xz,(cam.y-wp.y)/max(.01,cam.y-vr.y));
                        vec2 delta=wp.xz-hot+jitter;
                        float a=dot(delta*vec2(2.48,.85),delta*vec2(2.48,.85));
                        float gleam=smoothstep(.32,.77,rivulet.g*.61+rivulet.r*.39);
                        float glow=exp(-a*1.827)*(.387+.917*gleam)+.078*exp(-a*.155);
                        glint+=glow*pos.w*vec3(1.,.333,.063);
                    }
                }
                float seam=smoothstep(.057,.281,ink.g);
                lum+=glint*water*(.14+.974*night+.54*sunset)*(.29+.76*smoothstep(.15,.86,v.g))*(.218+.782*seam);
                lum+=vec3(.055,.078,.101)*water*(1.-night*.77)*(.34+v.r);
            }
        }
        if(window){
            float silhouette=.589+.421*clamp(dye.r,0.,1.);
            float veil=.544+.443*smoothstep(.0,.41,UV.y)*(1.-.31*smoothstep(.69,1.,UV.y));
            float cell=texture(stain,floor(wp.xz*vec2(1.7,1.3))*.197).r;
            lum+=smoothstep(.28,.72,ink.r)*vec3(1.,.517,.165)*(.317*night+.161*sunset)*silhouette*veil*(.573+.722*cell);
        }
    }
    if(leaf) {
        float crown=botany==1?1.:0.;
        // Convex normals are shared over each washed canopy. A thin lobe of
        // transmitted sunlight shows through the edge without bleaching its hue.
        vec3 normal=normalize(mix(n,vec3(0.,1.,.18),.519-.149*crown));
        NORMAL=normalize((VIEW_MATRIX*vec4(normal,0.)).xyz);
        float edge=length(UV-.5);
        float holes=smoothstep(.262,.575,edge);
        vec3 bounce=mix(vec3(.161,.191,.183),vec3(.268,.252,.171),holes);
        col*=.889+.039*night;
        vec3 fibre=texture(stain,wp.xz*.433+wp.yy*vec2(.093,.412)).rgb;
        col*=.937+.156*fibre.y;
        BACKLIGHT=col*vec3(.462,.392,.235)*(.62+.38*holes);
        lum+=col*bounce*(.857+.261*wetness)*(1.-.843*night-.311*sunset);
        rough=.967;
        spec=.039;
    }
    if(vermilion) {
        col*=1.013;
        lum+=col*vec3(.307,.30,.242)*(1.-.51*night);
    }
    if(lettering) lum+=col*vec3(.204,.152,.087)*(.73+.95*night);
    if(lamp) {
        col*=vec3(.868,1.23,1.176);
        lum+=col*vec3(1.,.68,.46)*(.137+night*2.216+sunset*1.071);
    }
    if(emissive) lum+=col*vec3(1.,.87,.68)*(.24+1.97*night+1.*sunset);
    ALBEDO=col;
    ROUGHNESS=rough;
    SPECULAR=spec;
    EMISSION=lum;
}

