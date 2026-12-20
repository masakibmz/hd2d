shader_type spatial;
render_mode cull_disabled,diffuse_burley,specular_disabled;
global uniform float wind_clock;
global uniform float breeze;
global uniform float night;
global uniform float sunset;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
varying vec3 wp;
varying vec3 dye;
void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	dye=pow(max(COLOR.rgb,vec3(.001)),vec3(2.18));
	float gust=sin(dot(wp.xz,vec2(.76,.42))-wind_clock*1.36)+.37*sin(dot(wp.xz,vec2(-1.3,.84))-wind_clock*2.12+1.5);
	VERTEX.x+=gust*.037*breeze;
	VERTEX.z+=sin(wind_clock*1.9+wp.y*3.+wp.x)*.037*.28*breeze;
	VERTEX.y+=sin(wind_clock*1.56+wp.x*1.72+wp.z)*.037*.26;
}
void fragment(){
	vec3 fleck=texture(grain,wp.xy*2.571+wp.zz*vec2(.637,.132)).rgb;
	float rim=min(1.,abs(dot(normalize(NORMAL),normalize(VIEW))));
	float lit=rim*rim;
	float fiber=.862+.161*fleck.g+.106*fleck.r;
	float flicker=1.+.027*sin(wind_clock*3.8+wp.x)+.014*sin(wind_clock*8.226+wp.z*1.472);
	vec3 paper=dye*fiber;
	ALBEDO=paper*(.329+.329*rim);
	vec3 flame=mix(paper*vec3(1.,.657,.514),vec3(1.,.323,.058),lit*.716);
	EMISSION=flame*(.283+1.64*night+.756*sunset)*(.576+.525*lit)*flicker*fiber;
	ROUGHNESS=1.;
}

