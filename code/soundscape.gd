extends Node
## One output bus with independent music, atmosphere, footsteps, combat,
## location sounds and manuscript channels. All distances are town metres.
const AUDIO="res://assets/audio/"
const FOOT=["stone","grass","floor","water","wet"]
const PAPER=["page","select","ink"]
const COMBAT=["draw","sheathe","swing0","swing1","swing2","swing3","guard","parry","spark","hit","wood","dash"]
# Legacy chimes remain available for learning and equipping a sword.
const TECHNIQUES=["chime1","chime2","chime3","release_wave","parry","slip","taiji","reflect",
	"execute1","execute2","execute3","tell0","tell1","tell2","tell3"]
const FADE_IN=.936
const FADE_OUT=1.28
const LOCATED=["stream","wheel","bamboo","rain","eaves","tea"]
const MILL=Vector2(10.46,-5.619)
const GROVES=[
	Vector2(7.371,-18.887),Vector2(2.834,-18.336),Vector2(7.595,-20.146),
	Vector2(3.247,-21.331),Vector2(6.961,-21.824),Vector2(-9.126,-19.626),
	Vector2(-13.711,-17.373),Vector2(-14.391,-7.732),Vector2(15.957,-7.827),
	Vector2(-12.559,9.437),Vector2(3.821,-7.487)]
# [calibrated near-field level, nominal gain in the action signal]
const LEVEL={
	"draw":[-11.6,-6.],"sheathe":[-13.4,-6.],
	"swing0":[-12.,-7.],"swing1":[-12.,-7.],"swing2":[-12.,-7.],"swing3":[-11.2,-7.],
	"guard":[-10.5,-5.],"parry":[-8.6,-3.],"spark":[-11.5,-4.],
	"hit":[-9.,-4.],"wood":[-9.4,-3.4],"land":[-16.8,-10.5],"dash":[-13.3,-7.8],
	"chime1":[-11.,-6.],"chime2":[-10.2,-6.],"chime3":[-9.67,-6.],"release_wave":[-12.7,-6.],
	"slip":[-11.,-6.],"taiji":[-12.6,-6.],"reflect":[-9.6,-5.],
	"execute1":[-11.2,-4.],"execute2":[-10.81,-4.],"execute3":[-9.37,-4.],
	"tell0":[-15.7,-7.],"tell1":[-13.4,-7.],"tell2":[-12.7,-7.],"tell3":[-13.4,-7.],
	"coin":[-9.,-4.9],"cup":[-13.2,-8.],"door":[-12.7,-6.],"door_close":[-12.7,-6.],
	"clap":[-14.,-9.],"cat":[-12.6,-12.],"page":[-19.,-6.],"select":[-19.,-6.],
	"ink":[-22.3,-6.],"wing":[-19.,-14.],"cloth":[-21.,-6.]}
var wind=AudioStreamPlayer.new()
var beds={}
var effects={}
var voices=[]
var center=[]
var field=[]
var bags={}
var last={}
var last_step=""
var muted=false
var bus=-1
var listener=Vector2.ZERO
var cross=0.
var level=0.
var hush=0.
var inside=0.
var rng=RandomNumberGenerator.new()
var busname="Ferry"
var drip_interval=0.
var eave_falloff=0.
var rain_pan=0.
var setting=1.
var panning={}
var branches=[]
var sends={}
var filters={}
var wetness=0.
var stride=3.8
var duck=0.
var unmute=1.
var textile_wait=2.6
var clock=0.
var paper_at={}
var current_map=""
var closed=false
var master_gain=1.

func _bus(title,parent):
	var label=busname+"_"+title
	AudioServer.add_bus()
	var i=AudioServer.bus_count-1
	AudioServer.set_bus_name(i,label)
	AudioServer.set_bus_send(i,parent)
	branches.append(label)
	sends[title]=label
	return i

