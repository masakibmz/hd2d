extends Node3D
# One batch of moving painted strips, a second one for the luminous ridge of a cut.
# Ground rings remain horizontal; sparks and leaves spin in the camera plane.
# A northbound jump leaves old frames nearer the lens than the player. Clip
# only their overlap with the current cel so the moving figure keeps its ink.
const TRAIL=preload("res://shaders/cast_echo.gdshader")
const ECHO_COUNT=4
var spare=[]
var runner:AnimatedSprite3D
var echo_copies=[]
var next_copy=0
const STROKE=preload("res://shaders/cast_stroke.gdshader")
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const UP=Vector3(0.,.82904,-.55919)
const VIEW=Vector3(0.,.55919,.82904)
const GOLD=Color("ffcb67")
const WHITE=Color("fff3d6")
const CHARCOAL=Color("172328")
const JADE=Color("74dcc0")
const AQUA_TONE=Color("8adce7")
const LACQUER=Color("a13c21")
const OLIVE=[Color("98af4b"),Color("abbf5b"),Color("527b24"),Color("799737")]
const TIMBER=[Color("9b542d"),Color("d69555"),Color("e7b266"),Color("61331f")]
const SLATE=[Color("644736"),Color("765f4a"),Color("907855"),Color("4d4540")]
# Shapes use world metres. Flecks stay in the two existing stroke batches;
# the only per-fleck allocation is at release, never per simulation step.
class Fleck:
	var kind:String
	var p:Vector3
	var v:Vector3
	var size:Vector2
	var color:Color
	var life:float
	var t:=0.
	var spin:=0.
	var angle:=0.
	var phase:=0.
	var drag:=0.
	var turn:=0.
	var floor_y:=0.
	var hits:=0
	var rest:=false
	var mark:=false

const PINK=[Color("e98677"),Color("ffa68a"),Color("f6b49a"),Color("ffc5ae")]
const OCHRE=[Color("cc8329"),Color("f6bf47"),Color("df9e25"),Color("f9d26a")]
const AIRBORNE=["bamboo","peach","spring","gold","graze","mote","dust"]
const GRAVITY=9.81
const MAX_FLECKS=248
var sky
var airflow:=Vector3.ZERO
var prior_wind:=Vector3.ZERO
var prior_interval:=0.
var shade_amount:=0.
var wet:=0.
var painting:=false
const PUFF_RIM=[Vector2(.46,.881),Vector2(-.49,.86),Vector2(-1.,0.),Vector2(-.56,-.836),Vector2(.54,-.86),Vector2.RIGHT]
var mesh=[ImmediateMesh.new(),ImmediateMesh.new()]
var batches=[false,false]
var mats=[]
var items=[]
var echoes=[]
var rings=[]
var sweeps=[]
var glints=[]
var rng=RandomNumberGenerator.new()
var clock=0.
var world=null
var guide=null

func setup(land):
	world=land
	for i in MAX_FLECKS:spare.append(Fleck.new())
	var actor=get_parent()
	if actor and "camera" in actor and actor.camera:
		var parent=actor.camera.get_parent()
		if parent and "wind_velocity" in parent:sky=parent
	rng.seed=8432
	for i in 2:
		var n=MeshInstance3D.new()
		n.name=["Ink","Sparks"][i]
		n.mesh=mesh[i]
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.extra_cull_margin=1.
		n.layers=2
		var mat=ShaderMaterial.new()
		mat.shader=STROKE
		mat.render_priority=8+i
		mat.set_shader_parameter("gain",1.46 if i else .89)
		mats.append(mat)
		add_child(n)
	guide=OmniLight3D.new()
	guide.name="Tang"
	guide.omni_range=3.1
	guide.shadow_enabled=false
	guide.light_energy=0.
	guide.visible=false
	add_child(guide)

func wipe():
	for echo in echoes:echo.node.hide()
	echoes.clear()
	next_copy=0
	spare.append_array(items)
	guide.visible=false
	guide.light_energy=0.
	rings.clear()
	glints.clear()
	sweeps.clear()
	items.clear()
	prior_interval=0.
	for m in mesh:m.clear_surfaces()

func _rnd(a,b):
	return rng.randf_range(a,b)
func _c(c,a):
	return Color(c,clampf(a,0.,1.))
func _batch(i:int)->ImmediateMesh:
	var surface:ImmediateMesh=mesh[i]
	if not batches[i]:
		surface.surface_begin(Mesh.PRIMITIVE_TRIANGLES,mats[i])
		batches[i]=true
	return surface

func _tri(i:int,a:Vector3,b:Vector3,c:Vector3,t:Color):
	var surface=_batch(i)
	surface.surface_set_color(t)
	surface.surface_add_vertex(a)
	surface.surface_add_vertex(b)
	surface.surface_add_vertex(c)
func _quad(i:int,a:Vector3,b:Vector3,c:Vector3,d:Vector3,t:Color):
	var surface=_batch(i)
	surface.surface_set_color(t)
	surface.surface_add_vertex(a)
	surface.surface_add_vertex(b)
	surface.surface_add_vertex(c)
	surface.surface_add_vertex(a)
	surface.surface_add_vertex(c)
	surface.surface_add_vertex(d)
func _line(i:int,a:Vector3,b:Vector3,w:float,t:Color):
	var side=(b-a).cross(VIEW).normalized()*w*.5
	_quad(i,a-side,a+side,b+side,b-side,t)
func _diamond(i:int,p:Vector3,u:Vector3,v:Vector3,t:Color):
	_quad(i,p+u,p+v,p-u,p-v,t)
func _seg(p:Vector3,angle:float,r:float,h:float=0.)->Vector3:
	return p+Vector3(cos(angle)*r,h,sin(angle)*r)
