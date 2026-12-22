extends Node3D
# Actor simulation. The chapter controller owns the camera, dialogue and audio buses.
# Coordinates use X/Z projected to Vector2; only a jump leaves the sampled foot plane.
signal sound(id:String, at:Vector3, gain_db:float)
signal tremor(size:float)
signal bark(key:String)
signal result(won:bool, rank:String)
signal lesson_saved(next:String)
const Lessons=preload("res://code/lessons.gd")
var lesson
var story_match=false

const Motion=preload("res://code/stride.gd")
const CORE={"tea_master":7,"grocer":8,"taoist":9,"fisherman":10}
const FX=preload("res://code/sky_ink.gd")
const Fighter=preload("res://code/fighter.gd")
const Intent=preload("res://code/sword_intent.gd")
const Waves=preload("res://code/sword_waves.gd")
const Swords=preload("res://code/returning_swords.gd")
const Flight=preload("res://code/sword_flight.gd")
const INK=preload("res://shaders/cast_ink.gdshader")
const EDGE=preload("res://shaders/cast_silhouette.gdshader")
const SHADOW=preload("res://assets/ui/shadow.png")
const Sight=preload("res://code/cast_sight.gd")
const Y=Vector3.UP
const X=Vector3.RIGHT
const UP=Vector3(0.,.82903757,-.55919290)
const VIEW=Vector3(0.,.55919290,.82903757)
const PIXEL=.02835
# Player forms 0…3, post-dodge thrust, charged release, finisher.
const FRAME=1./12.
const RECOVERY=4.*FRAME
const HIT=[FRAME,FRAME,FRAME,2.*FRAME,FRAME,.095,.184]
const DURATION=[8.*FRAME,8.*FRAME,8.*FRAME,8.*FRAME,5.*FRAME,.419,.697]
const LINK=[RECOVERY,RECOVERY,RECOVERY,RECOVERY,.251,.332,.66]
const REACH=[1.97,2.10,2.18,2.36,3.04,2.18,2.28]
const STEP=[.29,.31,.39,.48,1.95,.388,.69]
const HARM=[13.,20.,31.,15.]
const DUR_TELL=[.692,.771,.982,.813]
const MOVES_EARLY=[0,1,3,2,0,1,2,3]
const MOVES_LATE=[2,1,0,3,1,2,3,0]
const TIDE_EARLY=[3,1,0,2,3,0,1,0]
const TIDE_LATE=[0,1,0,3,2,1,3,0]
# Blade eligibility, sockets and pose flashes stay on the original clock.
const EDGES=[.396,.806,1.219]
const NOTES=[.655,1.215]
# 退亦有方 uses three existing, separately registered sword contacts.
# The first cut withdraws, then the two replies recover the distance.
const ART_FORMS=[0,1,3]
const ART_LINK=3.*FRAME
const ART_COOLDOWN=6.
const SHIELD_MAX=24.
const SHIELD_SPAN=3.
# A distant practice post must not rotate a held blade at the release cut.
# Use the existing release aim radius from the first drawing onwards.
const WAVE_AIM=12.
const PARRY_WINDOW=.184
const ASSIST_WINDOW=.284
const EVADE_WINDOW=.166
const VORTEX_TIME=.824
const VORTEX_COOLDOWN=6.2
const EXHAUSTION=3.68
const ACTIONS=["swing","art","wave","thrust","execute"]
const TOWN_ROWS={"storyteller":0,"guest1":1,"guest2":2,"guest3":3}
const GOLD=Color("ffc858")
const AQUA=Color("7fc8bf")
var pos=Vector2.ZERO
var facing=Vector2.DOWN
var hp:float=100.
var duel=false
var enemy_hp:float=100.
var posture:float=100.
var busy=false
var hero:Fighter
var contour:AnimatedSprite3D
var shadow_caster:AnimatedSprite3D
var sight
var world
var camera:Camera3D
var fx
var models={}
var shades={}
var atlases={
	"gait_npc":preload("res://assets/actors/gait_npc.png"),
	"rest_npc":preload("res://assets/actors/rest_npc.png"),
	"townsfolk":preload("res://assets/actors/townsfolk.png")
}
var locals=[]
var flock=[]
var enemy:Fighter
var enemy_pos=Vector2.ZERO
var enemy_dir=Vector2.DOWN
var foe_move="idle"
var foe_time=0.
var foe_step=0
var foe_kind=0
var foe_guard=false
var foe_speed=0.
var next_cut=0
var foe_form=0
var retreat=false
var foe_hurt=0.
var fierce=false
var parries=0
var scars=0
var fight_time=0.
var grade=""
var victory=false
var cycle=0.
var acts=0.
var ground_y=0.
var step_beat=0.
var foot_clock=0.
var foot_id=-1
var gait=Motion.new()
var foe_gait=Motion.new()
var stations={}
var dummy_tilt=Vector2.ZERO
var dummy_rate=Vector2.ZERO
var walking=false
var speed=Vector2.ZERO
var state="idle"
var armed=false
var sit=false
var calm=0.
var swing=0
var chain=-1
var combo_age=10.
var struck=false
var whoosh_sent=false
var cut_frame=false
var rival_bind=Vector3.ZERO
var elapsed=0.
var hold=0.
var block_age=10.
var holding=false
var dash_rest=0.
var ghost_index=0
var rival_ghost=0
var finish_age=0.
var match_age=0.
var invulnerable=0.
var stun_left=0.
var arc_height=0.
var air=preload("res://code/air_forms.gd").new()
var ride_dir=Vector2.RIGHT
var ride_turn=0.
var ride_wind=0.
var ride_surge=0.
var ride_only=false
var ride_requested=false
var ride_height=0.
var sprint_time=0.
var lock=0.
var pause_hit=0.
var hero_hurt=0.
var dummy_hit=0.
var hero_lean=0.
var intent=Intent.new()
var waves=Waves.new()
var flight=Flight.new()
var swords:Swords
var swords_requested=false
var wenyan=false
var qi=100.
var qi_wait=0.
var assist=false
var art_step=-1
var art_cool=0.
var shield=0.
var shield_time=0.
var shield_flash=0.
var _draw_limit=1
var charge_limit:int:
	get:
		# Lock at the start of this draw, independently of hit absorption.
		if state in ["prime","charge","wave"]:return _draw_limit
		return 3 if shield>0. else 1
var charge=0
var notes=0
var charge_echo=0
var wave_cuts=0
var follow_through=-1. # Visual only. A new input may interrupt every recovery cel.
var charge_flash=0.
var guard_jolt=0.
var catch_time=1.
var parry_lock=0.
var dash_origin=Vector2.ZERO
var follow_window=0.
var perfect=false
var dodge_count=0
var execute_count=0
var vortex=0.
var cooldown=0.
var slow=0.
var slow_rate=1.
var focus=0.
var glyph=""
var glyph_age=9.
var glyph_point=Vector3.ZERO
var momentum=Vector2.ZERO
var foe_momentum=Vector2.ZERO
var foe_impact=0.
var plant_shadows={}
var pathing=0.
var actor_rng=RandomNumberGenerator.new()
var story_time=4.78
var story_clapped=false
var enabled=true
var prefs

func setup(land,spawn:Vector2,cam:Camera3D,echo_bank:Array=[],sheets=null):
	world=land
	camera=cam
	actor_rng.seed=5459
	fx=FX.new()
	fx.name="Brushwork"
	add_child(fx)
	fx.setup(world)
	fx.sheets=sheets
	armed=world.arena
	wenyan=world.map=="cliff"
	hero=_new_model("hero","",1.)
	# Depth relief is optical only. Keep the physical caster on the sole.
	shadow_caster=AnimatedSprite3D.new()
	shadow_caster.sprite_frames=hero.sprite_frames
	shadow_caster.material_override=hero.material_override
	shadow_caster.pixel_size=hero.pixel_size
	shadow_caster.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	shadow_caster.name="GroundedShadow"
	shadow_caster.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	add_child(shadow_caster)
	hero.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_sole_shadows(hero)
	contour=AnimatedSprite3D.new()
	contour.sprite_frames=hero.sprite_frames
	contour.name="BehindTheGate"
	contour.layers=2
	contour.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	contour.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	contour.pixel_size=hero.pixel_size
	var edge=ShaderMaterial.new()
	edge.shader=EDGE
	edge.set_shader_parameter("sprites",hero.atlas)
	edge.render_priority=12
	contour.material_override=edge
	add_child(contour)
	if RenderingServer.get_rendering_device()!=null and camera:
		sight=camera.get_node_or_null("OcclusionInk")
		if not sight:
			sight=Sight.new()
			sight.name="OcclusionInk"
			camera.add_child(sight)
			sight.setup(camera,hero,contour)
		else:
			sight.body=hero
			sight.fallback=contour
	for id in world.npcs:
		var place=world.npcs[id]
		var atlas="townsfolk" if id in TOWN_ROWS else id
		var size=1.
		match id:
			"temple_cat":size=.97
			"dummy":size=1.15
			"fisherman":size=1.01
			"grocer":size=1.04
			"storyteller":size=1.03
			"swordsman":size=1.05
		var body=_new_model(id,atlas,size)
		if id in CORE:
			_station(id,place,body)
		if id=="swordsman":
			enemy=body
			if wenyan:
				enemy.material_override.set_shader_parameter("rubbing_master",true)
			enemy_pos=place
			_sole_shadows(enemy)
		if id in ["tea_master","storyteller","fisherman","guest2","guest3"]:body.flip_h=true
		_place(body,_point(place))
		if id in TOWN_ROWS:body.frame=8*TOWN_ROWS[id]
	for b in world.flocks:
		var j=flock.size()
		var sparrow=_new_model("bird%d"%j,"sparrow",.77)
		sparrow.flip_h=j%2==0
		_place(sparrow,b+Y*.026)
		flock.append({"node":sparrow,"root":b+Y*.026,"timer":0.,"away":false,"drift":Vector3.ZERO,"phase":j*1.26})
	if "wanderers" in world:
		for route in world.wanderers:
			var idx=locals.size()
			var local=_new_model(route[0],"townsfolk",[.94,.91,.95,.92,.91,.90][idx%6])
			var period=maxf(.7,float(route[3]))
			local.frame=8*(5+idx%6)
			var way=route[2]-route[1]
			var side=Vector2.DOWN if absf(way.x)>absf(way.y) else Vector2.RIGHT
			locals.append({"node":local,"a":route[1],"b":route[2],"period":period,
				"phase":fmod(idx*5.717+.86,period*2.+4.),"row":5+idx%6,"t":0.,
				"width":route[4],"side":side,"offset":0.,"hand":0.,"p":route[1],"gait":Motion.new(),"settling":true})
			_place(local,_point(route[1]))
	warp(spawn)
	fx.prepare_echoes(hero,cam.get_parent(),echo_bank)
	if armed:sound.emit("draw",_point(pos),-6.)
	fx.begin(0.)
	_ambient(0.,false)
	fx.end()

