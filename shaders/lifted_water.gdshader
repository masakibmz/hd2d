shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
global uniform float night;
global uniform float wetness;
varying float fade;
varying float shine;
void vertex(){
    vec4 bead=INSTANCE_CUSTOM;
    vec2 q=VERTEX.xy;
    q.y*=1.+min(abs(bead.y)*.287,1.18);
    q.x+=q.y*bead.z;
    vec4 camera_space=VIEW_MATRIX*vec4(MODEL_MATRIX[3].xyz,1.);
    POSITION=PROJECTION_MATRIX*(camera_space+vec4(q*bead.x,0.,0.));
    fade=bead.w;
    shine=smoothstep(.01,1.81,-bead.y);
}
void fragment(){
    float r=length(UV*2.-1.);
    vec3 bead=mix(vec3(.802,.945,.938),vec3(.153,.267,.365),night);
    ALBEDO=bead*(1.+shine*.347-wetness*.157);
    ALPHA=(1.-smoothstep(.36,1.,r))*fade;
}
