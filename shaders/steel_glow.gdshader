shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_add;
uniform sampler2D film : source_color, filter_nearest, repeat_disable;
void fragment(){
    vec4 p=texture(film,UV);
    ALBEDO=p.rgb*COLOR.rgb*2.5;
    ALPHA=p.a*COLOR.a;
}
