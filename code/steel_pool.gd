extends Node3D
## One persistent bank for all three districts. Timelines are slaved to
## the simulation, including hit stop. No frame decoding or baking in play.
const PAINT=preload("res://shaders/steel.gdshader")
const LIGHT=preload("res://shaders/steel_glow.gdshader")
const FOLDER="res://assets/vfx/pixelfx/"
const BURSTS=18
const Brush=preload("res://code/ink_blades.gd")
const LAMPS=3
const FLASH=BURSTS+LAMPS
const VIEW=Vector3(0.,.55919290,.82903757)
const PLANE=Basis(Vector3.RIGHT,deg_to_rad(-34.))
# width, height, cells, cells/sec, strike point, world metres/texel
const LIST={
	"sword-slash":[136,104,18,53.,Vector2(44,66),.033],
	"spin-slash":[208,104,21,46.,Vector2(104,62),.029],
	"thrust":[196,76,18,51.,Vector2(44,42),.031],
	"double-slash":[164,108,22,32.,Vector2(78,69),.044],
	"hit-spark":[136,80,14,41.,Vector2(44,44),.026],
	"crit-hit":[216,136,24,43.,Vector2(84,80),.031],
	"parry":[200,112,29,34.,Vector2(100,66),.029],
	"impact-frame":[320,180,2,30.,Vector2(160,90),.01],
	"candle":[56,76,40,10.,Vector2(28,64),.009],
	"splash":[176,100,23,46.,Vector2(88,78),.014],
	"ripples":[136,52,30,31.,Vector2(68,30),.012]
}
class Pair:
	var ink=AnimatedSprite3D.new()
	var glow=AnimatedSprite3D.new()
	var key=""
	var age=0.
	var frame_id=-1
	var strength=1.
	func hide():
		ink.hide()
		glow.hide()
		key=""
	func cell(i):
		if frame_id==i:return
		frame_id=i
		ink.frame=i
		if glow.visible:glow.frame=i
	func opacity(a):
		var c=Color(1.,1.,1.,a)
		if ink.modulate!=c:ink.modulate=c
		c.a*=.64 if key=="candle" else .16 if key in ["parry","crit-hit","double-slash"] else .30
		if glow.modulate!=c:glow.modulate=c

var brush=Brush.new()
var bank:Array[Pair]=[]
var film=SpriteFrames.new()
var paints={}
var cursor=0
var district=""
var camera:Camera3D
var screen_count=0
var steals=0
var high_water=0
var warmed=false
var clock=0.
var triggers={}
func _material(tex,shader,priority):
	var m=ShaderMaterial.new()
	m.shader=shader
	m.render_priority=priority
	m.set_shader_parameter("film",tex)
	return m

func setup(cam):
	camera=cam
	brush.name="WetInk"
	add_child(brush)
	brush.setup()
	for key in LIST:
		var spec=LIST[key]
		var tex=load(FOLDER+key+".png")
		var glow=load(FOLDER+key+"_glow.png") if key!="impact-frame" else null
		paints[key]=[_material(tex,PAINT,112 if not glow else 11),_material(glow,LIGHT,12) if glow else null]
		film.add_animation(key)
		film.set_animation_speed(key,spec[3])
		film.set_animation_loop(key,key=="candle")
		for i in spec[2]:
			var frame=AtlasTexture.new()
			frame.atlas=tex
			frame.region=Rect2((i%8)*spec[0],floori(i/8.)*spec[1],spec[0],spec[1])
			film.add_frame(key,frame)
		triggers[key]=0
	for i in FLASH+1:
		var pair=Pair.new()
		bank.append(pair)
		for sprite in [pair.ink,pair.glow]:
			sprite.sprite_frames=film
			sprite.texture_filter=BaseMaterial3D.TEXTURE_FILTER_NEAREST
			sprite.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sprite.layers=2
			sprite.hide()
			add_child(sprite)
		pair.ink.name="Ink%02d"%i
		pair.glow.name="Light%02d"%i

func _bind(pair:Pair,key,scale0=1.,strength=1.):
	var spec=LIST[key]
	pair.age=0.
	pair.frame_id=-1
	pair.strength=strength
	pair.key=key
	var offset=Vector2(spec[0]*.5,spec[1]*.5)-spec[4]
	for sprite in [pair.ink,pair.glow]:
		var mat=paints[key][int(sprite==pair.glow)]
		sprite.visible=mat!=null
		if not mat:continue
		sprite.material_override=mat
		sprite.animation=key
		sprite.pixel_size=spec[5]*scale0
		sprite.offset=Vector2(offset.x,-offset.y)
	pair.opacity(strength)
	pair.cell(0)

