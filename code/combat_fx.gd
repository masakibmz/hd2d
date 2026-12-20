extends "res://code/cast_fx.gd"
## Transient sword work in world space. Ink and metal use the shared
## batches. A single additional mesh is used only when a light has a halo.
const BRIGHT=preload("res://shaders/sword_halo.gdshader")
const SOOT=Color("0e1015")
const SILVER=Color("fff9de")
const CINNABAR=Color("fd4818")
const LEAF_GOLD=Color("ffa938")
const SEA=Color("84e6fc")
var sheets
var luminous=ImmediateMesh.new()
var bloom_material=ShaderMaterial.new()
var emitting=false
var cuts=[]
var flare_left=0.
var impact_point=Vector3.ZERO

func setup(land):
	super.setup(land)
	var glow=MeshInstance3D.new()
	glow.mesh=luminous
	glow.name="TemperedSteel"
	glow.layers=2
	glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glow.extra_cull_margin=1.
	bloom_material.shader=BRIGHT
	bloom_material.render_priority=10
	add_child(glow)

# Draw real geometry behind the opaque opening veil. Reuse the same
# materials and pipeline formats as play, without mutating combat state.
func prewarm(at):
	var saved=rng.state
	begin(0.)
	var hit=at+Y*.79
	var tip=hit+X*.62+UP*.24
	crescent(hit,Vector2.RIGHT,1.,false,1.,1)
	slash(at,Vector2.RIGHT,2)
	taiji(at,.35)
	telegraph(at,tip,Vector2.RIGHT,1,.84,CINNABAR)
	parry_flare(hit)
	_filaments(hit,.26,.8)
	burst(hit,"ember",12)
	_warm_sword(at)
	for i in ECHO_COUNT:echo(true)
	end()
	rng.state=saved

func _warm_sword(_at):
	pass

func wipe():
	super.wipe()
	if sheets:sheets.reset(world.map)
	cuts.clear()
	flare_left=0.
	luminous.clear_surfaces()

func begin(dt):
	super.begin(dt)
	luminous.clear_surfaces()
	if flare_left>0.:
		flare_left=maxf(0.,flare_left-dt)
		var t=1.-flare_left/.318
		var e=1.-smoothstep(.084,1.,t)
		guide.position=impact_point+VIEW*.24
		guide.visible=e>.001
		guide.light_energy=e*(4.3+1.04*sin(t*19.))
		guide.light_color=LEAF_GOLD.lerp(CINNABAR,t)
		_halo(impact_point,1.15+t*.39,CINNABAR,.21*e)
		_halo(impact_point,.55,LEAF_GOLD,.25*e)
		_filaments(impact_point,t,e)
	for j in range(cuts.size()-1,-1,-1):
		var c=cuts[j]
		c.age+=dt
		if c.age>.381:cuts.remove_at(j)
		else:_ink_cross(c)

func end():
	if emitting:
		luminous.surface_end()
		emitting=false
	super.end()

func _halo(p:Vector3,r:float,col:Color,a:float,axis:Vector3=X,aspect:float=1.):
	if a<=.002 or r<=.002:return
	if not emitting:
		luminous.surface_begin(Mesh.PRIMITIVE_TRIANGLES,bloom_material)
		emitting=true
	var tangent=axis*r
	var perp=VIEW.cross(axis)*r*aspect
	luminous.surface_set_color(_c(col,a))
	luminous.surface_set_uv(Vector2.ZERO)
	luminous.surface_add_vertex(p-tangent-perp)
	luminous.surface_set_uv(Vector2.RIGHT)
	luminous.surface_add_vertex(p+tangent-perp)
	luminous.surface_set_uv(Vector2.ONE)
	luminous.surface_add_vertex(p+tangent+perp)
	luminous.surface_set_uv(Vector2.ZERO)
	luminous.surface_add_vertex(p-tangent-perp)
	luminous.surface_set_uv(Vector2.ONE)
	luminous.surface_add_vertex(p+tangent+perp)
	luminous.surface_set_uv(Vector2.DOWN)
	luminous.surface_add_vertex(p-tangent+perp)

func parry_flare(p):
	impact_point=p
	flare_left=.318
	shimmer(p,Color("ff8c2e"),4.24)
	_halo(p,.92,CINNABAR,.739)
	_halo(p,1.53,LEAF_GOLD,.47,X,.091)

