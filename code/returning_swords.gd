extends Node3D
## The three sockets still belong to the live cel. Their geometry lives
## in world space, so a pivot or a dodge cannot drag an old trail along.
const STEEL=preload("res://shaders/cold_steel.gdshader")
const BLADES=preload("res://assets/sprites/tingming/lingjian.png")
const VIEW=Vector3(0.,.55919290,.82903757)
const UP=Vector3(0.,.82903757,-.55919290)
const X=Vector3.RIGHT
const Y=Vector3.UP
const SIDE=[0.,-1.,1.]
const SAMPLES=24
const SPAN=[-1.,0.,1.]
const POINT=.5

class Blade extends MeshInstance3D:
	var flight
	var rest=Vector3.ZERO
	var offset=Vector3.ZERO
	var turn_offset=Vector3.ZERO
	var turn_angle=0.
	var pivot_time=1.
	var face=-1
	var length0=1.
	var travel=0.
	var draw_time=0.
	var airborne_cast=false
	var seat=-1
	var spread=0.
	var draw_lift=0.
	var ward_offset=Vector3.ZERO
	var ward_angle=0.
	var ward_mix=0.
	var chase_from=Vector3.ZERO
	var chasing=false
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
# The ride is the physical weapon, only its wake shares this mesh pool.
var trail=Blade.new()
# Limit for available auxiliaries in an aerial form. All three remain drawn.
var count=3
var order=[0,1,2]
var pick_rng=RandomNumberGenerator.new()
var last_single=-1
var age=0.
var anchor=Vector3.ZERO
var style=0
var ground=0.

func _ready():
	var shape=_condensation()
	add_child(trail)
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
	# Shared two-sided plane. The shader cuts the edge and the guard.
	var pts=PackedVector3Array()
	var uv=PackedVector2Array()
	for s in [0.,1.]:
		for d in [-1.,1.]:
			pts.append(Vector3(.25*d,(s-.5)*(4./3.),0.))
			uv.append(Vector2(s,.5+.5*d))
	var m=_surface(pts,uv,2)
	var mat=ShaderMaterial.new()
	mat.shader=STEEL
	mat.render_priority=7
	mat.set_shader_parameter("steel",BLADES)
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
	for b in blades+[trail]:
		if not b.strip.mesh and actor.fx.sheets:_make_strip(b,actor.fx.sheets.brush.material)
	dock_all()
	age=0. if awaken else 2.
	order=[0,1,2]
	last_single=-1
	tick(actor,0.)

func dock(slot:int):
	var b=blades[slot]
	b.flight=null
	b.settling_time=0.
	b.was_lit=false
	b.pulse=0.
	b.dim=0.

func dock_all():
	trail.strip.hide()
	trail.path.clear()
	trail.ages.clear()
	for i in 3:
		dock(i)
		var b=blades[i]
		b.settling_time=1.
		b.draw_time=0.
		b.seat=-1
		b.spread=0.
		b.draw_lift=0.
		b.ward_mix=0.
		b.chasing=false
		b.face=-1
		b.pivot_time=1.
		b.strip.hide()
		b.path.clear()
		b.ages.clear()

func docked()->int:
	var n=0
	for blade in blades:
		if not blade.flight:n+=1
	return n

func prepare(limit:int):
	# Reserve a free slot first. Only the next necessary slot may call
	# back an airborne blade early.
	order.clear()
	for busy in [false,true]:
		for i in 3:
			if (blades[i].flight!=null)==busy:order.append(i)

	if limit==1:
		# Lock the chosen slot for the entire draw, through launch and recall.
		var choices=order.slice(0,docked())
		if choices.size()>1:
			choices.erase(last_single)
			var picked=choices[pick_rng.randi_range(0,choices.size()-1)]
			order.erase(picked)
			order.push_front(picked)

func due(actor,slot:int)->float:
	if actor.state!="charge":return INF
	var j=order.find(slot)
	if j>=actor.charge_limit:return INF
	return maxf(0.,actor.EDGES[j]-actor.elapsed)

