shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D brush : filter_linear_mipmap, repeat_enable;
uniform int theme=0;
global uniform float night;

float stroke(vec2 p,vec2 a,vec2 b,float w){
	vec2 d=b-a;
	float t=clamp(dot(p-a,d)/dot(d,d),0.,1.);
	return 1.-smoothstep(w*.35,w,length(p-a-d*t));
}
float climb(float u,float ph){
	return .087*sin(7.*u+ph)+.048*sin(15.3*u+ph*3.)+.024*sin(27.*u+ph)+.01*cos(58.4*u+ph);
}
void fragment(){
	vec2 p=UV;
	p.y=1.-p.y;
	vec3 wash=texture(brush,p*.53+.1).rgb;
	float feather=texture(brush,p*vec2(4.2,.9)).x;
	float powder=texture(brush,p*vec2(8.,4.)).y;
	float salt=texture(brush,p*vec2(12.,16.)).x;
	float eff=(feather-.5)*.043+(powder-.5)*.023+(salt-.5)*.011;
	vec3 paper=vec3(.846,.683,.429);
	vec3 blue=vec3(.035,.103,.106);
	vec3 ink=vec3(.024,.038,.036);
	vec3 col=mix(paper,vec3(.406,.505,.401),smoothstep(.33,1.,p.y)*.68);
	vec2 sun=(p-vec2(.694,.734))*vec2(1.76,1.);
	col=mix(col,vec3(.712,.132,.038),(1.-smoothstep(.107,.112,length(sun)+eff*.2))*.96);
	for(int i=0;i<5;i++){
		float rank=float(i);
		float h=.501-rank*.105+climb(p.x*1.32+rank,rank*1.18)+climb(p.x*.62,rank*3.95)+eff;
		h+=.186*pow(abs(p.x-.5)*2.,1.42);
		float a=(1.-smoothstep(h-.026,h+.002,p.y))*(.26+rank*.175);
		float dry=clamp(1.-abs(h-p.y)*3.+(feather-.5)*.45,.12,1.);
		col=mix(col,mix(blue,ink,rank*.234),a*dry);
	}
	for(int i=0;i<4;i++){
		float f=float(i);
		vec2 w=p-vec2(.611-f*.08,.617+sin(f*1.1)*.05);
		float wing=stroke(w,vec2(-.022,.015),vec2(0.),.004)+stroke(w,vec2(0.),vec2(.022,.023),.004);
		col=mix(col,ink,min(1.,wing)*.92);
	}
	float redseal=step(.069,p.x)*step(p.x,.1)*step(.718,p.y)*step(p.y,.808);
	col=mix(col,vec3(.44,.038,.025),redseal*smoothstep(.23,.52,feather));
	ALBEDO=col*(.89+wash.b*.16+(salt-.5)*.11);
	EMISSION=ALBEDO*(.075+.086*night);
	ROUGHNESS=.98;
}