func _ready():
	rng.randomize()
	if AudioServer.get_bus_index(busname)>=0:busname+="_"+str(get_instance_id())
	AudioServer.add_bus()
	bus=AudioServer.bus_count-1
	AudioServer.set_bus_name(bus,busname)
	AudioServer.set_bus_send(bus,"Master")
	var limit=AudioEffectHardLimiter.new()
	limit.ceiling_db=-2.7
	limit.pre_gain_db=0.
	limit.release=.123
	AudioServer.add_bus_effect(bus,limit)
	for part in ["Score","Court","Air","Feet","Blades","Life","Paper"]:
		var slot=_bus(part,busname)
		if part=="Score":
			# The supplied recording leans about 2 dB left over one loop.
			var balance=AudioEffectPanner.new()
			balance.pan=.069
			AudioServer.add_bus_effect(slot,balance)
		if part in ["Court","Blades"]:
			# Reflections and note tails are rendered into the loop. Roll off
			# residual pick noise here, independently of the supplied town track.
			var warm=AudioEffectLowPassFilter.new()
			warm.cutoff_hz=8750. if part=="Court" else 9650.
			warm.resonance=.54
			AudioServer.add_bus_effect(slot,warm)
		if part=="Blades":
			# Very close repeated strikes can coincide. Leave quiet cuts untouched.
			var comp=AudioEffectCompressor.new()
			comp.threshold=-9.5
			comp.ratio=1.75
			comp.gain=0.
			comp.attack_us=1270.
			comp.release_ms=116.
			comp.mix=.72
			AudioServer.add_bus_effect(slot,comp)
	for id in LOCATED:
		var i=_bus(id,sends.Air)
		var pan=AudioEffectPanner.new()
		AudioServer.add_bus_effect(i,pan)
		panning[id]=pan
		if id in ["tea","rain","eaves"]:
			var tone=AudioEffectLowPassFilter.new()
			tone.cutoff_hz=15400.
			tone.resonance=.541
			AudioServer.add_bus_effect(i,tone)
			filters[id]=tone
	for id in ["ref_bgm","duel","air","bamboo","stream","wheel","rain","eaves","tea"]:
		var bed=AudioStreamPlayer.new()
		bed.name=id
		var score=id in ["ref_bgm","duel"]
		var folder="" if score else "foley/ambience/"
		bed.stream=load(AUDIO+folder+id+".ogg")
		bed.stream.loop=true
		bed.bus=sends.Court if id=="duel" else sends.Score if score else sends.get(id,sends.Air)
		bed.volume_db=-80.
		add_child(bed)
		beds[id]=bed
		if id in ["ref_bgm","air"]:bed.play()
	_register_blades()
	_register("district","sfx/",1)
	for id in LEVEL:
		if id in ["wing","cloth"]:
			_register(id,"foley/ambience/",3 if id=="cloth" else 4)
			continue
		var count=1
		if id in ["guard","hit","wood","land"] or id.begins_with("swing"):count=4
		elif id in PAPER or id in ["parry","dash"]:count=3
		_register(id,"sfx/",count)
	for id in FOOT:_register(id,"sfx/",4)
	# Keep direct sounds on ordinary players. They start on the mixing thread
	# without waiting for another physics tick. Remote effects pan in the viewport.
	for i in 28:
		var player
		if i<17:
			player=AudioStreamPlayer.new()
			center.append(player)
		else:
			player=AudioStreamPlayer2D.new()
			player.panning_strength=1.84
			player.max_distance=99999.
			player.attenuation=1.
			field.append(player)
		player.name="Voice%02d"%i
		player.bus=sends.Life
		add_child(player)
		voices.append(player)

func _register_blades():
	wind.name="DrawWind"
	wind.bus=sends.Blades
	wind.volume_db=-6.
	add_child(wind)
	for style in 3:
		var prefix="pofeng/%d_"%style
		for kind in ["charge","single"]:
			# The WAV import stores the crossfaded 680 ms sustain in sample frames.
			effects[prefix+kind]=[load(AUDIO+prefix+kind+".wav")]
		for kind in ["note","cut","back","wood","guard","body"]:
			for j in (2 if kind=="note" else 3):
				var id=prefix+kind+str(j)
				effects[id]=[load(AUDIO+id+".wav")]
				bags[id]=[]

