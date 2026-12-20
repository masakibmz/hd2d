shader_type spatial;
render_mode cull_disabled, unshaded, fog_disabled;

// Keep the outside of the cutaway dark when the camera pans off centre.
global uniform float night;
global uniform float sunset;
uniform sampler2D tiles : source_color,repeat_enable,filter_linear_mipmap_anisotropic;
varying vec3 wp;

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
	vec2 q=wp.xz;
	float edge=max(abs(q.x)-8.31,-q.y-5.59);
	float falloff=1.-smoothstep(-.68,4.91,edge);
	vec2 coord=abs(q.x)>8.31 && q.y>-5.67 ? q.yx : q;
	vec3 roof=texture(tiles,coord/1.95).rgb;
	vec3 diffuse=mix(vec3(.088,.092,.094),vec3(.067,.061,.079),night);
	ALBEDO=roof*diffuse*falloff*(1.+.071*sunset)+vec3(.001,.0011,.00175);
}

