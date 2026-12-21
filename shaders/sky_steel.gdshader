shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;
#include "sword_dyes.gdshaderinc"

uniform sampler2D forgings : source_color, filter_linear_mipmap, repeat_disable;
uniform float beat;
uniform vec4 caster;
uniform vec4 enemy;
varying vec4 note;
varying vec2 at_hero;
varying vec2 at_foe;

void vertex() {
	note=INSTANCE_CUSTOM; // opacity, offset, solidity, giant
	vec3 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	at_hero=(VIEW_MATRIX*vec4(point-caster.xyz,0.)).xy;
	at_foe=(VIEW_MATRIX*vec4(point-enemy.xyz,0.)).xy;
}
void fragment() {
	Pigment p=pigment();
	float t=UV.x;
	float y=UV.y-.5;
	float time=beat+note.y*4.;
	vec3 fibres=texture(paper,vec2(t*.62-time*.81,y*.129+.052*sin(t*15.+time)+note.y)).rgb;
	vec3 cloud=texture(paper,vec2(t*.34+time*.32,y*.43+fibres.b*.072+time*.078)).rgb;
	float pattern=.49*fibres.b+.28*cloud.r+.23*cloud.g;
	float vapor=1.-smoothstep(.13,.47,abs(y)+.33*(.54-pattern));
	float wavering=.014*sin(13.*t-time*6.7)+.138*(cloud.r-.5);
	float stray=hair(abs(y+wavering)-.158-.077*sin(8.*t+time*8.7),.012,.017);
	float swirl=(vapor*.36+stray*.23)*smoothstep(.03,.36,t)*(1.-smoothstep(.8,1.,t));
	vec2 metal_uv=vec2(.017+.96*t,(dye.x+UV.y)/3.);
	vec4 steel=texture(forgings,metal_uv);
	float width=abs(y);
	float aa=clamp(fwidth(y),.002,.061);
	float taper=1.-smoothstep(.88,1.,t);
	float profile=(dye.x==1.?.149:dye.x==2.?.065:.074)*taper;
	float blade=smoothstep(dye.x==1.?.295:.2,dye.x==1.?.33:.26,t);
	float flash=1.-smoothstep(.0,.137,abs(t-fract(time*1.9)));
	float edge=hair(width-profile,.006+.007*flash,aa)*blade;
	float shine=hair(y,.009,aa)*blade;
	float solid=note.z;
	float light=dot(steel.rgb,vec3(.27,.61,.12));
	vec3 temper=mix(p.deep,p.silk,clamp(light*1.21+pattern*.55,.0,1.));
	vec3 core=mix(temper,steel.rgb*(1.21+.59*pattern),.21+.65*solid);
	core+=p.mid*blade*(.13+.22*pattern);
	core+=p.glint*(.21*flash+.048)*blade;
	float mantle=(.79+.21*smoothstep(.24,.59,pattern))*mix(.89,1.,solid);
	float hot=max(edge,shine*.62)*(.57+.41*pattern);
	float paint=steel.a*mantle;
	float mist=swirl*(.88+.47*note.w);
	float alpha=paint+mist*(1.-paint);
	vec3 coat=mix(p.silk,core,paint/(alpha+.001));
	alpha+=hot*(1.-alpha);
	coat=mix(coat,p.glint,hot/(alpha+.001));
	// Preserve the live casting hand and the opponent's windup.
	float cover=mix(.14,1.,smoothstep(.27,.82,length(at_hero*vec2(1.32,.89))));
	float warn=mix(1.,smoothstep(.27,.96,length(at_foe)),enemy.w);
	ALBEDO=coat;
	ALPHA=clamp(alpha*note.x*cover*warn,.0,1.);
}