func _arc(i,p,angle,r,a0,a1,width,col,steps=24,taper=false,wet_arc=false):
	var prev=_seg(p,angle+a0,r)
	# A foam crescent conforms to the wave but breaks at each stone lip.
	if wet_arc:prev.y=_floor(prev)+.008
	for j in range(1,steps+1):
		var u=j/float(steps)
		var nxt=_seg(p,angle+lerpf(a0,a1,u),r)
		if wet_arc:nxt.y=_floor(nxt)+.008
		if not wet_arc or maxf(absf(nxt.y-p.y),absf(prev.y-p.y))<.069:
			var w=width*pow(sin(PI*(u-.5/steps)),.45) if taper else width
			_line(i,prev,nxt,w,col)
		prev=nxt

func shimmer(p,c,power):
	guide.position=p+VIEW*.27
	guide.light_color=c
	guide.light_energy=power
	guide.visible=true
func star(p,scale=1.,duration=.25,col=GOLD):
	glints.append({"p":p,"s":scale,"life":duration,"t":0.,"c":col})
	if painting:_ray(p,scale,col,clock)
func pulse(p,radius,col=WHITE,life=.55):
	rings.append({"p":p,"r":radius,"t":0.,"life":life,"c":col})
func _floor(p:Vector3)->float:
	if world.map=="trail":return world.floor_at(Vector2(p.x,p.z))+.045
	if world.map!="town":return .045
	var q=Vector2(p.x,p.z)
	var y=world.floor_at(q)+.051
	var channel=p.x>world.CANAL_L and p.x<world.CANAL_R and absf(p.z)>1.42
	if channel or p.z>11.30:
		var level=world.RIVER+.018
		if sky and sky.mooring:level+=sky.mooring.level(q)
		if absf(p.x-.25)<1.57:return maxf(y,level)
		if not (p.x>12.92 and p.x<17.04 and p.z<13.988):return level
	return y

func _species(p:Vector3)->String:
	if world.map=="ridge":return "bamboo"
	if world.map=="room":return ""
	var best=3.36
	var variant="spring"
	for g in world.garden:
		var dist=Vector2(p.x-g[0].x,p.z-g[0].z).length()-g[2]
		if dist<best:
			best=dist
			variant="gold" if g[1]=="green" else g[1]
	return variant

func _particle(kind:String,p:Vector3,v:Vector3,size:Vector2,color:Color,life:float,drag:float)->Fleck:
	var k:Fleck=spare.pop_back() if not spare.is_empty() else items.pop_front()
	k.t=0.
	k.spin=0.
	k.turn=0.
	k.hits=0
	k.rest=false
	k.mark=false
	k.kind=kind
	k.p=p
	k.v=v
	k.size=size
	k.color=color
	k.life=life
	k.drag=drag
	k.angle=_rnd(-PI,PI)
	k.phase=_rnd(0.,TAU)
	k.floor_y=_floor(p)
	return k

func _release(k:Fleck):
	# The first painted contact remains visible even while hit-stop freezes dt.
	items.append(k)
	if painting and k.t>=0.:_paint(k)

func _leaf(species:String,at:Vector3,velocity:Vector3,curl:float,delay:float):
	var width=.33
	var colors=OLIVE
	var length=_rnd(.061,.103)
	match species:
		"bamboo":
			width=.219
			length*=1.32
		"peach":
			colors=PINK
			width=.621
			length*=.73
		"gold":
			colors=OCHRE
			width=.807
			length*=.83
	var k=_particle(species,at,velocity,Vector2(length,width*length),colors[rng.randi()%4],_rnd(1.71,2.36),_rnd(2.22,2.89))
	k.t=-delay
	k.turn=curl
	k.spin=signf(curl)*_rnd(5.,12.)
	_release(k)

func gust(p:Vector3,heading:Vector2,kind:String,power:float,accented=false):
	var axis=Vector3(heading.x,0.,heading.y).normalized()
	if axis.is_zero_approx():axis=Z
	var sword=kind=="sword"
	var landing=kind=="landing"
	var lift=kind=="lift"
	var radius=(1.836 if sword else .94 if landing else .725 if lift else .465)*sqrt(power)
	var side=1.
	if sword and not sweeps.is_empty() and sweeps.back().i==1:side=-1.
	# Another cut can pick up fallen leaves. Avoid refreshing their total life
	# indefinitely on a long chain or re-launching the heavy wood fragments.
	for k:Fleck in items:
		if k.kind not in AIRBORNE or k.t<0. or k.t>k.life*.812:continue
		var d=k.p-p
		var dist=d.length()
		if dist>=radius+.29:continue
		var dir=Vector3(d.x,0.,d.z).normalized()
		var push=power*(1.-smoothstep(.136,radius+.29,dist))
		if sword:push*=smoothstep(-.61,.65,dir.dot(axis))
		if push<.11:continue
		k.rest=false
		k.v=(k.v+push*(dir*1.61+dir.cross(Y)*side+Y*1.36)).limit_length(4.91)
		k.turn+=side*push*2.78
		k.spin=clampf(k.spin+side*push*5.34,-17.,17.)
	var species=_species(p)
	if accented:return
	var surface=world.ground(Vector2(p.x,p.z))
	var leaf_count=0 if species=="" or surface=="water" else roundi(power*(5 if sword else 2 if landing or lift else 1))
	var mote_count=roundi(power*(6 if sword else 3 if landing else 2 if lift else 1))
	if wet>.57:mote_count=ceili(mote_count*.49)
	for i in leaf_count+mote_count:
		var leaf=i<leaf_count
		# A travelling pressure front. The leading edge rolls in the same
		# direction as each slash, while the return stroke reverses the curl.
		var a=_rnd(-1.25,1.39) if sword else i*2.39996+_rnd(-.37,.37)
		var dir=axis.rotated(Y,-a*side)
		if lift:dir=(dir-axis*.743).normalized()
		var r=radius*_rnd(.324,.945)
		var origin=p+dir*r
		var floor_y=_floor(origin)
		if absf(floor_y-p.y)>.61:continue
		var high=sword and (i%3==0 or not leaf)
		origin.y=floor_y+(_rnd(.491,1.314) if high else _rnd(.012,.087))
		var bias=axis*(.577 if sword else -.65 if lift else .17)
		var rise=_rnd(-.376,1.654) if high else _rnd(1.93,3.81) if sword else _rnd(.87,1.75)
		var vel=(dir*_rnd(.83,1.87)+dir.cross(Y)*side*(2.24 if sword else .64)+bias+Y*rise)*power
		var delay=maxf(0.,r/10.44-(.047 if high else .011))
		var curl=side*_rnd(5.12,9.91) if sword else side*_rnd(2.53,5.85)
		if leaf:
			_leaf(species,origin,vel,curl,delay)
		else:
			var size=_rnd(.009,.022)
			var k=_particle("mote",origin,vel*.861,Vector2(size,size*.76),WHITE if i%3==1 else GOLD,_rnd(.311,.823),3.917)
			k.turn=curl
			k.t=-delay
			_release(k)