func _draw_wind(actor,menu):
	# Follow the current draw. A tap never starts the bed. Seeking past
	# the tap window keeps the two swells aligned with the live notes.
	if menu or not actor.enabled or actor.state!="charge" or actor.charge_limit==0:
		if wind.playing:wind.stop()
		return
	var single=actor.single_note()
	var stream=effects["pofeng/%d_"%actor.fx.style+("single" if single else "charge")][0]
	if wind.stream==stream and wind.playing:return
	wind.stream=stream
	var t=actor.elapsed
	var seam=.64 if single else 1.51
	wind.play(t if t<seam else seam+fmod(t-seam,.68))

func _register(id,folder,count):
	var samples=[]
	for i in range(1,count+1):
		samples.append(load(AUDIO+folder+id+("_%02d.wav"%i)))
	effects[id]=samples
	bags[id]=[]

func _choose(id):
	var bag=bags[id]
	if bag.is_empty():
		for j in effects[id].size():bag.append(j)
		for j in range(bag.size()-1,0,-1):
			var ix=rng.randi_range(0,j)
			var tmp=bag[j]
			bag[j]=bag[ix]
			bag[ix]=tmp
		# Pop the back. Keep the seam between bags free of an immediate repeat.
		if bag.size()>1 and bag.back()==last.get(id,-1):
			var idx=rng.randi_range(0,bag.size()-2)
			var prior=bag[idx]
			bag[idx]=bag.back()
			bag[bag.size()-1]=prior
	var result=bag.pop_back()
	last[id]=result
	return effects[id][result]

func arrival(place):
	_voice("district",listener,-14. if place=="town" else -18.,.87 if place=="town" else 1.16,"Life")

func mix_settings(values):
	# Preserve the authored mix at 100%. Located ambience already feeds Air,
	# so only its parent receives attenuation (including rain and eaves).
	master_gain=values.master*.01
	quiet(values.mute)
	_output(smoothstep(0.,1.,unmute))
	for part in ["Score","Court","Air","Feet","Blades","Life","Paper"]:
		var slot=AudioServer.get_bus_index(sends[part])
		var gain=values.music if part in ["Score","Court"] else values.ambient if part=="Air" else values.sfx
		AudioServer.set_bus_mute(slot,gain<=0)
		AudioServer.set_bus_volume_db(slot,linear_to_db(maxf(.0001,gain*.01)))

func _output(gain):
	if bus<0:return
	AudioServer.set_bus_mute(bus,muted or master_gain<=0.)
	AudioServer.set_bus_volume_db(bus,linear_to_db(maxf(.0001,master_gain*gain)))

func quiet(value):
	if muted and not value and bus>=0:
		unmute=0.
		AudioServer.set_bus_volume_db(bus,-80.)
	muted=value
	if bus>=0:AudioServer.set_bus_mute(bus,muted or master_gain<=0.)

func toggle():
	quiet(not muted)

func _position(where):
	if where is Vector2:return where
	return Vector2(where.x,where.z)

func _pan_x(offset,scale0=4.6):
	return .69*tanh(offset/scale0)

func _attenuation(d):
	# Near plateau, then a gradual roll-off. Avoid a level jump at the near radius.
	var x=maxf(0.,d-1.43)
	return -10.*log(1.+.113*x*x)/log(10.)-12.*smoothstep(8.,17.,d)

func _voice(id,where,db,pitch,channel):
	if closed or muted or not effects.has(id):return
	var delta=_position(where)-listener
	var far=channel not in ["Paper","Feet","Blades"] and delta.length_squared()>.159
	var group=field if far else center
	var player=group.pop_front()
	group.append(player)
	if player.playing:player.stop()
	if far:
		var frame=get_viewport().get_visible_rect()
		var pan=_pan_x(delta.x,3.95)
		player.position=frame.get_center()+Vector2(.465*frame.size.x*pan,0.)
		# A centred mono voice is sent at half gain to each side by Player2D.
		# Restore the same centre level as a direct voice before distance roll-off.
		db+=6.0206+_attenuation(delta.length())-.353*pan*pan
	player.bus=sends[channel]
	player.stream=_choose(id)
	player.pitch_scale=pitch
	player.volume_db=clampf(db,-70.,-1.)
	player.play()

