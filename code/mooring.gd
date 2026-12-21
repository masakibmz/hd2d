extends RefCounted
# World distances in metres, angles in radians. There is a single time base
# for the paddle, the lifted beads, the vessel, paper lamps and fishing float.
const Land=preload("res://code/land.gd")
const BeadShader=preload("res://shaders/lifted_water.gdshader")
const RainShader=preload("res://shaders/rain_foot.gdshader")
const RIVER=Land.RIVER
const H=1./120.
const G=9.81
const PITCH=TAU/16.
const RIM=1.918
const INERTIA=159.
const CELLS=2.247
const ROPE_REST=1.768
const ROPE_LINKS=18
const MAX_BEADS=96
const MAX_RIPPLES=24
const CENTER=Vector2(4.652,13.788)
# Release from the lip of a board, then from its wet grain on the way up.
const RELEASE=[.464,.507,.533,.598,.636,.681,.73,.785,.828,.901,.961,1.072,1.178,1.284]

class Floater:
	var seed:Vector2
	var at:Vector2
	var drift=Vector2.ZERO
	var attitude=Vector3.ZERO # x and z tilt, y heave above its datum
	var response=Vector3.ZERO
	var yaw=0.
	var omega=0.
	func _init(start:Vector2):
		seed=start
		at=start
	func respond(goal:Vector3,k:Vector3,damper:Vector3,step:float):
		response+=((goal-attitude)*k-response*damper)*step
		attitude+=response*step

var clock=0.
var frame_time=-100.
var carry=0.
var phase=Vector4(0.,1.73,-.42,1.)
var breeze=Vector2.ZERO
var wheel_at=Vector3.ZERO
var rotation=0.
var omega=.413
var blade_entry=.425
var wheel_film=0.
var hull:Floater
var wick=Vector2.ZERO
var wick_rate=Vector2.ZERO
const BOW_LENGTH=.225
var buds=[]
var bob:Floater
var bite=0.
var twine_sag=.245
var twine_vel=0.
var line:MultiMesh
var cable_start=Vector3.ZERO
var cable_end=Vector3.ZERO
var cable_arc=Vector3.ZERO
var rain_beads:MultiMeshInstance3D
var shower_material:ShaderMaterial
var spray:MultiMesh
var air
var rng=RandomNumberGenerator.new()
var starts=PackedVector4Array()
var launches=PackedVector4Array()
var splashes=PackedVector4Array()
var pin=0
var live=0

func _instances(parent,label,mesh,count,custom,bounds):
	var group=MultiMesh.new()
	group.transform_format=MultiMesh.TRANSFORM_3D
	group.use_custom_data=custom
	group.mesh=mesh
	group.instance_count=count
	group.custom_aabb=bounds
	var node=MultiMeshInstance3D.new()
	node.multimesh=group
	node.name=label
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.layers=2 if custom else 1
	parent.add_child(node)
	return node

func _make_mooring(parent):
	var hemp=CylinderMesh.new()
	hemp.radial_segments=7
	hemp.top_radius=.0205
	hemp.bottom_radius=.0205
	hemp.height=1.
	hemp.rings=0
	var braid=StandardMaterial3D.new()
	braid.albedo_texture=preload("res://assets/tiles/linen.png")
	braid.albedo_color=Color("99724b")
	braid.roughness=.963
	hemp.material=braid
	line=_instances(parent,"HempCable",hemp,ROPE_LINKS,false,AABB(Vector3(1.,RIVER-.2,11.),Vector3(3.,2.,3.9))).multimesh

func _make_rain(parent):
	# Use the integer world cells of the ring shader, not a camera-locked
	# emitter. Each cell owns one falling filament and two secondary beads.
	var cells=PackedVector3Array()
	for sector in [Rect2(-18.,11.29,39.,8.66),Rect2(7.938,-24.8,4.602,36.09)]:
		for x in range(ceili(sector.position.x*CELLS-.5),ceili(sector.end.x*CELLS-.5)):
			for z in range(ceili(sector.position.y*CELLS-.5),ceili(sector.end.y*CELLS-.5)):
				var q=Vector3((x+.5)/CELLS,RIVER,(z+.5)/CELLS)
				if q.z<13.22 and q.z>11.21 and absf(q.x-.25)<1.561:continue
				cells.append(q)
	shower_material=ShaderMaterial.new()
	shower_material.shader=RainShader
	var card=QuadMesh.new()
	card.material=shower_material
	rain_beads=_instances(parent,"LandingRain",card,3*cells.size(),true,AABB(Vector3(-19.,RIVER-.2,-26.),Vector3(41.,2.,47.)))
	var batch=rain_beads.multimesh
	for i in cells.size():
		for j in 3:
			batch.set_instance_custom_data(i*3+j,Color(j,0.,0.,1.))
			batch.set_instance_transform(i*3+j,Transform3D(Basis.IDENTITY,cells[i]))
	rain_beads.visible=false