# Fast fragments project away from the steel in the camera plane. The
# existing ballistic sparks continue to travel and bounce in world space.
func _filaments(p,t,energy):
	for j in 23:
		var u=fposmod(17.3187*j+.137,1.)
		var v=fposmod(3.7384*j+.813,1.)
		var dir=X.rotated(VIEW,j*2.402+.23)
		var axis=VIEW.cross(dir)
		var d=(.33+u*.84)*(1.-exp(-t*5.23))+.17+v*.42
		var head=p+dir*d-UP*t*t*(.52+v*.44)+VIEW*.15
		var tail=head-dir*(.081+.256*v)*energy
		var tang=axis*(.008+.011*u)
		var col=CINNABAR if j%3 else LEAF_GOLD
		_tri(1,tail-tang,tail+tang,head,_c(col,energy))
		_line(1,tail.lerp(head,.425),head,.012,_c(SILVER,energy))
		if j%2==0:_halo(head,.067+.13*u,col,.97*energy,dir,.51)

func crescent(p:Vector3,axis:Vector2,r:float,hostile:bool,fade:float,index:int):
	var dir=Vector3(axis.x,0.,axis.y)
	var side=dir.cross(Y)
	var wing=(side-Y*side.z*(.28+.09*(index%2))).normalized()*1.23*r
	var crest=p+dir*.193
	var prev=crest-wing-dir*.88
	var last=Vector3.ZERO
	for i in range(1,33):
		var f=i/16.-1.
		var point=crest+wing*f-dir*(.88*f*f)
		var w=dir*(.057*r*pow(maxf(0.,1.-f*f),.72))
		_bristles(prev,point,last,w,SEA if hostile else Color("b3f3ef"),fade,i,not hostile)
		if i%6==2:
			_diamond(1,point-w*3.,w*.83,UP*.017,_c(SILVER,.93*fade))
		prev=point
		last=w

func cross_cut(spot:Vector3,index:int,axis:Vector2):
	var cut={"p":spot+VIEW*(.165+.046*index),"age":0.,"index":index,"side":-1. if axis.x<0. else 1.}
	cuts.append(cut)
	if painting:_ink_cross(cut)

func _ink_cross(c):
	var t=c.age/.381
	var a=(.54 if sheets else 1.)*(1.-smoothstep(.30,1.,t))
	var dir=X.rotated(VIEW,[-.81,.57,.057][c.index]*c.side)
	var normal=VIEW.cross(dir)
	if c.index==1:dir= -dir
	var length=(1.34+.83*smoothstep(0.,.30,t))*(1.24 if c.index==2 else 1.)
	var p=c.p+dir*(t*.51-.2)
	var w=.058*(1.-t*.83)
	var bow=[.44,-.36,.18][c.index]
	var prev=p-dir*(length*.94)+normal*bow
	var thick=normal*w*.02
	for j in range(1,15):
		var u=j/14.
		var x=u*2.-.94
		var next=p+dir*x*length+normal*(x*x*bow)
		var weight=pow(maxf(.0,sin(u*PI)),.62)*(.68+.74*u)
		var side=normal*weight*w
		var spread=2.81+.64*sin(j*5.1+c.index)
		_quad(0,prev+thick*3.,prev-thick*1.97,next-side*2.,next+side*spread,_c(SOOT,.87*a))
		_quad(1,prev+thick,prev-thick*1.14,next-side*1.14,next+side,_c(LEAF_GOLD,a))
		_quad(1,prev+thick*.44,prev-thick*.43,next-side*.43,next+side*.44,_c(WHITE,a))
		if j%3!=1:
			var m=side*(3.17+.84*sin(j*2.14))*(1. if j%2 else -1.)
			_tri(0,prev+m,prev+m+side*.821,next+m+dir*.123,_c(SOOT,.94*a))
		prev=next
		thick=side
	_halo(p,length*.78,GOLD,a*.61,dir,.086)
	_halo(p,.576,LEAF_GOLD,a*.51)