func launch(actor,w):
	var i=order[w.ordinal]
	if actor.charge_limit==1:last_single=i
	var b=blades[i]
	w.slot=i
	b.flight=w
	b.airborne_cast=actor.air.mode=="edict"
	b.chasing=false
	b.pulse=0.
	b.takeoff=b.global_position+b.global_basis.y*POINT
	b.rupture=b.global_position+b.global_basis.y*.21
	b.previous=b.takeoff
	b.direction=Vector3(w.axis.x,0.,w.axis.y)
	var mark=actor.enemy_pos if actor.duel else actor.world.npcs.get("dummy",w.origin+w.axis*w.span)
	var gap=(mark-w.origin).dot(w.axis)
	b.range_to_mark=clampf(gap,.78,w.span) if gap>0. else w.span
	b.path.clear()
	b.ages.clear()
	b.strip.hide()
	b.path.append(b.takeoff)
	b.ages.append(age)
	b.turned=false
	b.heading=b.angle
	b.next_dust=0.
	b.was_lit=false
	actor.fx.breach(b.rupture,b.direction,w.ordinal)

func _base(actor)->Vector3:
	return Vector3(actor.pos.x,actor.ground_y+.053+actor.arc_height,actor.pos.y)+VIEW*.043

func _trace(b:Blade,at:Vector3,span:float):
	# Resample by time, including the exact tip. At 30 Hz this gives the
	# same length as at 144 Hz. Retain one older control point for the tail.
	b.path.append(at)
	b.ages.append(age)
	if b.path.size()==1:
		b.trace.fill(at)
		return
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
	if not b.strip.mesh or b.trace.is_empty() or b.path.size()<2:return
	var at=b.trace[SAMPLES]
	var edge=UP
	var tint=b.flight.style if b.flight else style
	var wide=[.184,.206,.153][tint]*(1.+.077*ordinal)
	if not b.flight:wide*=.32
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
		if j%5==1 and j>2 and j<SAMPLES:
			var flick=fposmod(j*.619+age*1.77,.999)
			var side=(.34+.82*flick)*(1. if j%2 else -1.)
			actor.fx.needle(p+wing*side,axis,flick,gain*(.37+.63*s),tint,j)
	b.strip.mesh.surface_update_vertex_region(0,0,b.vertices.to_byte_array())
	b.strip.global_position=at
	b.strip.set_instance_shader_parameter("pass_info",Vector4(age,gain,8.,back))
	b.strip.set_instance_shader_parameter("dye",Vector4(tint,ordinal,1.,0.))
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
	var height=.894+lane*(1.-.76*arrival)+slope*.68
	var side=b.direction.cross(Y)*(offset*bow+.29*SIDE[j]*absf(w.axis.y)*(1.-.65*arrival))
	var apex=actor._eye(w.p,height)+side*.73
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
	var tip=b.rest+UP.rotated(VIEW,b.angle)*POINT*b.length0
	var join_from=b.turn_from-actor._eye(w.turn,.87)
	var p=body+join_from*(1.-smoothstep(.0,.32,u))
	p+=Y*(arc*lift)+swing+X*SIDE[j]*.43*lift*absf(w.axis.y)
	p+=b.direction*(lift*.48+minf(b.range_to_mark,10.)*u*(1.-smoothstep(.0,.17,u)))
	p=p.lerp(tip,smoothstep(.676,1.,u))
	# At the last bend take the strand behind the opaque cel. This is
	# particularly visible on the cheek while the second slot is docking.
	var depth=(p-actor._point(actor.pos)).dot(VIEW)
	return p-VIEW*maxf(0.,depth+.079)*smoothstep(.62,.81,u)*(1.-smoothstep(.84,1.,u))