func _exit_tree():
	# A cached district is entered again from its authored stations.
	for id in stations:
		var st=stations[id]
		world.npcs[id]=st.home
		world.marks[id].p=st.home
		if st.index<0:continue
		var v=world.actor_colliders[st.index]
		world.actor_colliders[st.index]=Vector3(st.home.x,st.home.y,v.z)

func _point(p,h=.043):
	return Vector3(p.x,world.floor_at(p)+h,p.y)
func _eye(p,h=.71):
	return Vector3(p.x,world.floor_at(p)+h,p.y)
func _new_model(id,atlas,size):
	var duelist=id in ["hero","swordsman"]
	var pic=Fighter.new() if duelist else Sprite3D.new()
	pic.name=id
	pic.pixel_size=(Fighter.METRES if duelist else PIXEL)*size
	pic.shaded=true
	pic.alpha_cut=SpriteBase3D.ALPHA_CUT_DISCARD
	pic.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
	pic.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
	pic.extra_cull_margin=.26
	var mat=ShaderMaterial.new()
	mat.shader=INK
	mat.set_shader_parameter("player",id=="hero")
	pic.material_override=mat
	add_child(pic)
	if duelist:pic.configure(id=="swordsman")
	else:_sheet(pic,atlas)
	models[id]=pic
	var shade=Sprite3D.new()
	shade.name="Foot_"+id
	shade.texture=SHADOW
	shade.pixel_size=.0092*size
	shade.scale=Vector3(.91,.51,1.)
	shade.rotation.x=-PI*.5
	shade.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	shade.modulate=Color(.075,.047,.03,.61)
	shade.render_priority=-4
	shade.layers=2
	if id in CORE or atlas=="townsfolk":
		shade.scale=Vector3(.84,.41,1.)
	if atlas=="sparrow":shade.pixel_size*=.41
	if atlas=="temple_cat":shade.scale.x=1.02
	add_child(shade)
	shades[pic]=shade
	return pic
func _sheet(pic,atlas):
	if not atlases.has(atlas):atlases[atlas]=load("res://assets/actors/"+atlas+".png")
	var img=atlases[atlas]
	if pic.texture==img:return
	pic.frame=0
	pic.texture=img
	pic.hframes=int(img.get_width()/64)
	pic.vframes=int(img.get_height()/64)
	pic.material_override.set_shader_parameter("sprites",img)
func _place(pic,base,jump=0.,lean=0.,walk=null,extra=Basis.IDENTITY):
	var axis=Basis(Vector3.RIGHT,deg_to_rad(-34.))*Basis(Vector3.BACK,lean)
	if walk:axis*=walk.basis()
	axis=extra*axis
	pic.transform=Transform3D(axis,base+Y*jump+axis.y*(pic.pixel_size*29.))
	if shades.has(pic):
		var shade=shades[pic]
		shade.position=base-Y*.011
		shade.modulate=Color(.075,.047,.03,clampf(.68-.64*jump,0.,.68))
func _flash(pic,amount,hue=Color("ffdd90")):
	pic.material_override.set_shader_parameter("flash",maxf(0.,amount))
	pic.material_override.set_shader_parameter("hit_hue",hue)
func _dir_index(v):
	if absf(v.x)>=absf(v.y):return 1 if v.x>=0. else 3
	return 0 if v.y>0. else 2
func _movement():
	return prefs.direction().normalized()
func _toward(a,b):
	var v=(b-a)
	return v.normalized() if v.length_squared()>.00001 else facing
func turn_toward(target:Vector2):
	facing=_toward(pos,target)
	_pose()

func equip(index:int):
	# This is paint only. In particular do not reset an active wave,
	# the three shoulder slots or the charge qualification.
	if air.mode!="" or air.recall>0. or air.lead_wave:
		air.pending_style=index
		return
	fx.style=index
	hero.equip(index)
	_bind_outline()
	for e in fx.echoes:
		if e.body==hero and e.node.material_override.get_shader_parameter("trail") not in [hero.TINGMING,hero.WIND,hero.CURRENTS,hero.BOARDING,hero.AIR]:
			e.node.material_override.set_shader_parameter("equipment",index)
	if fx.sheets:fx.sheets.brush.style=index

func _bind_outline():
	hero.bind_sword(contour.material_override)
	contour.material_override.set_shader_parameter("sprites",hero.atlas)
	if sight and sight.material and sight.body==hero:hero.bind_sword(sight.material)

func can_use_flight():
	# Both combat grounds have a dummy for out-of-duel targeting.
	return swords!=null and world.npcs.has("dummy")

func set_swords(on:bool,awaken=false):
	swords_requested=on
	if on==(swords!=null):return
	# A returning blade still owns its slot. Finish the stroke before
	# changing the rig, without dropping hostile waves or resetting a duel.
	if state in ["flight","wave","prime","charge","break"] or flight.coda:return
	for w in waves.active:
		if not w.hostile:return
	if on:
		swords=Swords.new()
		swords.name="ThreeSwords"
		hero.add_child(swords)
		swords.reset(self,awaken)
	else:
		if flight.hover:flight.ground(self)
		flight.reset()
		follow_through=-1.
		air.reset()
		swords.free()
		swords=null

func reenter(location:Vector2):
	# Cached districts share immutable cel resources.
	# Clear the previous session's transient combat and interaction state.
	if sight:
		sight.body=hero
		sight.fallback=contour
	duel=false
	lesson=null
	story_match=false
	armed=world.arena
	calm=0.
	hero_hurt=0.
	dummy_rate=Vector2.ZERO
	dummy_tilt=Vector2.ZERO
	dummy_hit=0.
	facing=Vector2.DOWN
	if enemy:
		enemy_pos=world.npcs.swordsman
		enemy_dir=Vector2.DOWN
		foe_guard=false
		foe_hurt=0.
		_set_foe("idle")
	heal()
	warp(location)

func warp(to:Vector2):
	pos=to
	ground_y=world.floor_at(to)
	state="idle"
	cut_frame=false
	struck=false
	rival_bind=Vector3.ZERO
	guard_jolt=0.
	sit=false
	walking=false
	speed=Vector2.ZERO
	busy=false
	elapsed=0.
	arc_height=0.
	pause_hit=0.
	stun_left=0.
	invulnerable=0.
	press_reset()
	waves.reset()
	if swords:swords.reset(self)
	vortex=0.
	cooldown=0.
	focus=0.
	glyph_age=9.
	slow=0.
	momentum=Vector2.ZERO
	foe_momentum=Vector2.ZERO
	foe_impact=0.
	gait.clear(_dir_index(facing))
	foe_gait.clear(_dir_index(enemy_dir))
	step_beat=gait.beat
	if fx:fx.wipe()
	_pose()
func heal():
	hp=100.
	qi=100.
	qi_wait=0.

func press_reset():
	air.reset()
	_land()
	sprint_time=0.
	follow_through=-1.
	flight.reset()
	hold=0.
	holding=false
	intent.reset()
	charge=0
	charge_echo=0
	wave_cuts=0
	charge_flash=0.
	_draw_limit=1
	art_step=-1
	art_cool=0.
	shield=0.
	shield_time=0.
	shield_flash=0.
	dash_rest=0.
	follow_window=0.
	combo_age=10.
	chain=-1
	block_age=10.
	guard_jolt=0.
	parry_lock=0.
	hero_lean=0.

# Give way without adding a moving wall to the player's route. Each local
# chooses a side once, follows the bend and waits in a particularly tight lane.
func _passerby(local,delta):
	var u=fmod(local.t+local.phase,local.period*2.+4.)
	var reverse=u>=local.period+2.
	var q=u-local.period-2. if reverse else u
	var start=local.b if reverse else local.a
	var end=local.a if reverse else local.b
	var r=clampf(q/local.period,0.,1.)
	var edge=minf(.175,.29/local.period)
	var eased=(r-edge*.5)/(1.-edge)
	if r<edge:eased=r*r/(2.*edge*(1.-edge))
	if r>1.-edge:eased=1.-pow(1.-r,2.)/(2.*edge*(1.-edge))
	var center=start.lerp(end,eased)
	var side=local.side
	var forward=Vector2(side.y,side.x)*(1. if (end-start).dot(Vector2(side.y,side.x))>0. else -1.)
	var across=(pos-center).dot(side)
	var ahead=(pos-center).dot(forward)
	var room=1.748 if side.y>.5 else 1.053
	var closing=clampf(-speed.dot(forward)*signf(ahead)*.25,0.,1.09)
	var bend=(1.-smoothstep(.63,2.12+closing,absf(ahead)))
	var target=0.
	var width=local.width
	if bend<.001 or absf(across)>room+.29:
		local.hand=0.
	else:
		if local.hand==0.:
			local.hand=-1. if across>.01 else 1.
			if absf(across)<.196 and absf(width.x+width.y)>.354:
				local.hand=signf(width.x+width.y)
		# A player may turn around and approach from the other side.
		if (across-local.offset)*local.hand>.385 and absf(ahead)>.665:
			local.hand*=-1.
		target=local.hand*maxf(.0,room+across*local.hand)
		target=clampf(target,width.x,width.y)*bend
	var rate=2.741 if absf(target)>absf(local.offset) else 1.471
	var before=local.offset
	local.offset=move_toward(before,target,delta*rate)
	var p=center+side*local.offset
	var pinched=absf(across-local.offset)<.573 and absf(ahead)<1.08 and ahead>0.
	if not pinched:local.t+=delta
	var motion=local.gait
	var displacement=p-local.p
	if local.settling:
		displacement=Vector2.ZERO
		motion.clear(_dir_index(forward))
		local.settling=false
	local.p=p
	if displacement.length()>.0001:
		motion.request(displacement.normalized())
	elif q>local.period+1.75:
		motion.request(-forward)
	motion.advance(delta,displacement,local.node.pixel_size*14.,true,1.38)
	motion.pivot(delta)
	_pedestrian(local.node,p,local.row-5,motion)

func _pedestrian(body,p,role,motion):
	var row=role*4+motion.face
	var moving=motion.traveling
	_sheet(body,"gait_npc" if moving else "rest_npc")
	body.flip_h=false
	body.frame=row*8+motion.column(8) if moving else row*2+int(cycle*1.19+role*.355)%2
	_place(body,_point(p),0.,motion.tilt,motion,_breath(role) if not moving else Basis.IDENTITY)

func _breath(phase):
	var rise=.0068*sin(cycle*2.74+float(phase)*1.71)
	return Basis.from_scale(Vector3(1.-rise*.27,1.+rise,1.+rise))

