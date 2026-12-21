#include "sword_dyes.gdshaderinc"

// x = local battle clock, y = power, z = sweep, w = cut phase / return phase.
// UV.x is signed depth into the wash, UV.y follows the actual curving edge.
// Form 8 is extruded through the recorded flight, in reverse chronological order.
instance uniform vec4 pass_info = vec4(0.,1.,0.,0.);
uniform vec4 guard = vec4(0.); // centre and weight of an active enemy tell
uniform vec3 tell_tip = vec3(0.);
uniform vec3 caster = vec3(0.);
varying vec2 at_guard;
varying vec2 at_tip;
varying vec2 at_hero;

void vertex() {
	float form = pass_info.z;
	float t = UV.y;
	float d = max(UV.x,0.);
	float age = pass_info.x;
	if (form < 2.5) {
		float curl = sin(t*8.1 + form*2.64 - 12.*age);
		// Unfurl from the wrist. The leading hit plane never scales.
		float spread = smoothstep(.0,.126,age);
		VERTEX.x += (1.-spread)*max(0.,-VERTEX.x)*.72;
		VERTEX.z += curl*(.046+.29*d);
		VERTEX.y += .103*d*curl + .045*sin(age*6.3+form*3.1);
	} else if (form < 7.5) {
		float q = clamp(pass_info.w,0.,1.);
		float push = 1.-pow(1.-q,3.);
		VERTEX.x += push * (form==7. ? .5 : .175);
		VERTEX.y += push * (form==4. ? -.093 : .068) * t;
	}
	vec3 world = (MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	at_guard = (VIEW_MATRIX*vec4(world-guard.xyz,0.)).xy;
	at_tip = (VIEW_MATRIX*vec4(world-tell_tip,0.)).xy;
	at_hero = (VIEW_MATRIX*vec4(world-caster,0.)).xy;
}

void fragment() {
	Pigment p = pigment();
	bool stone = dye.x==1.;
	bool red = dye.x==2.;
	float form = pass_info.z;
	bool wake = form==8.;
	bool wave = form<2.5;
	float age = pass_info.x;
	float q = pass_info.w;
	float back = wake ? smoothstep(0.,.104,q) : 0.;
	float s = UV.y; // flight: 0 at the fading end, 1 at the leading point
	float seed = dye.y*1.731+form*.691;
	float d = UV.x;
	float aa = clamp(.55*fwidth(d),.002,.089);
	float time = age*(red ? 1.48 : stone ? .82 : 1.);
	float tail = 1.-s;
	float bow = max(0.,4.*s*tail);
	float pinch = wake ? .39+.61*smoothstep(.0,.44,tail) : .14+.86*pow(bow,.62);
	float taper = pinch * (stone ? 1.12 : red ? .79 : 1.);
	float reach = wake ? .65 : (wave ? .69 : .78);
	float phase = .57*s-time*.85;
	// Two independent currents and a broader slow eddy. Xuan's blue
	// channel contains long broken fibres; sample lengthwise, not across.
	vec3 bank = texture(paper,vec2(phase*.64+seed,d*.39+time*.12)).rgb;
	vec3 eddy = texture(paper,vec2(.74*s-time*.56,d*.27+seed*.71)
			+.126*(bank.rg-.5)).rgb;
	float swirl = (.53*bank.r+.47*eddy.r-.5);
	float wind = sin(s*10.-time*10.7+seed)*.055 + .24*swirl;
	float centre = wake ? wind*(.28+.39*tail)+.021*sin(s*13.-time*14.) : .039*swirl;
	float cut = d-centre;
	float width = taper*(.96+.11*eddy.g);
	float depth = (wake ? abs(cut) : max(0.,cut)) / max(width,.08);
	float shear = cut/width + (.22*swirl+.086*sin(8.*s-9.*time+seed))*(.3+depth);
	vec3 fibre = texture(paper,vec2(phase*.57+seed,shear*.118+.047*bank.r+time*.029)).rgb;
	vec3 thread = texture(paper,vec2(.177*s-1.16*time,shear*.181+.059*eddy.r-time*.052+seed)).rgb;
	float wash = .57*bank.r+.43*eddy.r;
	float dry = .52*fibre.b+.31*thread.b+.17*fibre.g;
	// 02. A translucent dark breath on the inside of the arc. Gaps in
	// the vapour keep the cobbles and the character underneath legible.
	float inner = wake ? 1. : smoothstep(-.1,.022,cut);
	float fog = 1.-smoothstep(.029,reach+.23,depth+.47*(.5-wash));
	fog *= inner * (stone ? .65 : red ? .525 : .476) * (.39+.91*wash);
	fog *= 1.-.42*back;
	float veil = smoothstep(.43,.75,dry+.24*swirl) * (1.-smoothstep(.09,.89,depth));
	float shade = hair(depth-.15,.135,.18)*inner;
	vec3 cloud = mix(p.deep,p.mid,.24+.66*wash);
	cloud = mix(cloud,p.deep,shade*(.58-.37*bank.g));
	// 03. Ripped, counter-flowing streamlines. Most bristles have a
	// dark half and a light half. The wider strays separate at the tail.
	float arc = .126+.087*sin(s*5.8+seed-time*7.2)+.17*swirl;
	float strand = hair(shear-arc,.013+.014*eddy.g,aa)*smoothstep(.25,.699,fibre.r+thread.g*.15);
	float stray_pos = .33+.191*cos(s*6.4-time*5.7+seed)+.103*eddy.r;
	float stray = hair(shear-stray_pos,.012,aa)*smoothstep(.33,.64,bank.r+thread.g*.24);
	float split = .084+.18*tail+.064*sin(s*7.+time*8.1+seed);
	float whisker = hair(shear+(wake ? split : .065),wake ? .015 : .007,aa);
	whisker *= smoothstep(.36,.766,eddy.g+.23*fibre.b);
	float strands = max(max(strand*.74,stray*.76),whisker*.8);
	float torn = smoothstep(.49,.756,dry+.138*swirl);
	float threads = inner*(.42*veil+.72*torn*(1.-smoothstep(.045,.76,depth)));
	threads = max(strands,threads);
	// A band of long broken side currents, slower than the flying point.
	// Use texture-limited phases so strips part, overtake, and meet again.
	vec3 comb = texture(paper,vec2(s*.278-time*.31+seed,shear*.074+.006*sin(13.*s-11.*time)+.015*swirl)).rgb;
	float filigree = smoothstep(.46,.77,comb.b+.107*(eddy.g-.5));
	filigree *= (1.-smoothstep(.13,.86,depth))*inner;
	float bank_depth = smoothstep(.18,.46,depth)*(1.-smoothstep(.45,.87,depth));
	fog = max(fog,inner*bank_depth*smoothstep(.39,.67,comb.r+.54*swirl)*.55);
	threads = max(threads,filigree*.88);
	// A second blade passes obliquely through the vermilion trace.
	if (red) {
		float slash = wake ? (.49-s)*1.23 : (.79-s)*.82;
		float crossing = hair(cut-slash,.022,aa)*smoothstep(.07,.24,bow);
		threads = max(threads,crossing*.92);
	}
	if (stone) {
		float sand = smoothstep(.71,.89,bank.g+.31*(thread.r-.5));
		threads = max(threads,sand*fog*1.32);
	}
	vec3 silk = mix(p.mid,p.silk,clamp(.064+.44*torn+.49*strands+.51*swirl+.37*filigree,0.,1.));
	float body = max(fog,threads);
	vec3 ink = mix(cloud,silk,clamp(threads/(body+.001),0.,1.));
	// 04. The brightest point overtakes the stroke. Traverse once with
	// the wrist or send short pulses along a flying spine. No glow disc.
	float chase = wave ? fract(.18+1.78*time) : wake ? fract(.42+2.26*time+seed) : .25+.77*(1.-pow(1.-q,2.75));
	float flash = 1.-smoothstep(.016,.217,abs(s-chase));
	if (wake) flash=max(flash*.54,smoothstep(.69,.983,s));
	float ridge_w = (wake ? .014 : .0065) * (stone ? 1.31 : red ? .84 : 1.);
	ridge_w *= (.76+.63*flash)*(.51+.49*pinch)*(.53+.91*eddy.r);
	float nick = .004*(fibre.g-.5)+.016*swirl;
	float edge = hair(cut+nick,ridge_w,aa);
	float shade_line = hair(cut-.031*width,.018*width,aa)*(.086+.2*flash);
	float nicked = smoothstep(.237,.61,comb.b+.12*bank.r);
	edge *= (.34+.66*nicked)*(.8+.2*flash);
	edge = max(edge,flash*hair(cut+nick,ridge_w*1.13,aa)*.96);
	float shine = max(edge,shade_line);
	if (wake) shine=max(shine,hair(d,.072,aa)*(.71+.27*s));
	vec3 white = mix(p.silk,p.glint,.083+.36*edge+.55*flash);
	float alpha = body+shine*(1.-body);
	vec3 color = mix(ink,white,shine/(alpha+.0001));
	#ifdef EDGE_REFRACTION
	// 01. Sample only the narrow outside lip. Bias follows the projected
	// normal of this particular cut, including north/south and turns.
	float side = wake ? abs(cut)-.105 : -cut-.071;
	float air = (1.-smoothstep(.0,wake ? .079 : .056,abs(side))) * (.13+.24*bank.g);
	vec2 grad = vec2(dFdx(cut),dFdy(cut));
	if (air>.004) {
		vec2 delta = grad/max(length(grad),.00001) * (1.26+1.17*swirl) / VIEWPORT_SIZE;
		vec3 bent = textureLod(scene,SCREEN_UV+delta,0.).rgb;
		float lifted = air*(1.-alpha);
		color = mix(color,bent,lifted/(alpha+lifted+.0001));
		alpha += lifted;
	}
	#endif
	float along = 1.;
	if (wake) {
		along = smoothstep(.017,.42,s)*(.5+.5*s);
		along *= 1.-smoothstep(.977,1.,s);
		along *= 1.-.209*back;
	} else {
		along = smoothstep(.0,.109,s)*(1.-smoothstep(.89,1.,s));
		if (!wave) {
			float head = .69+.38*smoothstep(0.,.29,q);
			along *= 1.-smoothstep(head-.106,head+.01,s);
			along *= smoothstep(q*q*.93-.085,q*q*.93+.144,s);
		}
	}
	float border = wake ? 1.-smoothstep(.68,.997,abs(d)) :
			smoothstep(-.188,-.097,d)*(1.-smoothstep(.72,.985,d));
	// Amplify the separation between the tell and the player's cut
	// only at the opponent's cel and the actual tip, not the whole screen.
	float protect = min(smoothstep(.19,.73,length(at_tip)),smoothstep(.47,1.12,length(at_guard*vec2(1.32,.85))));
	float clear = mix(1.,.085+.915*protect,guard.w);
	clear *= smoothstep(.34,.79,length(at_hero*vec2(1.06,.88)));
	ALBEDO = color;
	ALPHA = clamp(alpha*pass_info.y*along*border*clear*dye.z,0.,1.);
}
