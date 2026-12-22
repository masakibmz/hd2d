extends "res://code/sword_ink.gd"
## Only the seal ranks use the inventory paintings.
const SKY_STEEL=preload("res://shaders/sky_steel.gdshader")
const INLAYS=preload("res://assets/ui/armory.png")
const FIBRES=preload("res://assets/vfx/brush/xuan.png")
const LIMIT=56
enum Shape { SEAL, RIDE, CAGE, FALL }
const RIDERS=preload("res://assets/sprites/r15/steel.png")
const RIDE_LENGTH=[2.41,2.54,2.33]
const DROP=.14
const GIANT=4.68
const BURIAL=1./3.
const SHATTER=.3
const AFTERGLOW=.64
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
	steel.set_shader_parameter("riders",RIDERS)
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

func _sword(tip:Vector3,dir:Vector3,size:float,alpha:float,school:int,seed:int,shape=Shape.SEAL,buried=0.):
	if alpha<=.008 or size<.035 or shown>=LIMIT:return
	var v=dir.normalized()
	var across=VIEW.cross(v).normalized()
	if across.is_zero_approx():across=X
	var wide=1.73
	match shape:
		Shape.SEAL:across=across.rotated(v,sin(seed*1.68+clock*2.)*.44)
		Shape.RIDE:wide=1.42
		Shape.CAGE:wide=.75
		Shape.FALL:wide=.92
	var basis=Basis(v*size,across*size*wide,v.cross(across)*size)
	var opacity=alpha if shape in [Shape.FALL,Shape.RIDE] else alpha*_clear(tip)
	var data=Color(opacity,fposmod(seed*.691,1.),buried,float(shape))
	flock.multimesh.set_instance_transform(shown,Transform3D(basis,tip))
	flock.multimesh.set_instance_custom_data(shown,data)
	shown+=1
	if shape==Shape.SEAL and seed%3==1:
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

# Match the ground heading in the camera plane. Keep enough of the
# northbound point above the rider's silhouette to read the direction.
func ride_axis(facing:Vector2)->Vector3:
	var ground=Vector3(facing.x,0.,facing.y)
	return (X*ground.x+UP*ground.dot(UP)).normalized()

func _rider(a,f,t):
	var leading=ride_axis(a.ride_dir)
	var vertical=leading.dot(UP)
	var length=RIDE_LENGTH[style]*(1.-.065*vertical*vertical)
	var p=Vector3(a.pos.x,a.ground_y+.047+a.arc_height,a.pos.y)-VIEW*.074
	p-=UP*([.031,.049,.027][style]*length)
	var reach=lerpf(length*.478,1.90 if vertical>0. else length*.55,vertical*vertical)
	var center=p+leading*(reach-length*.5)
	var lift=1. if a.air.mode!="" else (a.ride_height if a.riding() else smoothstep(.0,.85,a.arc_height))
	var part=smoothstep(0.,.91,lift)
	if part<1. and a.swords:
		var arc=sin(PI*part)
		center=a.air.scabbard(a).lerp(center,part)+X*arc*(.81 if a.ride_dir.x>=0. else -.81)+VIEW*arc*.46
		leading=UP.rotated(VIEW,lerp_angle(-1.12 if a.hero.look!=3 else 1.12,atan2(-leading.x,vertical),part))
		length=lerpf(1.12,length,part)
	a.air.place(a,center,leading,length)
	center=a.air.center
	leading=a.air.leading
	length=a.air.size
	var tip=center+leading*length*.5
	var across=VIEW.cross(leading).normalized()
	var amount=1. if a.swords else part
	var pressure0=clampf(a.ride_wind*.47+a.ride_turn*.33+absf(a.ride_surge)+sin(PI*part)*.8,0.,1.)
	_sword(tip,leading,length,amount,style,7,Shape.RIDE,pressure0)
	if amount<.01 or a.air.mode!="" or a.air.recall>0. or a.air.wave:return
	var tail=tip-leading*length*.962
	var speed=a.ride_wind
	var gain=amount*part*(.33+.48*speed+.19*pressure0)
	var slip=tail-leading*(.28+speed*1.13)+across*(a.ride_turn*.45+.06*sin(clock*6.))
	_streak(slip,slip+leading*.35+across*.07,tail-across*.06,tail+leading*.39,[.044,.092,.034][style],gain*.73,style,9)
	# In front view the pommel hides behind the head. Catch a little
	# reflected light on the exposed edge instead of drawing over the face.
	if vertical<-.96:
		var gleam=fposmod(clock*.62,1.)
		_shine(tip-leading*length*lerpf(.41,.09,gleam),leading,.087,gain*sin(PI*gleam)*.63,PALE[style])
		return
	match style:
		0:
			# A single fine wake flicks up behind the jade pommel.
			var end=tail-leading*(.46+speed*.87)
			var curl=across*(.13*sin(clock*4.)+.04)
			_streak(end+curl, end+leading*.31-curl, tail-leading*.42+across*.12,tail,.024,gain,0,9)
			needle(end+curl,leading,fposmod(clock*.93,1.),gain,0,1)
		1:
			# Brief flecks of gold fall away from the square fitting.
			for j in 4:
				var u=fposmod(clock*(1.17+j*.13)+j*.38,1.)
				var at=tail-leading*(.12+speed*.78)*u+across*sin(j*4.+u)*.096-UP*.29*u*u
				needle(at,leading,u,gain,1,j)
		2:
			# Each petal folds over its midrib as it drifts down.
			for j in 3:
				var u=fposmod(clock*(.79+.09*j)+j*.37,1.)
				var angle=clock*4.6+j*2.39
				var at=tail-leading*u*(.23+speed*1.02)+across*.12*sin(angle)-UP*.32*u*u
				var stem=X.rotated(VIEW,angle*.61)*(.053+.009*j)
				var wing=VIEW.cross(stem)*(.43+.23*sin(angle*1.7))
				var alpha=gain*sin(PI*u)*_clear(at)
				_tri(0,at-stem,at+wing,at+stem,_c(SILK[2],alpha))
				_tri(0,at-stem,at+stem,at-wing*.72,_c(PINK[0],alpha))