# A shopkeeper can step half a pace when working, never pushing the player
# or disappearing behind a counter. A conversation freezes the current mark.
func _station(id,home,body):
	var offsets={"tea_master":Vector2(-.58,.028),"grocer":Vector2(.433,.043),"taoist":Vector2(.638,.04),"fisherman":Vector2(.501,.0)}
	var end=home+offsets[id]
	var collider=-1
	for i in world.actor_colliders.size():
		var v=world.actor_colliders[i]
		if Vector2(v.x,v.y).distance_to(home)<.002:collider=i
	var route=end-home
	for i in 12:
		var probe=home+(i+1.)/12.*(end-home)
		if not world.permitted(probe,.204,false) or absf(world.floor_at(probe)-world.floor_at(home))>.05:
			route=home.distance_to(probe)*(end-home).normalized()-(end-home).normalized()*(end-home).length()/12.
			break
	stations[id]={"home":home,"path":route,"index":collider,"motion":Motion.new(),"clock":0.,"wait":4.6+float(CORE[id])*1.97,"node":body}

func _work(id,body,p,dt,active):
	var st=stations[id]
	var walk=st.motion
	var was=st.clock
	var d=pos.distance_to(p)
	if st.wait>0.:
		if active and d>2.89:st.wait=maxf(0.,st.wait-dt)
		return false
	if d>2.53 and active and not duel:
		st.clock+=dt
	var t=st.clock
	var ratio=smoothstep(0.,.914,t)-smoothstep(2.047,3.013,t)
	var point=st.home+st.path*ratio
	if point.distance_to(pos)<.61:
		st.clock=was
		point=p
	if t>3.17 and d>2.53:
		st.wait=actor_rng.randf_range(12.76,25.722)
		st.clock=0.
		point=st.home
	var travel=point-p
	world.npcs[id]=point
	world.marks[id].p=point
	if st.index>=0:
		var r=world.actor_colliders[st.index].z
		world.actor_colliders[st.index]=Vector3(point.x,point.y,r)
	if st.clock<=0. or st.path.length()<.104:return false
	walk.advance(dt,travel,body.pixel_size*14.,true,.95)
	if travel.length()>.0001:walk.request(travel.normalized())
	elif d<2.5:walk.request(pos-point)
	elif t>3.:walk.request(Vector2.DOWN)
	walk.pivot(dt)
	_pedestrian(body,point,CORE[id],walk)
	return true

func _post(body,point,dt):
	# Actual two-axis torque at the buried foot. Integrate in small steps so
	# a frame hitch or a hit-stop cannot reverse the apparent blow.
	var left=dt
	while left>.000001:
		var h=minf(1./180.,left)
		dummy_rate-=h*(dummy_tilt*244.+dummy_rate*10.27)
		dummy_tilt=(dummy_tilt+h*dummy_rate).limit_length(.248)
		left-=h
	var offset=Basis(Vector3.FORWARD,dummy_tilt.x)*Basis(Vector3.RIGHT,dummy_tilt.y)
	_place(body,point,0.,0.,null,offset)
	body.frame=1 if dummy_hit>.177 else 0
	_flash(body,dummy_hit*1.46)

func _ambient(delta,active):
	for key in world.npcs:
		var body=models[key]
		var p=world.npcs[key]
		var point=_point(p)
		if key in stations:
			if _work(key,body,p,delta,active):
				if key=="fisherman":fx.pole(_point(world.npcs[key]))
				continue
			_sheet(body,key)
			body.flip_h=key in ["tea_master","fisherman"]
			_place(body,_point(world.npcs[key]),0.,0.,null,_breath(CORE[key]))
		match key:
			"swordsman":continue
			"dummy":
				_post(body,point,0. if pause_hit>0. or not active else delta)
			"temple_cat":
				var loop=fmod(cycle,5.86)
				var idle=[0,1,2,3,1,0][int(floor(cycle*3.42))%6]
				body.frame=int(clampf((loop-5.25)*6.55,0.,3.))+4 if loop>5.25 else idle
			"storyteller":
				if active:
					story_time-=delta
					if story_time<0.0:
						story_time=actor_rng.randf_range(8.9,13.85)
						story_clapped=false
					if story_time<.16 and not story_clapped:
						story_clapped=true
						sound.emit("clap",point,-9.)
				body.frame=clampi(int((.765-story_time)*10.),0,7)
			"guest1","guest2","guest3":
				var row=TOWN_ROWS[key]
				var t=fmod(cycle+row*2.51,7.3-row*.35)
				body.frame=row*8+clampi(int(t*4.42),0,7) if t<1.81 else row*8
				if t>=1.81:body.frame+=int(sin(cycle*2.0+row)>.38)
			"fisherman":
				fx.pole(point)
				body.frame=int(cycle*1.84)%8
			_:
				var t=fmod(cycle*2.09+point.x*1.14+25.,12.)
				body.frame=clampi(int(t),0,7)
	for local in locals:
		_passerby(local,delta)
	var sky=camera.get_parent() if camera else null
	var wind=sky.wind_velocity if sky and "wind_velocity" in sky else Vector2.ZERO
	for bird in flock:
		if fx.sparrow(bird,shades[bird.node],pos,delta,active,wind):
			sound.emit("wing",bird.root,-14.)

func _sole_shadows(body):
	var spots=[]
	for j in 2:
		var trace=shades[body].duplicate()
		trace.name="Contact_%s%d"%[body.name,j]
		trace.scale=Vector3(.368,.235,1.)
		trace.render_priority=-3
		add_child(trace)
		spots.append(trace)
	plant_shadows[body]=spots

func _contact(body,origin,jump):
	# The footprint is read from the cel, never fed back into its geometry.
	var traces=plant_shadows[body]
	for j in 2:
		var trace=traces[j]
		var shoe:Vector2=body.feet[j]
		var lift=jump-shoe.y*body.pixel_size
		trace.visible=lift<.151 and not (sit and body==hero)
		if not trace.visible:continue
		var toe=origin+Vector2((shoe.x+.5)*(-1. if body.flip_h else 1.)*body.pixel_size,0.)
		trace.position=_point(toe,.043)
		trace.modulate=Color(.054,.029,.017,.68*(1.-smoothstep(.012,.163,lift)))
	var shade=shades[body]
	shade.modulate.a=clampf(.49-.77*jump,.08,.49)

func _match(src:AnimatedSprite3D,dst:AnimatedSprite3D):
	if dst.animation!=src.animation:dst.animation=src.animation
	if dst.frame!=src.frame:dst.frame=src.frame
	if dst.flip_h!=src.flip_h:dst.flip_h=src.flip_h
	dst.transform=src.transform

func _project_hero():
	_match(hero,shadow_caster)
	if not camera or sit:return
	var offset=.265
	if world.map=="town" and pos.y>10.2:
		offset*=1.-smoothstep(10.2,10.78,pos.y)
	if offset<=0.:return
	var to_eye=camera.global_position-hero.global_position
	var fraction=offset/maxf(8.,to_eye.length())
	var xf=hero.global_transform
	xf.origin+=to_eye*fraction
	xf.basis=xf.basis.scaled(Vector3.ONE*(1.-fraction))
	hero.global_transform=xf

func _crossing(body):
	var reference=shadow_caster if body==hero else body
	return body.steel_point(false,reference).lerp(body.steel_point(true,reference),.38)

func _pose(_dt=0.):
	if not hero:return
	var previous=hero.atlas
	hero.hero_pose(self)
	if hero.atlas!=previous:_bind_outline()
	var base=Vector3(pos.x,ground_y+.047,pos.y)
	if sit:base+=Vector3(.066,.106,.379)
	_place(hero,base,arc_height)
	_contact(hero,pos,arc_height)
	_project_hero()
	_match(hero,contour)
	_flash(hero,hero_hurt,Color("ffd3aa"))
	if enemy:
		enemy.rival_pose(self)
		_place(enemy,_point(enemy_pos))
		_contact(enemy,enemy_pos,0.)
		var read=smoothstep(0.,_windup(),foe_time) if foe_move=="tell" else 0.
		var warn=_signal_color() if foe_move=="tell" else Color("fff7c5")
		_flash(enemy,foe_hurt+read*(.13 if foe_kind==0 else .34),warn)

func _travel(motion):
	if motion.length_squared()<.00000001:return 0.
	var next=world.slide(pos,motion)
	if enemy:
		var d=next.distance_to(enemy_pos)
		if d<.61:
			var n=(next-enemy_pos).normalized()
			if n==Vector2.ZERO:n=(pos-enemy_pos).normalized()
			next=world.slide(pos,enemy_pos+.61*n-pos)
	var length=pos.distance_to(next)
	pos=next
	return length

func _impulse(point,axis,kind,power):
	fx.gust(point,axis,kind,power,state=="swing" and point.distance_squared_to(_point(pos))<.01)
	if fx.sky and fx.sky.wind:
		var origin=Vector2(point.x,point.z)
		var cone=kind=="sword"
		var radius=(2.579 if cone else 1.977 if kind=="landing" else 1.391 if kind=="lift" else .711)*sqrt(power)
		fx.sky.wind.pulse(origin,axis,radius,power*(5.31 if cone else 4.12),cone)

func _splash(q,dir,force):
	var site=Vector3(q.x,world.RIVER+.031,q.y)
	if fx.sky:
		site.y+=fx.sky.mooring.level(q)
		fx.sky.ripple(q,force,dir)
		if force>.62:fx.sky.ripple(q+dir*.155,force*.442,dir*.632)
	site.y=maxf(site.y,fx._floor(site)+.012)
	if fx.sheets:
		fx.sheets.play("splash",site,Vector2.RIGHT,.82*force,0.,false,.86)
		fx.sheets.play("ripples",site,Vector2.RIGHT,1.21*force,0.,false,.79)
	fx.burst(site,"splash",clampi(int(17*force),7,23),-dir,force*1.091)
	fx.pulse(site,.813*force,Color("dcfff7"),.541)
	for s in [-1.,1.]:
		var v=dir.orthogonal()*s*.129+dir*.062
		var q2=site+Vector3(v.x,0.,v.y)
		q2.y=fx._floor(q2)+.021
		fx.pulse(q2,.478*force,Color("c2f6ef"),.379)

func _wake(from,dir,force):
	if world.map!="town":return
	# Follow the tip across the actual canal or the lower water steps.
	for angle in [0.,.336,-.336,.621,-.621]:
		var axis=dir.rotated(angle)
		for r in [1.24,1.668,1.886,.824]:
			var q=from+axis*r
			var ford=q.y>11.483 and (q.y>12.585 or absf(q.x-.25)>1.567)
			var canal=q.x>world.CANAL_L+.11 and q.x<world.CANAL_R-.11 and absf(q.y)>1.53
			if (ford or canal) and not (q.x>12.91 and q.x<17. and q.y<13.98):
				_splash(q,axis,force)
				return

