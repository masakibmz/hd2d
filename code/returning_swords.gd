extends Node3D
## The three sockets still belong to the live cel. Their geometry lives
## in world space, so a pivot or a dodge cannot drag an old trail along.
const STEEL=preload("res://shaders/cold_steel.gdshader")
const GRAIN=preload("res://assets/vfx/brush/xuan.png")
const VIEW=Vector3(0.,.55919290,.82903757)
const UP=Vector3(0.,.82903757,-.55919290)
const X=Vector3.RIGHT
const Y=Vector3.UP
const SIDE=[0.,-1.,1.]
const SAMPLES=32
const SPAN=[-1.,-.48,0.,.48,1.]
const POINT=.79

class Blade extends MeshInstance3D:
	var flight
	var rest=Vector3.ZERO
	var angle=0.
	var takeoff=Vector3.ZERO
	var rupture=Vector3.ZERO
	var direction=Vector3.ZERO
	var range_to_mark=1.
	var previous=Vector3.ZERO
	var turn_from=Vector3.ZERO
	var turned=false
	var path=PackedVector3Array()
	var ages=PackedFloat32Array()
	var strip=MeshInstance3D.new()
	var trace=PackedVector3Array()
	var vertices=PackedVector3Array()
	var settling_time=1.
	var dim=0.
	var heading=0.
	var pulse=0.
	var next_dust=0.
	var was_lit=false

var blades:Array[Blade]=[]
var order=[0,1,2]
var age=0.
var anchor=Vector3.ZERO
var lean=0.
var clear_side=1.
var settling=false
var style=0

func _ready():
	var shape=_condensation()
	for i in 3:
		var blade=Blade.new()
		blade.name="Blade%d"%(i+1)
		blade.mesh=shape
		blade.layers=2
		blade.top_level=true
		blade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(blade)
		blades.append(blade)

