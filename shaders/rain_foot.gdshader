shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
#include "res://shaders/tide.gdshaderinc"
global uniform float wind_clock;
global uniform float wetness;
global uniform float night;
uniform vec2 gust_velocity;
varying float fade;
varying float rebound;
void vertex(){
    vec2 cell=floor(MODEL_MATRIX[3].xz*CELLS_PER_METRE);
    vec3 stamp=rain_clock(cell,wind_clock);
    float id=INSTANCE_CUSTOM.r;
    bool down=id<.5;
    vec3 drop=rain_at(cell,stamp.y+(down?1.:0.));
    vec2 xz=(cell+drop.xy)/CELLS_PER_METRE;
    vec2 uv=VERTEX.xy;
    float age=(stamp.x-(down?1.:0.))/stamp.z;
    float h=0.;
    float opacity=0.;
    float diameter=.014+.009*drop.z;
    // Bottom tip meets the exact surface point used by the radial wave.
    if(down){
        h=(-8.62-4.905*age)*age;
        xz+=gust_velocity*(.237*age);
        opacity=smoothstep(-.128,-.039,age)*.34;
        uv.y=(uv.y+.5)*6.;
        uv.x-=.102*uv.y*gust_velocity.x;
        rebound=0.;
    }else{
        float dir=id>1.5?-1.:1.;
        float speed=.536+.339*drop.z+.081*dir;
        float flight=2.*speed/9.81;
        opacity=clamp(1.-age/flight,0.,1.)*.844;
        h=(speed-4.905*age)*age;
        xz+=vec2(dir*(.271+.239*drop.z),.32*dir*(drop.x-.5))*age;
        diameter*=1.347;
        uv.y*=1.289;
        rebound=1.;
    }
    fade=opacity*wetness*smoothstep(.198,.53,drop.z);
    // Half a pixel of bias is enough to keep the splash visible on the lip.
    vec3 point=vec3(xz.x,-2.036+water_height(xz)+h,xz.y);
    POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(point,1.)+vec4(uv*diameter,0.,0.));
    if(fade<.005) POSITION=vec4(-3.,-3.,3.,1.);
}
void fragment(){
    float radius=length(UV*2.-1.);
    ALBEDO=mix(vec3(.688,.816,.829),vec3(.334,.453,.561),night)*(1.+.211*rebound);
    ALPHA=fade*(1.-smoothstep(.312,1.,radius));
}