func _foot(landed=false):
	var surface=world.ground(pos)
	var feet=pos
	foot_id=gait.foot
	var dir=facing if landed else gait.drift
	if not landed:
		# Strike from the leading shoe on flat ground. On stairs limit the
		# position to the same tread, not the next riser behind the ankle.
		var offset=dir*.115+dir.orthogonal()*(.064 if gait.foot else -.064)
		var probe=pos+offset
		if world.ground(probe)==surface and absf(world.floor_at(probe)-world.floor_at(pos))<.044:
			feet=probe
		# The lower tread is shorter than one full stride. A descending
		# leading toe can already be wet with the heel on the step above it.
		if world.map=="town" and surface=="stone" and dir.y>.1 and pos.y>12.44:
			var toe=pos+(dir*.234+dir.orthogonal()*(.071 if gait.foot else -.071))*gait.span
			if world.ground(toe)=="water":
				feet=toe
				surface="water"
	var p=_point(feet,.068)
	if landed:_impulse(p,dir,"landing",1.16)
	elif soaring() and gait.foot==0 and surface!="water":_impulse(p,dir,"lift",.72)
	if surface=="water":
		p.y=maxf(world.RIVER+.031,p.y)
		_splash(feet,dir,1.194 if landed else .875)
	elif landed:
		fx.burst(p,"dust",13,dir)
		if world.map!="room" and fx.wet<.6:fx.pulse(p,.54,Color("bc965b"),.25)
		sound.emit("land",p,-10.5)
	else:
		fx.burst(p,surface,3 if surface=="grass" else 4 if fx.wet>.61 else 2,dir,.615)
	sound.emit(surface,p,-9. if landed else -14.)


func ending():
	return duel and foe_move in ["defeat","win"]

func can_slip():
	return (state=="dash" or flight.move=="pass") and elapsed<=EVADE_WINDOW and invulnerable>0. and not perfect

func can_execute():
	return duel and foe_move=="broken" and pos.distance_squared_to(enemy_pos)<=2.24*2.24

func _step_length():
	if state in ["prime","charge"]:return Motion.CHARGE_SPEED/3.
	if holding:return (Motion.GUARD_SPEED if duel else 1.54)/3.
	if duel:return Motion.DUEL_SPEED*4./13.
	if sprint_time>=1.2:return 2.10
	return Motion.RUN if speed.length()>4. else Motion.JOG

func single_note():
	return not air.shielded_draw if air.mode=="summon" else charge_limit==1

func _charge_value():
	if state in ["prime","charge"]:
		if charge>=charge_limit:return float(charge_limit)
		var i=mini(charge,2)
		var low=0. if i==0 else EDGES[i-1]
		return i+clampf((elapsed-low)/(EDGES[i]-low),0.,1.)
	if state=="wave":return charge_echo*(1.-smoothstep(.16,.41,elapsed))
	return 0.

func _glyph(text,at):
	glyph=text
	glyph_age=0.
	glyph_point=at

func sword_ui():
	var docked=0
	if swords:
		for i in 3:
			if not swords.blades[swords.order[i]].flight:docked|=1<<i
	return {"shield":shield,"shield_time":shield_time,"charge_limit":charge_limit,
		"docked":docked,"flight":can_use_flight(),
		"force":flight.force,"flight_move":flight.move,"heart":flight.heart,
		"flight_cd":0. if flight.heart>0. else flight.cooldown,
		"suspended":swords.docked() if swords else -1,
		"qi":qi,"charge_value":charge_echo if state=="wave" else _charge_value(),
		"art_cool":art_cool,"art_step":art_step if state=="art" else -1,"chain":chain if state=="swing" else -1,
		"glyph":glyph,"glyph_age":glyph_age,"event_at":camera.unproject_position(glyph_point)}

func battle_ui():
	var data=sword_ui()
	if lesson:data.lesson=lesson.ui(self)
	data.merge({"finish_age":finish_age if ending() else -1.,"victory":victory,"seconds":match_age,"parries":parries,"dodges":dodge_count,
		"cool":cooldown,"cool_fraction":cooldown/VORTEX_COOLDOWN,
		"vortex":vortex,"broken":foe_move=="broken" and state!="execute","can_finish":can_execute(),
		"warning":foe_kind if foe_move=="tell" else -1,"windup":foe_time/_windup(),
		"foe_at":camera.unproject_position(_eye(enemy_pos,1.73))})
	return data

func command(action:String,source=1):
	if action=="stand":
		sit=false
		_pose()
		return
	if action=="sit":
		sit=true
		speed=Vector2.ZERO
		walking=false
		busy=false
		state="idle"
		arc_height=0.
		armed=false
		press_reset()
		_pose()
		return
	if action=="release":
		if air.mode=="mantle":air.mode=""
		if air.mode in ["summon","ward"]:air.cancel(self)
		intent.reset()
		holding=false
		hold=0.
		charge=0
		charge_flash=0.
		if state in ["prime","guard","charge","art"]:
			state="idle"
			art_step=-1
			busy=false
		return
	if sit or ending():return
	if action=="flight_up":
		flight.lift_button(self)
		return
	if action in ["flight","ultimate"]:
		if not can_use_flight() or flight.move=="fall":return
		if action=="flight" and flight.heart<=0. and flight.cooldown>0. and flight.move!="gather":return
	if action in ["attack_up","guard_up"]:
		if intent.lift("attack" if action=="attack_up" else "guard",source):
			if state in ["prime","charge"]:
				if air.mode=="summon":air.release(self)
				elif state=="prime" and flight.heart>0.:flight.request(self,"attack")
				elif charge==0:_light()
				else:_discharge()
		return
	if lesson and not lesson.allows(action):return
	if action=="art" and (art_cool>0. or state=="art"):return
	if action=="taiji" and (not duel or cooldown>0.):return
	if action=="dash" and duel and qi<12.:
		_glyph("气短",_eye(pos))
		return
	intent.press(action,source)
	if air.mode=="cut":
		intent.lifetime=maxf(intent.lifetime,air.CATCH[air.school]+.19-elapsed)
		return
	if air.lead_wave:
		intent.lifetime=maxf(intent.lifetime,1.42)
	if state=="flight":
		# A fresh tap always gets one link. Releasing a hold never
		# manufactures another tap, including across a hit stop.
		intent.lifetime=maxf(intent.lifetime,flight.BEAT[flight.move][1]-elapsed+.061)
		return
	if state=="swing" and action in ["attack","guard","parry","dash","execute","art","flight","ultimate"]:
		intent.lifetime=maxf(intent.lifetime,RECOVERY-elapsed+.025)
	if state=="art" and action=="attack":
		intent.lifetime=maxf(intent.lifetime,ART_LINK*(3-art_step)-elapsed+.055)
	if state=="wave":
		# Keep the next draw latched across all outstanding cuts, even
		# when the other attack button is pressed immediately on release.
		var end=maxf(LINK[5],last_cut()) if action=="attack" else last_cut()
		intent.lifetime=maxf(intent.lifetime,end-elapsed+.101)
	if state=="dash" and intent.pending=="attack":intent.lifetime=.37
	_consume()

func _draw_sword():
	if armed:return
	armed=true
	var center=_eye(pos,.84)+X*(.24 if facing.x>=0. else -.24)
	sound.emit("draw",center,-6.)
	fx.star(center,.64,.23,Color("fff2cb"))

func _consume():
	var key=intent.pending
	if key=="" or sit or ending() or stun_left>0. or state=="execute":return
	if state in ["flight","break"] or air.gate(self):return
	if state=="dash" and elapsed<(.202 if key=="attack" else .239):return
	if state=="taiji" and elapsed<.195:return
	if state=="art":
		# E and Shift are immediate cancels, including during the final
		# wind-up. A held attack waits for the actual third contact.
		if key=="attack" and (art_step!=2 or not struck or elapsed+.000001<ART_LINK):return
	elif state in ACTIONS:
		var gate=LINK[swing] if key=="attack" or state=="swing" else HIT[swing]+.043
		if elapsed+.000001<gate:return
		if state=="wave" and waves.awaiting_cut():return
	if key=="dash" and dash_rest>0.:return
	if key in ["guard","parry"] and holding and block_age<=parry_window():
		# Repeated down/up events must not erase an active parry window.
		intent.clear()
		return
	if key=="attack" and state in ["prime","charge"]:return
	if key=="flight" and flight.heart<=0. and flight.cooldown>0.:
		intent.clear()
		return
	if key=="ultimate" and flight.heart<=0. and not flight.can_open():
		intent.clear()
		_glyph("剑势不足",_eye(pos))
		return
	intent.clear()
	if key=="execute" and not can_execute():return
	if air.take(self,key):return
	if air.controls(self):
		air.cancel(self)
		# The destination cel owns the steel as soon as it shows the hand.
		air.recall=0.
	_land()
	sprint_time=0.
	if key!="attack":intent.primary=0
	if key not in ["ultimate","flight"]:intent.flight=false
	if key not in ["attack","ultimate","flight"] and flight.hover:flight.ground(self)
	art_step=-1
	calm=0.
	if state=="dash":
		arc_height=0.
		_foot(true)
		follow_window=.428
	match key:
		"flight","ultimate":
			flight.request(self,key)
		"guard","parry":
			_block(true)
		"execute":
			if can_execute():_execute()
		"dash":
			_dash()
		"taiji":
			_taiji()
		"art":_start_art()
		"attack":
			_draw_sword()
			if follow_window>0.:
				_light()
			elif intent.primary:
				var held_from_cut=state=="wave" and swords and charge_echo==3
				holding=false
				hold=0.
				_draw_limit=3 if shield>0. else 1
				if swords:swords.prepare(_draw_limit)
				state="prime"
				busy=true
				# A held follow-up can preload the draw during the long
				# turn, but must still cross its first edge after this cut.
				elapsed=minf(intent.age,.349 if held_from_cut else .15)
				notes=0
				charge=0
				charge_flash=0.
				_aim(WAVE_AIM,true)
			elif flight.heart>0.:flight.request(self,"attack")
			else:_light()

func _aim(reach,forced=false):
	var input=_movement()
	if input!=Vector2.ZERO:facing=input
	var target=enemy_pos if duel else world.npcs.get("dummy",pos)
	var d=pos.distance_to(target)
	if d<=.001 or d>reach:return
	var to=_toward(pos,target)
	if not duel and input!=Vector2.ZERO and input.dot(to)<-.32:return
	if forced or input==Vector2.ZERO or facing.dot(to)<-.3:
		facing=to
	else:facing=facing.lerp(to,.80).normalized()

func _block(fresh):
	_draw_sword()
	if duel:facing=_toward(pos,enemy_pos)
	state="guard"
	charge=0
	charge_flash=0.
	block_age=0. if fresh and parry_lock<=0. else 10.
	if block_age<1.:parry_lock=parry_window()+.079
	hold=parry_window()+.037 if fresh else 0.
	holding=true
	busy=false
	arc_height=0.
	elapsed=0.
	calm=0.
	follow_window=0.

func _execute():
	if can_execute():
		_begin_form("execute",6)
		focus=.04
		execute_count+=1
		invulnerable=.76
		_glyph("处决",_eye(enemy_pos))
		sound.emit("draw",_point(pos),-5.)