func _late_blades(a,f):
	# The real three slots draw both legs of the path in returning_swords.
	for j in 3:
		var elapsed=f.pass_age-f.LATE[j]
		if elapsed>=0. and elapsed<.17:
			pressure(a._eye(f.pass_target,.82),a.swords.blades[j].global_basis.y,elapsed/.17,.58)

func _array(a,f,t):
	var subject=a._point(f.aim)
	var active=t<.89
	if not active:return
	var gain=smoothstep(.284,.483,t)*(1.-smoothstep(.734,.87,t))
	if t<.547 and a.air.mode!="array":
		var hand=a.hero.steel_point(false)
		var other=a.hero.socket_point(a.hero.fingers)
		_shine(other+Y*.054,Y,.113,.86*sin(PI*t/.547),PALE[style])
		_streak(hand,hand+Y*.062,other+X*.071,other,.013,.62,style)
	if gain<.004:return
	# Tiered ranks. Delay the far needles by a few thousandths of a
	# second each. The centre lane stays clear for the live opponent.
	var total=29 if sky and sky.lite else 47
	if a.air.mode=="array":total=10 if sky and sky.lite else 16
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

func _formation(a,center:Vector3,t:float,past:float,fade:float,k:int):
	var lite=sky and sky.lite
	var count=8 if lite else 12
	var step=TAU/count
	var open=smoothstep(.04,.304,t)
	var r=lerpf(.43,2.52,open)
	var recede=smoothstep(-.14,.072,past)
	var gain=smoothstep(.04,.18,t)*fade*(1.-.43*recede)
	if gain<=.005:return
	var ink=_c(DARK[k],.74*gain)
	var edge=_c(PALE[k],.86*gain)
	var wash=_c(SILK[k],.74*gain)
	# The sockets sit on the ground, not on a billboard facing the lens.
	_arc(0,center,0.,r,0.,TAU,.084,ink,count*4)
	_arc(1,center,0.,r,0.,TAU,.024,edge,count*4)
	_arc(1,center,0.,r*.73,0.,TAU,.016,wash,count*3)
	if not lite:
		for j in 3:
			var wind=t*2.39+j*TAU/3.
			_arc(1,center,wind,r-.19,0.,1.67,.157,_c(SILK[k],gain*.19),12,true)
			_arc(1,center,wind,r*.69,.37,1.42,.025,edge,9,true)
			var star=_seg(center,wind,r,.014)
			_shine(star,X,.36,gain,PALE[k])
	for i in count:
		var angle=step*i+.16
		var salt=fposmod(i*.618,1.)
		var ray=Vector3(cos(angle),0.,sin(angle))
		var flank=ray.cross(Y)
		var at=center+ray*r
		var tick=ray*(.116 if i%2 else .192)
		_arc(1,center,angle,r+.156,.056,step-.041,.025,wash,4,true)
		_line(1,at-tick*1.65,at+tick*1.72,.02,edge)
		_diamond(1,at,tick,flank*.066,edge)
		if not lite:
			_puff(at,flank*.48,ray*.36,_c(SILK[k],gain*.32))
			_line(1,at-ray*.79-flank*.106,at-ray*.51,.015,wash)
			_line(1,at-ray*.79+flank*.106,at-ray*.51,.015,wash)
			_arc(1,center,angle,r-.122,.073,step-.048,.01,edge,4)
		var start=.162+salt*.197
		if t<=start:continue
		var u=clampf((t-start)/.174,0.,1.)
		var z=4.78*(1.-u*u)
		var front=smoothstep(.13,.89,ray.z)
		var length0=1.47+.43*salt-.37*front
		var strength=gain*smoothstep(0.,.29,u)*(1.-.38*front)*(1.-.53*recede)
		# Leave the casting hand visible, including at a short landing.
		var delta=at-a._eye(a.pos,a.arc_height+.82)
		strength*=.14+.86*smoothstep(.25,.77,Vector2(delta.x,delta.dot(UP)*.52).length())
		var tip=at+Y*z
		_sword(tip,-Y,length0,strength,k,i,Shape.CAGE)
		var light=strength*(1.-smoothstep(start+.22,start+.51,t))
		if light>.008:
			var top=tip+Y*(length0+2.26+1.63*salt)
			_line(1,tip,top,.018,_c(PALE[k],light*.85))
			_tri(1,tip-X*.072,tip+X*.072,top,_c(SILK[k],light*.24))
		if z<.012:
			_diamond(1,at+Y*.01,flank*.21,ray*.107,_c(SILK[k],strength))
			if not lite:_shine(at,Y,.12+light*.28,strength,PALE[k])

