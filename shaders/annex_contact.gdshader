shader_type spatial;
render_mode cull_disabled,depth_draw_never,unshaded,fog_disabled;
// Soft local occlusion stays anchored below the timber when the sun goes down.
void fragment(){
	vec2 p=UV*2.-1.;
	float edge=max(0.,1.-dot(p,p));
	ALBEDO=vec3(.0016,.0012,.0013);
	ALPHA=edge*edge*edge*COLOR.a;
}