func burst(p,kind,n,along=Vector2.RIGHT,scale=1.):
	var axis=Vector3(along.x,0.,along.y).normalized()
	var surface=world.ground(Vector2(p.x,p.z))
	var species=_species(p) if kind=="leaf" else ""
	var step=kind in ["stone","grass","floor","dust"]
	var grass=world.map!="room" and (surface=="grass" or kind=="grass")
	var force=clampf(scale,.23,1.7)
	if step and surface=="water":kind="splash"
	elif step and wet>.62 and world.map!="room" and not grass:kind="wet"
	var a0=_rnd(0.,TAU)
	for i in n:
		var dir=X.rotated(Y,a0+i*2.39996+_rnd(-.23,.23))
		var k:Fleck
		match kind:
			"leaf":
				if species=="":return
				var at=p+dir*_rnd(.18,1.653)+Y*_rnd(.674,1.911)
				_leaf(species,at,(dir*_rnd(.69,1.52)+Y*_rnd(-.34,.75)+axis*.261)*force,_rnd(-5.,5.),_rnd(0.,.094))
				continue
			"ore":
				var vel=(dir*_rnd(.76,2.36)+axis*_rnd(.3,1.61)+Y*_rnd(.85,2.71))*force
				var length=_rnd(.022,.067)*sqrt(force)
				var at=p+dir*_rnd(.079,.28)
				at.y=_floor(at)+.047
				k=_particle("ore",at,vel,Vector2(length,length*_rnd(.44,.85)),SLATE[i%4],_rnd(.48,.8),1.47)
				k.spin=_rnd(-14.,16.)
			"wood","chips":
				# Sparse large split slivers and many small, faster splinters.
				# The tang follows the blow but some chips peel back off the post.
				var large=i%4==0
				var length=(_rnd(.074,.124) if large else _rnd(.031,.067))*sqrt(force)
				var vel=(dir*_rnd(1.17,3.31)+axis*_rnd(-.68,1.33)+Y*_rnd(-.15,3.04))*force
				if large:vel*=.831
				var at=p+dir*_rnd(.061,.182)+Y*_rnd(-.19,.27)+VIEW*.129+vel*.025
				k=_particle("chips",at,vel,Vector2(length,length*_rnd(.235,.417)),TIMBER[rng.randi()%4],_rnd(1.16,1.59),_rnd(.471,1.07))
				k.spin=_rnd(9.,27.)*(-1. if i%2 else 1.)
			"splash","wet":
				var rain=kind=="wet"
				var strength=force*(.574 if rain else 1.)
				var speed=(_rnd(.833,1.91) if n<13 else _rnd(1.23,2.78))*strength
				# A boot parts the water at both cheeks. Carry its forward
				# momentum in the spray and leave the centre under the sole.
				var side=axis.cross(Y)*(1. if i%2 else -1.)
				var jet=(dir*.639+side*.875-axis*.33).normalized() if not rain else dir
				var energy=_rnd(1.02,2.19) if not rain else _rnd(.691,1.51)
				var vel=(jet*energy-axis*.314)*strength+Y*speed
				var at=p+jet*_rnd(.068,.151)*strength
				if _floor(at)>p.y+.052:at=p
				at.y=maxf(at.y,_floor(at)+.012)
				var size=(_rnd(.014,.025) if rain else _rnd(.018,.034))*sqrt(strength)
				k=_particle(kind,at,vel,Vector2(size,size*.85),Color("b7d9d7") if rain else Color("d6f4e6"),.941,.521)
				k.mark=i%(4 if rain else 3)==0
			"dust","stone","floor","grass":
				var at=p+dir*_rnd(.029,.101)
				at.y=maxf(at.y,_floor(at)+.012)
				if grass and (i%3!=2):
					var len0=_rnd(.037,.084)*sqrt(force)
					var vel=(dir*_rnd(.57,1.62)-axis*.317+Y*_rnd(1.16,2.169))*force
					k=_particle("graze",at,vel,Vector2(len0,len0*.242),OLIVE[rng.randi()%4],_rnd(.38,.651),2.84)
					k.spin=_rnd(-14.,14.)
					k.turn=_rnd(-3.,3.)
				else:
					var indoor=world.map=="room"
					var tone=Color("cc9d66") if indoor else Color("c2aa76") if grass else Color("beb8a0")
					var size=_rnd(.079,.145)*sqrt(force)
					var vel=dir*_rnd(.771,1.695)-axis*(.622 if n<7 else .16)+Y*_rnd(.383,.847)
					k=_particle("dust",at,vel*force,Vector2(size,size*_rnd(.51,.844)),tone,_rnd(.35,.652),3.912)
					k.color.a=(.127 if indoor else .318)*sqrt(force)
					k.turn=_rnd(-2.36,2.36)
			"ink":
				var vel=(dir*_rnd(.89,3.37)+Y*_rnd(-.91,2.36)+axis*.54)*force
				k=_particle("ink",p+vel*.029,vel,Vector2(_rnd(.032,.103),_rnd(.014,.033))*force,CHARCOAL,_rnd(.176,.345),2.821)
				k.spin=_rnd(-8.,8.)
			_:
				var tone=WHITE if i%3==0 else JADE if kind=="jade" else GOLD
				if kind=="ember":tone=[Color("ff6725"),Color("ffac3d"),Color("f64015"),Color("ffe79f"),WHITE][i%5]
				var vel=(dir*_rnd(1.35,5.04)+Y*_rnd(-2.31,3.96)+axis*_rnd(-.13,1.273))*force
				var size=Vector2(_rnd(.047,.153),_rnd(.009,.022))*sqrt(force)
				if kind=="ember":
					size.x*=1.38
					vel*=1.24
				k=_particle("spark",p+VIEW*.116+vel*_rnd(.023,.076),vel,size,tone,_rnd(.215,.425),2.836)
		_release(k)

