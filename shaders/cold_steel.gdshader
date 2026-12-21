shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;
#include "sword_dyes.gdshaderinc"
#include "jian.gdshaderinc"

instance uniform vec4 spirit=vec4(0.); // clock, readiness, impulse, flight
void fragment() {
	Pigment p=pigment();
	float u=UV.y;
	float x=UV.x;
	float lit=spirit.y;
	float pulse=spirit.z;
	float tooth=texture(paper,vec2(.43*u,x*.27+dye.y*.32)).g;
	vec4 body=forged_jian(p,u,x*2.68,lit,pulse,tooth);
	float jet=spirit.w;
	float hairline=hair(x,.084,.6*fwidth(x))*smoothstep(.02,.81,u);
	float halo=(1.-smoothstep(.0,.67,abs(x)))*sin(u*3.14159)*lit;
	vec3 c=mix(body.rgb,p.glint,jet);
	float a=mix(max(body.a*(.69+.31*lit),halo*.21),hairline,jet);
	ALBEDO=c;
	ALPHA=clamp(a*dye.z,0.,1.);
}