func _water_mesh(surface,water):
	# The distant margins stay coarse. A denser grid on the visible river
	# makes small heave offsets real silhouettes, also at the landing steps.
	if surface.mesh is ArrayMesh:return
	var xx=PackedFloat32Array([-52.,-35.,-27.,-22.])
	var zz=PackedFloat32Array([-48.,-38.,-30.,-26.])
	# Keep the same shoreline and outer limits, halve subdivision on each axis.
	var stride=2 if air.rig.lite else 1
	for i in range(-80,89,stride):xx.append(i*.25)
	for j in range(-96,85,stride):zz.append(j*.25)
	xx.append_array(PackedFloat32Array([27.,36.,52.]))
	zz.append_array(PackedFloat32Array([26.,36.,56.]))
	var v=PackedVector3Array()
	var el=PackedInt32Array()
	var n=xx.size()
	v.resize(n*zz.size())
	el.resize((n-1)*(zz.size()-1)*6)
	var p=0
	for j in zz.size():
		for i in n:
			var k=i+j*n
			v[k]=Vector3(xx[i],0.,zz[j]-surface.position.z)
			if i==0 or j==0:continue
			el[p]=k-n-1
			el[p+1]=k-n
			el[p+2]=k
			el[p+3]=k-n-1
			el[p+4]=k
			el[p+5]=k-1
			p+=6
	var mesh=ArrayMesh.new()
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=v
	arrays[Mesh.ARRAY_INDEX]=el
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	mesh.surface_set_material(0,water)
	surface.mesh=mesh
	surface.extra_cull_margin=.141

func install(weather,land,p):
	# Weather is rebuilt on map entry. Its children release all three
	# instanced draws together. The cached terrain keeps only one river.
	air=weather
	wheel_at=p
	frame_time=-100.
	starts.resize(MAX_BEADS)
	launches.resize(MAX_BEADS)
	splashes.resize(MAX_RIPPLES)
	var mat=ShaderMaterial.new()
	mat.shader=BeadShader
	var bead=QuadMesh.new()
	bead.material=mat
	var extent=AABB(p+Vector3(-2.74,-2.14,-1.16),Vector3(5.48,3.52,2.32))
	spray=_instances(weather,"PaddleDrops",bead,MAX_BEADS,true,extent).multimesh
	spray.visible_instance_count=0
	_make_mooring(weather)
	_make_rain(weather)
	_water_mesh(land.root.get_node("River"),land.water)

func _reset(land,t:float,wind:Vector2):
	rng.seed=86273
	clock=t
	carry=0.
	breeze=wind
	phase=Vector4(fposmod(-2.317*t,TAU),fposmod(1.73-3.049*t,TAU),fposmod(-.42-3.616*t,TAU),.811+.147*wind.length())
	rotation=fposmod(.416*t,TAU)
	omega=.413
	twine_vel=0.
	twine_sag=.245
	pin=0
	live=0
	splashes.fill(Vector4(.0,.0,2.,0.))
	wick=Vector2.ZERO
	wick_rate=Vector2.ZERO
	land.dynamic.bow_kick=Vector2.ZERO
	hull=Floater.new(CENTER)
	hull.yaw=-.197
	buds.clear()
	for item in land.dynamic.flowers:
		var home=item[1]
		var bud=Floater.new(Vector2(home.x,home.z))
		bud.at.x=fposmod(bud.at.x+t*.193+13.,29.)-13.
		bud.at.y=_drift_lane(bud)
		bud.yaw=fposmod(t*.14+home.z,TAU)
		bud.attitude.y=level(bud.at)
		buds.append(bud)
	var fisher=land.npcs.fisherman
	bob=Floater.new(fisher+Vector2(-1.71,2.32))
	bite=0.