func _light():
	if follow_window>0.:
		_begin_form("thrust",4)
		_glyph("流云贯日",_eye(pos))
	else:
		chain=(chain+1)%4 if combo_age<.82 else 0
		_begin_form("swing",chain)

func _start_art():
	art_cool=ART_COOLDOWN
	_begin_art(0)
	_glyph("退亦有方",_eye(pos))

func _begin_art(index:int):
	art_step=index
	_begin_form("art",ART_FORMS[index])

func _grant_shield():
	shield=SHIELD_MAX
	shield_time=SHIELD_SPAN
	shield_flash=1.
	var p=_eye(pos)
	_glyph("真气盾",p)
	fx.shimmer(p,AQUA,1.38)
	fx.pulse(_point(pos),1.16,GOLD,.32)
	sound.emit("spark",p,-8.)
	if lesson and air.mode=="mantle":lesson.contact(self,"mounted_ward")

func _begin_form(act,kind):
	_aim(WAVE_AIM if act=="wave" else 5.3 if act=="thrust" else 3.24,act!="swing")
	if air.mode not in ["edict","mantle"]:_draw_sword()
	holding=false
	hold=0.
	state=act
	swing=kind
	struck=false
	whoosh_sent=false
	busy=true
	elapsed=0.
	if air.mode!="mantle":arc_height=0.
	speed*=.16
	calm=0.
	follow_window=0.
	charge=0
	combo_age=0.
	if act!="swing":chain=-1

func _discharge():
	charge_echo=mini(charge,charge_limit)
	wave_cuts=0
	intent.primary=0
	_begin_form("wave",5)

func release_beats():
	return Waves.MOUNTAIN_BEATS if swords else Waves.BEATS

func last_cut():
	return HIT[5]+release_beats()[maxi(0,charge_echo-1)]

func _dash():
	var input=_movement()
	if input!=Vector2.ZERO:facing=input
	elif duel:facing=_toward(enemy_pos,pos)
	elif world.npcs.has("dummy") and pos.distance_to(world.npcs.dummy)<2.6:facing=_toward(world.npcs.dummy,pos)
	if duel:
		qi=maxf(0.,qi-12.)
		qi_wait=.616
	state="dash"
	struck=false
	elapsed=0.
	dash_origin=pos
	gait.face_dash(_dir_index(facing))
	walking=false
	speed=Vector2.ZERO
	ghost_index=0
	invulnerable=.251
	dash_rest=.474
	holding=false
	hold=0.
	charge=0
	charge_flash=0.
	chain=-1
	perfect=false
	calm=0.
	busy=true
	sound.emit("dash",_point(pos),-7.8)
	
	_impulse(_point(pos),facing,"lift",.86)
	if world.ground(pos)=="water":_splash(pos,-facing,.51)

func _taiji():
	if not duel or cooldown>0.:return
	_draw_sword()
	state="taiji"
	holding=false
	hold=0.
	busy=true
	elapsed=0.
	facing=_toward(pos,enemy_pos)
	vortex=VORTEX_TIME
	cooldown=VORTEX_COOLDOWN
	follow_window=0.
	charge=0
	speed*=.28
	sound.emit("taiji",_point(pos),-6.)
	fx.burst(_point(pos),"leaf",9,facing,1.14)
	_impulse(_point(pos),facing,"landing",1.74)
	if pos.distance_to(enemy_pos)<2.35 and foe_move!="broken":
		if foe_move=="tell" and foe_kind==0:
			_set_foe("stopped")
			foe_guard=false
			_damage_foe(3.,16.)
		if foe_move!="tell" or foe_kind==0:
			foe_momentum=facing*9.08
			fx.burst(_eye(enemy_pos),"ink",7,facing)
			tremor.emit(.044)

func riding():
	return ride_requested or ride_height>0.

func toggle_ride():
	if lesson and not lesson.allows("ride"):return
	if air.mode in ["edict","rush","slip","mantle"] or air.lead_wave or air.return_lock>0.:
		air.queued_space=not air.queued_space
		return
	if sit or busy or state!="idle" or flight.heart>0. or flight.coda or not swords:return
	if not riding():
		armed=false
		ride_dir=facing
		ride_wind=0.
		ride_turn=0.
	ride_requested=not ride_requested
	sprint_time=0.
	follow_through=-1.
	gait.clear(_dir_index(facing))
	if ride_requested:sound.emit("draw",_point(pos),-9.)

func _land():
	if not riding():return
	ride_requested=false
	ride_height=0.
	arc_height=0.

func soaring():
	return sprint_time>=1.2 and walking and state=="idle" and gait.phase==""

func _free_move(dt):
	var input=_movement()
	var charging=state in ["prime","charge"]
	var sprint=not duel and not world.arena and prefs.down("dash") and not riding()
	var target_speed=Motion.SPRINT_SPEED if sprint else Motion.JOG_SPEED
	if not sprint or state!="idle" or input.dot(speed)<4. or not gait.traveling:
		sprint_time=0.
	elif world.map!="room":
		sprint_time+=dt
		if sprint_time>=1.2:
			target_speed=Motion.SOAR_SPEED
			armed=false
	if duel:target_speed=Motion.DUEL_SPEED
	if holding:target_speed=Motion.GUARD_SPEED if duel else 1.54
	if charging:target_speed=Motion.CHARGE_SPEED
	if riding():
		ride_height=move_toward(ride_height,1. if ride_requested else 0.,dt/(.296 if ride_requested else .333))
		arc_height=smoothstep(0.,1.,ride_height)*(1.15+.07*sin(cycle*4.7))
		if air.mode=="summon" and charge_limit>0:
			# Settle both the rider and the blade together. The free hand
			# rises through the three notes while the feet stay still.
			var press=smoothstep(.075,.24,elapsed)
			arc_height=lerpf(arc_height,1.07+.022*sin(cycle*4.7),press)
			arc_height-=.064*press*(1.-smoothstep(.24,.45,elapsed))
		if not charging and not holding:target_speed=Motion.RIDE_SPEED if ride_requested else Motion.JOG_SPEED
		if not riding():
			armed=false
			_foot(true)
	if state=="sheathe" and (elapsed>.25 or input!=Vector2.ZERO):
		armed=false
		state="idle"
	if holding or charging:
		if duel:facing=_toward(pos,enemy_pos)
		elif charging and input==Vector2.ZERO and world.npcs.has("dummy") and pos.distance_to(world.npcs.dummy)<=WAVE_AIM:
			facing=_toward(pos,world.npcs.dummy)
		elif input!=Vector2.ZERO:facing=input
	elif input!=Vector2.ZERO:facing=input
	var prev=pos
	var incoming=speed
	speed=gait.propel(dt,speed,input*target_speed,not duel and state=="idle" and not riding())
	if gait.brake_dust:
		if world.ground(pos)=="water":_splash(pos,gait.drift,.57)
		else:fx.burst(_point(pos),"dust",9,-gait.drift,.73)
		sound.emit("land",_point(pos),-15.)
	_travel((incoming+speed)*(.5*dt))
	gait.advance(dt,pos-prev,_step_length(),true,target_speed)
	step_beat=gait.beat
	walking=gait.traveling
	if riding() or flight.hover:return
	if gait.contact:_foot()
	if gait.stopped and state=="idle" and gait.phase not in ["brake","reverse"]:
		_impulse(_point(pos),gait.drift,"stop",.773)
		if world.ground(pos)!="water":fx.burst(_point(pos),"dust",4,gait.drift,.63)
	if armed and not duel and not world.arena and calm>4.3 and state=="idle" and not walking:
		state="sheathe"
		elapsed=0.
		sound.emit("sheathe",_point(pos),-6.)

func _tick_dash(dt):
	var u=clampf(elapsed/.286,0.,1.)
	var b=maxf(0.,(elapsed-dt)/.286)
	var dist=2.31*(pow(1.-b,1.68)-pow(1.-u,1.68))
	_travel(facing*dist)
	speed=Vector2.ZERO
	arc_height=.21*sin(u*PI) if gait.face%2 else .115*sin(u*PI)
	if air.mode=="slip":arc_height+=air.height+.42*sin(PI*u)
	if u>=1.:
		if air.mode=="slip":
			state="idle"
			air.mode=""
			elapsed=0.
			busy=false
			return
		arc_height=0.
		state="idle"
		elapsed=0.
		busy=false
		follow_window=.431
		_foot(true)

func _tick_form(dt):
	var gap=HIT[swing]
	var t=elapsed
	var dir=_movement()
	var duration=DURATION[swing]
	if state=="wave":duration=maxf(duration,last_cut()+.185)
	if air.mode=="mantle":
		var age=art_step*ART_LINK+t
		var settle_in=smoothstep(0.,.16,age)
		var load=sin(PI*smoothstep(0.,gap+.095,t))
		arc_height=lerpf(air.height,1.15+.07*sin(cycle*4.7),settle_in)-load*.07
	if air.mode=="edict":
		var settle=smoothstep(duration-.14,duration,t)
		arc_height=lerpf(1.07+.022*sin(cycle*4.7),1.15+.07*sin(cycle*4.7),settle)
	if t<gap*.45:
		if duel and pos.distance_to(enemy_pos)<3.41:
			facing=facing.slerp(_toward(pos,enemy_pos),1.-exp(-dt*18.))
		elif dir!=Vector2.ZERO and not duel:facing=dir
	var step_end=gap+.049
	var progress=smoothstep(.0,step_end,t)-smoothstep(.0,step_end,t-dt)
	var distance=STEP[swing]*progress
	if state=="art":
		# Lift the first cut before giving ground. The return and final
		# cut come forward in two steps, using the normal collision slide.
		if art_step==0:
			distance=-1.04*(smoothstep(gap,ART_LINK,t)-smoothstep(gap,ART_LINK,t-dt))
		else:distance=(.67 if art_step==1 else .56)*progress
	elif state=="wave" and swords and charge_echo==3:
		# The empty hand opens first; weight travels from heel to toe
		# on the last cut. The moving body never changes a wave in flight.
		var turn=last_cut()
		distance+=.43*(smoothstep(turn-.104,turn+.063,t)-smoothstep(turn-.104,turn+.063,t-dt))
	if duel:
		distance=minf(distance,maxf(0.,pos.distance_to(enemy_pos)-(.86 if swing==4 else .97)))
	elif world.npcs.has("dummy") and facing.dot(_toward(pos,world.npcs.dummy))>.85:
		distance=minf(distance,maxf(0.,pos.distance_to(world.npcs.dummy)-.94))
	_travel(facing*distance)
	if t>gap+.075 and dir!=Vector2.ZERO and state not in ["execute","art"] and not (state=="wave" and waves.awaiting_cut()):_travel(dir*dt*2.55)
	if state!="wave" and not whoosh_sent and t>=gap-.062:
		whoosh_sent=true
		sound.emit("swing%d"%[0,1,2,3,1,2,2][swing],_point(pos),-6.6)
	if not struck and t+.000001>=gap:
		struck=true
		cut_frame=true
		_cut()
		if ending():return
	if state=="execute":
		for i in [1,2]:
			var beat=gap+i*.081
			if t>=beat and t-dt<beat:_execution_hit(i)
		if ending():return
	if state=="art" and art_step<2 and t+.000001>=ART_LINK:
		var spill=maxf(0.,t-ART_LINK)
		_begin_art(art_step+1)
		elapsed=spill
		if spill>0.:_tick_form(spill)
		return
	if t+.000001>=duration:
		if air.mode in ["edict","mantle"]:
			air.mode=""
			follow_through=-1.
		elif state=="wave" and swords and charge_echo==3 and not ending():follow_through=0.
		art_step=-1
		state="idle"
		busy=false
		elapsed=0.

