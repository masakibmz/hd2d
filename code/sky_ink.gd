extends "res://code/sword_ink.gd"
## A separate flight of faceted swords, drawn as a single batch. Armoury
## art supplies all three guards and blades. No return slot is borrowed.
const SKY_STEEL=preload("res://shaders/sky_steel.gdshader")
const INLAYS=preload("res://assets/ui/armory.png")
const FIBRES=preload("res://assets/vfx/brush/xuan.png")
const LIMIT=56
var flock:MultiMeshInstance3D
var steel:ShaderMaterial
var shown=0

func _make_flock():
	var geo=ImmediateMesh.new()
	geo.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	# Ridge, bevel, vapour. X runs from pommel to point, with the
	# tip as the pivot. A close pass shows the step off the central rib.
	var profile=[-.5,-.14,-.069,0.,.069,.14,.5]
	for k in 6:
		for j in [0,1,2,2,1,3]:
			var x=float(j%2)
			var y=profile[k+(j>>1)]
			var crown=.012*(1.-smoothstep(0.,.135,absf(y)))
			geo.surface_set_uv(Vector2(x,.5-y))
			geo.surface_add_vertex(Vector3(x-1.,y*.1875,crown))
	geo.surface_end()
	steel=ShaderMaterial.new()
	steel.shader=SKY_STEEL
	steel.render_priority=7
	steel.set_shader_parameter("forgings",INLAYS)
	steel.set_shader_parameter("paper",FIBRES)
	flock=MultiMeshInstance3D.new()
	flock.name="SwordRain"
	flock.multimesh=MultiMesh.new()
	flock.multimesh.transform_format=MultiMesh.TRANSFORM_3D
	flock.multimesh.use_custom_data=true
	flock.multimesh.mesh=geo
	flock.multimesh.instance_count=LIMIT
	flock.multimesh.visible_instance_count=0
	flock.material_override=steel
	flock.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flock.layers=2
	flock.hide()
	add_child(flock)

func setup(land):
	super.setup(land)
	if land.map=="cliff":_make_flock()

func wipe():
	super.wipe()
	if flock:
		flock.hide()
		flock.multimesh.visible_instance_count=0

func _sword(tip:Vector3,dir:Vector3,size:float,alpha:float,school:int,seed:int,detail=false):
	if alpha<=.008 or size<.035 or shown>=LIMIT:return
	var v=dir.normalized()
	var across=VIEW.cross(v).normalized()
	if across.is_zero_approx():across=X
	var giant=size>4.
	var tilt=.093 if detail else sin(seed*1.68+clock*2.)*.44
	across=across.rotated(v,tilt)
	var wide=2.29 if giant else 1.4 if detail else 1.73
	var basis=Basis(v*size,across*size*wide,v.cross(across)*size)
	var at=Transform3D(basis,tip)
	var opacity=alpha*_clear(tip)
	flock.multimesh.set_instance_transform(shown,at)
	flock.multimesh.set_instance_custom_data(shown,Color(opacity,fposmod(seed*.691,1.),.94 if detail else .22,float(giant)))
	shown+=1
	if detail:
		var guard=tip-v*size*[.793,.726,.83][school]
		var drift=fposmod(seed*.32+clock*1.5,1.)
		_shine(guard.lerp(tip,drift),v,.042*size,alpha*sin(drift*PI),PALE[school])
		_halo(guard,size*.113,SILK[school],.69*alpha,across,.57)
	elif seed%3==1:
		_shine(tip,v,.08*size,alpha,PALE[school])

# Tapered brush with a ragged ink margin. A long tail is blue-black on
# one side and unbleached silk on the other, even in the night palette.
func _streak(b:Vector3,c:Vector3,d:Vector3,e:Vector3,scale0:float,k:float,dye:int,n=14):
	if k<.007:return
	var p=b
	var old=Vector3.ZERO
	for j in range(1,n+1):
		var u=float(j)/n
		var q=b.bezier_interpolate(c,d,e,u)
		var width=sin(u*PI)*scale0
		var wing=VIEW.cross(q-p).normalized()*width
		var gain=k*(.65+.35*sin(u*PI))*_clear(q)
		_quad(0,p-old*1.12,p+old,q+wing,q-wing*1.12,_c(DARK[dye],gain*.38))
		_quad(1,p-old*.21,p+old*.92,q+wing*.92,q-wing*.21,_c(SILK[dye],gain*.48))
		_quad(1,p+old*.41,p+old*.76,q+wing*.76,q+wing*.41,_c(PALE[dye],gain*.81))
		if j>2 and j<n-1 and j%4!=2:
			_line(1,p-old*1.6,q-wing*1.6,.009,_c(PALE[dye],.57*gain))
		p=q
		old=wing

