extends AnimatedSprite3D
## Shared SpriteFrames, sampled by the combat clock. Using play() with an
## independent engine clock would advance through a pause or a parry freeze.
const HERO=preload("res://assets/sprites/hero/frames.tres")
const RIVAL=preload("res://assets/sprites/rival/frames.tres")
const SOCKETS=preload("res://assets/sprites/armory/sockets.png")
const ANCHORS=preload("res://assets/sprites/armory/sockets.tres")
const TINGMING=preload("res://assets/sprites/tingming/tingming.png")
const CURRENTS=preload("res://assets/sprites/r15/currents.png")
const CURRENT_DATA=preload("res://assets/sprites/r15/currents.tres")
static var exposures={}
static var painted={}
const AIR=preload("res://assets/sprites/r15/air.png")
const BOARDING=preload("res://assets/sprites/r15/boarding.png")
const WIND=preload("res://assets/sprites/hero/wind.png")
const WIND_POINTS=preload("res://assets/sprites/hero/wind.tres")
const WIND_CLIPS=[&"soar",&"float",&"glide",&"mount"]
const STANCE=preload("res://assets/sprites/tingming/points.tres")
const FORMS=[&"rise",&"return",&"drive",&"moon",&"thrust",&"release",&"execute"]
const FACES=["_front","_side","_back","_side"]
const CONTACT=[1,1,1,2,1,1,2]
# Drawn poses and the intervening drawings. The three blade thresholds gate entries
# 3, 8 and the full loop. No interpolation of the hand, steel or clothing.
const PULL=[0,-1,1,2,-2,-3,3,-4,4,-5,5,-6]
const MARK_STRIDE=12
const METRES=.02625
var atlas:Texture2D
var grid:Vector2i
var pivot:Vector2i
var cell=Vector4.ZERO
var grip=Vector2.ZERO
var tip=Vector2.ZERO
var fingers=Vector2.ZERO
var feet=[Vector2.ZERO,Vector2.ZERO]
var hip=Vector2.ZERO
var clip:StringName=&""
var look=-1
var samples=0
var _marks:Dictionary
var _track:PackedInt32Array
var equipment=-1
var _anchors:PackedByteArray
static var _mounted:SpriteFrames
static var _stance_ids:Dictionary
var _base_atlas:Texture2D
var _pose_style=-1
var _ready_origin=0.
static var _recover_at:PackedFloat32Array

# Each cel already contains both hands and a weapon. Keep the original
# equipment overlay for travel, other attacks and the separate rival.
func _mount_cels(marks:Dictionary,sheet:Texture2D,data:Resource,styles:int):
	var points:PackedInt32Array=data.get_meta("points")
	var clips:Dictionary=data.get_meta("clips")
	for key in clips:
		var first=int(clips[key][0])
		var stamps=PackedInt32Array(clips[key][1])
		var ids=[]
		exposures[key]=stamps
		var views=int(clips[key][2]) if clips[key].size()==3 else 3
		for row in views*styles:
			var id=StringName("cel_%s_%d"%[key,row])
			ids.append(id)
			_mounted.add_animation(id)
			var start=first+row*stamps.size()
			marks[id]=points.slice(start*MARK_STRIDE,(start+stamps.size())*MARK_STRIDE)
			for j in stamps.size():
				var n=start+j
				var cel=AtlasTexture.new()
				cel.atlas=sheet
				cel.region=Rect2((n%32)*128,(n>>5)*128,128,128)
				_mounted.add_frame(id,cel)
		if views==5:
			for j in 2:
				var slope=key+["_se","_ne"][j]
				exposures[slope]=stamps
				painted["cel_"+slope]=[ids[0],ids[3+j],ids[2]]
			ids.resize(3)
		painted["cel_"+key]=ids

func exposure(key:String,t:float,face:int):
	var stamps:PackedInt32Array=exposures[key]
	var index=stamps.bsearch(floori(maxf(t,0.)*1000.+.001),false)-1
	_select(StringName("cel_"+key),index,face)