func _tick_hero(dt):
	cut_frame=false
	calm+=dt
	combo_age+=dt
	block_age+=dt
	elapsed+=dt
	dash_rest=maxf(0.,dash_rest-dt)
	follow_window=maxf(0.,follow_window-dt)
	invulnerable=maxf(0.,invulnerable-dt)
	stun_left=maxf(0.,stun_left-dt)
	hold=maxf(0.,hold-dt)
	parry_lock=maxf(0.,parry_lock-dt)
	charge_flash=maxf(0.,charge_flash-dt*4.29)
	catch_time+=dt
	if guard_jolt<=1. or catch_time>.119:guard_jolt*=exp(-dt*11.)
	vortex=maxf(0.,vortex-dt)
	cooldown=maxf(0.,cooldown-dt)
	if art_cool>0.:
		art_cool-=dt
		if art_cool<.000001:art_cool=0.
	shield_flash=maxf(0.,shield_flash-dt*4.61)
	if shield_time>0.:
		shield_time=maxf(0.,shield_time-dt)
		if shield_time<=.000001:
			shield_time=0.
			shield=0.
	qi_wait=maxf(0.,qi_wait-dt)
	if qi_wait<=0. and not holding:qi=minf(100.,qi+dt*(10. if busy else 16.))
	walking=false
	if sit:return
	if can_use_flight():
		flight.tick(self,dt)
		if ending() or state=="flight":return
	air.update(self,dt)
	if state=="break":
		air.tick_cut(self,dt)
		return
	if momentum.length_squared()>.001:
		var loss=exp(-dt*11.3)
		_travel(momentum*(1.-loss)/11.3)
		momentum*=loss
	if stun_left>0.:return
	if state=="hit":
		state="idle"
		busy=false
	_consume()
	if state=="dash":
		_tick_dash(dt)
		return
	if state in ACTIONS:
		_tick_form(dt)
		return
	if state=="taiji":
		if elapsed<.37:return
		busy=false
		state="idle"
	if state in ["prime","charge"]:
		if elapsed>=Intent.TAP:
			if flight.hover:flight.ground(self)
			state="charge"
		while charge<charge_limit and elapsed>=EDGES[charge]:
			charge+=1
			charge_flash=1.
		# Only the live draw can trigger a note. No delayed callbacks survive
		# a release, a cancelled action or a change of district.
		var single=single_note()
		if charge_limit>0 and notes<(1 if single else 2) and elapsed>=(EDGES[0] if single else NOTES[notes]):
			_blade_sound(fx.style,"note",notes,_eye(pos))
			notes+=1
	elif intent.secondary and not holding:_block(false)
	elif not intent.secondary and hold<=0. and holding:
		if air.mode=="ward":air.relax(self)
		holding=false
		state="idle"
		elapsed=0.
	_free_move(dt)


func _blade_sound(style,kind,ordinal,at,gain=-6.):
	sound.emit("pofeng/%d_%s%d"%[style,kind,ordinal],at,gain)

func _splinter(axis,index,wave=false,blade=null):
	if can_use_flight() and not wave and not duel:flight.gain(self)
	var anchor=world.npcs.dummy
	var wood=_eye(anchor,.71)+Vector3(dummy_tilt.x,0.,dummy_tilt.y)*.668
	var hit_axis=(axis+axis.orthogonal()*[.199,-.231,.077,-.15,.03][index]).normalized()
	dummy_rate=(dummy_rate+hit_axis*[3.331,4.044,4.42,5.13,4.856][index]).limit_length(5.167)
	dummy_hit=.28
	if blade and not blade.deflected:
		_blade_sound(blade.style,"wood",blade.ordinal,wood,-20. if blade.returning else -6.)
	else:sound.emit("wood",wood,-3.4)
	fx.burst(wood,"chips",7 if wave else 9+index*2,hit_axis,.81+.051*index)
	fx.contact(wood,axis,(.72 if index==0 else 1.) if wave else 1.21 if index==3 else .92)
	tremor.emit(.041+.009*index)
	var stop=.091 if index==3 else .036+index*.008
	if wave and swords and pos.distance_squared_to(anchor)>12.25:
		# A distant return should never hold the next drawing hand still.
		stop=.009 if index==0 else .016 if waves.awaiting_cut() else .031
	pause_hit=maxf(pause_hit,stop)

func _cut():
	var p=_point(pos)
	if state=="execute":
		_execution_hit(0)
		return
	_impulse(p,facing,"sword",1.18 if swing>=3 else .94+.122*swing)
	_wake(pos,facing,.989 if swing>=3 else .678+.126*swing)
	if state=="wave":
		waves.cast(pos,facing,charge_echo,false,maxf(0.,elapsed-HIT[5]),release_beats())
		fx.shimmer(_eye(pos),fx.PALE[fx.style],.58)
		tremor.emit(.024*charge_echo)
		return
	# Completed forms earn the ward even in empty air. An interrupted
	# wind-up, the previous two art cuts or a buffered key cannot give it.
	if (state=="swing" and swing==3) or (state=="art" and art_step==2):_grant_shield()
	if fx.sheets:fx.sheets.slash(p,facing,swing)
	else:fx.slash(p,facing,swing)
	fx.sword_accent(p,facing,swing)
	if world.npcs.has("dummy") and not (wenyan and duel):
		var anchor=world.npcs.dummy
		if pos.distance_to(anchor)<=REACH[swing] and facing.dot(_toward(pos,anchor))>-.05:
			_splinter(facing,swing)
	if not duel or ending():return
	if pos.distance_to(enemy_pos)>REACH[swing] or facing.dot(_toward(pos,enemy_pos))<(.48 if swing==4 else -.02):return
	if lesson:
		if state=="swing" and fx.style!=lesson.initial_style:lesson.contact(self,"blade")
		if state=="art" and art_step==2 and shield>0.:lesson.contact(self,"shield")
	if can_use_flight():flight.gain(self)
	var guarding=foe_guard and foe_move=="recover"
	var damage=[4.2,4.7,5.35,9.85,8.17][swing]
	var chipped=[4.,5.,5.7,10.3,8.5][swing]
	if foe_move=="broken":damage*=1.2
	elif guarding:
		damage*=.24
		chipped*=1.33
	elif foe_move=="tell":
		damage*=.79
		chipped*=.81
	var tip=_eye(enemy_pos,.75)
	if guarding:tip=_crossing(enemy)
	foe_hurt=.51
	foe_impact=.86
	pause_hit=maxf(pause_hit,[.037,.041,.043,.094,.058][swing])
	tremor.emit([.045,.052,.049,.083,.069][swing])
	sound.emit("guard" if guarding else "hit",tip,-4.)
	fx.contact(tip,facing,1.22 if swing==3 else .96)
	if foe_move not in ["tell","broken"]:foe_momentum=facing*(4.65 if swing==3 else 3.1 if swing==4 else 1.46)
	_damage_foe(damage,chipped)

func _reflect(at,axis):
	if can_use_flight():flight.gain(self,2)
	var spot=_eye(at)
	fx.burst(spot,"spark",24,axis)
	fx.star(spot+VIEW*.18,1.36,.24)
	fx.shimmer(spot,AQUA,2.74)
	_glyph("反",spot)
	tremor.emit(.054)
	sound.emit("reflect",spot,-5.)
	pause_hit=maxf(.045,pause_hit)

func _launch_wave(w):
	# Play one acoustic attack at each real launch, never while merely queued.
	var j=w.ordinal
	w.style=fx.style
	if swords:swords.launch(self,w)
	# Keep the original input lock until the first return, independent of the mount.
	if air.mode=="edict" and j==0:air.lead_wave=w
	if swords and not w.deflected:
		var turn=[0,3,1][j]
		if fx.sheets:fx.sheets.slash(_point(pos),w.axis,turn)
		fx.sword_accent(_point(pos),w.axis,turn)
		if j==2:
			fx.echo()
			tremor.emit(.057)
			_impulse(_point(pos),w.axis,"sword",1.48)
	wave_cuts=j+1
	if fx.sheets:fx.sheets.brush.uses[j]+=1
	_blade_sound(w.style,"cut",j,_eye(w.origin))

func _return_contact(axis,post,blade):
	# No extra stun or second launch. Only a real posture break can stop a tell.
	if post:
		_splinter(axis,0,true,blade)
		return
	var tip=_eye(enemy_pos,.86)
	fx.contact(tip,axis,.63)
	_blade_sound(blade.style,"guard" if foe_guard else "body",blade.ordinal,tip,-20.)
	foe_hurt=.27
	pause_hit=maxf(pause_hit,.009 if pos.distance_squared_to(enemy_pos)>12.25 else .016)
	_damage_foe(.85 if foe_guard else 1.7,5.2)

func _wave_contact(blade):
	var axis=blade.axis
	var returned=blade.deflected
	var index=blade.ordinal
	if ending():return
	if can_use_flight() and not returned:flight.gain(self)
	var tip=_eye(enemy_pos,.72)
	var guarding=foe_guard and not returned
	var harm=(13.6 if returned else 5.9+index*.84)*(.55 if guarding else 1.)
	var chip=26. if returned else 6.8
	if index==2 and not returned:fx.blossom(tip,axis)
	if lesson and returned:lesson.contact(self,"reflect")
	if returned:sound.emit("hit",tip,-5.)
	else:_blade_sound(blade.style,"guard" if guarding else "body",index,tip)
	fx.contact(tip,axis,1.26 if returned else .89)
	foe_hurt=.5
	foe_impact=1.
	var distant=swords and pos.distance_squared_to(enemy_pos)>12.25
	pause_hit=maxf(pause_hit,.071 if returned else .016 if distant else .028)
	tremor.emit(.073 if returned else .041)
	if returned and foe_move!="broken":
		foe_momentum=axis*5.43
		foe_guard=false
		_set_foe("stopped")
	elif foe_move not in ["tell","broken"]:foe_momentum=axis*1.6
	_damage_foe(harm,chip)

