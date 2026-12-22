shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;
uniform sampler2D steel : source_color, filter_linear, repeat_disable;
instance uniform vec4 dye = vec4(0.,0.,1.,0.);
instance uniform vec4 spirit = vec4(0.); // clock, light, impulse, flight

void vertex() {
	// The low arc projects below the boots. Move the plane along its view
	// rays just enough to clear the court; the screen silhouette is unchanged.
	float bottom=MODEL_MATRIX[3].y-.64*abs(MODEL_MATRIX[1].y)-.20*abs(MODEL_MATRIX[0].y);
	float pull=clamp((dye.w+.084-bottom)/max(.01,INV_VIEW_MATRIX[3].y-bottom),0.,.5);
	vec3 view_pos=(MODELVIEW_MATRIX*vec4(VERTEX,1.)).xyz;
	POSITION=PROJECTION_MATRIX*vec4(view_pos*(1.-pull),1.);
}

void fragment() {
	// Four phases per light state, three independent outlines per sword.
	float phase=mod(spirit.x*4.2+dye.y*1.37,4.);
	vec2 atlas_uv=(vec2(floor(phase),3.*dye.x+dye.y)+clamp(UV,vec2(.003,.006),vec2(.997,.994)))/vec2(8.,9.);
	vec4 resting=texture(steel,atlas_uv);
	vec4 charged=texture(steel,atlas_uv+vec2(.5,0.));
	float lit=spirit.y;
	vec4 body=mix(resting,charged,lit);
	float pulse=spirit.z;
	float glint=smoothstep(.80,1.,cos(24.*UV.x-6.5*spirit.x+dye.y));
	vec3 color=dye.x<.5?vec3(.060,.975,.848):(dye.x<1.5?vec3(1.,.687,.168):vec3(1.,.117,.159));
	ALBEDO=mix(body.rgb,color,lit*.32)*(.93+.38*lit+.54*pulse+.21*glint+.22*spirit.w);
	ALPHA=clamp(body.a*dye.z*(.9+.1*lit)*mix(.5,1.,smoothstep(.18,.92,body.a)),0.,1.);
}
