shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_schlick_ggx;

// Lichen follows the exposed rock rather than forming a separate cap.
global uniform float wetness;
global uniform float night;
uniform sampler2D variation : repeat_enable, filter_linear_mipmap;
uniform sampler2D face : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D moss : source_color, repeat_enable, filter_linear_mipmap;

varying vec3 wp;
varying vec3 normal_world;
varying vec3 ink;

void vertex(){
	wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	normal_world=normalize(MODEL_NORMAL_MATRIX*NORMAL);
	ink=pow(max(COLOR.rgb,vec3(.001)),vec3(1.25));
}

void fragment(){
	vec3 w=abs(normal_world);
	w=w*w;
	w/=max(dot(w,vec3(1.)),.001);
	vec2 q=wp.xz+wp.yy*vec2(.391,.616);
	vec3 v=texture(variation,q*.534).xyz;
	vec3 tooth=texture(variation,q*1.32).xzy;
	vec2 flow=.116*(v.rg-.5);
	vec3 rock=texture(face,.56*wp.zy+flow).rgb*w.x
			 +texture(face,.56*wp.xz+flow).rgb*w.y
			 +texture(face,.56*wp.xy+flow).rgb*w.z;
	rock=pow(max(rock,vec3(.001)),vec3(.86))*ink*(.73+v.g*.297);
	float grazing=.42*normal_world.y+.82*v.r+.76*tooth.b;
	float green=smoothstep(1.021,1.193,grazing)*(1.-smoothstep(.616,.924,tooth.r));
	vec3 foliage=texture(moss,q*.457).rgb;
	vec3 lichens=mix(foliage*vec3(.504,.771,.744),vec3(.171,.211,.069),smoothstep(.42,.714,v.b)*.412);
	vec3 stain=mix(rock,lichens,green*.872);
	ALBEDO=stain*(1.-wetness*.24)*(.97+.231*tooth.x);
	ROUGHNESS=mix(.864,.441+.313*v.g+green*.091,wetness);
	SPECULAR=.118+.092*wetness;
	EMISSION=stain*(.087-.053*night);
}

