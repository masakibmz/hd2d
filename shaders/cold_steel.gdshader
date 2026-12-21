shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;
#include "sword_dyes.gdshaderinc"

// UV.y grows from the open, evaporating root to the point. The body
// has no scabbard or fittings, only a spine held together by filaments.
instance uniform vec4 spirit = vec4(0.); // clock, note, impulse, outbound
void vertex() {
	float flow = spirit.x*3.9+dye.y*3.04;
	float heel = 1.-smoothstep(.045,.57,UV.y);
	VERTEX.x += heel*(.051*sin(flow+UV.y*12.)+.042*cos(flow*.73+UV.y*7.));
	VERTEX.z += heel*(.05*sin(flow+UV.y*6.9));
}

void fragment() {
	Pigment p = pigment();
	float u = UV.y;
	float x = UV.x;
	float lit = spirit.y;
	float pulse = spirit.z;
	float jet = spirit.w;
	float t = spirit.x*(dye.x==2. ? 1.36 : dye.x==1. ? .84 : 1.);
	float salt = dye.y*1.72;
	float aa = clamp(.54*fwidth(x),.001,.21);
	float tail = 1.-smoothstep(.16,.61,u);
	vec3 cloud = texture(paper,vec2(u*.53-t*.25,salt+x*.32+t*.083)).rgb;
	float shift = tail*(.094*sin(14.*u+t*4.2+salt)+.18*(cloud.r-.5));
	vec3 fibres = texture(paper,vec2(u*.49-t*.63,salt+(x+shift)*.093+.035*cloud.r+t*.018)).rgb;
	vec3 curl = texture(paper,vec2(u*.17-t*1.04,x*.054+.024*cloud.r+salt+.078)).rgb;
	float dry = .53*fibres.b+.28*curl.b+.19*cloud.g;
	float bend = shift*.57+.005*sin(t*5.-u*8.);
	float d = x+bend;
	float a = abs(d);
	float shape = dye.x==1. ? 1.43 : dye.x==2. ? .85 : 1.;
	float point = 1.-smoothstep(.79,1.,u);
	float span = (.287-.112*u)*shape*(.84+.16*lit);
	span *= mix(.037,1.,point)*(.97+.105*cloud.r);
	float step_in = smoothstep(.11,.47,u+.148*(fibres.r-.5));
	float body = hair(d,span,aa)*step_in;
	float vapor = 1.-smoothstep(.07,.82,a + .29*(.5-cloud.r));
	float split = (1.-u)*(.36+.13*sin(12.*u+salt-t*5.));
	float scatter = mix(.063,.33,tail);
	float lengthwise = x+shift+scatter*(cloud.r-.5);
	float rib = hair(lengthwise+span*.67,.022,aa)*smoothstep(.26,.64,fibres.g);
	float wisp = hair(lengthwise-(.042+split+.24*tail),.014+tail*.014,aa);
	float counter = hair(lengthwise+span+.21*tail+.067*sin(11.*u-t*4.),.023,aa);
	float feather = max(wisp,counter)*smoothstep(.18,.61,cloud.r+.33*curl.b);
	// Negative space between the sharp, saturated edge, the pale
	// shoulder and three wandering ribs preserves the transparent middle.
	float flute = smoothstep(.42,.73,dry+.17*(cloud.r-.5));
	float ridge = hair(d,.018+.012*lit+.008*pulse,aa)*smoothstep(.21,.58,u);
	float bevel = hair(a-span,.012+.007*lit,aa)*step_in;
	float seal = smoothstep(.819,.99,u);
	float hot = .4+.31*lit+.26*pulse;
	float fire = max(ridge*(.78+.22*flute),bevel*(.27+.43*flute));
	float frost = max(fire,body*seal*.77);
	float root = smoothstep(.003,.3,u+.077*(dry-.5));
	float haze = vapor*(.19+.21*lit+.072*flute)*root*(1.-smoothstep(.77,1.,u));
	float threads = max(rib*.77,feather*.81)*(1.-smoothstep(.66,.934,u));
	threads = max(threads,flute*vapor*.54*(1.-smoothstep(.54,.94,u)));
	float stain = body*(.35+.27*lit+.31*flute);
	float alpha = max(haze,max(stain,threads));
	float tint = clamp(.75*flute+.25*threads+.18*lit+.12*seal,.0,1.);
	vec3 coat = mix(p.deep,p.mid,.14+.86*tint);
	coat = mix(coat,p.silk,clamp(.17*flute+.81*threads+.16*lit*body,.0,1.));
	coat = mix(coat,p.deep,.38*smoothstep(.02,.16,d)*body*(1.-seal));
	alpha = alpha+(1.-alpha)*frost;
	vec3 crest = mix(p.silk,p.glint,clamp(hot*(.38+.48*ridge+.31*seal)+pulse*.42,0.,1.));
	ALBEDO = mix(coat,crest,frost/(alpha+.001));
	float ends = root*(1.-smoothstep(.985,1.,u))*(1.-smoothstep(.71,1.,a));
	ALPHA = clamp(alpha*ends*dye.z*(.79+.22*lit+.13*pulse+.24*jet),0.,1.);
}