# Restore the view and release the cage by the original recovery beat.
# Only debris may remain in the pre-existing 640 ms shock window.
func fall_fade(f)->float:
	var release=f.BEAT.fall[2]-f.BEAT.fall[0]
	return 1.-smoothstep(SHATTER-.02,release,f.after)

func _merge(a,f,t):
	var contact=f.BEAT.fall[0]
	var past=t-contact
	var landed=past>=0.
	var center=a._point(f.last_impact if landed else f.aim,.076)
	var k=f.imprint if landed else style
	var fade=fall_fade(f) if landed else 1.
	_formation(a,center,t,past,fade,k)
	if past< -DROP or past>=SHATTER:return
	# The tip traverses the last third below the surface. Model-space
	# clipping keeps the buried facet out of gaps between paving stones.
	var tilt=_plumb(center,f)
	var u=clampf(1.+past/DROP,0.,1.)
	var height=6.45*(1.-u*u)-GIANT*BURIAL
	var tip=center+tilt*height
	_sword(tip,-tilt,GIANT,1.,k,5,Shape.FALL,maxf(0.,-height/GIANT))
	var draft=1.-smoothstep(.0,.071,past)
	if draft>.01:
		var root=center+tilt*maxf(0.,height)
		for i in (4 if sky and sky.lite else 7):
			var salt=fposmod(.617*i+.21,1.)
			var offset=X*(-.49+salt*.92)
			var start=root+offset*.73+tilt*(.107+salt*1.18)
			var end=start+tilt*(3.8+2.6*salt)+offset*.81
			_tri(1,start-X*.042,start+X*.042,end,_c(SILK[k],draft*.34))
			_line(1,start,end,.017 if i%3 else .034,_c(PALE[k],draft*(.49+.43*salt)))
		_streak(root-X*.16,root-X*.51+Y*.98,root-X*.66+Y*2.4,root+tilt*5.47-X*.18,.052,draft*.91,k,9)

func _plumb(center:Vector3,f)->Vector3:
	var side=1. if f.end.x>=center.x else -1.
	return (Y-X*.091*side+Z*.027).normalized()