func _surface(pts:PackedVector3Array,uv:PackedVector2Array,columns:int,dynamic=false)->ArrayMesh:
	var idx=PackedInt32Array()
	for k in range(columns,pts.size()):
		if k%columns==0:continue
		var corner=k-columns-1
		idx.append_array(PackedInt32Array([corner,k-1,k,corner,k,corner+1]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=idx
	var m=ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_FLAG_USE_DYNAMIC_UPDATE if dynamic else 0)
	return m

func _condensation():
	# Open folds, no metal fittings. A very slight crown keeps the ink
	# behind the cel even at the shallowest angle of a charge.
	var pts=PackedVector3Array()
	var uv=PackedVector2Array()
	for j in 33:
		var s=j/32.
		for d in SPAN:
			pts.append(Vector3(.323*d,POINT-1.61*(1.-s),.031*(1.-d*d)))
			uv.append(Vector2(d,s))
	var m=_surface(pts,uv,SPAN.size())
	var mat=ShaderMaterial.new()
	mat.shader=STEEL
	mat.render_priority=7
	mat.set_shader_parameter("paper",GRAIN)
	m.surface_set_material(0,mat)
	return m

func _make_strip(b:Blade,mat:Material):
	# The topology, UVs, position buffer and material are all reused.
	# Only the XYZ stream changes. One draw per active blade.
	var uv=PackedVector2Array()
	b.trace.resize(SAMPLES+1)
	for j in SAMPLES+1:
		var s=float(j)/SAMPLES
		for d in SPAN:
			b.vertices.append(Vector3(s,d,0.))
			uv.append(Vector2(d,s))
	b.strip.mesh=_surface(b.vertices,uv,SPAN.size(),true)
	b.strip.custom_aabb=AABB(Vector3(-17.,-7.,-17.),Vector3(34.,14.,34.))
	b.strip.layers=2
	b.strip.material_override=mat
	b.strip.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	b.strip.name="Wake"
	b.strip.top_level=true
	b.strip.hide()
	b.add_child(b.strip)

func reset(actor,awaken=false):
	for b in blades:
		if not b.strip.mesh and actor.fx.sheets:_make_strip(b,actor.fx.sheets.brush.material)
	dock_all()
	age=0. if awaken else 2.
	anchor=_base(actor)
	clear_side=1.
	lean=_shoulder(actor)
	order=[0,1,2]
	settling=true
	tick(actor,0.)
	settling=false

func dock(slot:int):
	var b=blades[slot]
	b.flight=null
	b.settling_time=0.
	b.was_lit=false
	b.pulse=0.

func dock_all():
	for i in 3:
		dock(i)
		var b=blades[i]
		b.settling_time=1.
		b.strip.hide()
		b.path.clear()
		b.ages.clear()

func docked()->int:
	var n=0
	for blade in blades:
		if not blade.flight:n+=1
	return n

func prepare():
	# Reserve a free slot first. Only the next necessary note may call
	# back an airborne blade early.
	order.clear()
	for busy in [false,true]:
		for i in 3:
			if (blades[i].flight!=null)==busy:order.append(i)

func due(actor,slot:int)->float:
	if actor.state!="charge":return INF
	var j=order.find(slot)
	if j>=actor.charge_limit:return INF
	return maxf(0.,actor.CHIMES[j]-actor.elapsed)

func launch(actor,w):
	var i=order[w.ordinal]
	var b=blades[i]
	w.slot=i
	b.flight=w
	b.takeoff=b.global_position+b.global_basis.y*POINT
	b.rupture=b.global_position+b.global_basis.y*.21
	b.previous=b.takeoff
	b.direction=Vector3(w.axis.x,0.,w.axis.y)
	var mark=actor.enemy_pos if actor.duel else actor.world.npcs.get("dummy",w.origin+w.axis*w.span)
	var gap=(mark-w.origin).dot(w.axis)
	b.range_to_mark=clampf(gap,.78,w.span) if gap>0. else w.span
	b.path.clear()
	b.ages.clear()
	b.path.append(b.takeoff)
	b.ages.append(age)
	b.turned=false
	b.heading=b.angle
	b.next_dust=0.
	b.was_lit=false
	actor.fx.breach(b.rupture,b.direction,w.ordinal)

func _base(actor)->Vector3:
	return Vector3(actor.pos.x,actor.ground_y+.053+actor.arc_height,actor.pos.y)+VIEW*.043

func _shoulder(actor)->float:
	var side=signf(actor.facing.x) if absf(actor.facing.x)>=absf(actor.facing.y) else 0.
	if not actor.enemy:return side
	var gap=actor.enemy_pos-actor.pos
	# Fold away from an opponent directly above either shoulder.
	if absf(gap.x)>.43:clear_side=signf(gap.x)
	var overlap=(1.-smoothstep(1.25,2.23,absf(gap.x)))*smoothstep(.05,.75,-gap.y)
	overlap*=1.-smoothstep(3.49,4.57,-gap.y)
	return lerpf(side,clear_side,overlap)

func _trace(b:Blade,at:Vector3,span:float):
	# Resample by time, including the exact tip. At 30 Hz this gives the
	# same length as at 144 Hz. Retain one older control point for the tail.
	b.path.append(at)
	b.ages.append(age)
	while b.ages.size()>2 and (age-b.ages[1]>span or b.ages.size()>96):
		b.path.remove_at(0)
		b.ages.remove_at(0)
	var start=maxf(b.ages[0],age-span)
	var index=1
	var last=b.path.size()-1
	for j in SAMPLES:
		var t=lerpf(start,age,float(j)/SAMPLES)
		while index<last and b.ages[index]<t:index+=1
		var a=b.path[index-1]
		var c=b.path[index]
		var part=clampf((t-b.ages[index-1])/maxf(.00001,b.ages[index]-b.ages[index-1]),0.,1.)
		b.trace[j]=a.cubic_interpolate(c,b.path[maxi(0,index-2)],b.path[mini(last,index+1)],part)
	b.trace[SAMPLES]=at

func _wake(actor,b:Blade,back:float,opacity:float,ordinal:int):
	if not b.strip.mesh or b.trace.is_empty():return
	var at=b.trace[SAMPLES]
	var edge=UP
	var wide=[.587,.627,.431][style]*(1.+.077*ordinal)
	var gain=opacity*(1.-.09*smoothstep(.0,.12,back))
	var counter=0
	# Binormals are parallel transported across the reversal. An
	# instantaneous flip here would twist the mesh into a bow tie.
	for j in SAMPLES+1:
		var s=float(j)/SAMPLES
		var p=b.trace[j]
		var axis=b.trace[mini(j+1,SAMPLES)]-b.trace[maxi(j-1,0)]
		var normal=VIEW.cross(axis)
		if normal.length_squared()>.0000001:
			normal=normal.normalized()
			if edge.dot(normal)<0.:normal=-normal
			edge=normal
		var span=wide*(.28+.72*sin(s*2.58))*(1.-.74*smoothstep(.79,1.,s))
		span*=1.-.23*smoothstep(.0,.17,back)
		var wing=edge*span
		var roll=VIEW*span*(.29+.19*sin(5.1*s+ordinal*1.63-age*8.4))
		for d in SPAN:
			b.vertices[counter]=p-at+wing*d+roll*(d*d)
			counter+=1
		if j%3==1 and j>2 and j<SAMPLES:
			var flick=fposmod(j*.619+age*1.77,.999)
			var side=(.34+.82*flick)*(1. if j%2 else -1.)
			actor.fx.needle(p+wing*side,axis,flick,gain*(.37+.63*s),style,j)
	b.strip.mesh.surface_update_vertex_region(0,0,b.vertices.to_byte_array())
	b.strip.global_position=at
	b.strip.set_instance_shader_parameter("pass_info",Vector4(age,gain,8.,back))
	b.strip.set_instance_shader_parameter("dye",Vector4(style,ordinal,1.,0.))
	b.strip.show()

func _outbound(actor,b,w)->Vector3:
	var j=w.ordinal
	# The span shortens after a hit, so derive progress from the swept
	# position rather than the remaining distance to the reversal.
	var range_m=(w.p-w.origin).dot(w.axis)
	var phase=clampf(range_m/b.range_to_mark,0.,1.)
	var bow=sin(PI*phase)
	var cross=sin(TAU*phase)
	var arrival=smoothstep(.68,1.,phase)
	var lane=[.24,-.31,.03][j]
	var offset=[.141,.093,-.093][j]
	var slope=0.
	match style:
		0:
			slope=bow*[.783,-.183,.282][j]+cross*[.201,-.066,-.128][j]
			offset+=[.112,.152,.079][j]*cross
		1:
			slope=bow*[.346,.12,-.39][j]
			if j==2:lane=-.343
		2:
			slope=cross*[.515,-.484,.38][j]+bow*[.161,.14,-.061][j]
			offset+=cross*[-.389,.379,-.19][j]
	var height=.894+lane*(1.-.51*arrival)+slope
	var side=b.direction.cross(Y)*(offset*bow+.29*SIDE[j]*absf(w.axis.y)*(1.-.65*arrival))
	var lead=.494+.31*exp(-w.age*6.7)*sin(w.age*28.+j*.51)+.173*cross
	lead*=smoothstep(0.,.87,w.span)
	var apex=actor._eye(w.p,height)+b.direction*lead+side
	var burst=clampf(w.age/[.089,.078,.068][style],0.,1.)
	# Cross the coat on its far side, then snap onto the swept path.
	var p=b.takeoff.lerp(apex,1.-pow(1.-burst,2.46))
	p+=UP*sin(burst*PI)*[.144,-.087,.168][j]
	return p-VIEW*((1.-smoothstep(.032,.144,w.age))*.68)

func _inbound(actor,b,w)->Vector3:
	var u=w.back
	var j=w.ordinal
	var lift=sin(PI*u)
	var arc=[1.27,.18,.743][j]
	var swing=Vector3.ZERO
	if style==1:arc=[.57,.31,-.39][j]
	if style==2:
		arc+=.543*cos(PI*u)*(1. if j!=1 else -1.)
		swing=b.direction.cross(Y)*sin(TAU*u)*[.44,-.47,.29][j]
	var body=actor._eye(w.p,.87)
	var tip=b.rest+UP.rotated(VIEW,b.angle)*.17
	var join_from=b.turn_from-actor._eye(w.turn,.87)
	var p=body+join_from*(1.-smoothstep(.0,.32,u))
	p+=Y*(arc*lift)+swing+X*SIDE[j]*.43*lift*absf(w.axis.y)
	p+=b.direction*(lift*.48+minf(b.range_to_mark,10.)*u*(1.-smoothstep(.0,.17,u)))
	p=p.lerp(tip,smoothstep(.676,1.,u))
	# At the last bend take the strand behind the opaque cel. This is
	# particularly visible on the cheek while the second slot is docking.
	var depth=(p-actor._point(actor.pos)).dot(VIEW)
	return p-VIEW*maxf(0.,depth+.079)*smoothstep(.62,.852,u)

func _fly(actor,b:Blade,dt:float):
	var w=b.flight
	if dt>0.:
		if w.returning and not b.turned:
			b.turn_from=b.previous
			b.turned=true
		var at=_inbound(actor,b,w) if w.returning else _outbound(actor,b,w)
		var v=at-b.previous
		if v.length_squared()>.000001:
			var tangent=atan2(-v.x,v.dot(UP))
			b.heading=lerp_angle(b.heading,tangent,1.-exp(-dt*81.))
		b.previous=at
		_trace(b,at,[.18,.158,.146][style]*(1.+.17*smoothstep(.0,.22,w.back)))
		if style==1 and w.ordinal==2 and not w.returning and w.age>b.next_dust:
			b.next_dust=w.age+.072
			actor.fx.quarry(actor._point(w.p),w.axis,.65)
	_wake(actor,b,w.back,1.,w.ordinal)
	# A blade survives only as a leading point. On return it dissolves
	# completely, leaving the curving fibres to find the moving shoulder.
	var fade=1.-smoothstep(.0,.091,w.back) if w.returning else 1.
	var scale0=lerpf(1.,.615,smoothstep(0.,.076,w.age))
	var center=b.previous-UP.rotated(VIEW,b.heading)*POINT*scale0
	_place(b,center,b.heading,scale0,1.,fade,w.ordinal,1.)
	if w.age<.168:actor.fx.pressure(b.rupture,b.direction,w.age/.168,1.2)
	if style==2 and w.age>.042:
		actor.fx.aftercut(b.previous,b.direction,w.ordinal,w.back,w.age)
	if not w.returning and w.age>.069:
		actor.fx.undercurrent(actor._point(w.p),b.direction,w.ordinal,age)
	if w.returning:
		actor.fx.needle(b.previous,b.direction,.46,.89,style,0)

func _place(b:Blade,at:Vector3,angle:float,k:float,lit:float,opacity:float,slot:int,jet=0.):
	b.global_transform=Transform3D(Basis(X,UP,VIEW).rotated(VIEW,angle).scaled(Vector3.ONE*k),at)
	b.set_instance_shader_parameter("dye",Vector4(style,slot,opacity,0.))
	b.set_instance_shader_parameter("spirit",Vector4(age,lit,b.pulse,jet))

func _rest(actor,b:Blade,i:int,dt:float):
	var j=order.find(i)
	var charging=actor.state=="charge"
	var cutting=actor.state=="wave" and actor.wave_cuts<actor.charge_echo
	var lit=(charging and actor.charge>j) or (cutting and actor.charge_echo>j and actor.wave_cuts<=j)
	var aim=smoothstep(.234,.4,actor.elapsed) if charging else 1. if cutting else 0.
	var strike=actor.HIT[5]+actor.release_beats()[j]
	var pull=smoothstep(strike-.076,strike-.01,actor.elapsed) if cutting and lit else 0.
	var born=smoothstep(i*.121,.387+i*.121,age)
	var breathing=sin(age*2.41+i*2.12)
	var s=SIDE[i]
	if lit and not b.was_lit:b.pulse=1.
	b.was_lit=lit
	b.pulse=maxf(0.,b.pulse-dt*4.92)
	b.dim=lerpf(b.dim,float(lit),1.-exp(-dt*32.))
	var tremble=(.003*b.dim+.017*b.pulse)*sin(age*99.+i)
	var spread=absf(lean)
	var h=[1.882,1.343,1.241][i]+.134*s*lean
	var x=s*(.747-.309*spread)-.942*lean
	var aim_side=signf(actor.facing.x) if absf(actor.facing.x)>.36 else clear_side
	var side_mix=smoothstep(.24,.87,absf(actor.facing.x))
	var press_x=lerpf([-.78,-1.37,.98][i],[-1.193,-1.579,-1.317][i],side_mix)*aim_side
	x=lerpf(x,press_x,aim)+.032*cos(age*2.13+i)
	h=lerpf(h,[1.93,1.317,.762][i]+(1.-side_mix)*[.246,.05,.51][i],aim)
	h+=.053*breathing+.051*b.dim+tremble
	var target=anchor+X*x+UP*(h-(1.-born)*.59)
	var ready_angle=-s*.329+lean*.317+.037*breathing
	var v=Vector3(actor.facing.x,0.,actor.facing.y)
	var sight=v*5.94-X*x-UP*(h-.81)
	var lock=atan2(-sight.x,sight.dot(UP))
	var tilt=lerp_angle(ready_angle,lock,aim)+tremble*.66
	b.angle=lerp_angle(b.angle,tilt,1. if settling else 1.-exp(-dt*(16.+aim*26.)))
	b.rest=b.rest.lerp(target,1. if settling else 1.-exp(-dt*(21.-i+aim*16.)))
	if b.flight:
		_fly(actor,b,dt)
		return
	b.settling_time+=dt
	var line=UP.rotated(VIEW,b.angle)
	var again=smoothstep(0.,.132,b.settling_time)
	var opacity=born*(.86+.14*b.dim)*(.14+.86*again)
	var k=(.865+.133*b.dim)*(.61+.39*again)*[1.,1.073,.922][style]
	var site=b.rest-line*(pull*(.267+.034*j)) + UP*(pull*.047)
	_place(b,site,b.angle,k,b.dim,opacity,i)
	if b.settling_time<.156:
		var part=b.settling_time/.156
		if not b.path.is_empty():
			if dt>0.:_trace(b,site+line*.17,.18)
			_wake(actor,b,1.,1.-smoothstep(.0,.97,part),j)
		actor.fx.reform(site,line,part)
	elif b.strip.visible:
		b.strip.hide()
		b.path.clear()
		b.ages.clear()
	if actor.fx.painting and born>.49:
		actor.fx.socket(site,line,k,i,b.dim,b.pulse,age,opacity)

func tick(actor,dt:float):
	age+=dt
	style=actor.fx.style
	anchor=anchor.lerp(_base(actor),1.-exp(-dt*19.))
	lean=lerpf(lean,_shoulder(actor),1.-exp(-dt*14.))
	for i in 3:_rest(actor,blades[i],i,dt)