# Coefficients mirror shaders/tide.gdshaderinc. This is the same wave
# field as the render mesh, sampled both at a point and under a keel.
func level(p:Vector2)->float:
	return phase.w*(.018*sin(.832*p.x+1.41*p.y+phase.x)+.009*sin(-2.684*p.x+.657*p.y+phase.y)+.005*sin(1.573*p.x-3.136*p.y+phase.z))

func _slope(p:Vector2)->Vector3:
	var x=.832*p.x+1.41*p.y+phase.x
	var y=-2.684*p.x+.657*p.y+phase.y
	var z=1.573*p.x-3.136*p.y+phase.z
	var a=.018*cos(x)
	var b=.009*cos(y)
	var c=.005*cos(z)
	return Vector3(.832*a-2.684*b+1.573*c,.018*sin(x)+.009*sin(y)+.005*sin(z),1.41*a+.657*b-3.136*c)*phase.w

func _emit(angle:float,lag:float):
	# Tangential velocity plus a little spill normal to the sloping board.
	var axis=Vector2(-sin(angle),-cos(angle))
	var tangent=Vector2(axis.y,-axis.x)
	var amount=7 if angle<.671 else 4
	for i in amount:
		if live>=MAX_BEADS:return
		# The joint at each end of a paddle sheds more than the smooth core.
		var depth=rng.randf_range(-.512,.512)
		if i<3:depth=rng.randf_range(.491,.566)*(1. if i!=1 else -1.)
		var rim=rng.randf_range(1.874,1.915)
		var at=axis*rim+tangent*rng.randf_range(-.043,.022)
		var v=tangent*(omega*rim+rng.randf_range(-.071,.076))+axis*rng.randf_range(-.117,.088)
		v+=Vector2(rng.randf_range(-.106,.118),rng.randf_range(.096,.391))
		var size=rng.randf_range(.018,.044)
		var lateral=rng.randf_range(-.174,.174)+depth*rng.randf_range(.17,.97)
		starts[live]=Vector4(wheel_at.x+at.x,wheel_at.y+at.y,wheel_at.z+depth,clock-lag)
		launches[live]=Vector4(v.x,v.y,lateral,size)
		live+=1

func _impact(hit:Vector2,t:float,power:float):
	# Pool local impacts independently of the eight interactive water rings.
	# Coalescing neighbouring drops avoids artificial concentric pinstripes.
	for j in 5:
		var k=(pin+MAX_RIPPLES-1-j)%MAX_RIPPLES
		var old=splashes[k]
		if old.z>.067:break
		if Vector2(old.x,old.y).distance_squared_to(hit)<.015:
			splashes[k].w=minf(.981,old.w+power*.298)
			return
	splashes[pin]=Vector4(hit.x,hit.y,t,power)
	pin=(pin+1)%MAX_RIPPLES

func _wheel_step(rain:float):
	var water_level=level(Vector2(wheel_at.x,wheel_at.z))
	var axle=wheel_at.y-RIVER-water_level
	blade_entry=acos(clampf(axle/RIM,.8,.998))
	var current=1.097+.084*rain+.051*sin(.793*clock)+.036*cos(1.749*clock)+.016*breeze.x
	var paddle_phase=fposmod(rotation,PITCH)
	var slip=current-omega*1.815
	var drag=0.
	wheel_film=0.
	# Only three of the 16 boards can meet the stream at once. Surface drag
	# follows wetted area and relative velocity squared. Water lifted above
	# the west lip runs off with its own mass and resists the wheel by gravity.
	for j in range(-2,5):
		var angle=paddle_phase+j*PITCH
		var immersed=maxf(0.,RIM*cos(angle)-axle)
		drag+=immersed
		if angle>blade_entry:
			var mass=1.37*exp(-(angle-blade_entry)/maxf(.122,.491*omega))
			wheel_film+=mass*G*RIM*sin(angle)
	var torque=.5*1000.*1.074*1.81*drag*slip*absf(slip)-wheel_film-3.4-25.7*omega
	omega=clampf(omega+H*torque/INERTIA,.23,.67)
	var step=omega*H
	rotation=fposmod(rotation+step,TAU)
	for angle in RELEASE:
		var after=fposmod(rotation-angle,PITCH)
		if after<=step:_emit(angle,after/omega)

