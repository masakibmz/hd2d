shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;
// The RGB channels are relief, absorbency and the grain of a dry brush.
// UV.x measures distance *behind* a three-dimensional edge, UV.y is the
// distance along it. Every point on the ridge belongs to the curved mesh.
uniform sampler2D paper : filter_linear, repeat_enable;
instance uniform vec4 pass_info = vec4(0., 1., 0., 0.);
varying float sweep;
varying float local_time;
varying float birth;

void vertex() {
	float age=pass_info.x;
	float k=pass_info.z;
	float s=UV.y;
	float wake=max(0., UV.x);
	sweep=s;
	local_time=age;
	birth=1.;
	// A long stroke viewed down the street can collapse to a line. Bank
	// its depth towards the free shoulder as the travel axis turns away
	// from the side view. Both the tip and the wake still live in 3-D.
	vec3 aim=MODEL_MATRIX[0].xyz;
	float turn=smoothstep(.19,.99,abs(aim.z));
	float along=VERTEX.x;
	float bank=sign(aim.z)*(aim.x<0.? -1.:1.);
	if(k<2.5) {
		float roll=sin(5.4*age+k*2.7)*.118;
		float billow=sin(14.*age+8.*s-6.*wake+k)*wake;
		VERTEX.x+=roll*(2.*s-1.)+.087*billow;
		VERTEX.z+=.22*billow+roll*(1.-2.*s);
		VERTEX.y+=.11*billow+.075*sin(5.6*age+k*3.)*s;
		float slope=k==1. ? -1. : 1.;
		VERTEX.z=mix(VERTEX.z,VERTEX.z*bank*slope*(k==2.?1.48:1.59),turn);
		VERTEX.x-=turn*(k==2.?1.16:.76)*(s-.57);
		// As steel leaves the hand, expose the trailing pigment only
		// over the distance actually flown. Never print it behind the arm.
		float unfurl=smoothstep(.0,k==2.?.134:.084,age);
		VERTEX.x*=1.-(1.-unfurl)*.72*smoothstep(-.02,1.16,-along);
		birth=smoothstep(-.19,.45,VERTEX.x+age*13.45+.32);
	} else {
		// The sweep only travels outward after the instant of impact.
		float push=1.-pow(1.-min(1.,pass_info.w),3.);
		VERTEX.x+=push*(k==5.? .46 : .15);
		VERTEX.y+=.137*push*(k==4.?-1.:1.)*s;
		if(k==3. || k==4.){
			float lift=k==3.?1.:-1.;
			float side=sign(aim.z)*lift;
			VERTEX.z=mix(VERTEX.z,VERTEX.z*side*(k==3.?2.15:1.68),turn);
			VERTEX.x=mix(VERTEX.x,.62+(.76-.69*lift)*(s-.5)+.43*sin(s*3.14159)-.94*wake,turn);
			VERTEX.y+=turn*.18;
		}
		if(k==5.)VERTEX.z-=sign(aim.z)*turn*(.22+.28*s);
	}
}