func _rider(a,f,t):
	var dir=Vector3(a.facing.x,0.,a.facing.y)
	var spin=1. if dir.x>=0. else -1.
	var leading=(X*spin*.67+dir*.37+UP*.071).normalized()
	var p=a._point(a.pos)+Y*a.arc_height-UP*.039-VIEW*.031
	var foot=p+leading*1.41
	var amount=smoothstep(.13,1.06,a.arc_height)
	if f.move=="fall":amount*=1.-smoothstep(.17,.293,t)
	_sword(foot,leading,2.96,amount,style,7,true)
	var home=foot-leading*2.42
	for j in 3:
		var curl=UP*(.075*sin(clock*5.+j*2.)-.085*j)
		var trail=home-leading*(.78+j*.54)+curl
		_streak(trail,trail+curl+leading*.31,home+curl*.34,foot-leading*(.58+.39*j),.039+.016*j,amount*.84,style)
		needle(trail,leading,fposmod(clock*1.41+j*.36,1.),amount,style,j)

func _late_blades(a,f):
	var at=a._eye(f.pass_target,.82)
	var dir=Vector3(f.pass_target.x-f.pass_start.x,0.,f.pass_target.y-f.pass_start.y).normalized()
	var side=dir.cross(Y)
	for j in 3:
		var age=f.pass_age-f.LATE[j]
		if age<-.214 or age>.171:continue
		var reach=clampf(1.-pow(maxf(0.,-age/.214),1.42),0.,1.)
		var h=[2.42,1.22,.96][j]
		var start=at-dir*[2.94,-3.26,3.37][j]+side*[1.55,-1.68,-2.06][j]+Y*h
		var b=start+side*(.71 if j==1 else -.96)+Y*.58
		var c=at.lerp(start,.36)+Y*.42
		var last=(at-c).normalized()
		var p=start.bezier_interpolate(b,c,at,reach)+last*maxf(age,0.)*10.
		var strike=(p-start.lerp(b,reach)).normalized().lerp(last,reach*reach)
		var k=smoothstep(-.214,-.13,age)*(1.-smoothstep(.03,.167,age))
		_sword(p,strike,1.98,k,style,j)
		_streak(start,b,c.lerp(p,.36),p,.107,k,style)
		if age>0.:pressure(at,last,age/.171,.72)

func _array(a,f,t):
	var subject=a._point(f.aim)
	var active=t<.89
	if not active:return
	var gain=smoothstep(.284,.483,t)*(1.-smoothstep(.734,.87,t))
	if t<.547:
		var hand=a.hero.steel_point(false)
		var other=a.hero.socket_point(a.hero.fingers)
		_shine(other+Y*.054,Y,.113,.86*sin(PI*t/.547),PALE[style])
		_streak(hand,hand+Y*.062,other+X*.071,other,.013,.62,style)
	if gain<.004:return
	# Tiered ranks. Delay the far needles by a few thousandths of a
	# second each. The centre lane stays clear for the live opponent.
	var total=29 if sky and sky.lite else 47
	for i in total:
		var ring=float(i%3)
		var theta=i*2.399963+.31*t+.16*ring
		var salt=.5+.5*sin(i*13.682)
		var axis=X.rotated(Y,theta)
		var r=1.52+1.21*ring+.53*salt
		var depth=axis.dot(VIEW)
		var wait=.046*ring+.052*salt
		var air=1.-smoothstep(.43+wait,.64+wait,t)
		var height=.036+(.9+.26*ring+1.14*salt)*air
		var tilt=(Y+axis*(.052+.19*air)).normalized()
		var tip=subject+axis*(r+.52*air)+Y*height
		var size=(1.18+salt*.99+.31*ring)
		var bright=gain*(.77+.23*salt)*(1.-.66*smoothstep(.13,.5,depth))
		var pad=absf(tip.x-a.pos.x)
		if depth>0.:bright*=smoothstep(.34,1.,pad)
		_sword(tip,-tilt,size,bright,style,i)
		var pressure0=sin(PI*air)*bright
		if pressure0>.04:
			_line(1,tip,tip+tilt*(size+1.71),.019,_c(PALE[style],pressure0*.66))
		if air<=.001:
			_puff(tip,X*.36,Vector3.BACK*.19,_c(SILK[style],.71*bright))
			_shine(tip,axis,.145,bright,PALE[style])
	for i in 8:
		var s=i*.785-t*2.42
		var r=3.77+.44*sin(i*1.34)
		var z=.08+1.74*(1.-smoothstep(.414,.674,t))
		_streak(_seg(subject,s,r,z+.28),_seg(subject,s+.39,r+.65,z),
			_seg(subject,s+.79,r+.5,z),_seg(subject,s+1.28,r,z-.05),.059,gain*.71,style)

