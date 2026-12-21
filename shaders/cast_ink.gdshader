shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
#include "weapon_socket.gdshaderinc"


global uniform float night;
global uniform float sunset;
global uniform float wetness;
uniform sampler2D sprites : source_color, filter_nearest, repeat_disable;
uniform vec3 tint : source_color = vec3(1.);
uniform vec3 hit_hue : source_color = vec3(1.,.8,.53);
uniform float flash = 0.0;
uniform float cloth = 0.;
uniform bool player=false;
uniform bool rubbing_master=false;

void fragment() {
    vec4 cell=fitted(texture(sprites,UV),UV,textureSize(sprites,0));
    if(cell.a<.5) discard;
    vec3 paint=cell.rgb*tint;
    if(rubbing_master){
        // Celadon scarf and rice-paper overcoat. Preserve black contours,
        // skin, sword and the independent late red/white/gold flash below.
        float scarf=smoothstep(.034,.132,paint.r-2.4*paint.g);
        float robe=smoothstep(.009,.051,paint.b-paint.r)*smoothstep(.016,.055,paint.b);
        vec3 bleached=vec3(.78,.98,.92)*pow(max(paint.b,.001),.73);
        paint=mix(paint,bleached,robe*.77);
        paint=mix(paint,vec3(.088,.71,.594)*paint.r,scarf);
    }
    // Reflectance falls off on pale paper and vermilion. Keep the darkest ink
    // legible in shadow without removing the lamp and sun colour on the cloth.
    float midday=(1.-night)*max(0.,1.-.52*sunset-.59*wetness);
    float peak=max(max(paint.r,paint.g),paint.b);
    float lightness=dot(paint,vec3(.27,.61,.12));
    paint=mix(vec3(lightness),paint,.876);
    vec3 pigment=paint*(.89-.187*midday)/(1.+peak*.21);
    ALBEDO=pigment*(1.+cloth);
    vec3 lit=pow(paint,vec3(.708))*(player ? .167 : .115);
    EMISSION=lit*(1.+night*.47)+hit_hue*flash*mix(.09,1.,smoothstep(.03,.31,lightness));
    ROUGHNESS=1.;
    NORMAL=normalize((VIEW_MATRIX*vec4(0.,.80,.60,0.)).xyz);
}

