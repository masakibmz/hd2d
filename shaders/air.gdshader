shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never, fog_disabled;
global uniform float night;
global uniform float wind_clock;
global uniform float wetness;
global uniform float breeze;
global uniform vec2 wind_velocity;
global uniform vec2 wind_lag;
global uniform vec2 wind_tail;
uniform vec2 tracker=vec2(0.);
uniform int kind=0; // 0 dust, 1 blossom, 2 gold, 3 rain, 4 firefly, 5 spray, 6 eaves, 7 stone
varying float amount;
varying float tint;
varying flat float role;
const float tau=6.283185307;
void vertex() {
	vec3 p=MODEL_MATRIX[3].xyz;
	float s=INSTANCE_CUSTOM.r;
	float spin=INSTANCE_CUSTOM.g;
	float t=wind_clock;
	float size=INSTANCE_CUSTOM.b;
	float d=0.;
	float phase=fract(t*.116+s);
	vec3 sh=vec3(0.);
	vec2 down=vec2(0.,-1.);
	float streak=1.;
	tint=spin;
	role=INSTANCE_CUSTOM.a;
	if(kind==0) {
		phase=fract(t*.095+s);
		sh=vec3(sin(t*.79+spin*37.)*.57,2.34*phase,cos(6.28*phase)*.394);
		sh.xz+=(wind_tail*.67+wind_lag*.33)*(.49+phase*.47);
		d=.036*size;
		amount=sin(3.14159*phase)*(.39+.14*sin(t*3.+spin*24.))*mix(1.,.41,night)*mix(1.,.28,wetness);
	} else if(kind==1 || kind==2) {
		phase=fract(t*(.131+.073*spin)+s);
		vec2 prevailing=mix(wind_velocity,wind_tail,smoothstep(.0,.71,phase));
		float flutter=phase*tau*2.64+spin*33.+t*.91;
		float release=smoothstep(.0,.23,phase);
		sh.xz=(.427+.837*phase)*phase*prevailing+
			release*vec2(.266*sin(flutter)+.202*cos(t*.81+s*21.),.229*cos(flutter*.84));
		sh.y=-phase*(.86+.14*phase)*role+.069*release*sin(flutter*1.84);
		d=(.044+.056*size);
		amount=smoothstep(0.,.164,phase)*smoothstep(0.,.072,1.-phase)*.811;
	} else if(kind==3) {
		// Wrap the rain volume around the subject. Individual drops stay in
		// world space when the view pans instead of travelling with the lens.
		vec2 extent=vec2(18.7,13.66);
		p.xz=tracker+mod(p.xz-2.*tracker+extent,extent*2.)-extent;
		float speed=.973+.473*spin;
		float x=t*speed+s;
		phase=fract(x);
		vec2 wind=mix(wind_velocity,wind_lag,.48+spin*.37)*(1.033+.63*s);
		vec3 velocity=vec3(wind.x,-12.3*speed,wind.y);
		sh=velocity*(phase/speed);
		down=normalize((VIEW_MATRIX*vec4(velocity,0.)).xy);
		streak=11.47+spin*6.18;
		float z=-(VIEW_MATRIX*vec4(p+sh,1.)).z;
		// A drop crossing very close to the lens should thin out instead of
		// turning into a solid white stripe across the subject.
		d=.0173*size*clamp(z*.0841,0.,1.);
		amount=smoothstep(0.,.16,phase)*smoothstep(0.,.147,1.-phase)*wetness*(.209+.12*spin)*smoothstep(1.61,6.17,z);
	} else if(kind==4) {
		sh=vec3(1.114*sin(s*19.+t*.69),.697*sin(t*.849+s*29.),cos(t*.72+s*36.));
		d=.148*size;
		amount=night*(.16+.84*pow(.5+.5*cos(t*2.32+s*127.),2.))*(1.-wetness*.881);
	} else if(kind==6 || kind==7) {
		// Solve the same ballistic flight for the bead, its narrow tail,
		// three deflected rebounds and the small ring on the paving.
		float initial=.193+.377*spin;
		float flight=kind==7?.213:(sqrt(initial*initial+19.62*size)-initial)/9.81;
		float period=flight+.421+.779*spin;
		float age=fract(t/period+s)*period;
		float fall=min(age,flight);
		float after=max(0.,age-flight);
		vec2 breeze_at_lip=mix(wind_lag,wind_tail,.56);
		vec2 drift=breeze_at_lip*(.183+.087*spin);
		sh.xz=drift*fall*fall+vec2(0.,.087*fall);
		sh.y=-(initial+4.905*fall)*fall;
		vec3 velocity=vec3(2.*drift.x*fall,-initial-9.81*fall,.087+2.*drift.y*fall);
		if(kind==7) {
			// Incoming streak ends at the same stone as the three beads.
			velocity=vec3(breeze_at_lip.x,-12.3*(.973+.473*spin),breeze_at_lip.y);
			sh=velocity*(fall-flight);
		}
		if(role<1.5) {
			float before=1.-step(flight,age);
			amount=smoothstep(.0,.044,age)*before;
			vec2 projected=(VIEW_MATRIX*vec4(velocity,0.)).xy;
			down=normalize(projected);
			if(role<.5) {
				d=.028+.009*spin;
				streak=1.+.99*fall;
				amount*=.644;
			} else {
				float shutter=min(fall*.58,.027+.019*spin);
				d=.013+.004*s;
				streak=max(1.,length(projected)*shutter/d);
				sh-=velocity*shutter*.5;
				amount*=.341;
				if(kind==7) amount*=.67;
			}
		} else if(role<4.5) {
			float angle=role*2.094+s*21.36+spin;
			float up=.578+.547*fract(role*.436+spin);
			if(kind==7) up*=1.24;
			float life=2.*up/9.81;
			float dt=min(life,after);
			sh.xz+=(vec2(cos(angle),sin(angle))*(.391+s*.577)+drift*.517)*dt;
			sh.y+=dt*(up-4.905*dt);
			d=(.023+.014*fract(spin+role*.41))*(1.-.473*dt/life);
			amount=.654*step(flight,age)*(1.-smoothstep(.39,1.,dt/life));
		} else {
			float progress=min(after/.243,1.);
			d=.044+.294*(1.-pow(1.-progress,1.77));
			amount=.34*step(flight,age)*(1.-progress);
		}
		amount*=wetness*wetness;
		if(kind==7) amount*=.76;
	}
	vec2 u=VERTEX.xy;
	if(kind==1 || kind==2){
		float a=spin*71.+phase*15.+.41*sin(t*1.73+s*34.);
		u=mat2(vec2(cos(a),sin(a)),vec2(-sin(a),cos(a)))*vec2(u.x*(.62+sin(a*1.61)*.32),u.y);
	}
	if(kind==3 || (kind>=6 && role<1.5)) {
		u=vec2(-down.y,down.x)*u.x-down*(u.y*streak);
	}
	if(kind>=6 && role>4.5){
		sh.xz+=vec2(u.x,-u.y)*d;
		u=vec2(0.);
	}
	POSITION=PROJECTION_MATRIX*(VIEW_MATRIX*vec4(p+sh,1.)+vec4(u*d,0.,0.));
}
void fragment(){
	vec2 q=UV*2.-1.;
	float a=amount;
	if(kind==3) {
		a*=(1.-smoothstep(.32,1.,abs(q.x)))*(1.-abs(q.y*.991));
		ALBEDO=mix(vec3(.688,.772,.844),vec3(.469,.587,.701),night);
	} else if(kind==0){
		a*=1.-smoothstep(.031,.881,length(q));
		ALBEDO=vec3(1.73,1.43,.551);
	} else if(kind==4) {
		a*=exp(-dot(q,q)*6.)+.116*exp(-dot(q,q)*2.);
		ALBEDO=vec3(2.92,1.97,.179);
	} else if(kind==6 || kind==7) {
		if(role>4.5) {
			a*=1.-smoothstep(.013,.207,abs(length(q)-.77));
		} else if(role>.5 && role<1.5){
			a*=(1.-smoothstep(.26,1.,abs(q.x)))*(.21+.79*UV.y);
		} else a*=1.-smoothstep(.41,1.,length(q));
		ALBEDO=mix(vec3(.94,.99,.967),vec3(.583,.633,.718),night);
	} else {
		// Notched peach petal or fan-shaped flake, with one lighter edge.
		float apex=1.-smoothstep(.0,.23,abs(q.x));
		float notch=(kind==1?.21:.32)*apex*smoothstep(.0,.71,-q.y);
		vec2 cut=vec2(q.x*(1.17+(kind==1?.24:.58)*q.y),q.y-notch);
		a*=1.-smoothstep(.752,.967,length(cut));
		vec3 pigment=kind==1?mix(vec3(1.,.341,.279),vec3(1.,.684,.567),tint):mix(vec3(.811,.321,.055),vec3(1.,.711,.168),tint);
		ALBEDO=pigment*(.944-.129*q.y)*(1.-.65*night);
	}
	ALPHA=clamp(a,0.,1.);
}

