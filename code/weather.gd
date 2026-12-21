extends Node3D
const Air=preload("res://shaders/air.gdshader")
const Halo=preload("res://assets/ui/halo.png")
const Mist=preload("res://assets/ui/mist.png")
const Land=preload("res://code/land.gd")
var L
var rig
var flowers=[]
var glow=[]
var incense=[]
var motes
var rain
var drizzle:MultiMeshInstance3D
var paving:MultiMeshInstance3D
var rng=RandomNumberGenerator.new()
const WELL_FLIGHT=.439
const WISH_TIME=1.83
const JETS=11
var coin_time=0.
var coin
var release=Vector3.ZERO
var landing=Vector3.ZERO
var well_spray:MultiMeshInstance3D
var circles=[]
func _particles(id,point,ext,count,fall=1.):
	var obj=MultiMeshInstance3D.new()
	var m=MultiMesh.new()
	m.transform_format=MultiMesh.TRANSFORM_3D
	m.use_custom_data=true
	var q=QuadMesh.new()
	q.size=Vector2.ONE
	var mat=ShaderMaterial.new()
	mat.shader=Air
	mat.set_shader_parameter("kind",id)
	q.material=mat
	m.mesh=q
	m.instance_count=count
	m.custom_aabb=AABB(-ext-Vector3(4,14,4),2.*ext+Vector3(8,20,8))
	for i in count:
		var local=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-1.,1.),rng.randf_range(-1.,1.))*ext
		m.set_instance_transform(i,Transform3D(Basis.IDENTITY,local))
		m.set_instance_custom_data(i,Color(rng.randf(),rng.randf(),rng.randf_range(.41,1.17),fall))
	obj.multimesh=m
	obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.layers=2
	obj.position=point
	obj.name="Drift"+str(id)
	add_child(obj)
	return obj
func _billboard(image,p):
	var s=Sprite3D.new()
	s.position=p
	s.texture=image
	s.billboard=BaseMaterial3D.BILLBOARD_ENABLED
	s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.shaded=false
	s.layers=2
	s.render_priority=-3
	s.pixel_size=.0086
	add_child(s)
	return s
func setup(land,lens):
	L=land
	rig=lens
	rng.seed=1185
	if L.map!="room":
		rain=_particles(3,Vector3(0,9.,0),Vector3(18.7,.162,13.66),2881)
	motes=_particles(0,Vector3.ZERO,Vector3(15.7,2.35,12.21),462)
	for g in L.garden:
		_particles(1 if g[1]=="peach" else 2,g[0],Vector3(g[2],.39,g[2]),17,g[2]*1.791+.241)
	for p in L.splashes:rig.mooring.install(self,L,p)
	for a in L.lamps:
		var p=a[0]+Vector3(0,.168,.266)
		var s=_billboard(Halo,p)
		s.pixel_size=.0132*a[1]*.5
		glow.append([s,p,rng.randf()*13.,a[1]])
	for i in L.smoke:
		for j in range(12):
			var phase=rng.randf()*TAU
			if rig.lite and j%2:continue
			var s=_billboard(Mist,i[0])
			# Each parcel retains its previous phase and accumulated drift.
			incense.append([s,i[0],i[1],i[2],j/12.,phase,-1.,Vector2.ZERO])
	if L.map=="town":
		_particles(4,Vector3(1.1,-.39,12.56),Vector3(16.8,1.013,2.45),153)
		_particles(4,Vector3(9.812,.517,-1.204),Vector3(2.301,.934,9.22),76)
		_coin_mesh()
		_eave_drips()
	if L.map=="ridge":
		_particles(2,Vector3(0,4.381,-2.6),Vector3(11.,.37,7.824),32,4.752)
		_particles(4,Vector3(0,1.284,-3.689),Vector3(9.355,.671,3.164),69)
	if L.map=="trail":
		_eave_drips()
		_particles(4,Vector3(0,2.8,-2.2),Vector3(8.,.81,4.26),44)
	if L.map=="cliff":
		_particles(2,Vector3(0,3.85,-2.2),Vector3(11.,.27,6.12),15,4.1)
	if L.map!="room":_paving_rain()

