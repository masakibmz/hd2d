shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, fog_disabled, blend_mix;
#include "sword_dyes.gdshaderinc"
#include "jian.gdshaderinc"

uniform sampler2D forgings : source_color, filter_linear_mipmap, repeat_disable;
uniform sampler2D riders : source_color, filter_linear, repeat_disable;
uniform float beat;
uniform vec4 caster;
uniform vec4 enemy;
varying vec4 note;
varying vec2 at_hero;
varying vec2 at_foe;

void vertex() {
	note=INSTANCE_CUSTOM; // opacity, grain offset, buried fraction, form
	vec3 point=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
	at_hero=(VIEW_MATRIX*vec4(point-caster.xyz,0.)).xy;
	at_foe=(VIEW_MATRIX*vec4(point-enemy.xyz,0.)).xy;
}
// Keep the original small seal ranks separate from the forged blades.
vec4 seal(Pigment p, vec2 uv, vec4 mark, float school) {
	float t=uv.x;
	float y=uv.y-.5;
	float time=beat+mark.y*4.;
	vec3 fibres=texture(paper,vec2(t*.62-time*.81,y*.129+.052*sin(t*15.+time)+mark.y)).rgb;
	vec3 cloud=texture(paper,vec2(t*.34+time*.32,y*.43+fibres.b*.072+time*.078)).rgb;
	float pattern=.49*fibres.b+.28*cloud.r+.23*cloud.g;
	float vapor=1.-smoothstep(.13,.47,abs(y)+.33*(.54-pattern));
	float wavering=.014*sin(13.*t-time*6.7)+.138*(cloud.r-.5);
	float stray=hair(abs(y+wavering)-.158-.077*sin(8.*t+time*8.7),.012,.017);
	float swirl=(vapor*.36+stray*.23)*smoothstep(.03,.36,t)*(1.-smoothstep(.8,1.,t));
	vec2 metal_uv=vec2(.017+.96*t,(school+uv.y)/3.);
	vec4 steel=texture(forgings,metal_uv);
	float width=abs(y);
	float aa=clamp(fwidth(y),.002,.061);
	float taper=1.-smoothstep(.88,1.,t);
	float profile=(school==1.?.149:school==2.?.065:.074)*taper;
	float blade=smoothstep(school==1.?.295:.2,school==1.?.33:.26,t);
	float flash=1.-smoothstep(.0,.137,abs(t-fract(time*1.9)));
	float edge=hair(width-profile,.006+.007*flash,aa)*blade;
	float shine=hair(y,.009,aa)*blade;
	float solid=.22;
	float light=dot(steel.rgb,vec3(.27,.61,.12));
	vec3 temper=mix(p.deep,p.silk,clamp(light*1.21+pattern*.55,.0,1.));
	vec3 core=mix(temper,steel.rgb*(1.21+.59*pattern),.21+.65*solid);
	core+=p.mid*blade*(.13+.22*pattern);
	core+=p.glint*(.21*flash+.048)*blade;
	float mantle=(.79+.21*smoothstep(.24,.59,pattern))*mix(.89,1.,solid);
	float hot=max(edge,shine*.62)*(.57+.41*pattern);
	float paint=steel.a*mantle;
	float mist=swirl*.88;
	float alpha=paint+mist*(1.-paint);
	vec3 coat=mix(p.silk,core,paint/(alpha+.001));
	alpha+=hot*(1.-alpha);
	coat=mix(coat,p.glint,hot/(alpha+.001));
	return vec4(coat,alpha);
}

void fragment() {
	Pigment p=pigment();
	vec4 metal;
	if (note.w<.5) {
		metal=seal(p,UV,note,dye.x);
	} else if (note.w<1.5) {
		vec2 atlas=vec2(UV.x,(dye.x+UV.y)/3.);
		metal=texture(riders,atlas);
		float x=UV.x, y=UV.y-.5;
		float w=beat*(dye.x==1.?2.4:4.1);
		float pulse=.5+.5*sin(w);
		float stream=texture(paper,vec2(x*.72-w*.17,y*.36+.12*sin(x*9.-w))).g;
		float flare=smoothstep(.62,1.,cos(x*11.-w*1.7+stream*.81));
		float roll=.065*sin(x*13.-w+stream)+.12*cos(x*4.+w*.67);
		float edge=1.-smoothstep(.01,.065,abs(y-roll));
		float steam=(1.-smoothstep(.11,.45,abs(y)+.08*stream))*sin(x*3.14159);
		float wrap=steam*(.10+.055*pulse+.13*note.z+.27*edge);
		metal.rgb+=p.glint*metal.a*flare*(.045+.29*edge+.11*note.z);
		metal.rgb=mix(p.silk,metal.rgb,metal.a);
		metal.a+=wrap*(1.-metal.a);
	} else {
		// The large blade is solid. A thin edge picks up the moving light.
		float t=UV.x;
		if (note.w>2.5) t=min(1.25*t,.20+(t-.16)*(.8/.84));
		float d=(UV.y-.5)*3.93;
		float grain=texture(paper,vec2(.64*t+note.y,.14*d)).g;
		float ripple=1.-smoothstep(.02,.15,abs(fract(beat*1.52+note.y)-t));
		metal=forged_jian(p,t,d,1.,0.,grain);
		float rim=hair(abs(d)-(.95-.26*t),.041,.56*fwidth(d));
		metal.rgb+=p.glint*rim*(.13+.55*ripple)*metal.a*step(.24,t);
		metal.a*=step(UV.x,1.-note.z);
	}
	// Preserve the live casting hand and the opponent's windup.
	float cover=mix(.14,1.,smoothstep(.27,.82,length(at_hero*vec2(1.32,.89))));
	if (note.w>.5 && note.w<1.5) cover=1.;
	float warn=mix(1.,smoothstep(.27,.96,length(at_foe)),enemy.w);
	ALBEDO=metal.rgb;
	ALPHA=clamp(metal.a*note.x*cover*warn,.0,1.);
}
