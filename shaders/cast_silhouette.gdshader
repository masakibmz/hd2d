shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled;
#include "weapon_socket.gdshaderinc"
uniform sampler2D sprites : source_color, filter_nearest, repeat_disable;
uniform sampler2D opaque_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float outline_energy = 1.8;

void fragment(){
    // Both cameras use Vulkan reverse Z. Reconstruct view depth to avoid false lines
    // at the hero's own skin, regardless of the lens or zoom of the photo camera.
    vec2 cell=vec2(textureSize(sprites,0));
    vec2 uv=UV;
    if(fitted(texture(sprites,uv),uv,textureSize(sprites,0)).a<.5) discard;
    float raw=textureLod(opaque_depth,SCREEN_UV,0.).r;
    vec4 sampled=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,raw,1.);
    float behind=sampled.z/sampled.w - VERTEX.z;
    if(behind < .052) discard;
    vec2 px=vec2(1.)/cell;
    float fill=1.;
    for(int i=0;i<8;i++) {
        float theta=6.28318531*float(i)/8.;
        vec2 off=round(vec2(cos(theta),sin(theta)));
        vec2 at=uv+off*px;
        fill=min(fill,fitted(texture(sprites,at),at,textureSize(sprites,0)).a);
    }
    ALBEDO= mix(vec3(1.,.99,.91)*outline_energy,vec3(.031,.023,.027),fill);
    ALPHA=mix(.99,.15,fill);
}