func _paving_rain():
	# Scatter once at measured, exposed stone heights. Do not follow the
	# camera, query the ground per frame, or plant rings inside a wall.
	var spots=PackedVector3Array()
	var box=L.bounds
	for i in ceili(box.get_area()*.92):
		var p=box.position+box.size*Vector2(rng.randf(),rng.randf())
		if L.on_steps(p) or L.ground(p)!="stone" or not L.permitted(p,.24,false):continue
		spots.append(L.spot(p.x,p.y,.036))
	if spots.is_empty():return
	const ROLES=[1,2,3,4,5]
	paving=_particles(7,Vector3.ZERO,Vector3(29.,9.,29.),spots.size()*ROLES.size())
	var m=paving.multimesh
	for i in spots.size():
		var seed1=rng.randf()
		var seed2=rng.randf()
		for j in ROLES.size():
			var index=i*ROLES.size()+j
			m.set_instance_transform(index,Transform3D(Basis.IDENTITY,spots[i]))
			m.set_instance_custom_data(index,Color(seed1,seed2,0.,ROLES[j]))
	paving.visible=false

func _eave_drips():
	if L.drips.is_empty():return
	# A bead, a thinning neck, three rebound arcs, and a ring. The whole
	# family receives the same release parameters and exact paving height.
	const PIECES=6
	drizzle=_particles(6,Vector3.ZERO,Vector3(29.,9.,29.),L.drips.size()*PIECES)
	var m=drizzle.multimesh
	for i in L.drips.size():
		var p=L.drips[i]
		var q=Vector2(p.x,p.z)
		var paving=L.floor_at(q)+.043
		# Upper galleries drip onto the projecting lower eave. The river
		# and mill-race are below the height of the walkable bank.
		if p.z>11.31 or (p.x>Land.CANAL_L and p.x<Land.CANAL_R and absf(p.z)>1.31):
			paving=Land.RIVER+.018
			if p.x>12.92 and p.x<17.04 and p.z<13.988:paving=Land.BANK+.046
		for lower in L.drips:
			if lower.y>p.y-.51 or lower.y<=paving:continue
			if absf(lower.x-p.x)<.413 and lower.z>p.z-.052 and lower.z<p.z+1.18:
				paving=lower.y+.144+maxf(0.,lower.z-p.z)*.324
		var fall=maxf(.291,p.y-paving)
		var offset=rng.randf()
		var speed=rng.randf()
		for j in PIECES:
			m.set_instance_transform(i*PIECES+j,Transform3D(Basis.IDENTITY,p))
			m.set_instance_custom_data(i*PIECES+j,Color(offset,speed,fall,float(j)))
	drizzle.visible=false

func _coin_edge(mesh,a,b,c,d,tone):
	var normal=(b-a).cross(c-a).normalized()
	mesh.surface_set_color(tone)
	mesh.surface_set_normal(normal)
	for v in [a,c,b,a,d,c]:mesh.surface_add_vertex(v)
func _cash_section(theta):
	var n=Vector3(cos(theta),0.,sin(theta))
	var side=n/maxf(absf(n.x),absf(n.z))
	# Square hole, polished rim and a shallow recessed field on either side.
	return [side*.021-Vector3.UP*.011,side*.021+Vector3.UP*.011,
		side*.027+Vector3.UP*.011,side*.029+Vector3.UP*.007,
		n*.069+Vector3.UP*.007,n*.074+Vector3.UP*.012,
		n*.084+Vector3.UP*.012,n*.088+Vector3.UP*.007,
		n*.088-Vector3.UP*.007,n*.084-Vector3.UP*.012,
		n*.074-Vector3.UP*.012,n*.069-Vector3.UP*.007,
		side*.029-Vector3.UP*.007,side*.027-Vector3.UP*.011]