func _mount_stance(marks:Dictionary):
	var points:PackedInt32Array=STANCE.get_meta("points")
	var clips:Dictionary=STANCE.get_meta("clips")
	var columns=TINGMING.get_width()>>7
	_recover_at=STANCE.get_meta("recover_at")
	for key in clips:
		var ids=[]
		for row in 12:
			var id=StringName("tm_%s_%d"%[key,row])
			ids.append(id)
			_mounted.add_animation(id)
			var track=PackedInt32Array()
			for n in clips[key]:
				var index=row*columns*2+int(n)
				var cel=AtlasTexture.new()
				cel.atlas=TINGMING
				cel.region=Rect2((index%columns)*128,(index/columns)*128,128,128)
				_mounted.add_frame(id,cel)
				track.append_array(points.slice(index*MARK_STRIDE,(index+1)*MARK_STRIDE))
			marks[id]=track
		_stance_ids[StringName(key)]=ids


# Sky cels are carried by the equipment deltas at empty atlas addresses.
# Only the private in-memory frame library knows these extra animations.
func _with_sky()->SpriteFrames:
	if _mounted:return _mounted
	_mounted=HERO.duplicate()
	var marks=HERO.get_meta("marks").duplicate()
	var base=HERO.get_frame_texture(&"idle_front",0).atlas
	for row in ANCHORS.get_meta("sky"):
		var id=StringName(row[0])
		marks[id]=PackedInt32Array(row[2])
		_mounted.add_animation(id)
		for i in range(0,row[1].size(),2):
			var cel=AtlasTexture.new()
			cel.atlas=base
			cel.region=Rect2(row[1][i]*128,row[1][i+1]*128,128,128)
			_mounted.add_frame(id,cel)
	var points:PackedInt32Array=WIND_POINTS.get_meta("points")
	for row in WIND_CLIPS.size()*3:
		var id=StringName(String(WIND_CLIPS[row/3])+FACES[row%3])
		_mounted.add_animation(id)
		marks[id]=points.slice(row*8*MARK_STRIDE,(row+1)*8*MARK_STRIDE)
		for i in 8:
			var cel=AtlasTexture.new()
			cel.atlas=WIND
			cel.region=Rect2(i*128,row*128,128,128)
			_mounted.add_frame(id,cel)
	_mount_stance(marks)
	_mount_cels(marks,CURRENTS,CURRENT_DATA,3)
	_mount_cels(marks,AIR,preload("res://assets/sprites/r15/air.tres"),1)
	_mount_cels(marks,BOARDING,preload("res://assets/sprites/r15/boarding.tres"),1)
	_mounted.set_meta("marks",marks)
	return _mounted

func bind_sword(mat:ShaderMaterial):
	mat.set_shader_parameter("equipment",-1 if atlas!=_base_atlas else equipment)
	if equipment>=0:mat.set_shader_parameter("sockets",SOCKETS)

func equip(index:int):
	equipment=index
	_anchors=ANCHORS.get_meta("points")
	if _pose_style>=0:_select(clip,frame,look)
	bind_sword(material_override)
	_weapon_marks()

func _weapon_marks():
	if equipment<0 or atlas!=_base_atlas:return
	# The same atlas slot drives cuffs, fingers, point glints and the
	# cutting line. Mirroring is applied once, in steel_point.
	var slot=int(cell.y)*grid.x+int(cell.x)
	var i=6*(slot*3+equipment)
	grip=Vector2(_anchors[i]-128,_anchors[i+1]-128)
	tip=Vector2(_anchors[i+2]-128,_anchors[i+3]-128)
	fingers=Vector2(_anchors[i+4]-128,_anchors[i+5]-128)

func configure(rival:bool):
	sprite_frames=RIVAL if rival else _with_sky()
	pivot=sprite_frames.get_meta("sole")
	atlas=sprite_frames.get_frame_texture(&"idle_front",0).atlas
	_base_atlas=atlas
	grid=Vector2i(atlas.get_size())/(pivot.x*2)
	_marks=sprite_frames.get_meta("marks")
	material_override.set_shader_parameter("sprites",atlas)
	_select(&"idle",0,0)

