shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;

// Reuse the two original script glyphs, weathering only their mineral surface.
uniform sampler2D characters : source_color, filter_linear_mipmap,repeat_disable;
uniform sampler2D variation : repeat_enable, filter_linear_mipmap;
global uniform float wetness;

void fragment(){
	float core=texture(characters,UV).a;
	vec3 fleck=texture(variation,UV*vec2(1.71,2.294)).rgb;
	float scuff=smoothstep(.54,.834,.84*fleck.r+.28*fleck.g);
	vec2 bevel=vec2(.0154,.0083);
	float chalk=texture(characters,UV-bevel).a;
	float shadow=texture(characters,UV+bevel).a;
	if(max(core,max(chalk,shadow))<.40 || scuff>.957)discard;
	vec3 hue=mix(vec3(.029,.043,.041),vec3(.102,.121,.094),fleck.g+scuff*.512);
	hue=mix(hue,vec3(.391,.349,.213),clamp(chalk-core,.0,.82));
	hue*=1.-clamp(shadow-core,.0,.48);
	ALBEDO=hue*(1.-wetness*.25);
	ROUGHNESS=.873-.361*wetness;
}