# The four trail slots remember immutable atlas frames. Each pose is
# captured by index, so a dash requires neither a viewport nor a GPU copy.
func prepare_echoes(body,host:Node,bank:Array):
	runner=body
	echo_copies=bank
	if not bank.is_empty():return
	for i in ECHO_COUNT:
		var pic=AnimatedSprite3D.new()
		pic.name="Afterimage%d"%i
		pic.sprite_frames=body.sprite_frames
		pic.pixel_size=body.pixel_size
		pic.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
		pic.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		pic.layers=2
		var mask=ShaderMaterial.new()
		mask.shader=TRAIL
		pic.material_override=mask
		pic.hide()
		host.add_child(pic)
		echo_copies.append({"node":pic,"body":body,"t":0.,"opacity":.5,"life":.34})

func echo(perfect=false,other:AnimatedSprite3D=null):
	var source=other if other else runner
	var e=echo_copies[next_copy]
	next_copy=(next_copy+1)%ECHO_COUNT
	if e.node.visible:echoes.erase(e)
	e.body=source
	var pic:AnimatedSprite3D=e.node
	if pic.sprite_frames!=source.sprite_frames:pic.sprite_frames=source.sprite_frames
	pic.pixel_size=source.pixel_size
	pic.animation=source.animation
	pic.frame=source.frame
	pic.flip_h=source.flip_h
	pic.global_transform=source.global_transform
	e.t=0.
	e.opacity=.56 if other else .74 if perfect else .59
	e.life=.45 if perfect else .433 if other else .335
	pic.material_override.set_shader_parameter("trail",source.atlas)
	source.bind_sword(pic.material_override)
	pic.material_override.set_shader_parameter("opacity",e.opacity)
	pic.show()
	echoes.append(e)

func linger():
	for e in echoes:
		if e.body!=runner:continue
		e.life=.45
		e.opacity=.74

func slash(p,heading,index,foe=false):
	var life=[.204,.202,.226,.304,.183,.298][index]
	var sweep={"p":p,"angle":heading.angle(),"i":index,"foe":foe,"life":life,"t":0.}
	sweeps.append(sweep)
	if painting:_cut(sweep)

func _advance_air(k:Fleck,dt:float):
	# Spin falls away as each flake joins the ambient wind. The two faces
	# present different areas, hence the oscillating terminal descent rate.
	var phase=k.phase+(k.t-dt*.5)*6.74
	var weight=sin(phase)
	var settle=-.94+.271*weight
	var uptake=.781
	if k.kind=="graze":settle=-1.613
	elif k.kind=="dust":
		settle=.074
		uptake=.273
	elif k.kind=="mote":settle=-.347
	elif k.kind=="peach":settle*=.73
	var target=airflow*uptake+Vector3(.343*weight,settle,.264*cos(phase*1.333))
	var start=k.p
	var old=k.v
	var fall=exp(-dt*2.786)
	var turn=k.turn*(1.-fall)/2.786
	k.v=target+(old-target).rotated(Y,-turn)*exp(-dt*k.drag)
	k.p+=(old+k.v)*(.5*dt)
	k.turn*=fall
	k.floor_y=_floor(k.p)
	if k.p.y<=k.floor_y:
		if start.y>=k.floor_y and start.y>k.p.y:
			var fraction=(start.y-k.floor_y)/(start.y-k.p.y)
			k.p=start.lerp(k.p,fraction)
			k.life=minf(k.life,k.t+.269-dt*(1.-fraction))
			dt*=fraction
		elif k.floor_y-start.y>.046:
			# The lip of a stair arrests the flake, without snapping its
			# projected shadow onto the top of an impassable riser.
			k.p=start
			k.floor_y=_floor(k.p)
		k.p.y=k.floor_y
		k.rest=true
		k.life=minf(k.life,k.t+.269)
	var spin_loss=exp(-dt*1.89)
	k.angle+=k.spin*(1.-spin_loss)/1.89+.831*weight*dt
	k.spin*=spin_loss

func _impact(k:Fleck)->bool:
	k.hits+=1
	if k.kind in ["chips","ore"]:
		# A split end catches the stone and reverses spin. Normal restitution,
		# tangential friction and rolling losses are deliberately independent.
		var bounce=.268+.083*sin(k.phase)
		k.v=Vector3(k.v.x*.571,-k.v.y*bounce,k.v.z*.571)
		k.spin*=-.573
		if k.hits>=3 or k.v.y<.324:
			k.rest=true
			k.v=Vector3.ZERO
			k.spin=0.
			k.life=minf(k.life,k.t+.538)
		return true
	if k.mark:
		k.kind="bead_ring"
		k.life=.236+.055*sin(k.phase)
		k.t=0.
		k.rest=true
		k.v=Vector3.ZERO
		return true
	return false