func _mark(i:int)->Vector2:
	return Vector2(_track[i],_track[i+1])

func _select(key:StringName,which:int,face:int):
	var style=equipment if equipment>=0 and _stance_ids.has(key) else -1
	if painted.has(key):style=maxi(equipment,0) if painted[key].size()>3 else 0
	if look==face and clip==key and frame==which and _pose_style==style:return
	if clip!=key or look!=face or _pose_style!=style:
		clip=key
		look=face
		_pose_style=style
		if painted.has(key):animation=painted[key][3*style+(1 if face==3 else face)]
		elif style>=0:animation=_stance_ids[key][4*style+face]
		else:animation=StringName(String(key)+FACES[face])
		_track=_marks[animation]
		var sheet=sprite_frames.get_frame_texture(animation,0).atlas
		if atlas!=sheet:
			atlas=sheet
			grid=Vector2i(atlas.get_size())/(pivot.x*2)
			material_override.set_shader_parameter("sprites",atlas)
			bind_sword(material_override)
	flip_h=face==3 and (style<0 or painted.has(key))
	frame=which
	var rect:Rect2=sprite_frames.get_frame_texture(animation,frame).region
	var slot=rect.position/rect.size
	cell=Vector4(slot.x,slot.y,grid.x,grid.y)
	var j=frame*MARK_STRIDE
	grip=_mark(j)
	tip=_mark(j+2)
	fingers=_mark(j+4)
	feet[0]=_mark(j+6)
	feet[1]=_mark(j+8)
	hip=_mark(j+10)
	_weapon_marks()
	samples+=1

func steel_point(at_tip:bool,reference:Node3D=null)->Vector3:
	var p=tip if at_tip else grip
	return socket_point(p,reference)

func socket_point(p:Vector2,reference:Node3D=null)->Vector3:
	var xf=reference.global_transform if reference else global_transform
	# Marks refer to pixel centres. The sole is a cell boundary.
	return xf*(Vector3((p.x+.5)*(-1. if flip_h else 1.),1.5-p.y-(pivot.y-pivot.x),0.)*pixel_size)

func _travel(gait,armed:bool,clock:float):
	var face=gait.face
	if gait.phase!="":
		var i=gait.phase_cell()
		if gait.phase=="reverse":
			# The first two drawings turn through the back of the coat.
			face=gait.before if i<3 else gait.toward
		var key=StringName(gait.phase+("_armed" if armed else ""))
		_select(key,i,face)
	elif gait.traveling:
		var step=(&"run_armed" if armed else &"run") if gait.running else (&"walk_armed" if armed else &"walk")
		_select(step,gait.column(8),face)
	else:
		# The final lowered pose matches ready frame zero. Pick up its breathing
		# here instead of jumping to an unrelated phase of the world clock.
		if clip==&"recover":_ready_origin=clock
		_select(&"ready" if armed else &"idle",floori((clock-_ready_origin)*10.)%8 if armed else floori(clock*10.)%8,face)

func _pull(progress:float,over:float,face:int):
	if progress>=3.:
		_select(&"full",floori(maxf(0.,over)*10.)%2,face)
		return
	var idx=floori(progress*3.) if progress<1. else (3+floori((progress-1.)*5.) if progress<2. else 8+floori((progress-2.)*4.))
	var k=PULL[clampi(idx,0,PULL.size()-1)]
	_select(&"charge" if k>=0 else &"tighten",k if k>=0 else -k-1,face)

func _kneel(t:float,face:int):
	if t<.25:_select(&"sink",floori(t*12.),face)
	else:_select(&"kneel",floori((t-.25)*10.)%4,face)