func _drops_step():
	for j in MAX_RIPPLES:
		if splashes[j].z<1.:splashes[j].z+=H
	for i in range(live-1,-1,-1):
		var p=starts[i]
		var v=launches[i]
		var age=clock-p.w
		var q=Vector2(p.x+v.x*age,p.z+v.z*age)
		var dy=p.y+(v.y-.5*G*age)*age-RIVER-level(q)
		if dy<=0. and v.y<G*age:
			# Recover the crossing within the last fixed step.
			var after=clampf(dy/minf(-.09,v.y-G*age),0.,H)
			_impact(q-Vector2(v.x,v.z)*after,after,v.w*17.1)
			live-=1
			starts[i]=starts[live]
			launches[i]=launches[live]

func _draw_wheel(land,water):
	land.dynamic.wheel.rotation.z=-rotation
	land.dynamic.wheel_speed=omega
	water.set_shader_parameter("mill",Vector4(wheel_at.x,wheel_at.z,rotation,blade_entry))
	water.set_shader_parameter("bead_hits",splashes)
	spray.visible_instance_count=live
	for i in live:
		var p=starts[i]
		var v=launches[i]
		var age=clock-p.w
		var q=Vector3(p.x+v.x*age,p.y+(v.y-.5*G*age)*age,p.z+v.z*age)
		var vy=v.y-G*age
		var alpha=smoothstep(.0,.041,age)*.891
		spray.set_instance_transform(i,Transform3D(Basis.IDENTITY,q))
		spray.set_instance_custom_data(i,Color(v.w,vy,clampf(v.x*vy*.116,-.494,.494),alpha))

func _ship_basis()->Basis:
	return Basis.from_euler(Vector3(hull.attitude.x,hull.yaw,hull.attitude.z))

func _ship_center()->Vector3:
	return Vector3(hull.at.x,RIVER+.052+hull.attitude.y,hull.at.y)

func _boat_step(land):
	var fore=Vector2(cos(hull.yaw),-sin(hull.yaw))
	var beam=Vector2(-fore.y,fore.x)
	var p=hull.at
	var stem=level(p-fore*1.611)
	var transom=level(p+fore*1.611)
	var port=level(p-beam*.58)
	var starboard=level(p+beam*.58)
	var high=level(p)*.286+(stem+transom)*.141+(port+starboard)*.216
	var goal=Vector3((port-starboard)/1.16+.0067*breeze.y,high,(transom-stem)/3.222)
	hull.respond(goal,Vector3(15.69,30.81,12.96),Vector3(3.41,6.15,3.62),H)
	var arm=_ship_basis()*land.dynamic.boat_eye
	var eye=_ship_center()+arm
	var chord=eye-land.dynamic.bank_eye
	var distance=chord.length()
	var unit=Vector2(chord.x,chord.z).normalized()
	var stretch=maxf(0.,distance-ROPE_REST)
	var tension=0.
	if stretch>0.:
		var eye_speed=hull.drift+Vector2(arm.z,-arm.x)*hull.omega
		tension=maxf(0.,stretch*22.46+eye_speed.dot(unit)*3.07)
	var pull=-unit*tension
	# Mooring spring becomes active only once the line straightens out.
	# The current, air pressure on the canvas, and torque about the bow are
	# integrated independently of heave and transverse buoyancy.
	var pressure=breeze*.039+Vector2(.016+.057*sin(.643*clock),.056+.074*cos(.79*clock))
	hull.drift+=H*((CENTER-p)*1.057-hull.drift*1.516+pressure+pull)
	hull.at+=H*hull.drift
	var twist=(arm.z*pull.x-arm.x*pull.y)*.288
	var yaw_load=.019*breeze.y+.017*cos(clock*.771)
	hull.omega+=H*((-.197-hull.yaw)*2.184-1.796*hull.omega+yaw_load+twist)
	hull.yaw+=H*hull.omega
	# Resolve the little lantern in the moving frame of the gunwale. Its
	# weight opposes hull roll. Wind and a passing cut act on the paper.
	var breeze0=breeze*.068+land.dynamic.bow_kick
	land.dynamic.bow_kick=Vector2.ZERO
	var rotation0=Vector2(hull.attitude.x,hull.attitude.z)
	var driver=Vector2(-breeze0.dot(beam),breeze0.dot(fore))
	var recoil=Vector2(hull.omega*.53-hull.response.x*.113,-hull.response.z*.113)
	wick_rate+=H*((driver+recoil-rotation0-wick)*(G/BOW_LENGTH)-wick_rate*2.344)
	wick=(wick+wick_rate*H).limit_length(.262)
	# Small-sag catenary approximation in the plane of the endpoints.
	var sag=sqrt(maxf(0.,.1875*(ROPE_REST*ROPE_REST-distance*distance)))
	twine_vel+=((sag-twine_sag)*99.-twine_vel*14.84)*H
	twine_sag=maxf(0.,twine_sag+twine_vel*H)