func _fly(actor,b:Blade,dt:float):
	var w=b.flight
	if dt>0.:
		if w.returning and not b.turned:
			b.turn_from=b.previous
			b.turned=true
		var at=_inbound(actor,b,w) if w.returning else _outbound(actor,b,w)
		var v=at-b.previous
		if b.airborne_cast:
			# The tip can reverse on the spot. Let the guard complete its
			# turn around the tip before the last third seats on the back.
			var aim=b.angle if w.back>=.64 else atan2(-v.x,v.dot(UP))
			if w.back>=.64 or v.length_squared()>.000001:
				b.heading=rotate_toward(b.heading,aim,dt*36.)
		elif v.length_squared()>.000001:
			var tangent=atan2(-v.x,v.dot(UP))
			b.heading=lerp_angle(b.heading,tangent,1.-exp(-dt*81.))
		b.previous=at
		_trace(b,at,[.32,.295,.263][style]*(1.+.17*smoothstep(.0,.22,w.back)))
		if style==1 and w.ordinal==2 and not w.returning and w.age>b.next_dust:
			b.next_dust=w.age+.072
			actor.fx.quarry(actor._point(w.p),w.axis,.65)
	_wake(actor,b,w.back,1.,w.ordinal)
	# Return into the moving socket at full opacity. Leave the same slot in
	# flight until sword_waves docks it; even a near hit has just one blade.
	var join=smoothstep(.64,1.,w.back)
	var heading=b.heading if b.airborne_cast else lerp_angle(b.heading,b.angle,join)
	var scale0=lerpf(lerpf(b.length0,.74,smoothstep(.0,.082,w.age)),b.length0,join)
	var center=b.previous-UP.rotated(VIEW,heading)*POINT*scale0
	_place(b,center,heading,scale0,1.-join,1.,w.slot,1.-join)
	if w.age<.168:actor.fx.pressure(b.rupture,b.direction,w.age/.168,1.2)
	if style==2 and w.age>.042:
		actor.fx.aftercut(b.previous,b.direction,w.ordinal,w.back,w.age)
	if not w.returning and w.age>.069:
		actor.fx.undercurrent(actor._point(w.p),b.direction,w.ordinal,age)
	if w.returning:
		actor.fx.needle(b.previous,b.direction,.46,.89,style,0)

func _place(b:Blade,at:Vector3,angle:float,k:float,lit:float,opacity:float,slot:int,jet=0.):
	b.global_transform=Transform3D(Basis(X,UP,VIEW).rotated(VIEW,angle).scaled(Vector3.ONE*k),at)
	b.set_instance_shader_parameter("dye",Vector4(b.flight.style if b.flight else style,slot,opacity,ground))
	b.set_instance_shader_parameter("spirit",Vector4(age,lit,b.pulse,jet))

# Positions are native screen pixels relative to the sole. Face order S,E,N,W.
const ROOT=[-.5,-15.,0.,15.]
const RAKE=[0.,-12.,0.,12.]
const OPEN=[28.,13.,28.,13.]
const DEPART=[.064,.132,.218]
const SEAT=[.543,.891,1.219]
const LONG=[47.82,46.08,45.07]
const PERIOD=[2.28,2.01,2.54]
const PHASE=[.07,.39,.73]
# end x/y, clockwise angle, two curve controls, foreground
const ORBIT=[
	[[-48,-42,151,-34,-75,-60,-67,false],[0,13,177,-72,-14,-54,17,true],[49,-37,-151,48,-65,62,-56,false]],
	[[11,-64,103,-21,-72,-11,-72,false],[-58,-24,83,-59,-61,-75,-38,false],[14,10,69,-67,-8,-39,30,true]],
	[[1,-78,0,-8,-64,6,-82,true],[-65,-19,25,-52,-65,-77,-38,true],[59,-22,-29,54,-59,71,-31,true]],
	[[-10,-64,-103,25,-72,12,-72,false],[-14,10,-69,67,-8,39,30,true],[58,-24,-83,59,-61,75,-38,false]]
]

# The low R14 orbit would cut through the board. Frame the collar and
# waist instead. Row order is release order, independent of the chosen slot.
const SKY_ORBIT=[
	[[32,-25,-152,26,-56,45,-40,true],[-38,-26,155,-26,-49,-46,-49,false],[-6,-64,101,24,-72,-30,-80,false]],
	[[31,-17,77,-7,-59,18,-40,true],[-44,-28,105,-58,-48,-56,-19,false],[13,-62,106,-14,-60,-5,-81,false]],
	[[-32,-24,-33,-27,-52,-50,-27,true],[35,-30,25,11,-58,48,-48,false],[-22,-59,61,-24,-65,-40,-70,false]],
	[[-31,-17,-77,7,-59,-18,-40,true],[44,-28,-105,58,-48,56,-19,false],[-13,-62,-106,14,-60,5,-81,false]]
]