func _release(since:float,face:int,beats,count:int):
	# Short releases leave from the last cut's shoulder position. The
	# contact drawings are selected by the same offsets as the wave pool.
	since+=.000001
	if since<0.:_select(&"release",0,face)
	elif count==1 and since>=.082:
		_select(&"rise",mini(7,4+floori((since-.082)/.062)),face)
	elif count==2 and since>=beats[1]+.082:
		_select(&"return",mini(7,4+floori((since-beats[1]-.082)/.051)),face)
	elif count>1 and since<beats[1] and since>.079:_select(&"rise",2,face)
	elif count==1 or since<beats[1]:_select(&"release",1,face)
	elif count==3 and since<beats[2] and since>beats[1]+.105:
		_select(&"moon",1 if since<beats[2]-.081 else 0,face)
	elif count==2 or since<beats[2]:_select(&"release",2,face)
	elif since<beats[2]+.084:_select(&"release",3,face)
	else:_select(&"settle",int(since>=beats[2]+.144),face)

func _cleave(t:float,face:int,count:int,beats):
	var u=t+.000001
	if u<0.:
		_select(&"cleave",int(u>=-.047),face)
	elif count==1 or u<beats[1]:
		if count==1 and u>=.134:_select(&"rise",mini(7,4+floori((u-.134)/.052)),face)
		else:_select(&"cleave",2+int(u>=.073),face)
	elif count==2 or u<beats[2]:
		if count==2 and u>beats[1]+.105:_select(&"return",mini(7,4+floori((u-beats[1]-.105)/.046)),face)
		else:
			var turn=(u-beats[1])/(beats[2]-beats[1])
			_select(&"cleave",4+mini(5,floori(turn*6.)),face)
	else:_select(&"cleave",10+mini(2,floori((u-beats[2])/.064)),face)

# Use the projected blade heading during a pivot, not the new target
# direction. The additional two side rows match the depth of the boots.
func mounted_gesture(c,key:String,t:float):
	var dir=c.ride_dir
	if absf(dir.x)>.41 and absf(dir.y)>.37:
		exposure(key+("_se" if dir.y>0. else "_ne"),t,1 if dir.x>0. else 3)
	else:exposure(key,t,c._dir_index(dir))

