shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_schlick_ggx;
uniform sampler2D salt : repeat_enable, filter_linear_mipmap_anisotropic;
varying vec3 wp;
varying vec3 dye;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	dye=pow(max(COLOR.rgb,vec3(.0001)),vec3(2.17));
}
void fragment(){
	// Flecks of iron in the kiln glaze, with a faint horizontal potter's mark.
	vec2 q=wp.xy+wp.zz*vec2(.574,.0617);
	vec3 slip=texture(salt,q*2.425).rgb;
	vec3 grit=texture(salt,q*7.411).rgb;
	float fine=sin((wp.y+slip.b*.002)*194.)*(1.-smoothstep(.005,.028,fwidth(wp.y)));
	float glaze=smoothstep(.35,.684,slip.b*.59+grit.r*.42);
	float line=smoothstep(.685,.841,grit.y)*.084;
	ALBEDO=dye*(.962+.034*fine+.18*(slip.g-.5)+.107*(grit.b-.5)-line);
	ROUGHNESS=.376+.164*glaze+.13*grit.g;
	SPECULAR=.303+.076*glaze;
	// Slight mottling along the changing clay surface, strongest in lamplight.
	NORMAL_MAP=vec3(.5+(grit.r-.5)*.029,.5+fine*.012+(slip.g-.5)*.069,1.);
	NORMAL_MAP_DEPTH=.67;
}

