shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled;
#include "weapon_socket.gdshaderinc"
uniform sampler2D trail : source_color, filter_nearest, repeat_disable;
uniform vec4 front_cell;
uniform bool mirror;
uniform float opacity;
uniform vec3 center_world;
uniform vec3 horizontal;
uniform vec3 vertical;

void fragment() {
	vec3 center=(VIEW_MATRIX*vec4(center_world,1.)).xyz;
	vec3 h=(VIEW_MATRIX*vec4(horizontal,0.)).xyz;
	vec3 v=(VIEW_MATRIX*vec4(vertical,0.)).xyz;
	vec3 normal=cross(h,v);
	float angle=dot(normal,VERTEX);
	if(abs(angle)>.00001) {
		vec3 ray=VERTEX*(dot(normal,center)/angle)-center;
		vec2 pos=vec2(.5)+vec2(dot(ray,h),-dot(ray,v))/max(vec2(.00001),vec2(dot(h,h),dot(v,v)));
		if(all(greaterThanEqual(pos,vec2(0.))) && all(lessThan(pos,vec2(1.)))){
			if(mirror)pos.x=1.-pos.x;
			vec2 at=(front_cell.xy+pos)/front_cell.zw;
			if(fitted(texture(trail,at),at,textureSize(trail,0)).a>.5)discard;
		}
	}
	// Two ink values preserve the hat, collar and sleeve breaks.
	vec4 ghost=fitted(texture(trail,UV),UV,textureSize(trail,0));
	float lum=dot(ghost.rgb,vec3(.2126,.7152,.0722));
	ALBEDO=mix(vec3(.007,.013,.025),vec3(.039,.053,.079),smoothstep(.07,.8,lum));
	ALPHA=ghost.a*opacity;
}