func _thread(a,f,t):
	var dir=Vector3(f.axis.x,0.,f.axis.y)
	var crosswind=dir.cross(Y)
	var home=a._eye(f.start,f.height+.87)
	var away=a._eye(f.end,a.arc_height+.79)
	var u=smoothstep(.029,.214,t)
	if a.air.mode=="rush":
		# Draw behind the trailing boot, leaving both shoulders and the seal clear.
		var path=a._point(a.pos,a.arc_height-.15)-dir*.61
		var base=a._point(f.start,f.height-.13)
		var light=smoothstep(.05,.124,t)*(1.-smoothstep(.18,.34,t))
		for i in 2:
			var side=crosswind*(.51 if i==0 else -.67)
			_streak(base,base+side-UP*.64,path+side*.81-UP*.28,path,.038 if i==0 else .021,light*.62,style,11)
		return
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

func _cleft(base:Vector3,t:float,k:int,fade:float):
	var lite=sky and sky.lite
	var reach=.17+.83*(1.-pow(1.-minf(1.,t/.177),2.7))
	for i in (7 if lite else 11):
		var ray=X.rotated(Y,2.39996*i+.26)
		var flank=ray.cross(Y)
		var salt=fposmod(i*.741+.13,1.)
		var distance=1.02+salt*1.81
		var prev=base
		# Reveal a fixed fracture. Its branches stay pinned to the ground.
		for j in 5:
			var portion=minf(reach*5.-j,1.)
			if portion<=0.:break
			var corner=base+ray*distance*((j+1)*.2)+flank*sin(i*3.74+j*8.39)*.181
			var at=prev.lerp(corner,portion)
			var w=flank*(.064-.011*j)
			_quad(0,prev-w,prev+w,at+w*.67,at-w*.67,_c(COAL,fade))
			_line(1,prev+w*.76,at+w*.43,.018-.003*j,_c(SILK[k],fade*(.84-.12*j)))
			if j==2 and portion>=.999:
				_tri(0,at,at+w,at+flank*.38+ray*.56,_c(COAL,fade*.86))
			prev=at
		# One broken face and one very narrow sunlit face per piece of slate.
		var foot=base+ray*(.16+salt*.66)
		var high=(.26+salt*.54)*(.31+.69*smoothstep(0.,.08,t))
		var top=foot+(Y+ray*.51)*high
		var wide=X*(.129+.16*salt)
		_tri(0,foot-wide,top,foot+wide,_c(COAL,fade))
		_tri(0,foot-wide,top,foot+wide*.19,_c(DARK[k],fade))
		_tri(1,foot+wide*.24,top,foot+wide*.86,_c(SILK[k],fade*.61))
		_line(1,foot-wide,top,.011,_c(SILK[k],fade*.7))

func _crystal(p:Vector3,dir:Vector3,size:float,k:int,opacity:float):
	var long=dir*size
	var side=VIEW.cross(long)*.37
	var point=p+long
	var tail=p-long*.76
	_tri(0,point,p+side,tail,_c(DARK[k],opacity))
	_tri(1,point,p-side,tail,_c(SILK[k],opacity))
	_tri(1,point,p-side,tail+side*.43,_c(PALE[k],.74*opacity))

func _helix(base:Vector3,axis:Vector3,t:float,k:int):
	var lite=sky and sky.lite
	var gain=smoothstep(.004,.079,t)*(1.-smoothstep(SHATTER-.06,SHATTER+.042,t))
	if gain<.01:return
	var n=14 if lite else 25
	for j in 2:
		var last=base
		var prev=Vector3.ZERO
		for i in n+1:
			var u=float(i)/n
			var a=u*(7.54-.69*j)+.35+j*2.61-13.7*t
			var h=.17+(t-.12)*3.8+u*(2.76+.19*j)-j*.14
			var r=(.78+.226*j)*(1.-.35*u)+.114*sin(4.7*u+j)
			var spot=base+axis*h+Vector3(cos(a)*r,0.,sin(a)*r)
			var w=axis*((.086-.027*j)*sin(PI*u))
			# Omit the short section occluded by the opaque middle facet.
			if i and h>.05 and h<GIANT*.66 and (sin(a)>0. or absf(cos(a))*r>.139):
				var amount=gain*(.67+.33*sin(a))*smoothstep(.03,.28,h)
				if not lite:_quad(1,last-prev*2.6,last+prev*1.2,spot+w*1.2,spot-w*2.6,_c(SILK[k],amount*.18))
				_quad(1,last-prev,last+prev,spot+w,spot-w,_c(SILK[k],amount*.8))
				_line(1,last+prev,spot+w,.024,_c(PALE[k],amount))
				if i%6==3:needle(spot,spot-last,.46,amount,k,i+j)
			prev=w
			last=spot