# First draw in a single-blade hold. Slide along the selected socket
# before the chime. Then the point leads over the crown, the guard
# follows, and the edge settles back into its original waiting angle.
const DRAW_ARC=.212
func _draw_over(face:int,root:Vector2,rake:float,lift:float,t:float)->Vector3:
	var row=SKY_ORBIT[face][0]
	var axis=Vector2.UP.rotated(rake)
	var shoulder=root+axis*(17.*lift*lift)
	var end=Vector2(row[0],row[1])
	var apex=Vector2(2,-71)
	var tangent=Vector2(16,1)
	var reach=Vector2(41,-43)
	var sweep=Vector2(36,-18)
	var side=1.
	var aim=77.
	var bank=121.
	if face==3:
		side=-1.
		apex.x=-apex.x
		tangent.x=-tangent.x
		reach.x=-reach.x
		sweep.x=-sweep.x
	elif face==0:
		apex=Vector2(12,-73)
		tangent=Vector2(13,2)
		reach=Vector2(43,-50)
		sweep=Vector2(36,-27)
		bank=173.
		aim=208.
	elif face==2:
		# Leave the projected point of the mount clear on the rear view.
		side=-1.
		apex=Vector2(-17,-63)
		tangent=Vector2(-13,3)
		reach=Vector2(-44,-39)
		sweep=Vector2(-36,-26)
		bank=78.
		aim=33.
	var center:Vector2
	if t<.4:
		center=shoulder.bezier_interpolate(shoulder+axis*6.,apex-tangent,apex,t/.4)
	elif t<.83:
		center=apex.bezier_interpolate(apex+tangent*1.075,reach,sweep,(t-.4)/.43)
	else:
		center=sweep.bezier_interpolate(sweep+(sweep-reach)*.395,end,end,(t-.83)/.17)
	var roll=lerpf(rad_to_deg(rake),bank*side,smoothstep(0.,.63,t))
	roll=lerpf(roll,aim*side,smoothstep(.63,1.,t))
	return Vector3(center.x,center.y,-deg_to_rad(roll))