func _draw_line(anchor:Vector3,eye:Vector3):
	var chord=eye-anchor
	var direction=chord.normalized()
	var side=direction.cross(Vector3.UP).normalized()
	cable_start=anchor
	cable_end=eye
	cable_arc=side.cross(direction)*(-twine_sag)+side*breeze.x*.067*twine_sag
	for i in ROPE_LINKS:
		line.set_instance_transform(i,cable_link(i))

func cable_link(i:int)->Transform3D:
	var u=float(i)/ROPE_LINKS
	var t=(i+1.)/ROPE_LINKS
	var prev=cable_start.lerp(cable_end,u)+cable_arc*(4.*u*(1.-u))
	var q=cable_start.lerp(cable_end,t)+cable_arc*(4.*t*(1.-t))
	var segment=q-prev
	var y=segment.normalized()
	var x=y.cross(Vector3.UP).normalized()
	var frame=Basis(x,segment+y*.003,x.cross(y))
	return Transform3D(frame,(prev+q)*.5)

func _draw_vessel(land,water,lights,packed):
	var ship=land.dynamic.skiff
	ship.transform=Transform3D(_ship_basis(),_ship_center())
	var end=ship.transform*land.dynamic.boat_eye
	_draw_line(land.dynamic.bank_eye,end)
	water.set_shader_parameter("boat",Vector4(ship.position.x,ship.position.z,cos(hull.yaw),sin(hull.yaw)))
	water.set_shader_parameter("waterline",Vector3(hull.attitude.x,ship.position.y-RIVER,hull.attitude.z))
	var hinge=land.dynamic.bow_pivot
	hinge.rotation=Vector3(wick.x,0.,wick.y)
	land.dynamic.bow_lamp=hinge.transform*(Vector3.DOWN*BOW_LENGTH)
	var socket=ship.transform*land.dynamic.bow_lamp
	var j=land.dynamic.bow_slot
	land.lamps[j][0]=socket
	lights[j].position=socket
	if is_instance_valid(air) and j<air.glow.size():
		air.glow[j][0].position=socket+Vector3(.0,.071,.199)
	packed.append(Vector4(socket.x,socket.y,socket.z,1.179))

func _drift_lane(f:Floater)->float:
	var z=f.seed.y+.194*cos(clock*.463+f.seed.x)
	var dx=f.at.x-hull.at.x
	var centreline=hull.at.y-tan(hull.yaw)*dx
	var clearance=1.-smoothstep(2.939,4.416,absf(dx))
	z=lerpf(z,maxf(centreline+1.474,z+.066),clearance)
	var blade=1.-smoothstep(.737,1.971,absf(dx+2.652))
	z=lerpf(z,maxf(hull.at.y+1.456,z),blade)
	var fishing=1.-smoothstep(.58,1.311,absf(f.at.x+2.4))
	return lerpf(z,maxf(z,15.547),fishing)

func _lamps_step():
	for f in buds:
		var surf=_slope(f.at)
		var lane=_drift_lane(f)
		var speed=.177+.021*breeze.x-.249*surf.x
		f.drift.x+=H*(speed-f.drift.x)*2.136
		f.drift.y+=H*((lane-f.at.y)*3.41-f.drift.y*3.119-surf.z*.387+.018*breeze.y)
		f.at+=H*f.drift
		var wrapped=f.at.x>=16.
		if wrapped:
			f.at.x-=29.
			f.at.y=_drift_lane(f)
			f.drift.y=0.
			surf=_slope(f.at)
		f.omega+=H*(.132+.053*sin(clock*.669+f.seed.x)+surf.z*.681-f.omega)*2.281
		f.yaw=fposmod(f.yaw+H*f.omega,TAU)
		var c=cos(f.yaw)
		var s=sin(f.yaw)
		var roll=-(s*surf.x+c*surf.z)*1.469
		var pitch=(c*surf.x-s*surf.z)*1.469
		var rest=Vector3(roll,surf.y,pitch)
		if wrapped:
			# A fresh lantern enters upstream on its own local wave.
			f.attitude=rest
			f.response=Vector3.ZERO
		else:
			f.respond(rest,Vector3(32.,97.,32.),Vector3(4.68,10.43,4.68),H)

