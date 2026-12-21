shader_type spatial;
render_mode unshaded, fog_disabled, cull_disabled;
global uniform float night;
global uniform float sunset;
global uniform float wetness;
global uniform float wind_clock;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
varying vec2 paper;

void vertex() {
	vec3 world=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	paper=vec2(world.x,dot(world,vec3(0.,.82903757,-.55919290)));
}

void fragment() {
	vec2 p=paper;
	vec3 fiber=texture(grain,p*.287).rgb;
	vec3 stone=texture(grain,p*vec2(.112,.031)).rgb;
	float t=wind_clock*.033;
	vec3 fog=texture(grain,p*vec2(.021,.143)+vec2(-t*.074,0.)+stone.xy*.076).rgb;
	float strands=texture(grain,p*vec2(.054,.381)+vec2(-t*.203,0.)+fog.gb*.26).g;
	vec3 pale=mix(vec3(.735,.867,.799),vec3(.987,.678,.411),sunset);
	vec3 deep=mix(vec3(.026,.094,.112),vec3(.132,.068,.086),sunset);
	float frost=smoothstep(-.1,1.,.38*fog.g+.40*fog.b+.53*strands);
	vec3 wash=pale*(.78+.24*frost+.06*fiber.x);
	// Broken outlines, fluted faces and unpainted runs of cloud between ranges.
	for(int j=0;j<5;j++) {
		float k=float(j);
		float x=p.x*(.166+.026*k)+k*5.79;
		float hill=sin(x)+.59*cos(x*2.36+k)+.31*sin(x*4.73+1.9);
		float ridge=20.5-3.94*k+(2.21+.15*k)*hill+1.82*(stone.x-.5)+.72*(fiber.g-.5);
		float dy=ridge-p.y;
		float ink=.245+.171*k;
		float face=.70+.32*stone.y+.27*stone.z+.073*fiber.b;
		float cloud=smoothstep(.3,8.7,dy+frost*2.)*(.25+.59*frost);
		vec3 color=mix(pale,deep,ink)*face;
		wash=mix(wash,mix(color,pale*.947,cloud),smoothstep(-.1,.1,dy));
	}
	wash=mix(wash,pale,.16*strands+.12*fog.g);
	wash=mix(wash,vec3(.65,.80,.94)*dot(wash,vec3(.24,.63,.13)),wetness*.64);
	wash*=mix(vec3(1.),vec3(.083,.169,.278),night);
	ALBEDO=wash*(.60-.115*wetness);
}