func hero_pose(c):
	var t:float=c.elapsed
	var i=floori(t*12.+.000012)
	var face=c.gait.face
	if c.air.pose(c,self):return
	if c.riding() or (c.flight.hover and c.state=="idle"):
		var dir=c.ride_dir
		var diagonal=absf(dir.x)>.41 and absf(dir.y)>.37
		face=(1 if dir.x>0 else 3) if diagonal else c._dir_index(dir)
		var slope=("_se" if dir.y>0 else "_ne") if diagonal else ""
		if c.riding() and not c.ride_requested:exposure("alight",(1.-c.ride_height)*.333,face)
		elif c.riding() and c.ride_height<1.:exposure("mount",c.ride_height*.296,face)
		elif c.ride_turn>.32 or (c.ride_wind>.19 and c.ride_wind<.68):exposure("bank"+slope,fposmod(c.cycle,.72),face)
		elif c.ride_wind>=.68:exposure("glide"+slope,fposmod(c.cycle,.832),face)
		else:exposure("float"+slope,fposmod(c.cycle,1.44),face)
		return
	if c.soaring():
		_select(&"soar",c.gait.column(8),face)
		return
	if c.sit:
		_select(&"sit",floori(c.cycle*10.)%8,face)
		return
	if c.duel and c.foe_move=="win":
		_kneel(c.foe_time,face)
		return
	if c.flight.coda and c.flight.after<.37:
		exposure("divide",c.flight.BEAT.fall[0]+c.flight.after,c._dir_index(c.facing))
		return
	# On immediate actions an aim change must precede the contact drawing.
	if c.state!="idle":face=c._dir_index(c.facing)
	match c.state:
		"flight":
			var move=c.flight.move
			var key={"pass":"vault","gather":"seal","plunge":"dive","sweep":"cross","reverse":"lift","fall":"divide"}.get(move,move)
			# Air normals borrow the chase drawings with their contact and recovery pinned.
			if move in c.flight.AIR:
				var src=c.flight.BEAT[key]
				var dst=c.flight.BEAT[move]
				t=t*src[0]/dst[0] if t<dst[0] else remap(t,dst[0],dst[2],src[0],src[2])
			exposure(key,t,face)
		"swing","art":_select(FORMS[c.swing],mini(i,7),face)
		"thrust":_select(&"thrust",mini(i,3),face)
		"wave":
			if c.swords:_cleave(t-c.HIT[5],face,c.charge_echo,c.release_beats())
			else:_release(t-c.HIT[5],face,c.waves.BEATS,c.charge_echo)
		"execute":
			var hit=t-c.HIT[6]
			_select(&"execute",mini(i,1) if hit<0. else mini(7,2+floori(hit/.081)),face)
		"prime":
			if c.flight.hover:_select(&"ride",floori(c.cycle*9.)%4,face)
			elif c.swords:_select(&"charge" if t<.105 else &"tighten",0,face)
			else:_select(&"draw",mini(1,i),face)
		"charge":
			var q=c._charge_value()
			if c.charge_limit==1 and c.charge==1:
				if floori((t-c.EDGES[0])*10.)%2==0:_select(&"charge",2,face)
				else:_select(&"tighten",1,face)
				return
			if q<1. and c.swords:
				_select(&"tighten" if t<.237 else &"charge",0 if t<.237 else 1,face)
				return
			if q<1.:q=clampf((t-c.Intent.TAP)/(c.EDGES[0]-c.Intent.TAP),0.,1.)
			_pull(q,t-c.EDGES[2],face)
		"dash":_select(&"dodge",mini(3,floori(t*4./.286)),face)
		"guard":
			if c.catch_time<.25:_select(&"bind",floori(c.catch_time*12.),face)
			elif t<.25:_select(&"parry",mini(2,i),face)
			else:_select(&"guard",floori((t-.25)*10.)%4,face)
		"taiji":_select(&"taiji",mini(5,i),face)
		"hit":_select(&"hurt",mini(2,i),face)
		"sheathe":_select(&"sheathe",mini(2,i),face)
		_:
			var spiral=c.VORTEX_TIME-c.vortex
			if c.follow_through>=0. and c.follow_through<.528:
				var idx=_recover_at.bsearch(c.follow_through+.000001,false)-1
				_select(&"recover",idx,c._dir_index(c.facing))
			elif c.flight.hover:_select(&"ride",floori(c.cycle*9.)%4,c._dir_index(c.facing))
			elif spiral<.5 and not c.gait.traveling:_select(&"taiji",mini(5,floori(spiral*12.)),face)
			else:_travel(c.gait,c.armed,c.cycle)

func rival_pose(c):
	var t:float=c.foe_time
	var face=c._dir_index(c.enemy_dir)
	var k:int=c.foe_form
	var action=c.foe_move
	if c.retreat and action=="pursue":
		_select(&"dodge",mini(3,floori(t*4./.533)),c._dir_index(-c.enemy_dir))
	elif action in ["defeat","broken"]:_kneel(t,face)
	elif action=="stopped" and not (c.rival_bind!=Vector3.ZERO and t<c.FRAME):
		_select(&"hurt",mini(2,floori(maxf(0.,t-(c.FRAME if c.rival_bind!=Vector3.ZERO else 0.))*12.)),face)
	elif action=="tell":
		var progress=t/c._windup()
		if k==5:_pull(progress*3.,0.,face)
		elif progress<.22:_select(&"ready",floori(t*10.)%8,face)
		elif progress<.48:_select(FORMS[k],0,face)
		else:_select(&"tell",k,face)
	elif action=="recover" and c.foe_guard:
		_select(&"guard",floori(t*10.)%4,face)
	elif action in ["strike","stopped"] or (action=="recover" and t<.31):
		var age=t+(.21 if action=="recover" else 0.)
		if k==5:_release(age,face,c.waves.BEATS,1)
		else:_select(FORMS[k],mini(3 if k==4 else 7,CONTACT[k]+floori(age*12.)),face)
	elif c.foe_impact>.053:
		_select(&"hurt",clampi(floori(-log(c.foe_impact)*.8),0,2),face)
	else:_travel(c.foe_gait,true,c.cycle+.28)