func _layout(actor,b:Blade,i:int,dt:float,lit:bool):
	var face:int=actor.hero.look
	var row=ORBIT[face][i]
	var rake=deg_to_rad(RAKE[face])
	var start_angle=deg_to_rad(RAKE[face]+OPEN[face]*SIDE[i])
	var phase=TAU*(age/PERIOD[i]+PHASE[i])
	var origin=Vector2(ROOT[face],-28.+[-1.45,.8,1.8][i])
	origin+=Vector2.RIGHT.rotated(rake)*SIDE[i]*(4.65 if face%2 else 8.85)
	origin+=Vector2.UP.rotated(start_angle)*(.30*LONG[i])
	# Follow the hip in the actual walk and pivot frames, not the input key.
	if actor.hero.clip in [&"walk",&"walk_armed",&"run",&"run_armed",&"reverse",&"reverse_armed",&"brake",&"brake_armed"]:
		origin+=Vector2(actor.hero.hip.x*(-1. if actor.hero.flip_h else 1.)*.68,clampf(actor.hero.hip.y+19.,-3.,3.))
	var holding=actor.state=="charge" or (actor.state=="prime" and not actor.flight.hover)
	var aerial=actor.air.mode in ["summon","edict"]
	var solo=aerial and actor.charge_limit==1 and i==order[0] and not b.flight
	if solo:
		b.draw_lift=clampf((actor.elapsed-.203)/(actor.EDGES[0]-.203),0.,1.) if holding else 1.
	elif b.flight or holding:b.draw_lift=0.
	elif b.spread<=0.:b.draw_lift=move_toward(b.draw_lift,0.,dt/.12)
	if aerial and lit and not b.flight:
		b.seat=order.find(i)
		if solo:
			# Early release drives the moving blade directly into its launch.
			if holding:b.spread=clampf((actor.elapsed-actor.EDGES[0])/DRAW_ARC,0.,1.)
			else:b.spread=move_toward(b.spread,1.,dt/.135)
		else:b.spread=move_toward(b.spread,1.,dt/(.145 if holding else .09))
	elif b.flight or (holding and not aerial):
		b.seat=-1
		b.spread=0.
	elif b.seat>=0:
		b.spread=move_toward(b.spread,0.,dt/.17)
		if b.spread<=0.:b.seat=-1
	if b.seat>=0:
		row=SKY_ORBIT[face][b.seat]
		b.draw_time=lerpf(DEPART[i],SEAT[i],b.spread)
	elif aerial:b.draw_time=0.
	elif holding and actor.charge_limit==1 and i==order[0]:
		# A single note must seat even the slowest of the three by its first edge.
		var progress=clampf((actor.elapsed-DEPART[0])/(actor.EDGES[0]-DEPART[0]),0.,1.)
		b.draw_time=lerpf(DEPART[i],SEAT[i],progress)+maxf(0.,actor.elapsed-actor.EDGES[0])
	elif holding and actor.charge_limit>1:
		b.draw_time=minf(actor.elapsed,1.7)
	elif not (actor.state=="wave" and lit):
		b.draw_time=move_toward(minf(b.draw_time,SEAT[i]),0.,dt*3.65)
	var part=clampf((b.draw_time-DEPART[i])/(SEAT[i]-DEPART[i]),0.,1.)
	var travel=smoothstep(0.,1.,part)
	var p=origin.bezier_interpolate(Vector2(row[3],row[4]),Vector2(row[5],row[6]),Vector2(row[0],row[1]),travel)
	p.y+=sin(phase)*[.46,.82,.72][i]*(1.+travel*.68)-sin(PI*travel)*1.2
	p.x+=sin(phase*.89+i)*travel*(.38+1.5*smoothstep(SEAT[i],SEAT[i]+.42,b.draw_time))
	var u=clampf((part-.04)/.95,0.,1.)
	var heading=-lerpf(start_angle,deg_to_rad(row[2]),u*u*u*(10.+u*(-15.+6.*u)))-deg_to_rad(6.*SIDE[i])*sin(PI*travel)
	var front=face==2 or (face==3 and i!=1) or (face==1 and i!=2)
	var layer=.39 if front else -.12
	if b.draw_lift>0.:
		var path=_draw_over(face,origin,start_angle,b.draw_lift,b.spread)
		p=Vector2(path.x,path.y)+Vector2(0.,sin(phase)*[.46,.82,.72][i]*(1.+travel*.68))
		heading=path.z
		# Change depth only while clear of the head. The near quillon
		# should never jump from behind the hair to in front of the face.
		layer=lerpf(layer,-.13,smoothstep(.13,.38,b.spread))
		layer=lerpf(layer,.39,smoothstep(.48,.74,b.spread))
	elif travel>=(.76 if row[1]>0 and face!=0 else .62):layer=.39 if row[7] else -.12
	var size=lerpf(LONG[i],37.5 if face==2 and i==0 else 39.5,travel)*actor.hero.pixel_size
	if b.seat>=0:size=lerpf(LONG[i],[34.,36.,32.][b.seat],travel)*actor.hero.pixel_size
	var offset=(X*p.x-UP*p.y)*actor.hero.pixel_size+VIEW*layer
	if b.face>=0 and b.face!=face:
		b.turn_offset=b.offset-offset
		b.turn_angle=angle_difference(heading,b.angle)
		b.pivot_time=0.
	b.face=face
	b.pivot_time=minf(b.pivot_time+dt,.13)
	var turn=1.-smoothstep(0.,.13,b.pivot_time)
	b.offset=offset+b.turn_offset*turn
	b.angle=heading+b.turn_angle*turn
	b.length0=size
	b.travel=travel
	b.rest=anchor+b.offset

# 踏浪追斩 borrows a visible blade only. The gameplay hit schedule belongs
# to sword_flight. A real wave always has priority over this visual path.
func _pass(actor,b:Blade,i:int,dt:float)->bool:
	var f=actor.flight
	if actor.air.mode=="array":return _rain(actor,b,i,dt)
	if f.sky_pass and actor.air.pursuit.size()<3:return _relay(actor,b,i,dt)
	var t=f.pass_age-f.LATE[i]
	if t<-.16 or t>=.26 or actor.ending():
		b.chasing=false
		return false
	if not b.chasing:
		b.chasing=true
		b.chase_from=b.rest
		b.previous=b.rest
		b.path.clear()
		b.ages.clear()
		b.heading=b.angle
	var target=actor._eye(f.pass_target,.82)
	var axis=Vector3(f.pass_target.x-f.pass_start.x,0.,f.pass_target.y-f.pass_start.y).normalized()
	var wing=axis.cross(Y)*[.76,-.95,.58][i]
	if f.sky_pass:
		wing=wing*1.48+UP*[.92,-.48,1.23][i]
	var p:Vector3
	var u=smoothstep(0.,.26,t)
	if t<0.:
		var bend=b.chase_from+wing+UP*[.69,.38,-.17][i]
		var near=target.lerp(b.chase_from,.32)+wing*.42+Y*(.49-.16*i)
		p=b.chase_from.bezier_interpolate(bend,near,target,clampf(1.+t/.16,0.,1.))
	else:
		p=target.bezier_interpolate(target+axis*.68-wing,b.rest-wing*.76+UP*.84,b.rest,u)
	if dt>0.:
		var v=p-b.previous
		if v.length_squared()>.000001:b.heading=lerp_angle(b.heading,atan2(-v.x,v.dot(UP)),1.-exp(-dt*51.))
		b.previous=p
		_trace(b,p,.119)
	var k=smoothstep(-.16,-.087,t)*(1.-smoothstep(.58,1.,u))
	_place(b,p,lerp_angle(b.angle,b.heading,k),b.length0*(1.-.33*k),k,1.,i,k)
	_wake(actor,b,float(t>=0.),k,i)
	return true