func step(kind,pos,speed,landing=false):
	if not kind in FOOT:return
	if kind=="stone" and rng.randf()<smoothstep(.12,.81,wetness):kind="wet"
	var force=smoothstep(.731,3.881,absf(speed))
	var db=lerpf(-19.78,-19.04,force)
	if landing:db=-19.01
	db=clampf(db+rng.randf_range(-.235,.224),-20.,-18.8)
	last_step=kind
	var tone=1.072 if kind=="stone" else .872 if kind=="floor" else .952 if kind=="water" else 1.
	_voice(kind,pos,db+(.95 if kind in ["water","floor"] else 0.),tone*rng.randf_range(.973,1.035),"Feet")

func ui(id):
	if not id in PAPER:return
	if clock<paper_at.get(id,-1.):return
	var gap=.073 if id=="page" else .041
	if id=="ink":gap=rng.randf_range(.094,.141)
	paper_at[id]=clock+gap
	_voice(id,listener,LEVEL[id][0]+rng.randf_range(-.686,.51),rng.randf_range(.98,1.021),"Paper")

func play(id,where,gain_db=-6.):
	if closed:return
	if id.begins_with("pofeng/"):
		var cue=id.get_slice("_",1)
		if cue.begins_with("note"):duck=maxf(duck,.38)
		elif gain_db>=-6. and not cue.begins_with("back"):duck=maxf(duck,.64)
		_voice(id,where,gain_db,1.,"Blades")
		return
	# These are distinct registrations of the existing close recordings.
	# Dip the bed independently, without touching the player's mixer.
	match id:
		"array":
			_voice("draw",where,-18.,.74,"Blades")
			_voice("spark",where,-19.,1.21,"Blades")
			return
		"flight":
			_voice("dash",where,-19.,.83,"Blades")
			_voice("execute1",where,-15.,1.17,"Blades")
			return
		"drop":
			_voice("swing3",where,-12.,.74,"Blades")
			_voice("release_wave",where,-17.,.68,"Blades")
			return
		"fracture":
			_voice("land",where,-14.,.59,"Blades")
			_voice("guard",where,-15.,.67,"Blades")
			_voice("reflect",where,-18.,.72,"Blades")
			duck=1.
			return
	if id in PAPER or id=="tick":
		ui("select" if id=="tick" else id)
		return
	# Older recordings use e.g. stone0, stone1. The new bag supplies four recordings.
	for key in FOOT:
		if id==key or (id.begins_with(key) and id.substr(key.length()).is_valid_int()):
			step(key,where,stride,gain_db> -11.)
			return
	if not LEVEL.has(id):return
	var pitch=rng.randf_range(.979,1.022)
	if id.begins_with("swing"):pitch=rng.randf_range(.94,1.06)
	if id in ["coin","door","door_close"] or id.begins_with("chime"):pitch=1.
	var db=LEVEL[id][0]+clampf(gain_db-LEVEL[id][1],-27.,4.)+rng.randf_range(-.689,.55)
	if id in ["parry","execute3","reflect"]:duck=1.
	elif id in ["guard","hit","wood","execute1","execute2","slip"]:duck=maxf(duck,.64)
	elif id.begins_with("chime"):duck=maxf(duck,.38)
	_voice(id,where,db,pitch,"Blades" if id in COMBAT or id in TECHNIQUES else "Air" if id in ["wing","cloth"] else "Life")


func _level(id,amount,dt):
	var bed=beds[id]
	amount*=1.-.85*hush
	if amount>.00014 and not bed.playing:
		# Ambient beds resume at different points on re-entry. Score starts on beat.
		var phase=0. if id in ["ref_bgm","duel"] else rng.randf_range(.0,.863)*bed.stream.get_length()
		bed.play(phase)
	var now=db_to_linear(bed.volume_db)
	var rate=23. if hush>0. or id in ["duel","ref_bgm"] else 4.32
	var next=lerpf(now,amount,1.-exp(-dt*rate))
	bed.volume_db=linear_to_db(maxf(.0001,next))
	if id!="ref_bgm" and amount<.0001 and next<.000151 and bed.playing:bed.stop()