func _execution_hit(index):
	if index==0:glyph_age=0.
	var tip=_eye(enemy_pos,.84)
	if fx.sheets:
		if index==0:fx.sheets.play("double-slash",tip,Vector2.RIGHT,1.14)
		if index==2:fx.sheets.impact()
	fx.cross_cut(tip,index,facing)
	if index==2:fx.star(tip+VIEW*.21,.91,.147,GOLD)
	fx.burst(tip,"ember",9+index*4,facing,1.19)
	fx.burst(tip,"ink",10,facing,1.23)
	fx.shimmer(tip,Color("ffaf4d"),1.9+index*.52)
	foe_hurt=.52
	tremor.emit(.071+index*.022)
	sound.emit("execute%d"%(index+1),tip,-4.)
	pause_hit=maxf(pause_hit,[.076,.045,.113][index])
	if index==2:
		if lesson:lesson.contact(self,"finish")
		_damage_foe(37.,0.)
		if not ending():
			posture=100.
			foe_momentum=facing*6.2
			_set_foe("stopped")
			foe_time=.26

func _damage_foe(damage,chip):
	if ending():return
	enemy_hp=maxf(1. if lesson else 0.,enemy_hp-damage)
	posture=maxf(0.,posture-chip)
	if enemy_hp<=0.:
		_finish(true)
		return
	if not lesson and not fierce and enemy_hp<=50.:
		fierce=true
		foe_step=0
		bark.emit("half_hp")
	if posture<=0. and foe_move!="broken":
		_set_foe("broken")
		foe_guard=false
		foe_momentum*=.45
		fx.burst(_eye(enemy_pos,.93),"spark",29,enemy_dir,1.17)
		sound.emit("spark",_eye(enemy_pos),-5.)
		tremor.emit(.091)

func _push_foe(delta):
	var next=world.slide(enemy_pos,delta,.29,true)
	if next.distance_squared_to(enemy_pos)<delta.length_squared()*.086:return false
	if next.distance_to(pos)>=.65:
		enemy_pos=next
		return true
	return false

func _set_foe(move):
	retreat=false
	rival_ghost=0
	if move!="stopped":rival_bind=Vector3.ZERO
	if move=="tell":
		# Preserve the original AI, colour tells, hit tests and timings.
		# Only vary the body drawings of repeated ordinary attacks.
		foe_form=[next_cut,4,3,5][foe_kind]
		if foe_kind==0:next_cut=(next_cut+1)%4
	foe_move=move
	foe_time=0.
	foe_speed=0.

func start_duel(checkpoint="done",story=false):
	if not enemy or duel:return
	story_match=story
	_open_bout()
	if checkpoint!="done":
		lesson=Lessons.new(wenyan,checkpoint)
		lesson.begin(self)

func _open_bout():
	warp(Vector2(-3.31,.84) if wenyan else Vector2(-2.01,.66))
	enemy_pos=Vector2(2.64,-.81) if wenyan else Vector2(1.58,-.59)
	if not world.permitted(enemy_pos,.29):enemy_pos=world.npcs.swordsman
	enemy_dir=_toward(enemy_pos,pos)
	facing= -enemy_dir
	gait.clear(_dir_index(facing))
	foe_gait.clear(_dir_index(enemy_dir))
	armed=true
	heal()
	enemy_hp=100.
	posture=100.
	parries=0
	scars=0
	execute_count=0
	dodge_count=0
	fight_time=0.
	finish_age=0.
	match_age=0.
	foe_step=0
	next_cut=0
	foe_form=0
	foe_kind=0
	foe_guard=false
	foe_hurt=0.
	fierce=false
	hero_hurt=0.
	lock=.89
	perfect=false
	catch_time=1.
	slow_rate=1.
	duel=true
	victory=false
	grade=""
	_set_foe("pursue")
	_pose()
	sound.emit("draw",_point(pos),-3.8)

func _windup():
	if wenyan:
		# Wait for the shoulder to drop on red, then answer a short white cut.
		return [.531,1.088,.893,.718][foe_kind]*(.89 if fierce else 1.)
	return DUR_TELL[foe_kind]*(.883 if fierce else 1.)

func _signal_color():
	return [Color("f8f5e5"),Color("ff3521"),Color("ffb21d"),Color("87e1f1")][foe_kind]

func parry_window()->float:
	return ASSIST_WINDOW if assist else PARRY_WINDOW

func _golden():
	# The last flash is a timing tell for the two parryable melee moves.
	return duel and foe_move=="tell" and foe_kind in [0,1] and foe_time>=_windup()-parry_window()

func _reachable(target=null):
	var rel=(pos if target==null else target)-enemy_pos
	var d=rel.length()
	if d<.01:return true
	var dot=enemy_dir.dot(rel/d)
	match foe_kind:
		0:return d<=2.16 and dot>-.14
		1:return d<=3.29 and dot>.796 and absf(rel.cross(enemy_dir))<.77
		2:return d<=2.68 and dot>.33
	return false

func _bullet_time(time:float,rate:float):
	slow=maxf(slow,time)
	slow_rate=rate

func _parry():
	if can_use_flight():flight.gain(self,2)
	parries+=1
	var center=(_eye(enemy_pos)+_eye(pos))*.5+Y*.15
	rival_bind=center
	_set_foe("stopped")
	foe_hurt=.33
	foe_impact=1.
	pause_hit=.092
	_bullet_time(.153,.34)
	invulnerable=.231
	hero_hurt=.17
	guard_jolt=1.19
	catch_time=0.
	hold=.164
	foe_guard=false
	tremor.emit(.097)
	_glyph("卸",center)
	sound.emit("parry",center,-3.)
	fx.burst(center,"ember",34,-enemy_dir,1.46)
	if not fx.sheets:fx.star(center+VIEW*.19,1.86,.28,GOLD)
	fx.pulse(_point(pos),1.31,GOLD,.29)
	if fx.sheets:fx.sheets.play("parry",center,Vector2.RIGHT,1.12)
	fx.parry_flare(center)
	_impulse(_point(pos),-enemy_dir,"sword",1.32)
	if lesson:lesson.contact(self,"parry")
	else:bark.emit("parry_success")
	foe_momentum= -enemy_dir*6.62
	qi=minf(100.,qi+11.)
	_damage_foe(4.8 if foe_kind==1 else 3.1,42. if foe_kind==1 else 34.)

func _evade():
	if can_use_flight():flight.gain(self)
	perfect=true
	if lesson:lesson.contact(self,"evade")
	dodge_count+=1
	qi=minf(100.,qi+16.)
	qi_wait=0.
	_bullet_time(.306,.277)
	var p=_eye(dash_origin)
	fx.linger()
	sound.emit("slip",p,-6.)
	_glyph("闪",p)

func _incoming(kind,axis,touched,graze,overrun=0.):
	if ending() or state=="execute":return
	if (graze or touched) and can_slip():
		_evade()
		return
	if not touched or invulnerable>0.:return
	if holding and kind in [0,1] and block_age-overrun<=parry_window()+.000001:
		_parry()
		return
	var center=_eye(pos,.74)
	var cost=[9.,16.,0.,12.][kind]
	var guarded=holding and kind!=2 and qi>=cost
	var harm=HARM[kind]*(.205 if guarded else 1.)
	if shield>0.:
		# The ward covers damage after a successful block. A clean
		# absorption preserves charge, swing, intent and posture.
		var soaked=minf(shield,harm)
		harm-=soaked
		shield-=soaked
		shield_flash=1.
		if shield<=0.:shield_time=0.
		_glyph("盾破" if shield<=0. else "护体",center)
		fx.pulse(_point(pos),.93,GOLD,.23)
		fx.star(center+VIEW*.26,.57,.14,AQUA)
		if not guarded and harm<=0.:
			sound.emit("guard",center,-6.)
			if fx.sheets:fx.sheets.spark(center,axis)
			tremor.emit(.034)
			pause_hit=maxf(.037,pause_hit)
			invulnerable=.328
			return
	if fx.sheets and not guarded:fx.sheets.spark(center,axis,kind==2)
	if guarded:
		if kind in [0,1]:
			rival_bind=_crossing(hero)
			center=rival_bind
		if lesson:lesson.contact(self,"guard")
		qi-=cost
		qi_wait=.639
		if fx.sheets:fx.sheets.spark(center,axis)
		sound.emit("guard",center,-5.)
		hero_hurt=.19
		guard_jolt=.92
		pause_hit=.045
		tremor.emit(.054)
		fx.burst(center,"spark",17,-axis)
		fx.star(center+VIEW*.18,.8,.17)
		momentum=axis*2.54
	else:
		if holding and kind!=2:qi=0.
		scars+=1
		if air.controls(self):air.cancel(self)
		flight.ground(self)
		hero_hurt=.52
		pause_hit=.068
		stun_left=.227 if kind==2 else .178
		state="hit"
		elapsed=0.
		busy=true
		holding=false
		hold=0.
		arc_height=0.
		calm=0.
		charge=0
		charge_flash=0.
		follow_window=0.
		chain=-1
		art_step=-1
		intent.reset()
		tremor.emit(.096 if kind==2 else .076)
		fx.burst(center,"ink",19,axis)
		fx.burst(center,"spark",7,axis)
		sound.emit("hit",center,-4.5)
		momentum=axis*(6.63 if kind==2 else 4.77)
		speed=Vector2.ZERO
		if not lesson and hp>harm:bark.emit("player_hit")
	hp=maxf(1. if lesson else 0.,hp-harm)
	invulnerable=.328
	if hp<=0.:_finish(false)

func _foe_cut():
	rival_bind=Vector3.ZERO
	var overrun=maxf(0.,foe_time-_windup())
	_set_foe("strike")
	var hit=_reachable()
	var graze=can_slip() and _reachable(dash_origin)
	var origin=_point(enemy_pos)
	if foe_kind==1:_push_foe(enemy_dir*.48)
	if foe_kind==2:_push_foe(enemy_dir*.18)
	fx.slash(origin,enemy_dir,foe_kind,true)
	_impulse(origin,enemy_dir,"sword",.864+.102*foe_kind)
	if foe_kind==3:
		waves.cast(enemy_pos,enemy_dir,1,true,overrun)
		sound.emit("release_wave",_eye(enemy_pos),-6.)
	else:_incoming(foe_kind,enemy_dir,hit,graze,overrun)

func _finish(won):
	_set_foe("defeat" if won else "win")
	victory=won
	finish_age=0.
	pause_hit=0.
	slow=.4
	slow_rate=.085
	glyph_age=9.
	if won:
		grade="S" if hp>=83. and parries>=2 else ("A" if hp>=49. or parries>=2 else "B")
		sound.emit("sheathe",_point(enemy_pos),-7.)
		fx.burst(_point(enemy_pos),"leaf",14,enemy_dir)
	else:grade=""
	hero_hurt=0.
	speed=Vector2.ZERO
	var sent=wave_cuts
	var last_flight=won and flight.move=="fall" and flight.hit
	press_reset()
	if last_flight:flight.close_match(self)
	if won and state=="wave":charge_echo=sent
	stun_left=0.
	busy=false
	# Keep a winning blow on screen through its recovery. A delayed
	# projectile can also end the match while the caster is just walking.
	if not won or state not in ACTIONS or not struck or (state=="wave" and sent==0):state="idle"
	arc_height=0.
	vortex=0.
	foe_momentum=Vector2.ZERO
	momentum=Vector2.ZERO

