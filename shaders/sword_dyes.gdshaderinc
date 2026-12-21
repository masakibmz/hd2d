// Pigments in linear light. A single instance value picks the same inks
// for suspension, a cut, the outbound jet and the three returning strands.
global uniform float night;
global uniform float sunset;
global uniform float wetness;
uniform sampler2D paper : filter_linear, repeat_enable;
instance uniform vec4 dye = vec4(0., 0., 1., 0.); // school, offset, amplitude, variation

struct Pigment {
	vec3 deep;
	vec3 mid;
	vec3 silk;
	vec3 glint;
};

Pigment pigment() {
	Pigment p;
	if (dye.x < .5) {
		p.deep = vec3(.006,.027,.037);
		p.mid = vec3(.028,.266,.246);
		p.silk = vec3(.281,.731,.632);
		p.glint = vec3(1.19,1.51,1.43);
	} else if (dye.x < 1.5) {
		p.deep = vec3(.073,.027,.013);
		p.mid = vec3(.374,.139,.027);
		p.silk = vec3(.913,.471,.106);
		p.glint = vec3(1.55,1.25,.68);
	} else if (dye.x < 2.5) {
		p.deep = vec3(.092,.007,.013);
		p.mid = vec3(.393,.017,.011);
		p.silk = vec3(.879,.161,.079);
		p.glint = vec3(1.47,1.19,1.06);
	} else {
		// The incoming cut keeps its own tell colour on every loadout.
		p.deep = vec3(.014,.05,.085);
		p.mid = vec3(.095,.284,.456);
		p.silk = vec3(.4,.771,.909);
		p.glint = vec3(1.04,1.32,1.55);
	}
	vec3 air = mix(vec3(1.), vec3(.62,.74,.87),night);
	air *= mix(vec3(1.),vec3(1.05,.887,.772),sunset) * (1.-.066*wetness);
	p.mid *= air;
	p.silk *= air;
	p.glint *= mix(vec3(1.),air,.56);
	return p;
}

// Thin subpixel hairs retain their coverage as the camera pulls back.
float hair(float d, float w, float aa) {
	return (1.-smoothstep(max(0.,w-aa),w+aa,abs(d))) * min(1.,1.78*w/(aa+.00001));
}