func _merge(a,f,t):
	var center=a._point(f.aim)
	var u=smoothstep(.022,.404,t)
	var tilt=(Y-X*.21*signf(f.end.x-f.aim.x)+Vector3.BACK*.117).normalized()
	var k=smoothstep(0.,.155,t)*(1.-smoothstep(.238,.449,t))
	if k>.002:
		for i in (21 if sky and sky.lite else 36):
			var angle=i*2.399963+t*(1.+.42*(i%3))
			var ray=X.rotated(Y,angle)
			var origin=center+ray*(2.75+(i%7)*.54)+Y*(.17+fmod(i*.637,2.76))
			var meet=center+tilt*(2.84+fmod(i*.733,2.81))
			var turn=origin+ray.cross(Y)*2.66+Y*1.07
			var spot=origin.bezier_interpolate(turn,meet+Y*.461,meet,u)
			var dir=(meet-spot).normalized().lerp(-tilt,u*u).normalized()
			_sword(spot,dir,1.44+.22*(i%4),k*.86,style,i)
			if i%2:_streak(origin,turn,spot+Y*.59,spot,.043,k*.49,style,12)
	if t<.24:return
	# Blade reaches the stone well after the character clears the line.
	var draw=smoothstep(.242,.51,t)
	var drop=pow(smoothstep(.552,.73,t),1.61)
	var fade=1.-smoothstep(.771,1.038,t)
	var tip=center+tilt*lerpf(2.7,1.12,draw)*(1.-drop)
	var length=draw*5.83
	var dark=DARK[style]
	var metal=SILK[style]
	var tint=PALE[style]
	var active=draw*fade
	if active<.001:return
	_sword(tip,-tilt,length,active,style,5,true)
	for j in 2:
		var side=1. if j==0 else -1.
		var w=X*side
		var base=tip+tilt*length*.76
		var reach=tip+tilt*length*.043
		_streak(base+w*.32,base+w*.62-tip.direction_to(base)*.83,reach+w*.34,reach,.053,active,style)
		_tri(0,tip,base+w*.46,base+w*.77,_c(dark,active*.16))
		_line(1,tip,base+w*.322,.014,_c(metal,active*.46))
		for n in 10:
			var phase=fposmod(t*(1.34+.33*(n%3))+n*.783,1.)
			var dir=Vector3(.93*side,0.,cos(n*5.12))
			var at=tip+tilt*(length*phase)+dir*(.31+.037*n)
			var gain=active*sin(PI*phase)
			_line(1,at,at+tilt*(.24+.052*n),.012,_c(tint,gain*.82))
			needle(at,-tilt,phase,gain,style,n)
	_shine(tip,tilt,.47+.76*drop,active,tint)
	if t>.64:
		_halo(center+Y*.047,1.09+drop*1.69,metal,.28*fade,X,.176)

func _thread(a,f,t):
	var dir=Vector3(f.axis.x,0.,f.axis.y)
	var crosswind=dir.cross(Y)
	var home=a._eye(f.start,f.height+.87)
	var away=a._eye(f.end,a.arc_height+.79)
	var u=smoothstep(.029,.214,t)
	var hand=a.hero.steel_point(true)
	var b=home+Y*.34+crosswind*.81
	var c=away+crosswind*.79+Y*.24
	var gain=smoothstep(.014,.078,t)*(1.-smoothstep(.187,.381,t))
	if f.move=="lift":c+=Y*.7
	if f.move=="dive":b+=Y*.5
	for j in 3:
		var shift=crosswind*(j-1)*.186
		var tip=home.bezier_interpolate(b,c,away,u)+shift
		_streak(home,b+shift,c.lerp(tip,.61),tip,.074+.036*j,gain,style)
		if j==0:_shine(hand,dir,.209,gain,PALE[style])