func _ballistic(k:Fleck,dt:float)->bool:
	# Resolve the actual time of contact inside each frame, then use the
	# remaining fraction for a rebound. No teleporting back from underground.
	var left=dt
	while left>.000001 and not k.rest:
		var flat=Vector3(k.v.x,0.,k.v.z)
		var travel=(1.-exp(-left*k.drag))/k.drag
		var trial=k.p+flat*travel+Y*((k.v.y-4.905*left)*left)
		var floor_y=_floor(trial)
		var caught_lip=false
		if world.map in ["town","trail"] and absf(floor_y-k.floor_y)>.068:
			# Within a long frame a drop can reach the *old* tread before it
			# passes its edge, or intersect the riser of the next higher one.
			var lo=0.
			var hi=1.
			for j in 9:
				var mid=(lo+hi)*.5
				if absf(_floor(k.p.lerp(trial,mid))-k.floor_y)<.067:lo=mid
				else:hi=mid
			var edge_time=-log(1.-travel*lo*k.drag)/k.drag
			var height=k.p.y+(k.v.y-4.905*edge_time)*edge_time
			if height<=k.floor_y:
				caught_lip=true
				floor_y=k.floor_y
			elif height<=floor_y:return false
		if not caught_lip and trial.y>floor_y:
			k.p=trial
			k.floor_y=floor_y
			k.v=flat*exp(-left*k.drag)+Y*(k.v.y-GRAVITY*left)
			k.angle+=k.spin*left
			break
		# A tread can block a low splash. Do not lift that drop onto the
		# next step or paint a contact mark on a vertical riser.
		if floor_y>k.p.y+.041:return false
		var d=maxf(0.,k.p.y-floor_y)
		var hit=clampf((k.v.y+sqrt(k.v.y*k.v.y+2.*GRAVITY*d))/GRAVITY,0.,left)
		k.p+=flat*((1.-exp(-hit*k.drag))/k.drag)
		k.floor_y=_floor(k.p)
		if absf(floor_y-k.floor_y)>.067:return false
		k.p.y=k.floor_y
		k.angle+=k.spin*hit
		k.v=flat*exp(-hit*k.drag)+Y*(k.v.y-GRAVITY*hit)
		left-=hit
		if not _impact(k):return false
		if k.kind=="bead_ring":k.t=left
	return true

func _flight(k:Fleck,dt:float)->bool:
	k.t+=dt
	if k.t>=k.life:return false
	if k.t<0.:return true
	if not k.rest and dt>0.:
		var elapsed=minf(dt,k.t)
		if k.kind in AIRBORNE:_advance_air(k,elapsed)
		elif not _ballistic(k,elapsed):return false
	_paint(k)
	return true

# Transparent perimeter vertices keep a soft brush edge on a six-sided
# puff. Unlike a billboard texture, the centre stays on the contact plane.
func _puff(p:Vector3,h:Vector3,w:Vector3,c:Color):
	var surface=_batch(0)
	var pale=Color(c,0.)
	var prev=p+h
	for pair:Vector2 in PUFF_RIM:
		var next=p+h*pair.x+w*pair.y
		surface.surface_set_color(c)
		surface.surface_add_vertex(p)
		surface.surface_set_color(pale)
		surface.surface_add_vertex(prev)
		surface.surface_add_vertex(next)
		prev=next

func _flake(k:Fleck,col:Color):
	var p=k.p
	var phase=k.phase+k.t*5.31
	var altitude=maxf(.0,p.y-k.floor_y)
	var flying=smoothstep(.0,k.size.x*1.216,altitude)
	# Project an airborne fleck down to the ground plane gradually as it
	# settles. A low shadow closes the last visible gap below a splinter.
	var crosswise=(-Z).lerp(UP,flying)
	var a=k.angle+.286*sin(phase)*flying
	var h=(X*cos(a)+crosswise*sin(a))*k.size.x
	var thin=lerpf(1.,.23+.77*absf(cos(phase+k.angle*.482)),flying)
	var w=(crosswise*cos(a)-X*sin(a))*k.size.y*thin
	if altitude<.264 and k.kind!="graze":
		var shadow=p+Vector3(.039*altitude,-altitude,-.113*altitude)
		_diamond(0,shadow,X*k.size.x*.94,Z*k.size.y*1.379,_c(CHARCOAL,.338*col.a*(1.-altitude/.264)))
	var darker=Color(col.darkened(.24),col.a)
	var tip=Color(col.lightened(.19),col.a)
	match k.kind:
		"chips","ore":
			# A dark bark edge and a freshly torn, light face make a tiny
			# spinning fragment legible against a mottled stone floor.
			_quad(0,p-h,p+h*.86-w*.16,p+h-w*.85,p-h*.631-w,darker)
			_quad(0,p-h,p+h*.86-w*.16,p+h*.55+w,p-h*.81+w*.657,col)
			_tri(0,p-h*.81+w*.657,p+h*.55+w,p+h*.32+w*.383,tip)
		"gold","peach":
			var base=p-h*.893
			var notch=p+h*.544
			_quad(0,base,p+w,p+h*.81+w*.583,notch,darker)
			_quad(0,base,p-w,p+h*.81-w*.583,notch,col)
			_tri(0,notch,p+h*.81-w*.583,p+h*.963-w*.281,tip)
			_tri(0,notch,p+h*.81+w*.583,p+h*.936+w*.338,col)
		"spring","bamboo","graze":
			var middle=p+w*.238
			_quad(0,p-h,p+w*.944,p+h,middle,darker)
			_tri(0,p-h,middle,p-w,col)
			_tri(0,p+h,middle,p-w,tip)
		_:
			_diamond(0,p,h,w,col)