func _coin_mesh():
	var plane=ImmediateMesh.new()
	var mat=StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo=true
	mat.cull_mode=BaseMaterial3D.CULL_DISABLED
	mat.metallic=.423
	mat.roughness=.394
	mat.emission_enabled=true
	mat.emission=Color("ec9b3e")
	mat.emission_energy_multiplier=.283
	var brass=Color("ffdb77")
	var face=Color("d68532")
	var patina=Color("745124")
	var tones=[patina,brass,face,face,face,brass,brass,patina,brass,brass,face,face,face,brass]
	plane.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mat)
	var a=_cash_section(0.)
	for sector in 24:
		var b=_cash_section((sector+1)*TAU/24.)
		for j in a.size():
			var k=(j+1)%a.size()
			_coin_edge(plane,a[j],b[j],b[k],a[k],tones[j])
		a=b
	plane.surface_end()
	coin=MeshInstance3D.new()
	coin.mesh=plane
	coin.name="SquareCash"
	coin.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	coin.layers=2
	coin.visible=false
	add_child(coin)
	for i in 3:
		var tor=TorusMesh.new()
		tor.inner_radius=.933+i*.009
		tor.outer_radius=1.02
		tor.rings=40
		tor.ring_segments=5
		var m=StandardMaterial3D.new()
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		m.render_priority=2
		var circle=MeshInstance3D.new()
		circle.mesh=tor
		circle.material_override=m
		circle.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		circle.position=L.dynamic.well
		circle.layers=2
		circle.visible=false
		add_child(circle)
		circles.append(circle)
	var bead=SphereMesh.new()
	bead.radius=1.
	bead.height=2.
	bead.radial_segments=6
	bead.rings=3
	var drop=StandardMaterial3D.new()
	drop.albedo_color=Color("cae4d6")
	drop.roughness=.17
	drop.emission_enabled=true
	drop.emission=Color("b4ead5")
	drop.emission_energy_multiplier=.472
	bead.material=drop
	well_spray=MultiMeshInstance3D.new()
	var cloud=MultiMesh.new()
	cloud.transform_format=MultiMesh.TRANSFORM_3D
	cloud.mesh=bead
	cloud.instance_count=JETS
	cloud.visible_instance_count=0
	cloud.custom_aabb=AABB(Vector3(-.54,-.09,-.54),Vector3(1.08,.65,1.08))
	well_spray.multimesh=cloud
	well_spray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	well_spray.layers=2
	well_spray.visible=false
	add_child(well_spray)
func toss(hero):
	if L.map!="town":return
	coin_time=WISH_TIME
	var direction=Vector3(hero.x-L.dynamic.well.x,0.,hero.y-L.dynamic.well.z).normalized()
	release=L.spot(hero.x,hero.y,1.047)-direction*.183
	# Land just to the player's side of the central rope.
	landing=L.dynamic.well+direction*.118-Vector3.UP*.017
	well_spray.position=landing
	well_spray.visible=false
	for circle in circles:circle.visible=false
	coin.position=release
	coin.visible=true
func _wish(dt):
	coin_time=maxf(0.,coin_time-dt)
	var elapsed=WISH_TIME-coin_time
	var age=elapsed-WELL_FLIGHT
	if absf(age)<.000001:age=0.
	var k=clampf(elapsed/WELL_FLIGHT,0.,1.)
	# A parabola parameterised by the measured drop transient. Sampling
	# absolute elapsed time keeps impact and splash coincident at any FPS.
	coin.position=release.lerp(landing,k)+Vector3.UP*(1.912*k*(1.-k))
	coin.rotation=Vector3(17.6*elapsed+.32,elapsed*3.4,elapsed*5.83)
	coin.visible=age<0.
	if age<0.:return
	for j in circles.size():
		var circle=circles[j]
		var a=(age-j*.101)/(.844+.076*j)
		circle.visible=a>=0. and a<1. and coin_time>0.
		if not circle.visible:continue
		var spread=1.-pow(1.-a,1.537)
		var radius=.027+.397*spread
		circle.position=landing.lerp(L.dynamic.well,spread)
		circle.scale=Vector3(radius,.132,radius)
		var tint=Color("f6db9a") if j==0 else Color("addfcd")
		circle.material_override.albedo_color=Color(tint,(.836-.14*j)*(1.-a))
	well_spray.visible=age<.474
	if not well_spray.visible:return
	var count=0
	for j in JETS:
		var angle=2.399963*j
		var radial=Vector3(cos(angle),0.,sin(angle))
		var vy=1.07+fmod(j*.719,1.121)
		var outward=.32+fmod(.3321*j,.372)
		var t0=age-fmod(.01817*j,.036)
		if t0<0. or t0>vy/4.905:continue
		var pt=radial*(.021+outward*t0)+Vector3.UP*((vy-4.905*t0)*t0)
		var velocity=radial*outward+Vector3.UP*(vy-9.81*t0)
		var radius=(.011+.009*fmod(j*.873,1.))*(1.-.64*t0)
		var basis=Basis(Quaternion(Vector3.UP,velocity.normalized()))
		basis=basis*Basis.from_scale(Vector3(1.,1.+.623*velocity.length(),1.)*radius)
		well_spray.multimesh.set_instance_transform(count,Transform3D(basis,pt))
		count+=1
	well_spray.multimesh.visible_instance_count=count