func _shards_out(base:Vector3,axis:Vector3,t:float,k:int):
	var lite=sky and sky.lite
	var opening=t>=SHATTER
	var u=(t-SHATTER)/(AFTERGLOW-SHATTER) if opening else t/SHATTER
	var reach=1.-pow(1.-u,2.035)
	var fade=1.-smoothstep(.35,1.,u)
	var count=(18 if lite else 31) if opening else (9 if lite else 17)
	for i in count:
		var salt=fposmod(i*.733+.46,1.)
		var ray=X.rotated(Y,2.39996*i+.31)
		var height=fposmod(i*.627,.993)
		var start=base+axis*(.088+height*2.99 if opening else .054)
		var v=ray*(.86+2.22*salt)+Y*(.55+height*1.37)
		var p=start+v*reach-Y*u*u*1.61
		if p.y<base.y:continue
		var facing=(v+UP*.28).normalized().rotated(VIEW,u*(3.+salt*6.))
		_crystal(p,facing,(.067+.124*salt)*(1. if opening else .76),k,fade)
		if opening and i%2 and u<.76:
			var line=start.lerp(p,.49)
			_line(1,line,p+v*.41,.017,_c(PALE[k],1.-smoothstep(.02,.76,u)))

func _shock(a,f):
	var k=f.imprint
	if f.impact_kind=="fall":
		var at=a._point(f.last_impact,.081)
		var axis=_plumb(at,f)
		var fade0=fall_fade(f)
		if fade0>.001:
			_cleft(at,f.after,k,fade0)
			_helix(at,axis,f.after,k)
		_shards_out(at,axis,f.after,k)
		return
	var u=f.after/.41
	if u>=1.:return
	var base=Vector3(f.last_impact.x,.081,f.last_impact.y)
	var reach=1.-pow(1.-u,2.48)
	var r=.54+reach*2.04
	var fade=1.-smoothstep(.17,1.,u)
	if f.impact_kind=="gather":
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
			for i in 3:
				var age=u-i*.068-.106
				if age<0. or age>.51:continue
				var q=base+Y*(.61+fposmod(.511*i,1.07))
				var dir=X.rotated(VIEW,(.32+.218*(i%3))*(-1. if i%2 else 1.))
				var span=dir*2.36
				var gain=sin(PI*age/.51)
				_streak(q-span,q-span*.47+UP*.32,q+span*.41-UP*.28,q+span,.078,gain,2)
				_line(1,q-span*.81,q+span*.52,.014,_c(PALE[2],gain*.84))

func flight_ink(a):
	if not flock:_make_flock()
	shown=0
	var f=a.flight
	var t=a.elapsed
	if f.pass_age<.87:_late_blades(a,f)
	if (f.move=="fall" and f.hit) or f.coda:
		if fall_fade(f)>.001:_merge(a,f,f.BEAT.fall[0]+f.after)
	a.air.active=false
	if a.air.visible(a):_rider(a,f,t)
	match f.move:
		"gather":_array(a,f,t)
		"fall":
			if not f.hit:_merge(a,f,t)
		"pass","dive","cross","lift","sweep","reverse","plunge":_thread(a,f,t)
	if f.after<AFTERGLOW:_shock(a,f)
	flock.multimesh.visible_instance_count=shown
	flock.visible=shown>0
	if shown:
		var hand=a._eye(a.pos,a.arc_height+.84)
		steel.set_shader_parameter("caster",Vector4(hand.x,hand.y,hand.z,1.))
		steel.set_shader_parameter("enemy",Vector4(warning_at.x,warning_at.y,warning_at.z,float(warning)))
		steel.set_shader_parameter("beat",clock)
		flock.set_instance_shader_parameter("dye",Vector4(style,0.,1.,0.))
