shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;
// Distant layered silhouettes rendered from the same grain field as the stone.
global uniform float night;
global uniform float sunset;
global uniform float wetness;
global uniform float wind_clock;
uniform sampler2D variation : repeat_enable, filter_linear_mipmap;
float mound(float x,float y){
	float s=x*.135+y*2.72;
	float t=sin(s)+.63*sin(s*2.36+y)+.323*cos(s*4.65-y*1.69);
	t+=.241*cos(s*7.421)+.113*cos(s*18.4+y*1.3)+.034*sin(s*33.431);
	return t;
}
float stroke(vec2 p,vec2 a,vec2 b){
	vec2 d=b-a;
	float t=clamp(dot(p-a,d)/max(.00001,dot(d,d)),0.,1.);
	return 1.-smoothstep(.018,.055,length(p-a-d*t));
}
void fragment(){
	vec2 p=vec2((UV.x-.5)*131.,(1.-UV.y)*48.-34.);
	float d=texture(variation,p*vec2(.029,.086)+wind_clock*.00127).x;
	float paper=texture(variation,p*.133).y;
	vec3 sky=vec3(.57,.726,.703),sunlight=vec3(.968,.826,.631);
	vec3 far=vec3(.166,.312,.325);
	vec3 near=vec3(.036,.146,.152);
	sky=mix(sky,sunlight,.68*exp(-abs(p.y+7.)*.37));
	vec3 color=sky*.92;
	for(int i=0;i<6;i++){
		float rank=float(i);
		float height=-7.6-rank*1.95;
		height+=(1.58+.41*rank)*mound(p.x*(.9+rank*.086),rank-.1);
		height+=max(.0,abs(p.x)-9.)*.193+(paper-.5)*.37;
		if(p.y<height){
			float t=clamp(.18*rank,0.,1.);
			float m=texture(variation,p*vec2(.19,.044)+rank*.409).z;
			float v=texture(variation,p*vec2(.024,.293)-wind_clock*.0021).r;
			float stripes=pow(1.-clamp(abs(p.y-height)*.109,0.,1.),1.22);
			float fog=clamp(.47-stripes*.33+d*.18+v*.13,.17,.79);
			vec3 crag=mix(far,near,t)*(.73+m*.51+(paper-.52)*.115);
			color=mix(crag,sky,fog*(1.-.56*t));
		}
	}
	vec3 a=mix(color,vec3(1.,.637,.362)*color*1.16,sunset);
	a=mix(a,color*vec3(.12,.194,.324),night);
	a=mix(a,vec3(.65,.76,.79)*dot(a,vec3(.29,.59,.12)),wetness*.56);
	// Swifts in the gap above the clouds.
	for(int i=0;i<5;i++){
		float k=float(i);
		float flap=sin(k*3.+wind_clock*4.1)*.122;
		vec2 bird=p-vec2(mod(wind_clock*1.19+29.,63.)-31.-k*.832,-10.011+sin(k*3.71)*.263+.122*k+.17*sin(wind_clock*.76+k));
		float outline=stroke(bird,vec2(-.29,.07+flap),vec2(0.))+stroke(bird,vec2(0.),vec2(.272,.127+flap));
		a=mix(a,a*.234,min(1.,outline)*.714);
	}
	ALBEDO=a*.53;
}
