shader_type spatial;
render_mode cull_disabled, diffuse_burley, specular_disabled;
uniform sampler2D cloth : filter_linear_mipmap, repeat_enable;
uniform float aspect=2.4;

float band(float x,float w){return 1.-smoothstep(w*.6,w,abs(x));}
float diamonds(vec2 p,float cells){
	vec2 a=abs(fract(p*cells)-.5);
	return a.x+a.y;
}
void fragment(){
	vec2 p=vec2(UV.x-.5,(UV.y-.5)*aspect);
	float edge=min(.5-abs(p.x),.5*aspect-abs(p.y));
	vec2 warp=texture(cloth,p*1.15).gb;
	float attrition=smoothstep(.25,.71,texture(cloth,p*.72).r*.73+warp.r*.39);
	float weft=texture(cloth,p*3.45).g-.5;
	float ring=diamonds(p+vec2(0.15,.15),3.4);
	vec3 red=vec3(.151,.043,.029);
	vec3 ink=vec3(.024,.055,.053);
	vec3 yellow=vec3(.356,.19,.077);
	vec3 beige=vec3(.264,.161,.096);
	vec3 col=mix(red,vec3(.091,.031,.023),smoothstep(.0,.63,ring));
	float pattern=diamonds(p*vec2(1.,.98),6.8);
	col=mix(col,yellow,.42*band(pattern-.29,.045)+.21*band(pattern-.40,.038));
	float circle=length(p);
	if(circle<.37) {
		vec2 q=p;
		float a=atan(q.y,q.x);
		col=mix(col,ink,.82);
		float petal=.188+.044*cos(a*8.)+.009*cos(a*16.);
		float flower=band(circle-petal,.011)+band(circle-petal-.032,.012);
		float center=band(circle-.099,.013)+band(circle-.078,.01);
		float ribbon=band(circle-.342,.014)+band(circle-.316,.011);
		col=mix(col,red,.31*step(circle,petal)+.6*step(circle,.095));
		col=mix(col,yellow,min(1.,flower+center+ribbon));
	}
	if(edge<.109) {
		col=ink;
		float path=UV.x<.109||UV.x>.891?p.y:p.x;
		float meander=abs(fract(path*9.)-.5);
		col=mix(col,red,smoothstep(.28,.33,meander));
		float knot=abs(.53-(abs(edge-.052)*13.+meander));
		col=mix(col,beige,band(knot,.075));
	}
	col=mix(col,yellow,.78*max(max(band(edge-.006,.006),band(edge-.092,.006)),max(band(edge-.108,.005),band(edge-.137,.006))));
	ALBEDO=mix(col,vec3(.109,.063,.037),.62*attrition)*(vec3(.84)+weft*.58+attrition*.27);
	ROUGHNESS=.96;
}