func _locate(pair:Pair,p,dir:Vector2,tilt=0.,flip=false):
	var angle=atan2(dir.y*.5591929,dir.x)
	if pair.key=="thrust":angle=atan2(dir.y*.41,dir.x)
	if pair.key in ["hit-spark","crit-hit"]:
		# Ballistic embers always fall toward the paving. Only mirror X.
		angle=0.
	var mat=PLANE*Basis(Vector3.BACK,-angle+tilt)
	if pair.key in ["hit-spark","crit-hit"] and dir.x<0.:mat.x= -mat.x
	if flip:mat.y= -mat.y
	var xf=Transform3D(mat,p)
	pair.ink.transform=xf
	pair.glow.transform=xf

func warm(at):
	brush.warm(at)
	var names=LIST.keys()
	for i in bank.size():
		var pair=bank[i]
		_bind(pair,names[i%names.size()])
		_locate(pair,at+VIEW*.51,Vector2.RIGHT)
	warmed=true

func reset(place):
	brush.reset()
	district=place
	screen_count=0
	for pair in bank:pair.hide()
	var lamps=[]
	if place=="room":
		lamps=[Vector3(-5.68,.742,-2.23),Vector3(3.32,.742,1.52),Vector3(-3.98,.742,2.21)]
	if place=="town":
		lamps=[Vector3(-7.67,2.962,-17.55),Vector3(-4.08,2.962,-17.55)]
	for i in lamps.size():
		var pair=bank[BURSTS+i]
		_bind(pair,"candle",1.1,.92)
		triggers["candle"]+=1
		# A tilted flame would otherwise intersect the temple lattice
		# halfway up. Lift the billboard toward the lens along its view ray.
		var bias=VIEW*(.364 if place=="town" else .044)
		_locate(pair,lamps[i]+bias,Vector2.RIGHT)

func play(key,p,dir=Vector2.RIGHT,scale0=1.,tilt=0.,flip=false,alpha=1.,start=0):
	triggers[key]+=1
	for i in BURSTS:
		if bank[cursor].key=="":break
		cursor=(cursor+1)%BURSTS
	var pair=bank[cursor]
	if pair.key!="":steals+=1
	cursor=(cursor+1)%BURSTS
	_bind(pair,key,scale0,alpha)
	pair.age=float(start)/LIST[key][3]
	pair.cell(start)
	_locate(pair,p+VIEW*.26,dir,tilt,flip)

func slash(p,dir,i):
	if i<4:brush.slash(p,dir,i)
	elif i==4:play("thrust",p+Vector3.UP*.72-dir3(dir)*.56,dir,1.15,0.,false,1.,2)

func dir3(v):return Vector3(v.x,0.,v.y)

func spark(at,dir,crit=false):
	play("crit-hit" if crit else "hit-spark",at,dir,1. if crit else .91)

func impact():
	triggers["impact-frame"]+=1
	screen_count=2
	var pair=bank[FLASH]
	var size=camera.get_viewport().get_visible_rect().size
	var width=camera.project_position(Vector2(size.x,0.),2.).distance_to(camera.project_position(Vector2.ZERO,2.))
	_bind(pair,"impact-frame",width/3.2,.34)
	pair.ink.global_transform=Transform3D(camera.global_basis,camera.project_position(size*.5,2.))

func advance(dt,real_dt):
	brush.advance(dt)
	clock+=real_dt
	if screen_count>0:
		screen_count-=1
		if screen_count==0:bank[FLASH].hide()
		else:bank[FLASH].cell(1)
	var live=0
	for i in BURSTS:
		var pair=bank[i]
		if pair.key=="":continue
		var spec=LIST[pair.key]
		pair.age+=dt
		var index=int(pair.age*spec[3])
		if index>=spec[2]:
			pair.hide()
			continue
		live+=1
		pair.cell(index)
		if index>spec[2]*.66:pair.opacity(pair.strength*(1.-smoothstep(spec[2]*.66,spec[2],index)))
	high_water=maxi(high_water,live)
	for i in LAMPS:
		var lamp=bank[BURSTS+i]
		if lamp.key!="":lamp.cell((int(clock*10.)+i*13)%40)