# If only one or two spirits are free, keep them in motion across the
# intermediate beats instead of drawing additional blades.
func _relay(actor,b:Blade,i:int,dt:float)->bool:
	var slots=actor.air.pursuit
	var rank=slots.find(i)
	if rank<0:return false
	var f=actor.flight
	var time=f.pass_age
	var first=f.LATE[rank]
	var final=f.LATE[rank if rank==1 else 2]
	if time<first-.16 or time>final+.252:
		b.chasing=false
		return false
	if not b.chasing:
		b.chasing=true
		b.chase_from=b.rest
		b.path.clear()
		b.ages.clear()
	var target=actor._eye(f.pass_target,.82)
	var u=smoothstep(first-.16,first,time)
	var v=smoothstep(final,final+.252,time)
	var wing=X*(1. if rank==0 else -1.)+UP*.76
	var p=b.chase_from.lerp(target,u)+wing*sin(PI*u)
	if v>0.:p=target.lerp(b.rest,v)-wing*sin(PI*v)
	elif time>first and time<final:
		var j=1 if slots.size()==1 and time>f.LATE[1] else 0
		var turn=(time-f.LATE[j])/(f.LATE[j+slots.size()]-f.LATE[j])
		p+=wing.rotated(VIEW,PI*turn)*sin(PI*turn)
	var k=u*(1.-v)
	_place(b,p,b.angle+TAU*(time-first+.16)/(final-first+.412),b.length0*(1.-.25*k),k,1.,i,k)
	if dt>0.:_trace(b,p,.118)
	_wake(actor,b,v,k,i)
	return true

func _rain(actor,b:Blade,i:int,dt:float)->bool:
	var rank=actor.air.pupils.find(i)
	if rank<0:return false
	var t=actor.elapsed
	var start=.063+rank*.078
	var stamp=actor.air.RAIN[3-actor.air.pupils.size()+rank]
	var end=.79+rank*.042
	if t<=start or t>=end:return false
	var target=actor._eye(actor.flight.aim,.85)
	var side=[-1.,1.,-.43][rank]
	var wing=X*side+Vector3.BACK*[.5,-.4,-.8][rank]
	var crest=b.rest+wing*1.25+UP*(1.41+.26*rank)
	var u=smoothstep(start,stamp,t)
	var v=smoothstep(stamp,end,t)
	var p=b.rest.bezier_interpolate(crest, target+wing*1.73+UP*(2.4-rank*.4),target,u)
	if v>0.:p=target.bezier_interpolate(target-wing*.95-UP*.54,b.rest-wing+UP*.61,b.rest,v)
	var k=smoothstep(0.,.31,u)*(1.-smoothstep(.51,1.,v))
	var angle=lerp_angle(b.angle,side*(2.77+.63*v),k)
	_place(b,p,angle,b.length0*(1.-.24*k),k,1.,i,k)
	if dt>0.:_trace(b,p,.13)
	_wake(actor,b,v,.78*k,i)
	return true