func _pan(id,value,dt):
	var fx=panning[id]
	fx.pan=lerpf(fx.pan,clampf(value,-.68,.68),1.-exp(-dt*4.193))

func _low_pass(id,cutoff,dt):
	var tone=filters[id]
	tone.cutoff_hz=lerpf(tone.cutoff_hz,cutoff,1.-exp(-dt*4.639))

func _under_roofs(dt,world,wet):
	drip_interval-=dt
	if drip_interval>0.:return
	drip_interval=.079
	var nearest=16.
	var total=0.
	var sideways=0.
	if wet>.007 and world.map=="town":
		for point in world.drips:
			var dx=point.x-listener.x
			var dz=point.z-listener.y
			var d=dx*dx+dz*dz
			if d>=12.25:continue
			var w=(1.-d/12.25)/(.433+d)
			nearest=minf(nearest,d)
			total+=w
			sideways+=w*dx
	elif wet>.007 and world.map=="room":
		# Two open lattice bays, a row of papered windows and the door.
		var windows=[
			Vector2(-8.16,clampf(listener.y,-3.71,4.19)),
			Vector2(clampf(listener.x,-7.86,-3.),-5.56),
			Vector2(8.16,clampf(listener.y,-4.75,4.75)),
			Vector2(clampf(listener.x,-1.55,1.55),5.63)]
		for at in windows:
			var d=listener.distance_squared_to(at)
			var w=1./(.57+d)
			nearest=minf(nearest,d)
			total+=w
			sideways+=w*(at.x-listener.x)
	eave_falloff=1.-smoothstep(.185,10.625,nearest)
	rain_pan=_pan_x(sideways/maxf(total,.001),1.697)*eave_falloff

func _near(target,inner,outer):
	return 1.-smoothstep(inner,outer,listener.distance_to(target))

func _groves(dt,map):
	if map in ["trail","cliff"]:
		_pan("bamboo",-.32 if map=="trail" else .27,dt)
		return .51 if map=="trail" else .76
	if map=="ridge":
		var edge=smoothstep(2.6,8.744,absf(listener.x))
		_pan("bamboo",signf(listener.x)*edge*.407,dt)
		return .561+.439*edge
	if map!="town":return 0.
	var weighted=0.
	var sum=0.
	var peak=0.
	for grove in GROVES:
		var near=_near(grove,.76,6.227)
		peak=maxf(peak,near)
		var weight=near*near
		sum+=weight
		weighted+=weight*(grove.x-listener.x)
	_pan("bamboo",_pan_x(weighted/maxf(sum,.021),2.91),dt)
	return peak

func _teahouse(dt,world):
	if world.map=="town":
		var main=Vector2(2.59,-2.059)
		var door=_near(main,1.08,7.378)
		var counter=.82*_near(Vector2(4.76,-.848),.581,4.199)
		_pan("tea",_pan_x(main.x-listener.x,4.33),dt)
		return .08*maxf(door,counter)
	if world.map!="room":return 0.
	var sum=0.
	var weighted=0.
	var nearest=99.
	for id in ["guest1","guest2","guest3"]:
		var p=world.npcs.get(id,Vector2.ZERO)
		var d=listener.distance_squared_to(p)
		nearest=minf(nearest,d)
		var w=1./(4.7+d)
		weighted+=w*(p.x-listener.x)
		sum+=w
	var speaker=_near(world.npcs.get("storyteller",Vector2(5.95,-2.45)),1.22,3.78)
	var crowd=1.-smoothstep(1.3,27.1,nearest)
	_pan("tea",_pan_x(weighted/maxf(.001,sum),4.21)*.673,dt)
	# The clapper and speaker remain distinct from the table conversation.
	return .145*(.658+.342*crowd)*(1.-.341*speaker)

func _cloth(dt,world,menu):
	if menu or world.map!="town" or not world.marks.has("laundry"):return
	var source=world.marks.laundry.p
	if listener.distance_to(source)>6.49:return
	textile_wait-=dt
	if textile_wait<=0.:
		textile_wait=rng.randf_range(7.693,16.831)
		play("cloth",source,-6.-3.*wetness)

