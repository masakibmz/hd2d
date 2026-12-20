shader_type spatial;
render_mode blend_add, unshaded, cull_disabled, depth_draw_never, fog_disabled;

void fragment() {
	vec2 d=UV*2.-1.;
	float r=dot(d,d);
	float falloff=max(0.,1.-r);
	float hot=exp(-r*13.)*.57+falloff*falloff*falloff*.31;
	ALBEDO=pow(COLOR.rgb,vec3(2.2))*2.55;
	ALPHA=hot*COLOR.a*(1.-smoothstep(.56,1.,r));
}