float ridge(float d,float width,float aa){
	return 1.-smoothstep(max(0.,width-aa),width+aa,abs(d));
}
void fragment(){
	float k=pass_info.z;
	float age=local_time;
	float q=pass_info.w;
	bool wave=k<2.5;
	bool large=k==2.;
	bool gild=k==6.;
	bool point=k==5.;
	float t=sweep;
	float d=UV.x;
	float x=max(0.,d);
	float edge=max(0.,4.*t*(1.-t));
	float pressure=pow(edge,.73)*(.77+.36*t);
	float aa=clamp(.52*fwidth(d),.0007,.039);
	float advect=(wave?age:.24*q);
	vec2 flow=vec2(x*.79-advect*.93+k*.31, t*.83-k*.213);
	vec3 noise=texture(paper,flow).rgb;
	vec3 wash=texture(paper,flow*vec2(.91,1.23)+vec2(.48,.127)+(noise.rg-.5)*.195).rgb;
	float taper=pressure*(.945+.095*noise.g);
	float fibre_pos=t-.223*x*(t-.53)+.045*x*sin(t*12.+k*1.37)+.048*x*(wash.r-.5);
	vec3 bristle=texture(paper,vec2(.56*x-advect*1.09,.72*fibre_pos+k*.196+advect*.012)).rgb;
	float dry=bristle.b*.78+bristle.g*.22;
	float rim=(k==0.?.013:k==1.?.019:large?.012:k==3.?.025:k==4.?.033:point?.051:.032);
	float width=rim*taper*(wave?1.:1.-.65*q);
	float jag=(noise.g-.5)*.008*pressure;
	float cut=d+jag;
	float white=ridge(cut,width,aa);
	float shade=ridge(cut+.013*taper,.025*taper,aa);
	float fillet=ridge(cut-.048*taper,.009*taper,aa)*smoothstep(.35,.63,bristle.g);
	float gold=ridge(cut+.048*taper,.021*taper,aa);
	// Pigment deposited under pressure, interrupted by white paper fibres.
	float ink_len=(large?.34:k==1.?.21:wave?.278:gild?.44:.29);
	float band=x/(.01+ink_len*taper);
	float stain=1.-smoothstep(.27,1.64,band+1.13*(wash.r-.48)+1.22*(dry-.49));
	stain*=smoothstep(-.008,.026,d);
	float whisk=smoothstep(.49,.76,dry+.24*wash.g-.1);
	whisk*=1.-smoothstep(.028,.83,x/(.09+taper));
	whisk*=smoothstep(.016,.128,x);
	float flick=ridge(d-taper*(.087+.047*sin(4.6*t+k)),.003+rim*.18,aa);
	flick*=smoothstep(.37,.62,noise.g+.12*wash.g);
	float chalk=smoothstep(.72,.938,bristle.b+.19*(wash.r-.46));
	chalk*=smoothstep(.019,.13,x)*(1.-smoothstep(.055,.82,x/(.19+taper)));
	chalk*=smoothstep(.26,.76,noise.r*.47+wash.g*.36+bristle.r*.17);
	float cloud=0.;
	float vein=0.;
	if(large || gild){
		float speed=large?1.07:.97;
		vec2 domain=vec2(.82*x-advect*speed,.63*t+.033*advect);
		vec2 drift=texture(paper,domain*.51+vec2(.32,.13)).rr;
		drift.y=texture(paper,domain*.54+vec2(.86,.42)).r;
		domain+=(drift-.5)*(.105+.14*x);
		vec3 pool=texture(paper,domain).rgb;
		float curl=texture(paper,domain*1.42+vec2(.237,.414)+.16*(vec2(pool.r,drift.x)-.5)).r;
		float vapour=mix(pool.r,curl,.41)+.039*(pool.g-.5);
		vein=(.29+smoothstep(.4,.78,curl)*.71)*(1.-smoothstep(.59,1.,x));
		cloud=smoothstep(.27,.63,vapour-.35*x+.22*edge)*smoothstep(.032,.18,x);
		cloud*=smoothstep(.05,.33,edge)*(1.-smoothstep(.53,.98,x));
		if(large){
			float ink_rim=ridge(vapour-.39-.17*x,.021,.045);
			vein+=.49*ink_rim;
			whisk*=.9-.33*smoothstep(.29,.94,x);
		}
	}
	float strength=large?.95:k==1.?.59:k==3.?.46:gild?.94:.87;
	float tooth=max(stain,whisk*.93)*strength;
	float body=max(max(tooth,.87*cloud),shade*.76);
	float light=max(max(white,.67*fillet),max(.63*flick,.73*chalk));
	float heat=gild?max(gold,.82*fillet):large?fillet*.46:0.;
	vec3 base=mix(vec3(.003,.005,.01),vec3(.157,.181,.209),vein*(1.-tooth));
	base=mix(base,vec3(.052,.071,.077),bristle.g*.14);
	vec3 edge_light=mix(vec3(1.44,1.75,1.94),vec3(2.5,1.34,.38),gild?.95:0.);
	vec3 streak=mix(vec3(.85,1.02,1.08),edge_light,white);
	float opacity=max(body,max(light,heat));
	vec3 rgb=mix(base,vec3(2.7,.64,.052),heat);
	rgb=mix(rgb,streak,light/max(light,opacity+.001));
	// A narrow optical glint stays attached to the honed edge. No disc.
	float glint=.21*exp(-abs(cut)*42.)*taper;
	opacity=max(opacity,glint);
	rgb+=edge_light*glint;
	float head=wave?smoothstep(.0,.066,age)*.22+.78:min(1.,.74+q*1.63);
	float tail=wave?0.:q*q*.91;
	float ends=smoothstep(.0,.049,t)*(1.-smoothstep(.935,1.,t));
	float outline=(1.-smoothstep(.93,1.,x))*smoothstep(-.103,-.041,d);
	float alpha=pass_info.y*opacity*ends*outline*birth;
	alpha*=smoothstep(tail-.12,tail+.04,t)*(1.-smoothstep(head-.065,head+.015,t));
	ALBEDO=rgb;
	ALPHA=alpha;
}