func telegraph(base:Vector3,tip:Vector3,axis:Vector2,kind:int,t:float,hue:Color):
	var u=smoothstep(0.,.16,t)
	var last=smoothstep(.67,.87,t)
	var foot=base+Y*.042
	var dir=Vector3(axis.x,0.,axis.y)
	var a=axis.angle()
	var side=dir.cross(Y)
	var v=tip+VIEW*.193
	var r=.35+last*.37
	_halo(v,r,hue,.82*u)
	_halo(base+Y*.83,1.17,hue,(.11 if kind==0 else .30)*u)
	_ray(v,(.338+.231*t+.413*last)*u,hue,clock)
	if kind==1 or kind==3:
		var reach=3.29 if kind==1 else 4.71
		var width=.82 if kind==1 else .48
		# Vertex alpha vanishes in both directions at the edges. Fade to
		# vermilion around the centre line of the actual swept corridor.
		for row in 10:
			var f=row/10.
			var g=(row+1.)/10.
			var start=foot+dir*reach*f
			var end=foot+dir*reach*g
			var s0=side*width*(.55+.51*smoothstep(0.,.4,f))
			var s1=side*width*(.55+.51*smoothstep(0.,.4,g))
			var alpha=u*(.54+.24*last)
			var a0=alpha*_wash_alpha(f,t)
			var a1=alpha*_wash_alpha(g,t)
			for sign0 in [-1.,1.]:
				_wash_quad(start,end,end+s1*sign0,start+s0*sign0,hue,a0,a1,0.,0.)
				_wash_quad(start,end,end+s1*.31*sign0,start+s0*.31*sign0,hue,a0*.57,a1*.57,0.,0.)
	else:
		var radius=2.16 if kind==0 else 2.68
		var width=1.71 if kind==0 else 1.23
		for j in 26:
			var a0=a+width*(j/13.-1.)
			var a1=a+width*((j+1.)/13.-1.)
			var v0=_seg(foot,a0,radius)
			var v1=_seg(foot,a1,radius)
			var e0=u*minf(1.,minf(j,26-j)*.43)*(.41 if kind==0 else .66)
			var e1=u*minf(1.,minf(j+1,25-j)*.43)*(.41 if kind==0 else .66)
			_wash_quad(v0,v1,foot.lerp(v1,.61),foot.lerp(v0,.61),hue,e0,e1,0.,0.)
			_wash_quad(v0,v1,foot.lerp(v1,1.06),foot.lerp(v0,1.06),hue,e0,e1,0.,0.)
	if last>.021:
		_arc(1,foot,0.,.55+.055*sin(clock*26.),.2,5.95,.034,_c(hue,last),24,true)
		_halo(v,r*1.87,hue,last*.83,X,.09)

func exhausted(base:Vector3,ratio:float):
	var p=base+Y*.064
	var turn=clock*2.34
	_arc(1,p,turn,.663,.0,5.92*(1.-ratio),.047,_c(GOLD,.83),27,true)
	for j in 3:
		var t=turn+j*TAU/3.
		var point=_seg(p,t,.57,1.064+.073*sin(t*2.))
		_ray(point,.233,GOLD,clock)
		_halo(point,.153,GOLD,.53)

func _wash_alpha(f,t):
	return smoothstep(0.,.19,f)*(1.-smoothstep(.81,1.,f))*(.72+.28*cos(6.*(f-t)))

func _wash_quad(p,q,r,s,hue,a,b,c,d):
	var batch=_batch(0)
	var a0=_c(hue,a)
	var a1=_c(hue,c)
	batch.surface_set_color(a0)
	batch.surface_add_vertex(p)
	batch.surface_set_color(_c(hue,b))
	batch.surface_add_vertex(q)
	batch.surface_set_color(a1)
	batch.surface_add_vertex(r)
	batch.surface_set_color(a0)
	batch.surface_add_vertex(p)
	batch.surface_set_color(a1)
	batch.surface_add_vertex(r)
	batch.surface_set_color(_c(hue,d))
	batch.surface_add_vertex(s)

func taiji(p:Vector3,u:float):
	var phase=clock*5.14
	var radius=1.69*(.45+.55*smoothstep(0.,.148,u))*(1.+.096*u)
	var center=p+Y*.056
	var fade=1.-smoothstep(.58,1.,u)
	for i in 2:
		var tone=Color("efffff") if i else SOOT
		var start=phase+i*PI
		var prev=_seg(center,start,.36*radius)
		var last=Vector3.ZERO
		# Twin tapered currents. No filled disc, outline or opaque pupils.
		for j in range(1,37):
			var t=j/36.
			var theta=start-3.97*t
			var r=radius*(.36+.69*pow(t,.83))
			var q=_seg(center,theta,r,.03*t)
			var w=(q-prev).normalized().cross(Y)*(.42*radius*pow(maxf(0.,sin(PI*t)),.55)*(1.-t))
			var a=fade*(.88-.39*t)
			_wash_quad(prev,q,q+w,prev+last,tone,a,a,0.,0.)
			_wash_quad(prev,q,q-w,prev-last,tone,a,a,0.,0.)
			for b in 4:
				if (j+3*b)%9==0:continue
				var gap=(.43+.23*b+.061*sin(j*.77+b))*(1. if b%2 else -1.)
				_quad(0,prev+last*gap,prev+last*(gap+.115),q+w*(gap+.115),q+w*gap,_c(tone,a*.8))
			prev=q
			last=w
		var eye=_seg(center,start-.78,radius*.54,.022)
		_diamond(0,eye,X*.068,UP*.037,_c(SOOT if i else SILVER,fade*.72))
		for b in 3:
			_arc(1 if b==0 else 0,center,start,radius*(1.01+.057*b),-3.46+.37*b,-1.17+.48*b,.028 if b else .055,_c(SEA if not b else tone,fade*.58),24,true)
		for j in 10:
			var theta=start-j*.32
			var at=_seg(center,theta,radius*(.85+.18*sin(j*4.1)),.12+.36*sin(j*.34))
			_diamond(0,at,Vector3(-sin(theta),.18,cos(theta))*.111,UP*.024,_c(tone,.77*fade))