func _smoke(dt,t):
	var breeze=rig.wind_velocity
	var indoors=L.map=="room"
	for g in incense:
		var s=g[0]
		var z=g[1]
		var size=g[2]
		var stack=size>.61
		var rise=g[3]
		var rate=(.291 if stack else .371)+.043*sin(z.z*.831+z.x*.492)
		var k=fposmod(t*rate+g[4],1.)
		var uptake=clampf(sqrt(size),.371,1.126)*(.171 if indoors else 1.)
		# A newly emitted parcel inherits little lateral velocity. Integrate
		# wind along its path, never drag the foot of the plume off the censer.
		var age_rate=k*(.134+.456*k)
		var carried=breeze*(uptake*age_rate)
		if g[6]<0. or k<g[6] or absf(k-g[6]-dt*rate)>.16:
			g[7]=carried*(.417*k/rate)
		else:
			g[7]+=carried*dt
		g[6]=k
		var weave=t*1.673+z.x*1.17-z.z*.764-k*8.63
		var billow=.89+.149*sin(weave*1.31+g[5])
		var turn=Vector2(sin(weave)+.31*sin(1.81*weave),.731*cos(weave*.917))
		var offset=g[7]+turn*(.026+.147*k)*size*smoothstep(0.,.27,k)
		var height=rise*k*(.831+.169*k)
		s.position=z+Vector3(offset.x,height,offset.y)
		var radius=(.176+.841*k)*billow
		s.scale=Vector3(radius*size,(.291+.497*k)*sqrt(size),1.)
		var light=Color("d1dadd") if stack else Color("e6e4d7") if indoors else Color("d8e2dc")
		var a=(.127 if stack else .153)*smoothstep(0.,.083,k)*(1.-smoothstep(.22,1.,k))
		if rig.lite:a=1.-(1.-a)*(1.-a)
		s.modulate=Color(light,a*(1.-rig.dark*(.56 if stack else .29))*(1.+.074*sin(g[5])))
func tick(dt):
	var t=rig.time
	motes.position=rig.target
	var alpha=rig.dark+.615*rig.dusk
	if drizzle:drizzle.visible=rig.rain_f>.021
	if paving:paving.visible=rig.rain_f>.021
	if rain:
		rain.visible=rig.rain_f>.005
		rain.position=rig.target+Vector3(.61,8.457,1.123)
		if rain.visible:
			rain.multimesh.mesh.material.set_shader_parameter("tracker",Vector2(rain.position.x,rain.position.z))
	for gi in glow.size():
		var g=glow[gi]
		var s=g[0]
		s.visible=alpha>.003
		if not s.visible:continue
		s.position=rig.all_lights[gi].position+Vector3(0,.168,.266)
		s.modulate=Color(1.,.431,.105,alpha*(.288+.027*sin(t*3.+g[2])))
	_smoke(dt,t)
	if coin_time>0.:_wish(dt)