func tick(dt,actor,cam,menu):
	if closed:return
	_draw_wind(actor,menu)
	hush=cam.hush if not menu else 0.
	if unmute<1.:
		unmute=move_toward(unmute,1.,dt*13.7)
		_output(smoothstep(0.,1.,unmute))
	var world=actor.world
	var map=world.map
	listener=actor.pos
	stride=actor.speed.length()
	wetness=clampf(cam.rain_f,0.,1.)
	clock+=dt
	if current_map!=map:
		current_map=map
		drip_interval=0.
		textile_wait=rng.randf_range(1.223,4.265)
	level=move_toward(level,(.744 if menu else 1.)*setting,dt*.859)
	# Reverse in place on a quick rematch. Preserve the town recording's
	# playhead at silence, with no seek or restart on return from the court.
	cross=move_toward(cross,1. if actor.duel else 0.,dt/(FADE_IN if actor.duel else FADE_OUT))
	inside=move_toward(inside,float(map=="room"),dt*1.704)
	var wheel=0.
	var stream=0.
	if map=="town":
		var hub=MILL
		if world.dynamic.has("wheel"):hub=_position(world.dynamic.wheel.position)
		wheel=_near(hub,2.86,11.471)
		_pan("wheel",_pan_x(hub.x-listener.x),dt)
		var river=1.-smoothstep(.314,6.59,maxf(.0,11.48-listener.y))
		var canal=1.-smoothstep(2.27,8.525,absf(10.25-listener.x))
		stream=maxf(river,.928*canal)
		_pan("stream",_pan_x(10.25-listener.x,4.53)*canal*(1.-river*.91),dt)
	var bamboo=_groves(dt,map)
	var tea=_teahouse(dt,world)
	_under_roofs(dt,world,wetness)
	_pan("rain",rain_pan*.142,dt)
	_pan("eaves",rain_pan,dt)
	_low_pass("tea",lerpf(3480.,13770.,inside),dt)
	_low_pass("rain",lerpf(15400.,3520.+4220.*eave_falloff,inside),dt)
	_low_pass("eaves",lerpf(14200.,3700.+5170.*eave_falloff,inside),dt)
	_cloth(dt,world,menu)
	var angle=smoothstep(0.,1.,cross)*PI*.5
	_level("ref_bgm",level*.473*cos(angle)*(1.-.144*wetness),dt)
	_level("duel",level*.358*sin(angle)*(1.-.329*duck),dt)
	duck*=exp(-dt*5.78)
	_level("air",level*.061*(1.-inside*.761)*(1.-.621*wetness)*(1.-.622*cross),dt)
	_level("bamboo",level*bamboo*.117*(1.-.433*cross)*(1.-.24*wetness),dt)
	_level("stream",level*stream*.126*(1.-.134*wetness),dt)
	_level("wheel",level*wheel*.113,dt)
	_level("tea",level*tea,dt)
	_level("rain",level*wetness*.069*lerpf(1.,.32+.29*eave_falloff,inside)*(1.-.35*cross),dt)
	_level("eaves",level*wetness*.096*lerpf(eave_falloff,.134+.672*eave_falloff,inside),dt)

func fade_out(amount):
	_output(amount*smoothstep(0.,1.,unmute))

func shutdown():
	if closed:return
	closed=true
	for player in beds.values()+voices+[wind]:
		player.stop()
		player.stream=null

func _exit_tree():
	if not closed:
		# Direct tree teardown skips Ferry.leave() and its frame-based drain.
		# Let the mixer retire the players for up to four buffers (64–200 ms).
		shutdown()
		var period=AudioServer.get_time_to_next_mix()+AudioServer.get_time_since_last_mix()
		OS.delay_msec(clampi(ceili(period*4000.),64,200))
	# Children first. Only remove buses owned by this run, even in a test with
	# several independent scene trees or an already configured project mixer.
	for i in range(branches.size()-1,-1,-1):
		var slot=AudioServer.get_bus_index(branches[i])
		if slot>0:AudioServer.remove_bus(slot)
	var root_bus=AudioServer.get_bus_index(busname)
	if root_bus>0:AudioServer.remove_bus(root_bus)
	bus=-1

