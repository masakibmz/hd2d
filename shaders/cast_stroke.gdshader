shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
uniform float gain=1.;
void fragment(){
    ALBEDO=pow(max(COLOR.rgb,vec3(0.)),vec3(2.2))*gain;
    ALPHA=COLOR.a;
}