func _draw_lamps(land,dark:float,packed):
	for i in buds.size():
		var bud=buds[i]
		var q=land.dynamic.flowers[i][0]
		q.rotation=Vector3(bud.attitude.x,bud.yaw,bud.attitude.z)
		q.position=Vector3(bud.at.x,RIVER+.021+bud.attitude.y,bud.at.y)
		var edge=smoothstep(-13.,-11.66,q.position.x)*(1.-smoothstep(14.65,16.,q.position.x))
		var flame=.937+.046*sin(clock*3.174+bud.seed.x)+.018*sin(clock*8.339+bud.seed.y)
		var light=dark*edge*flame
		q.visible=dark>.097 and edge>.011
		q.scale=Vector3.ONE*maxf(.02,smoothstep(.09,.69,dark)*edge)
		q.get_child(0).light_energy=.911*light
		q.get_child(1).modulate=Color(1.,.451,.109,light*.461)
		var wick=q.transform*Vector3(0.,.219,0.)
		packed.append(Vector4(wick.x,wick.y,wick.z,1.114*light))

func _float_step():
	var p=bob.at
	var surf=_slope(p)
	# One small tug, then a softer after-tug on the slack line.
	var wave=sin(1.073*clock+.259*sin(clock*1.317))
	var tug=smoothstep(.968,.997,wave)
	bite=tug*(.776+.221*sin(18.239*clock))
	var target=bob.seed+Vector2(.043*sin(clock*.936),.043*cos(clock*1.145))
	bob.drift+=H*((target-p)*5.883-bob.drift*3.417+breeze*.129-Vector2(surf.x,surf.z)*1.956)
	bob.at+=bob.drift*H
	var goal=Vector3(-surf.z*2.13,surf.y-.079*bite,surf.x*2.37-.114*bite)
	bob.respond(goal,Vector3(58.,145.,58.),Vector3(7.56,9.41,7.56),H)

func _draw_float(land,water):
	var q=Vector3(bob.at.x,RIVER+.029+bob.attitude.y,bob.at.y)
	land.dynamic.fishing_float=q
	land.dynamic.fishing_lean=bob.attitude
	land.dynamic.fishing_tug=bite
	water.set_shader_parameter("float_point",Vector4(q.x,q.z,clock,bite))

func _advance(land,wind:Vector2,rain:float):
	clock+=H
	breeze=breeze.lerp(wind,H*2.96)
	phase.x=fposmod(phase.x-H*(2.239+.061*breeze.x+.071*breeze.y),TAU)
	phase.y=fposmod(phase.y-H*(3.061-.129*breeze.x+.036*breeze.y),TAU)
	phase.z=fposmod(phase.z-H*(3.644+.066*breeze.x-.164*breeze.y),TAU)
	phase.w+=H*2.317*(.812+.154*breeze.length()+.132*rain-phase.w)
	_wheel_step(rain)
	_drops_step()
	_boat_step(land)
	_lamps_step()
	_float_step()

func tick(dt:float,t:float,land,water,wind:Vector2,dark:float,rain:float,lights,packed):
	# Reset both after a map change and after an explicit change of the
	# scene clock by the reproducible photographic route.
	if absf(t-frame_time-dt)>.12:
		_reset(land,t-.474,wind)
		carry=.474
	else:
		carry+=clampf(dt,0.,.125)
	frame_time=t
	while carry>=H-.0000001:
		_advance(land,wind,rain)
		carry-=H
	_draw_wheel(land,water)
	_draw_lamps(land,dark,packed)
	_draw_vessel(land,water,lights,packed)
	_draw_float(land,water)
	water.set_shader_parameter("wave_phase",phase)
	rain_beads.visible=rain>.012
	if rain_beads.visible:
		shower_material.set_shader_parameter("wave_phase",phase)
		shower_material.set_shader_parameter("gust_velocity",breeze)