func _paint(k:Fleck):
	var u=k.t/k.life
	var p=k.p
	var alpha=k.color.a*(1.-smoothstep(.537,1.,u))
	var col=_c(k.color,alpha)
	match k.kind:
		"spark","splash","wet":
			var spark=k.kind=="spark"
			var forward=k.v-VIEW*k.v.dot(VIEW)
			var dir=forward.normalized() if forward.length_squared()>.0001 else UP
			var stretch=clampf(forward.length()*.269,.53,1.67) if spark else 1.+.361*forward.length()
			var h=dir*k.size.x*stretch
			var w=dir.cross(VIEW)*k.size.y
			if spark:
				h*=1.167-.583*u
				_quad(1,p+h*.46,p+w,p-h,p-w,col)
				_tri(1,p+h*.671,p+w*.88,p-w*.88,_c(WHITE,.964*alpha))
			else:
				col.a*=.932-.225*shade_amount
				_diamond(0,p,h,w,col)
				_diamond(1,p+UP*.003,h*.559,w*.551,_c(WHITE,col.a*.891))
		"bead_ring":
			var r=.011+k.size.x*4.81*(1.-pow(1.-u,1.68))
			if p.y<world.RIVER+.12:p.y=_floor(p)
			_arc(0,p,k.phase,.007+r,.16,5.18,.011,_c(k.color,.446*(1.-u)),10,true,world.map=="town")
		"dust":
			var sz=.49+1.38*sqrt(u)
			var strength=col.a*smoothstep(0.,.089,u)*(1.-u*.713)
			var tint=k.color.darkened(shade_amount*.916)
			var h=X*(k.size.x*sz)
			var w=UP*(k.size.y*sz)
			_puff(p,h,w,_c(tint,strength))
			_puff(p+h*.348+w*.379,h*.676,w*.726,_c(tint,strength*.753))
		"mote":
			col.a*=sin(PI*u)*(.57+.37*sin(k.phase+k.t*13.81))*(1.-.61*wet)
			_diamond(1,p,X*k.size.x,UP*k.size.y,col)
		_:
			if k.kind in AIRBORNE:col.a*=smoothstep(0.,.067,k.t)
			if k.kind!="ink":col=_c(col.darkened(shade_amount),col.a)
			_flake(k,col)

func _ray(p,s,c,t):
	# A steel catch leaves a bright nick, a long hairline, then short,
	# deliberately unequal whiskers. Their orientation is fixed at impact.
	var theta=.74+.256*sin(p.x*1.98-p.z*.86)+.027*sin(t*9.)
	var v=UP.rotated(VIEW,theta)
	var h=X.rotated(VIEW,theta)
	var hue=Color("f9c168") if c.g<.94 else Color("fff1d3")
	var amp=clampf(s,0.,1.38)
	for j in 7:
		var a=[.0,1.43,2.74,3.2,4.67,5.74,6.09][j]
		var axis=v.rotated(VIEW,a)
		var side=h.rotated(VIEW,a)
		var length=s*[.497,.245,.164,.374,.231,.154,.258][j]
		var width=amp*(.037 if j==0 or j==3 else .018)
		var q=p+axis*length
		var root=p+side*width*.28
		_tri(1,root-side*width*1.47,root+side*width,q,_c(hue,c.a*.737))
		_tri(1,root-side*width*.74,root+side*width*.49,q-axis*length*.087,_c(WHITE,c.a))
		if j<2 or j==5:
			_diamond(1,q+axis*.056*s,axis*s*.044,side*s*.008,_c(c,c.a*.863))
	_diamond(1,p-VIEW*.01,h*amp*.079,v*amp*.118,_c(WHITE,c.a))

func _cutpoint(k,frac,u):
	var r=[1.69,1.83,1.93,2.08,2.1,1.94][k.i]
	var sign_move=1. if k.i!=1 else -1.
	if (k.foe and k.i==1) or k.i==4:
		return k.p+Vector3(cos(k.angle),0,sin(k.angle))*(.41+frac*2.10)+Y*(.71+frac*.16)
	if k.foe and k.i==2:
		var f=Vector3(cos(k.angle),0,sin(k.angle))
		return k.p+f*(.39+frac*1.58)+Y*(.13+1.62*sqrt(maxf(0.,1.-frac*frac)))
	if k.i==3 and not k.foe:
		var forward=Vector3(cos(k.angle),0.,sin(k.angle))
		var turn=forward.cross(Y)
		return k.p+forward*(.28+1.48*sin(frac*2.356))+Y*(.12+1.99*frac)+turn*(frac-.52)*1.44
	# A moving wrist, not a stationary compass. The heel starts at the
	# hand and a short, progressively lighter ink trail follows the tip.
	var follow=1.-pow(1.-u,3.16)
	var a=k.angle+sign_move*(lerpf(-1.36,1.63,frac)+.167*follow)
	var h=.71+(frac-.5)*([-.94,.97,-.94,.64,.2,-1.06][k.i])
	var reach=r*(.813+.233*follow)*(.361+.639*pow(maxf(0.,sin(PI*frac)),.686))
	return _seg(k.p,a,reach,h+.129*sin(frac*PI)-.098*follow)

func _cut(k):
	var u=clampf(k.t/k.life,0.,1.)
	# The input signal is already the contact frame. Give this first
	# frame a readable cutting edge even if the next frame is a hit-stop.
	var from=pow(u,1.79)
	var to=1.-.226*pow(1.-u,4.317)
	if to-from<.02:return
	var fade=1.-smoothstep(.389,1.,u)
	var tone=[WHITE,Color("ff563c"),GOLD,AQUA_TONE][k.i] if k.foe else Color("b1ecf9")
	var prev=_cutpoint(k,from,u)
	var last=Vector3.ZERO
	for j in range(1,33):
		var f=j/32.
		var p=_cutpoint(k,lerpf(from,to,f),u)
		var normal=(p-prev).cross(VIEW).normalized()
		var taper=pow(maxf(0.,sin(PI*f)),.76)*(.31+f)
		var w=normal*(.049 if k.i in [2,3,5] else .039)*taper*(1.24-.58*u)
		_bristles(prev,p,last,w,tone,fade,j,false)
		prev=p
		last=w