func _shock(f):
	var k=f.imprint
	var big=f.impact_kind=="fall"
	var u=f.after/(.64 if big else .41)
	if u>=1.:return
	var base=Vector3(f.last_impact.x,.081,f.last_impact.y)
	var reach=1.-pow(1.-u,2.48)
	var r=(.54+reach*(5.73 if big else 2.04))
	var fade=1.-smoothstep(.17,1.,u)
	if big:
		# The crack opens over the first few frames; branches and chips
		# peel out behind the front, without a full-screen flash.
		var snap=1.-smoothstep(.015,.32,u)
		_halo(base+UP*.149,3.78,PALE[k],.83*snap,X,.086)
		_halo(base+Y*.31,1.89,SILK[k],.61*snap,X,.45)
		for i in 17:
			var ray=X.rotated(Y,2.39996*i)
			var tangent=ray.cross(Y)
			var length=(.98+.46*sin(i*5.6))*minf(3.2,r+.86)
			var p=base
			for j in 6:
				var q=base+ray*length*((j+1.)/6.)+tangent*(sin(i*3.74+j*8.39)*.11)
				var w=tangent*(.062-.009*j)
				_quad(0,p-w,p+w,q+w*.72,q-w*.72,_c(COAL,fade*.81))
				_line(1,p+w*.68,q+w*.41,.021,_c(SILK[k],fade*.73))
				if j==2:_tri(0,q,q+w,q+tangent*.26+ray*.44,_c(COAL,fade*.87))
				p=q
			var lift=Y*(.27+.36*sin(i))*(1.+1.89*reach)
			_puff(p+lift,ray*.72,UP*.52,_c(PALE[k],fade*.33))
			_streak(base+ray*.48,base+ray*1.03+lift*.97,p+lift*2.,p+lift,.043,snap,k,7)
	if big or f.impact_kind=="gather":
		# Contact throws a low cloud over the stones. Leave a torn gap at
		# the feet rather than drawing a complete circle around the player.
		for j in 15:
			var theta=j*2.39996
			var rim=r*(.79+.32*fposmod(j*.721,1.))
			var b=_seg(base,theta,rim)
			var wind=X.rotated(Y,theta)
			var side=wind.cross(Y)
			_puff(b,wind*.63,side*.97,_c(DARK[k],fade*.32))
			_puff(b+Y*.073,wind*.36,side*.94,_c(PALE[k],fade*.18))
			if j%2:_streak(b-side*.99,b+wind*.94+Y*.149,b+wind*.54+side*.42,b+side*1.21,.034,fade,k,7)
			needle(b+Y*.43,wind,u,fade,k,j)
	elif k!=2:return
	match k:
		0:
			# Wind unrolls in opposing sheets.
			for i in 6:
				var theta=PI*(i%2)+floorf(i*.5)*.16+reach*1.74
				var radius=r*(1.-.109*floorf(i*.5))
				_streak(_seg(base,theta,radius,.11),_seg(base,theta+.43,radius*1.32,.12+u),
					_seg(base,theta+1.17,radius*1.36,.61+.24*i),_seg(base,theta+1.79,radius,.22+.34*i),.091,fade,k)
		1:
			# Uneven black slabs with a single lit face at the crack.
			for i in 22:
				var ray=X.rotated(Y,i*2.39996)
				var p=base+ray*r*(.68+.33*sin(i*2.1))
				var extent=sin(PI*u)*(.67+.38*sin(i*1.71))
				var top=p+(Y*.93+ray*.63)*extent
				var side=ray.cross(Y)*extent*.29
				_tri(0,p-side,top,p+side,_c(COAL,fade*.92))
				_tri(1,p-side,top,p-side*.58,_c(PALE[k],fade*.88))
				_line(1,p,p-ray*.59,.013,_c(SILK[k],fade))
		2:
			# Scarlet after-cuts are paint only. The old hit is never repeated.
			var count=7 if big else 3
			for i in count:
				var age=u-i*.068-.106
				if age<0. or age>.51:continue
				var q=base+Y*(.61+fposmod(.511*i,1.07))
				var dir=X.rotated(VIEW,(.32+.218*(i%3))*(-1. if i%2 else 1.))
				var span=dir*(4.94 if big else 2.36)
				var gain=sin(PI*age/.51)
				_streak(q-span,q-span*.47+UP*.32,q+span*.41-UP*.28,q+span,.078,gain,2)
				_line(1,q-span*.81,q+span*.52,.014,_c(PALE[2],gain*.84))

func flight_ink(a):
	shown=0
	var f=a.flight
	var t=a.elapsed
	if f.pass_age<.87:_late_blades(a,f)
	if f.coda and f.after<.31:_merge(a,f,f.BEAT.fall[0]+f.after)
	if f.hover or f.move=="gather":_rider(a,f,t)
	match f.move:
		"gather":_array(a,f,t)
		"fall":_merge(a,f,t)
		"pass","dive","cross","lift","sweep","reverse","plunge":_thread(a,f,t)
	if f.after<.64:_shock(f)
	flock.multimesh.visible_instance_count=shown
	flock.visible=shown>0
	if shown:
		var hand=a._eye(a.pos,a.arc_height+.84)
		steel.set_shader_parameter("caster",Vector4(hand.x,hand.y,hand.z,1.))
		steel.set_shader_parameter("enemy",Vector4(warning_at.x,warning_at.y,warning_at.z,float(warning)))
		steel.set_shader_parameter("beat",clock)
		flock.set_instance_shader_parameter("dye",Vector4(style,0.,1.,0.))
