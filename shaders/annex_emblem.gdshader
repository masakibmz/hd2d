shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
global uniform float wetness;
global uniform float night;
uniform sampler2D grain : repeat_enable,filter_linear_mipmap;
uniform sampler2D stone : source_color, repeat_enable,filter_linear_mipmap;
float line(float x,float w){return 1.-smoothstep(.7*w,w,abs(x));}
void fragment(){
	vec2 p=UV*2.-1.;
	vec3 wash=texture(grain,UV*.96).rgb;
	float spot=texture(grain,UV*6.22).x;
	float a=atan(p.y,p.x);
	float r=length(p);
	// Later Heaven order, clockwise from east. Bit zero is the outer line.
	float order[8]=float[8](4.,3.,5.,0.,6.,7.,2.,1.);
	float motif=line(r-.985,.006)+line(r-.948,.012)+line(r-.626,.007)+line(r-.558,.009)+line(r-.514,.004);
	float ray=floor(4.*a/3.14159265+.5);
	float code=order[int(mod(ray+8.,8.))];
	float angle=3.14159265*ray*.25;
	vec2 unit=vec2(cos(angle),sin(angle));
	vec2 t=vec2(dot(p,unit),dot(p,vec2(-unit.y,unit.x)));
	for(int i=0;i<3;i++){
		float filled=step(.5,mod(floor(code/pow(2.,float(i))),2.));
		float width=mix(.18,.141,float(i)/3.);
		motif+=line(t.x-.873+float(i)*.081,.021)*step(abs(t.y),width)*max(filled,step(.035,abs(t.y)));
	}
	float seal=line(r-.405,.009);
	float spiral=length(p-vec2(0.,sign(p.x)*.203));
	seal+=step(r,.403)*line(spiral-.203,.006);
	seal+=line(length(p-vec2(0.,sign(p.y)*.203))-.052,.009);
	float decay=.44*spot+.44*wash.y+.28*wash.r;
	if(motif+seal<.16 || decay<.366)discard;
	vec3 rock=texture(stone,UV*1.79).rgb;
	vec3 base=mix(vec3(.033,.046,.032),vec3(.212,.132,.068),smoothstep(.36,.76,decay));
	ALBEDO=mix(rock,base,.84)*(.84+.18*wash.r)*(1.-wetness*.26);
	EMISSION=vec3(.027,.041,.056)*ALBEDO*(.47+.53*night);
	ROUGHNESS=.674-.363*wetness;
}