# Shared by the blade and the travelling wave. A continuous, narrow
# cutting edge and separated, uneven fibres on the trailing side.
func _bristles(prev,p,last,w,tone,fade,j,gilded):
	_quad(1,prev+last,prev-last,p-w,p+w,_c(tone,.53*fade))
	_quad(1,prev+last*.91,prev-last*.14,p-w*.14,p+w*.91,_c(Color("f3ffff"),fade))
	var pressure=.63+.37*sin(j*2.41)
	if j%7!=1:
		_quad(1,prev-last*1.51,prev-last*1.94,p-w*1.94,p-w*1.51,_c(Color("ffe2a1") if gilded else tone,.86*fade))
	for b in 3:
		var gap=2.38+1.17*b+.26*sin(j*.42+b)
		if (j+3*b)%6==0:continue
		var fibre=prev-last*gap
		var tip=p-w*(gap+.24)
		_tri(0,fibre,fibre-last*(.48+pressure),tip+(p-prev)*.73,_c(CHARCOAL,(.38-.064*b)*fade))
		if (j+b)%3==0:_line(1,fibre,tip,.009,_c(tone,.58*fade))


func block(p,dir,gold=false):
	var a=dir.angle()
	var tone=GOLD if gold else Color("cfe7d4")
	_arc(1,p+Y*.62,a,.72,-.79,.79,.031,_c(tone,.67),20,true)
	_arc(1,p+Y*.68,a,.79,-.59,.59,.020,_c(tone,.48),20,true)
func pole(p):
	var bob=world.dynamic.get("fishing_float",Vector3(p.x-1.71,world.RIVER+.031,p.z+2.32))
	var tilt=world.dynamic.get("fishing_lean",Vector3.ZERO)
	var tug=world.dynamic.get("fishing_tug",0.)
	var base=p+Vector3(-.18,.55,-.22)
	var tip=p+Vector3(-1.6+.061*tilt.z,1.41+.036*sin(clock*2.)-.071*tug,1.17+.018*tug)
	var point=base
	for j in range(1,13):
		var t=j/12.
		var q=base.lerp(tip,t)+Y*((.21+.036*tug)*sin(PI*t))
		_line(0,point,q,lerpf(.043,.021,t),Color("875429"))
		if j%3==0:_line(0,point,point.lerp(q,.32),.036,Color("443428"))
		point=q
	var stem=Vector3(-tilt.z,1.,tilt.x).normalized()
	var end=bob+stem*.116
	var slack=clampf(.106+(bob.y-world.RIVER)*.43-.099*tug,.021,.154)
	point=tip
	for j in range(1,9):
		var u=j/8.
		var q=tip.lerp(end,u)+Vector3(.024*sin(clock*1.31),-slack,0.)*(4.*u*(1.-u))
		_line(0,point,q,.013,_c(Color("dcc8a3"),.731))
		point=q
	_diamond(0,bob,X*.045,stem*.098,Color("9d321d"))
	_diamond(1,bob+stem*.061,X*.028,stem*.048,Color("ffd9a2"))
	_line(0,bob+stem*.096,end,.019,Color("612e21"))

func _ring(k):
	var u=k.t/k.life
	var p=k.p
	var phase=p.x*2.19+p.z*1.49
	var water=k.c.g>k.c.r
	if water or k.r<.7:
		# Uneven, separated threads of foam or kicked-up ground dust; the
		# centre remains attached to the tread, not to the moving character.
		var r=lerpf(.079,k.r,1.-pow(1.-u,1.772))
		if water:p.y=_floor(p)+.016
		var gain=(.825 if water else .252)*(1.-u)*(1.-.37*shade_amount)
		var width=(.031 if water else .033)*(1.-u*.571)
		for i in 3:
			var a=phase+i*TAU/3.+.106*sin(phase+i)
			_arc(0,p,a,r*(1.+.037*cos(phase+i)),.231,1.887,width,_c(k.c,gain),13,true,water)
			if water and u>.091:
				_arc(0,p,a,r*.737,.727,2.69,width*.736,_c(k.c,gain*.538),12,true,true)
	else:
		_arc(1,p,0.,lerpf(.083,k.r,sqrt(u)),0.,TAU,.035*(1.-u*.64),_c(k.c,(1.-u)*.76),32)
		if u>.12:_arc(1,p+Y*.006,0.,k.r*(u-.12)*.85,.31,5.22,.021,_c(k.c,(1.-u)*.56),29,true)

func begin(dt):
	painting=true
	clock+=dt
	if sky:
		# The actor runs just before the lens advances the field. Predict
		# its half-step from the previous sample, bounded across hit-stop.
		var sample=Vector3(sky.wind_velocity.x,0.,sky.wind_velocity.y)
		airflow=sample
		if prior_interval>0.:
			airflow+=(sample-prior_wind).limit_length(.069)*minf(.85,.5*dt/prior_interval)
		prior_interval=dt
		prior_wind=sample
		shade_amount=.426*sky.dark+.064*sky.dusk
		wet=sky.rain_f
	guide.light_energy*=exp(-dt*19.)
	if guide.light_energy<.01:guide.visible=false
	for m in mesh:m.clear_surfaces()
	for j in range(echoes.size()-1,-1,-1):
		var e=echoes[j]
		e.t+=dt
		if e.t>e.life:
			e.node.hide()
			echoes.remove_at(j)
		else:
			var fade=1.-e.t/e.life
			e.node.material_override.set_shader_parameter("opacity",e.opacity*smoothstep(0.,.68,fade))
	for j in range(items.size()-1,-1,-1):
		if not _flight(items[j],dt):spare.append(items.pop_at(j))
	for j in range(sweeps.size()-1,-1,-1):
		var k=sweeps[j]
		k.t+=dt
		if k.t>=k.life:sweeps.remove_at(j)
		else:_cut(k)
	for j in range(rings.size()-1,-1,-1):
		var k=rings[j]
		k.t+=dt
		if k.t>k.life:rings.remove_at(j)
		else:_ring(k)
	for j in range(glints.size()-1,-1,-1):
		var k=glints[j]
		k.t+=dt
		if k.t>=k.life:glints.remove_at(j)
		else:_ray(k.p,k.s*sqrt(1.-k.t/k.life),_c(k.c,1.-k.t/k.life),clock)

