shader_type spatial;
render_mode cull_disabled, specular_disabled;
global uniform float wetness;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;

void fragment() {
	vec2 p=UV*2.-1.;
	vec3 fleck=texture(grain,p*3.8).rgb;
	float r=length(p);
	float a=atan(p.y,p.x+.0001);
	float age=.55*fleck.g+.31*fleck.b+.35*texture(grain,p*1.65).r;
	// Three dry cuts sweep in from the rim. The uncarved centre stays clear.
	float u=fract(a*(1.5/3.14159265)+.426);
	float taper=smoothstep(.02,.09,u)*(1.-smoothstep(.38,.97,u));
	float arc=abs(r-(.678+.11*sin(2.91*u)+.11*u));
	float line=min(abs(r-.96)-.005,abs(r-.91)-.011);
	line=min(line,arc-.037*taper);
	line=min(line,abs(arc-.061)-.007*taper);
	float nick=abs(fract(a*(12./3.14159265)+.5)-.5);
	if(nick<.044 && r>.88 && r<.957) line=-.01;
	if(line>0. || age<.439)discard;
	ALBEDO=mix(vec3(.043,.065,.073),vec3(.282,.201,.098),smoothstep(.43,.96,age))*(1.-wetness*.34);
	ROUGHNESS=.79-wetness*.4;
}