# Three close cuts share the ground hit clock. This is only a visual
# loan of idle spirits. Never replace a live projectile or grant the ward here.
func _escort(actor,b:Blade,i:int,dt:float)->bool:
	var slots=actor.air.escorts
	var cut=-1
	var delta=0.
	if actor.air.mode=="mantle" and not slots.is_empty():
		var age0=actor.art_step*actor.ART_LINK+actor.elapsed
		for j in 3:
			if slots[j%slots.size()]!=i:continue
			var t=age0-j*actor.ART_LINK-actor.HIT[actor.ART_FORMS[j]]
			if t>=(-.08334 if j==0 else -.124) and t<.124:
				cut=j
				delta=t
				break
	if cut>=0:
		var u=smoothstep(-.08334 if cut==0 else -.124,0.,delta)
		var v=smoothstep(0.,.124,delta)
		var axis=Vector3(actor.facing.x,0.,actor.facing.y)
		var side=axis.cross(Y)*[.58,-.75,.26][cut]
		var target=axis*[1.48,1.56,1.8][cut]-Y*(actor.arc_height-.86)
		var bend=side+UP*[.16,.43,1.06][cut]-VIEW*.48
		var offset=b.offset.bezier_interpolate(b.offset+bend,target+bend,target,u)
		if delta>0.:offset=target.bezier_interpolate(target+axis*.29-side,b.offset-side+UP*.42,b.offset,v)
		var screen=actor.fx.ride_axis(actor.facing)
		var angle=atan2(-screen.x,screen.dot(UP))+[.54,.02,-.96][cut]
		b.ward_mix=u*(1.-v)
		b.ward_angle=lerp_angle(b.angle,angle,b.ward_mix)
		b.ward_offset=offset
	elif b.ward_mix>0.:
		# A parry, dodge or the buffered draw may interrupt the last arc.
		var k=minf(1.,dt/maxf(.001,b.ward_mix*.124))
		b.ward_mix*=1.-k
		b.ward_offset=b.ward_offset.lerp(b.offset,k)
		b.ward_angle=lerp_angle(b.ward_angle,b.angle,k)
	if b.ward_mix<=0.:return false
	var p=anchor+b.ward_offset
	_place(b,p,b.ward_angle,b.length0,b.ward_mix,1.,i,b.ward_mix)
	if dt>0.:_trace(b,p,.102)
	_wake(actor,b,0.,.63*b.ward_mix,i)
	return true

func _rest(actor,b:Blade,i:int,dt:float):
	var j=order.find(i)
	var charging=actor.state=="charge"
	var cutting=actor.state=="wave" and actor.wave_cuts<actor.charge_echo
	var lit=(charging and actor.charge>j) or (cutting and actor.charge_echo>j and actor.wave_cuts<=j)
	_layout(actor,b,i,dt,lit)
	if b.flight:
		b.show()
		_fly(actor,b,dt)
		return
	if b.seat<0 and _pass(actor,b,i,dt):return
	if (actor.air.mode=="mantle" or b.ward_mix>0.) and _escort(actor,b,i,dt):return
	if lit and not b.was_lit:b.pulse=1.
	b.was_lit=lit
	b.pulse=maxf(0.,b.pulse-dt*4.92)
	b.dim=move_toward(b.dim,float(lit),dt*14.)
	if lit:b.dim=maxf(.59,b.dim)
	b.settling_time+=dt
	var born=smoothstep(i*.121,.387+i*.121,age)
	var line=UP.rotated(VIEW,b.angle)
	_place(b,b.rest,b.angle,b.length0,b.dim,born,i)
	var moving=b.travel>0. and b.travel<1.
	if moving and b.settling_time>=.156:
		if b.draw_lift>0.:
			if dt>0.:_trace(b,b.rest+line*b.length0*.31,.082)
			_wake(actor,b,0.,.34*sin(PI*b.travel),i)
		else:
			if dt>0.:_trace(b,b.rest,.166)
			_wake(actor,b,0.,.43*sin(PI*b.travel),i)
	elif b.settling_time<.156 and not b.path.is_empty():
		var part=b.settling_time/.156
		if dt>0.:_trace(b,b.rest+line*POINT*b.length0,.18)
		_wake(actor,b,1.,1.-smoothstep(.0,.97,part),j)
	elif not b.path.is_empty():
		b.strip.hide()
		b.path.clear()
		b.ages.clear()
	if actor.fx.painting and born>.49:
		actor.fx.socket(b.rest,line,b.length0,i,b.dim,b.pulse,age,born)

func tick(actor,dt:float):
	age+=dt
	style=actor.fx.style
	ground=actor.ground_y
	anchor=_base(actor)
	for i in 3:_rest(actor,blades[i],i,dt)
