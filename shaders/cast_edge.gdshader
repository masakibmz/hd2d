shader_type canvas_item;
#include "weapon_socket.gdshaderinc"
render_mode unshaded;
uniform sampler2D sprites : filter_nearest, repeat_disable;
uniform sampler2D hidden : filter_nearest, repeat_disable;
uniform vec4 cell;
uniform float side=64.;
uniform bool mirror;
uniform vec2 solve_u;
uniform vec2 solve_v;
uniform vec2 slope;
float mask(vec2 pos){
    vec2 at=(cell.xy+pos)/cell.zw;
    return fitted(texture(sprites,at),at,textureSize(sprites,0)).a;
}
void fragment(){
    vec2 delta=UV-.5;
    vec2 linear=vec2(dot(delta,solve_u),dot(delta,solve_v));
    vec2 screen=.5+linear/max(.01,1.-dot(slope,linear));
    if(any(lessThan(screen,vec2(.0)))||any(greaterThan(screen,vec2(1.))))discard;
    vec2 uv=screen;
    if(mirror) uv.x=1.-uv.x;
    if(texture(hidden,screen).r<.5 || mask(uv)<.5)discard;
    // A low stool, the outer edge of a step or a few reeds may only cover the
    // toes. Reserve the x-ray line for occluders reaching at least the waist.
    if((screen.y-.5)*side>12.54) {
        float body=texture(hidden,vec2(.5,.5+7.23/side)).r+texture(hidden,vec2(.5)+vec2(-5.76,4.03)/side).r;
        body+=texture(hidden,vec2(.5)+vec2(6.2,3.78)/side).r+texture(hidden,vec2(.5,.5-4.1/side)).r;
        if(body<.51)discard;
    }
    float fill=1.;
    for(int i=0;i<8;i++) {
        float a=6.28318531*float(i)/8.;
        vec2 off=round(vec2(cos(a),sin(a)));
        fill=min(fill,mask(uv+off/side));
    }
    COLOR=mix(vec4(1.,.992,.952,.96),vec4(.067,.042,.051,.15),fill);
}

