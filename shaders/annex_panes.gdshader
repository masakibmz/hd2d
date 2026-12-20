shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled, depth_draw_never;
global uniform float wind_clock;
global uniform float sunset;
global uniform float night;
global uniform float wetness;
uniform sampler2D vapour : repeat_enable,filter_linear_mipmap;
varying vec3 wp;

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float streak(float u,float y,float t,float density){
	float i=floor(u*density);
	float offset=fract(sin(i*77.362)*8391.137);
	float line=abs(fract(u*density)-.5);
	float head=fract(y*.718+t*(1.274+.517*offset)+offset*19.);
	float d=1.-smoothstep(.029,.067+fwidth(u)*density,line);
	return d*(1.-smoothstep(.0,.129,head))*smoothstep(.41,.85,offset);
}
void fragment(){
	vec2 p=vec2(wp.x+wp.z,wp.y);
	vec3 vapor=texture(vapour,p*.151-vec2(wind_clock*.009,0.)).rgb;
	vec3 tone=mix(vec3(.331,.483,.482),vec3(.731,.332,.109),sunset);
	tone=mix(tone,vec3(.021,.058,.12),night);
	float breeze=p.x-p.y*.091;
	float rain=streak(breeze,p.y,wind_clock,9.)+.623*streak(breeze+.224,p.y,wind_clock*1.133,13.);
	float level=.657*night+.196*sunset+wetness*.311;
	float weight=clamp(level*(.874+.183*vapor.b)+.21*rain*wetness,0.,.916);
	ALBEDO=tone*(.634+.357*vapor.g)+vec3(.13,.16,.18)*rain*wetness;
	ALPHA=weight;
}

