shader_type spatial;
render_mode cull_disabled, unshaded, depth_draw_never, fog_disabled;

// Several drifting banks settle between the cliffs and the open platform.
// Their touched edges are depth-faded against the bamboo and stone.
global uniform float wetness;
global uniform float night;
global uniform float sunset;
global uniform float wind_clock;
uniform sampler2D fogmap : repeat_enable, filter_linear_mipmap;
uniform sampler2D silhouette : hint_depth_texture, repeat_disable, filter_nearest;
varying vec3 wp;

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 q=wp.xy+vec2(wp.z*.317,-.046*wp.z);
	float drift=wind_clock*.025;
	vec3 mist=texture(fogmap,q*vec2(.071,.146)+vec2(-drift*.137,drift*.051)).rgb;
	float strand=texture(fogmap,q*vec2(.176,.522)+vec2(-drift*.293,drift*.05)+mist.xy*.166).g;
	float feather=1.-smoothstep(.36,1.,abs(2.*UV.x-1.));
	float w=sin(clamp(UV.y,0.,1.)*3.14159265);
	float spill=.147+.328*mist.r+.317*mist.g+.36*strand;
	float scene_z=texture(silhouette,SCREEN_UV).x;
	vec4 other=INV_PROJECTION_MATRIX*vec4(SCREEN_UV*2.-1.,scene_z,1.);
	float gap=max(0.,VERTEX.z-other.z/max(other.w,.00001));
	float contact=smoothstep(.013,1.148,gap);
	vec3 tone=mix(vec3(.287,.454,.443),vec3(.592,.354,.211),sunset);
	tone=mix(tone,vec3(.031,.079,.126),night);
	tone=mix(tone,vec3(.264,.392,.428)*(.97-.82*night),wetness*.323);
	ALBEDO=tone*(.781+.416*mist.b);
	ALPHA=clamp(feather*w*w*spill*contact*(1.+wetness*.41)*COLOR.a,0.,.69);
}

