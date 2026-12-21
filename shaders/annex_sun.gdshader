shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, depth_test_disabled, fog_disabled, blend_add;
// Trace a short luminous path through the open transoms. Lit shafts terminate
// against the actual room depth, including the characters and the teapot shelf.
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest, repeat_disable;
uniform sampler2D flecks : filter_linear_mipmap, repeat_enable;
uniform vec3 direction=vec3(1.,-.9,.72);
global uniform float night;
global uniform float sunset;
global uniform float wetness;
global uniform float wind_clock;
varying vec2 uv;
void vertex(){
	uv=UV;
	POSITION=vec4(VERTEX.xy,1.,1.);
}
float pulse(float x,float halfwidth,float feather){
	return 1.-smoothstep(halfwidth-feather,halfwidth+feather,abs(x));
}
float hash(vec2 p){return fract(52.982*fract(dot(p,vec2(.06711056,.00583715))));}
uniform int samples=36;
void fragment(){
	vec2 st=SCREEN_UV;
	float z=textureLod(depth_tex,st,0.).x;
	vec4 ndc=vec4(st*2.-1.,z,1.);
	vec4 p=INV_PROJECTION_MATRIX*ndc;
	vec3 point=(INV_VIEW_MATRIX*vec4(p.xyz/p.w,1.)).xyz;
	vec3 cam=CAMERA_POSITION_WORLD;
	vec3 ray=normalize(point-cam);
	float end=distance(point,cam);
	vec3 a=(vec3(-8.14,0.,-5.5)-cam)/ray;
	vec3 b=(vec3(8.14,4.25,5.46)-cam)/ray;
	vec3 u=min(a,b),v=max(a,b);
	float start=max(0.,max(u.x,max(u.y,u.z)));
	float stop=min(end,min(v.x,min(v.y,v.z)));
	if(stop<=start)discard;
	int N=samples;
	float jitter=hash(floor(FRAGCOORD.xy));
	float step_len=(stop-start)/float(N);
	float haze=0.;
	vec3 beam=vec3(direction.x,mix(direction.y,-.525,sunset),direction.z);
	// A slotted transom casts two brighter fans along the same sun vector.
	// The plane through the beam and view direction stays fixed across rays.
	vec3 crossbar=vec3(-.829*beam.y+.559*beam.z,.829,-.559);
	float side_center=dot(crossbar,vec3(-8.1,2.514,-.41));
	float upper_center=dot(crossbar,vec3(-5.518,4.112,-1.104));
	for(int i=0;i<N;i++){
		vec3 w=cam+ray*(start+step_len*(float(i)+jitter));
		float dx=(w.x+8.1)/beam.x;
		float dz=(w.z+5.54)/beam.z;
		vec3 tx=w-dx*beam,tz=w-dz*beam;
		float y=tx.y;
		float e=.049+.056*dx;
		float bays=pulse(tx.z+2.45,1.72,e)+pulse(tx.z-1.75,1.73,e);
		float bars=abs(fract((tx.z+4.15)/.687)-.5);
		float side=bays*pulse(y-2.262,1.19,e)*(.14+.81*smoothstep(.033,.247,bars));
		float panes=abs(fract((tz.x+7.62)/.66)-.5);
		float back=pulse(tz.x+5.33,2.28,.082+dz*.049)*pulse(tz.y-2.19,1.31,.14+dz*.046);
		back*=.3+.7*smoothstep(.021,.256,panes);
		float depth=exp(-.166*min(dx,dz));
		vec2 upper=(w.xz+beam.xz*(4.112-w.y)/beam.y)-vec2(-5.518,-1.104);
		vec2 slit=vec2(dot(upper,vec2(.9171,.3986)),dot(upper,vec2(-.3986,.9171)));
		float open=pulse(slit.x,.797,.075)*pulse(slit.y+.132,2.48,.135);
		float row=abs(fract((slit.y+2.17)/.684+.5)-.5);
		float col=abs(fract(slit.x/.501+.5)-.5);
		float skylight=open*(.25+.72*smoothstep(.01,.18,row)*smoothstep(.02,.21,col));
		float n=textureLod(flecks,w.xz*.15+wind_clock*.003,1.).r;
		float x=dot(crossbar,w);
		float s=x-side_center+(n-.5)*.031;
		float o=x-upper_center;
		float bleed=.079+dx*.026;
		float light=.33+1.01*pulse(s+.841,.144,bleed)+.58*pulse(s+1.23,.113,bleed);
		light+=.812*pulse(s-1.036,.222,bleed)+1.14*pulse(s-1.667,.156,bleed);
		float bar=.173+.657*pulse(o+.524,.165,.123)+.347*pulse(o-.121,.107,.107);
		haze+=((side*light+back*.46)*depth+skylight*bar)*step_len*(.667+.681*n);
	}
	float volume=(1.-exp(-.434*haze))*.257*(1.-night)*(1.-wetness*.75);
	ALBEDO=mix(vec3(1.,.74,.365),vec3(1.,.42,.18),sunset);
	ALPHA=volume;
}
