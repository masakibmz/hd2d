// Longitudinal t goes from pommel to point. d is transverse distance
// in blade half-widths. This section is shared by the shoulder and the fall.
vec4 forged_jian(Pigment p, float t, float d, float light, float flash, float grain) {
	float a=abs(d);
	float aa=clamp(.58*fwidth(d),.012,.62);
	float lip=clamp((1.-t)*7.8,0.,1.);
	float breadth=(1.-.26*t)*lip*(.76+.24*smoothstep(.217,.253,t));
	float blade=hair(d,breadth,aa)*smoothstep(.196,.204,t);
	float ridge=abs(d+.10*breadth);
	float rim=hair(a-breadth*.94,.064,aa);
	float bevel=smoothstep(.60,.74,a/max(breadth,.01));
	float facet=smoothstep(-aa,aa,-d-.10*breadth);
	vec3 plane_ink=mix(p.deep,p.mid,.23+.62*facet);
	plane_ink=mix(plane_ink,p.silk,facet*(.18+.34*light)+.14*grain);
	plane_ink=mix(plane_ink,p.silk,bevel*(.71-.46*facet));
	float flute=hair(ridge,.06,aa);
	float nick=hair(d+.35,.037,aa)*smoothstep(.28,.42,t)*(1.-smoothstep(.74,.79,t));
	vec3 face=plane_ink*(.81+.28*grain)+p.glint*(.44*rim+.36*flute+.21*nick+.20*flash);
	// Bronze stitching follows the dark cord. The short spur curls up
	// while the longer one tapers down to an ink point.
	float haft=hair(d,.31,aa)*(1.-smoothstep(.207,.22,t));
	float cap=hair(d,.48,aa)*(1.-smoothstep(.014,.042,t+.015*a));
	float bend=t-.199-(d<0.?-.017:.029)*a+.007*d*d;
	float guard=hair(bend,.021-.009*a,.003+aa*.017)*hair(d+.24,1.61,aa);
	float pin=hair(a+abs(t-.198)*15.,.64,aa);
	float thread=hair(fract(9.4*t+.49)-.5,.057,.03);
	float wrap=.31+.16*cos(t*277.+d*3.);
	vec3 bronze=mix(vec3(.19,.081,.028),vec3(.88,.63,.28),.58+.31*d+grain*.14);
	vec3 hilt=mix(p.deep,p.mid,wrap)+p.glint*.11*thread;
	hilt=mix(hilt,bronze*(.73+.46*thread),max(cap,guard));
	hilt+=p.glint*hair(bend-.012+.007*a,.004,.003+aa*.019)*guard*.43;
	hilt=mix(hilt,p.silk,pin);
	hilt=mix(hilt,p.deep,hair(a+abs(t-.198)*15.,.40,aa));
	hilt+=p.glint*hair(a+abs(t-.198)*15.,.23,aa);
	float metal=max(max(haft,cap),max(guard,pin));
	float alpha=max(metal,blade);
	vec3 rgb=mix(face,hilt,metal);
	return vec4(rgb*(.50+.50*light)+p.glint*rim*light*.25*blade,alpha);
}