# This pose only owns the two sparrow sprites. The clock, launch and return
# all live on their map's bird record, without timers surviving a map change.
func sparrow(bird,shade,observer,delta,active,wind):
	var body=bird.node
	var foot=bird.root
	var near=Vector2(foot.x,foot.z)-observer
	var distance=near.length()
	var offset=Vector3.ZERO
	var jump=0.
	var lean=0.
	var squat=1.
	var first_beat=false
	var variety=.5+.5*cos(3.781*bird.phase)
	var crouch=.084+.037*variety
	var ascent=1.337+.194*variety
	var turn=5.761+1.81*variety
	var descent=1.576+.217*variety
	bird.timer+=delta
	if active and not bird.away and distance<1.33+.186*variety:
		bird.away=true
		bird.timer=0.
		bird.launched=false
		var direction=near.normalized().rotated(.449*sin(clock+bird.phase))
		if absf(direction.x)<.341:direction.x=.427 if variety>.43 else -.427
		bird.drift=Vector3(direction.x*2.86,0.,direction.y*1.88-.874)
		body.flip_h=bird.drift.x<0.
	body.visible=true
	body.frame=0
	if bird.away:
		var t=bird.timer-crouch
		var sign_x=-1. if bird.drift.x<0. else 1.
		if t<0.:
			squat=1.-.275*smoothstep(0.,crouch,bird.timer)
			lean=-sign_x*(1.-squat)*.269
		elif t<ascent or (t>=turn and t<turn+descent):
			var inbound=t>=turn
			if not bird.launched:
				bird.launched=true
				first_beat=true
			var u=1.-(t-turn)/descent if inbound else t/ascent
			var glide=sin(PI*u)
			var wings=t*(5.32+variety*1.062)+.193*sin(t*4.2+bird.phase)
			# The first hop follows gravity. Powered strokes pick up the bird
			# 150 ms later. The last wing flare brakes the shallower approach.
			if inbound:
				jump=u*(1.38+u*6.79)
				offset=bird.drift*(u*(1.61-.61*u))
				lean=sign_x*.137*glide
			else:
				var hop=minf(t,.15)
				var push=maxf(0.,t-.15)
				jump=hop*(3.56-4.905*hop)+2.089*push+4.86*pow(push/(ascent-.15),2.)
				offset=bird.drift*(u*(.777+.223*u))
				lean=sign_x*.189*glide
				squat=.725+.275*smoothstep(0.,.056,t)
			offset+=Vector3(wind.x,0.,wind.y)*(.136*glide)
			offset.z+=glide*(.461 if inbound else -.343)
			jump+=sin(wings*TAU)*.034*glide
			body.frame=1+int(maxf(0.,wings*4.))%4
			body.flip_h=sign_x>0. if inbound else sign_x<0.
		elif t<turn:
			body.visible=false
			if distance<1.89:bird.timer=minf(bird.timer,crouch+turn-.21)
		else:
			var settled=t-turn-descent
			squat=1.-.227*sin(PI*clampf(settled/.167,0.,1.))
			if settled>=.167:
				bird.timer=0.
				bird.away=false
	else:
		var idle=fmod(bird.timer+bird.phase+.881,2.86+.432*variety)
		if idle<.328:
			var q=clampf((idle-.056)/.272,0.,1.)
			jump=.386*q*(1.-q)
			offset.x=(.09 if body.flip_h else -.09)*sin(q*PI)
			squat=1.-.112*sin(PI*minf(1.,idle/.073))
		if idle>.683 and idle<.777:body.flip_h=sin(clock*1.21+bird.phase)>0.
		var peck=sin(PI*clampf((idle-1.03)/.213,0.,1.))
		lean=(.163 if body.flip_h else -.163)*peck
		squat-=.113*peck
	shade.visible=body.visible and jump<.916
	if body.visible:
		var axis=Basis(X,deg_to_rad(-34.))*Basis(Z,lean)*Basis.from_scale(Vector3(1.+.237*(1.-squat),squat,1.))
		body.transform=Transform3D(axis,foot+offset+Y*jump+axis.y*(body.pixel_size*29.))
		if shade.visible:
			shade.position=foot+offset-Y*.011
			shade.modulate=Color(.075,.047,.03,.648*(1.-smoothstep(.0,.89,jump)))
	return first_beat

func end():
	painting=false
	for e in echoes:
		var source=e.body
		var width=source.pixel_size*source.pivot.x*2.
		var mask=e.node.material_override
		mask.set_shader_parameter("front_sheet",source.atlas)
		mask.set_shader_parameter("front_weapon",-1 if source.atlas!=source._base_atlas else source.equipment)
		mask.set_shader_parameter("front_cell",source.cell)
		mask.set_shader_parameter("mirror",source.flip_h)
		mask.set_shader_parameter("center_world",source.global_position)
		mask.set_shader_parameter("horizontal",source.global_basis.x*width)
		mask.set_shader_parameter("vertical",source.global_basis.y*width)
	for i in 2:
		if batches[i]:
			mesh[i].surface_end()
			batches[i]=false