func _foe_tick(dt):
	retreat=false
	foe_time+=dt
	if not ending():fight_time+=dt
	lock=maxf(0.,lock-dt)
	if foe_momentum.length_squared()>.001:
		var loss=exp(-dt*9.87)
		_push_foe(foe_momentum*(1.-loss)/9.87)
		foe_momentum*=loss
	var d=pos.distance_to(enemy_pos)
	var toward=_toward(enemy_pos,pos)
	if lesson:
		if foe_move=="idle":enemy_dir=toward
		# The lesson alone schedules the next tell or exhaustion reset.
		if foe_move not in ["tell","strike"]:return
	match foe_move:
		"defeat","win":
			if finish_age>=1.79:
				duel=false
				state="idle"
				_set_foe("rest")
				world.marks.swordsman.p=enemy_pos
				result.emit(victory,grade)
		"pursue":
			enemy_dir=toward
			var moves=MOVES_LATE if fierce else MOVES_EARLY
			if wenyan:moves=TIDE_LATE if fierce else TIDE_EARLY
			foe_kind=moves[foe_step%moves.size()]
			# An opponent at bowshot cannot be kited into endlessly chasing
			# the same obstruction. At range, cut a wave across the distance.
			if d>(8.1 if wenyan else 5.72) or (foe_time>1.64 and d>2.51):foe_kind=3
			var want=[1.66,2.48,1.98,13.1][foe_kind]
			foe_speed=0.
			if d>want:
				foe_speed=3.63 if fierce else 2.94
				if wenyan:foe_speed+=.96
				var step=enemy_dir*foe_speed*dt
				if not _push_foe(step):
					var side=1.36 if foe_step%2==0 else -1.36
					if not _push_foe(step.rotated(side)):_push_foe(step.rotated(-side))
			elif foe_kind==3 and d<4.55 and foe_time<.533:
				foe_speed=3.97
				retreat=_push_foe(-toward*dt*foe_speed)
				if not retreat:foe_time=.54
			elif lock<=0.:
				_set_foe("tell")
				foe_step+=1
				foe_guard=false
		"tell":
			var total=_windup()
			if foe_time<total*(.70 if foe_kind==3 else .566):enemy_dir=toward
			var flash_at=total-(parry_window()+.004 if foe_kind in [0,1] else .188)
			if foe_time>=flash_at and foe_time-dt<flash_at:
				fx.shimmer(_eye(enemy_pos,1.15),_signal_color(),1.76 if foe_kind else .88)
				sound.emit("tell%d"%foe_kind,_eye(enemy_pos),-7.)
			var cue=total-.063
			if foe_time>=cue and foe_time-dt<cue:
				sound.emit("swing%d"%mini(foe_kind,2),_point(enemy_pos),-5.8)
			if foe_time>=total:_foe_cut()
		"strike":
			if foe_time>.21:
				foe_guard=false
				_set_foe("recover")
		"recover":
			foe_guard=foe_time>.272 and foe_kind in [0,1]
			if foe_time>.21 and d<1.19:_push_foe(-toward*dt*1.12)
			var recovery=[.302,.145,.721,.405] if wenyan else [.52,.48,.833,.726]
			if foe_time>(recovery[foe_kind]*(.83 if fierce else 1.)):
				_set_foe("pursue")
				foe_guard=false
		"stopped":
			if foe_time>.684:_set_foe("pursue")
		"broken":
			if foe_time>EXHAUSTION and state!="execute":
				posture=100.
				_set_foe("pursue")

func _foe_ambient(dt):
	if not enemy:return
	if foe_move=="rest":
		var home=world.npcs.swordsman
		var v=home-enemy_pos
		if v.length()<.053:
			_set_foe("idle")
			enemy_pos=home
		else:
			enemy_dir=v.normalized()
			foe_speed=3.26
			var attempt=enemy_pos.move_toward(home,dt*foe_speed)
			if not _push_foe(attempt-enemy_pos):
				if not _push_foe(enemy_dir.rotated(1.32)*dt*2.76):_set_foe("idle")
		world.marks.swordsman.p=enemy_pos
	elif foe_move=="idle":enemy_dir=_toward(enemy_pos,pos)


func _combat_effects(step):
	if can_use_flight() or riding() or air.controls(self) or (fx.flock and fx.flock.visible):
		fx.flight_ink(self)
		if swords:air.trace(self,step)
	if state=="art" and cut_frame and step>0. and art_step in [0,1]:
		fx.echo()
	if shield>0.:
		fx.ward(_point(pos),shield/SHIELD_MAX,shield_time,shield_flash)
	if retreat and rival_ghost<2 and foe_time>=[.063,.241][rival_ghost] and step>0.:
		fx.echo(false,enemy)
		rival_ghost+=1
	if state=="dash" and ghost_index<2 and elapsed>=[.021,.111][ghost_index] and step>0.:
		fx.echo(perfect)
		ghost_index+=1
	if state=="charge" and air.mode=="":
		var tip=hero.steel_point(true)
		var hand=hero.steel_point(false)
		if swords:fx.orbit(self,hand,tip)
		else:fx.gather(hand,tip,_charge_value(),charge_flash,_point(pos))
	if holding:fx.block(_point(pos),facing,block_age<parry_window())
	if vortex>0.:fx.taiji(_point(pos),1.-vortex/VORTEX_TIME)
	if not enemy:return
	if foe_move=="tell":
		var point=enemy.steel_point(true)
		fx.telegraph(_point(enemy_pos),point,enemy_dir,foe_kind,clampf(foe_time/_windup(),0.,1.),_signal_color())
	if foe_move=="broken" and state!="execute":fx.exhausted(_point(enemy_pos),foe_time/EXHAUSTION)

func _foot_plane(step,old_z):
	if walking and world.on_steps(pos):
		# Keep stair contact on the moving tread. Lateral motion and a
		# blocked foot cannot advance the sample.
		var f=1.-exp(-step*90.)
		var dz=pos.y-old_z
		var lead=clampf(dz*(1.-f)/maxf(f,.00001),-.061,.061)
		var half=minf(.102,.055+absf(dz)*.01/step)
		var target=world.floor_at(Vector2(pos.x,pos.y+lead),half)
		ground_y=lerpf(ground_y,target,f)
	else:
		var level=world.floor_at(pos)
		var grip=38. if gait.contact and walking or level>ground_y else 26.
		ground_y=lerpf(ground_y,level,1.-exp(-step*grip))

func tick(dt:float,active:bool):
	# A 120 ms GPU frame must not erase 55 ms of combat. Keep the normal
	# one-update path through 30 Hz. Cap long stalls (resize, resume).
	dt=clampf(dt,0.,.25)
	if active and dt>1./30.+.000001:
		var slices=ceili(dt*30.)
		for i in slices:tick(dt/slices,true)
		return
	enabled=active
	# Story districts that only allow travelling must not acquire the mountain
	# ground kit just because the player used Space once.
	if ride_only and not riding() and air.mode=="" and not air.lead_wave and air.recall<=0.:
		set_swords(false)
		if not swords:ride_only=false
	if swords_requested!=(swords!=null):set_swords(swords_requested)
	var sim=dt
	if active:
		# Hit-stop and time dilation are local to the fighters. Menus, the
		# audio mixer, the breeze and camera smoothing keep real time.
		if ending():finish_age+=dt
		elif duel:match_age+=dt
		var stopped=minf(dt,pause_hit)
		pause_hit-=stopped
		sim-=stopped
		var slowed=minf(sim,slow)
		slow-=slowed
		sim-=slowed*(1.-slow_rate)
		if lesson and lesson.slow_now(self):sim*=Lessons.SLOW
		intent.tick(sim)
		glyph_age+=dt
		focus=move_toward(focus,1. if state=="execute" else 0.,dt*(6.1 if state=="execute" else 3.33))
	var step=sim if active else 0.
	var display=step if active or busy or duel else dt
	cycle+=display
	fx.begin(display)
	if fx.sheets:fx.sheets.advance(display,dt)
	_ambient(dt,active)
	var old_enemy=enemy_pos
	if step>.000001:
		hero_hurt=maxf(0.,hero_hurt-step*5.81)
		foe_hurt=maxf(0.,foe_hurt-step*6.9)
		foe_impact*=exp(-step*15.)
		dummy_hit=maxf(0.,dummy_hit-step)
		var old_z=pos.y
		if not ending():_tick_hero(step)
		elif flight.coda:flight.settle(self,step)
		elif state in ACTIONS:
			cut_frame=false
			elapsed+=step
			if elapsed>=DURATION[swing]:state="idle"
		if follow_through>=0.:
			if state!="idle" or walking or sit or ending() or not swords or flight.hover or follow_through>=.528:
				follow_through=-1.
			else:follow_through+=step
		if duel:_foe_tick(step)
		else:_foe_ambient(step)
		_foot_plane(step,old_z)
		if state not in ["idle","guard","sheathe","prime","charge","dash"] or sit:
			gait.advance(step,Vector2.ZERO,Motion.RUN,false)
			gait.wait=1.
	elif not active and not duel and not busy:
		walking=false
		speed=Vector2.ZERO
		holding=false
		if state=="guard":state="idle"
	waves.tick(self,step)
	if display>0.:
		if not active:gait.advance(display,Vector2.ZERO,Motion.RUN,false)
		if state!="dash":
			gait.request(facing)
			gait.pivot(display)
		if enemy and retreat:
			foe_gait.face_dash(_dir_index(-enemy_dir))
		elif enemy:
			foe_gait.request(enemy_dir)
			foe_gait.advance(display,enemy_pos-old_enemy,maxf(.79,foe_speed/3.),foe_move in ["rest","pursue","recover"],3.17)
			foe_gait.pivot(display)
	if riding() or air.mode!="" or flight.hover or flight.move=="gather":
		var diff=ride_dir.angle_to(facing)
		ride_dir=ride_dir.rotated(clampf(diff,-display*12.,display*12.))
		ride_turn=move_toward(ride_turn,minf(1.,absf(diff)*1.2),display*9.)
		var wind=minf(1.,speed.length()/Motion.RIDE_SPEED)
		ride_surge=move_toward(ride_surge,wind-ride_wind,display*6.)
		ride_wind=move_toward(ride_wind,wind,display*4.8)
	_pose(display)
	if fx.sheets:
		fx.sheets.brush.protect(self)
		fx.sheets.brush.edges(fx)
	if swords:swords.tick(self,step)
	_combat_effects(step)
	fx.end()
	if active and lesson:lesson.tick(self,dt)
