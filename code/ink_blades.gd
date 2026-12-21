extends Node3D
## t follows the sword point. d follows the inward normal on a curved,
## world-space cutting plane. Contact tests stay in sword_waves / cast.
const BRUSH=preload("res://shaders/blade_wash.gdshader")
const DRY=preload("res://shaders/blade_wash_lite.gdshader")
const GRAIN=preload("res://assets/vfx/brush/xuan.png")
const LIVES=[.223,.247,.194,.328,.202]
const WAVE_SLOTS=12
const MELEE_SLOTS=4
const ROWS=48
const COLS=[-.21,0.,.11,.29,.5,.72,1.]
var forms:Array[ArrayMesh]=[]
var lunge:ArrayMesh
var incoming:ArrayMesh
var bank:Array[MeshInstance3D]=[]
var ages=PackedFloat32Array()
var styles=PackedInt32Array()
var active=0
var cursor=0
var uses=PackedInt32Array([0,0,0,0,0,0,0])
var style=0
var material=ShaderMaterial.new()
var guarded=false

func _path(k:int,t:float,d:float)->Vector3:
	var bulb=sin(PI*t)
	var u=2.*t-1.
	var heel=maxf(0.,d)
	match k:
		0: # Narrow rising edge. The first arc peels up off the stone.
			var a=1.43*u
			return Vector3(1.77*(cos(a)-1.)+.76*u-1.5*d,1.14+.87*sin(a)-u*.19*d,(-1.69+.29*d)*sin(a))
		1: # The backhand comes out flatter, at the sash.
			var a=1.48*u
			return Vector3(2.24*(cos(a)-1.)-1.62*d,.98+.27*u+.19*bulb,(2.28-.47*d)*sin(a))
		2: # Broad reverse diagonal. Its low wing rolls against the paving.
			var a=1.45*u
			return Vector3(2.38*(cos(a)-1.)+.95*u-2.36*d,1.28-1.05*sin(a)+.12*bulb-.11*heel,(2.82-.58*d)*sin(a))
		8: # Unchanged hostile and reflected edge
			var a=-1.55+3.11*t
			return Vector3(1.87*(cos(a)-1.)-2.06*d,.74+.46*u+.18*bulb-.28*heel,(1.93-.57*d)*sin(a))
		3: # First contact. The wrist lifts from below the belt.
			var a=-1.42+2.63*t
			return Vector3(.096+(1.54-1.07*d)*cos(a)+.18*t,
				.886+(.77+.52*t-.61*d)*sin(a),.425-.67*t-.08*bulb+.32*d)
		4: # Turn the raised blade back down through the opposing plane.
			var a=2.42-3.19*t
			return Vector3(.218+(1.421-1.19*d)*cos(a),.901+(1.373-1.04*d)*sin(a),-.18+.52*t-.14*d)
		5: # Low drive. The wake spreads to both sides of the line of force.
			return Vector3(.14+2.19*t-.48*d,.52+.091*t-.156*d,(-.45+1.11*t-.76*bulb)*(.95-.47*d)+.91*d)
		6: # Full turning cut: an oblique ellipse wrapped around the hips.
			var a=-3.05+5.39*t
			var r=2.04-1.19*d
			return Vector3(.12+cos(a)*r,.883-.266*cos(a)-.071*sin(a)+.11*d,sin(a)*r*.711)
		_: # Advancing thrust after a dash
			return Vector3(.21+2.68*t-.46*d,.68+.124*t-.52*d,-.18+.52*t+.58*d)

func _sweep(k:int)->ArrayMesh:
	var pts=PackedVector3Array()
	var uv=PackedVector2Array()
	var idx=PackedInt32Array()
	var n=COLS.size()
	for j in ROWS+1:
		var t=float(j)/ROWS
		for i in n:
			var d:float=COLS[i]
			pts.append(_path(k,t,d))
			uv.append(Vector2(d,t))
			if j==0 or i==0:continue
			var a=j*n+i
			idx.append_array(PackedInt32Array([a-n-1,a-1,a,a-n-1,a,a-n]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=pts
	arrays[Mesh.ARRAY_TEX_UV]=uv
	arrays[Mesh.ARRAY_INDEX]=idx
	var surface=ArrayMesh.new()
	surface.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return surface

func setup(lite=false):
	material.shader=DRY if lite else BRUSH
	material.render_priority=6
	material.set_shader_parameter("paper",GRAIN)
	for k in 7:forms.append(_sweep(k))
	lunge=_sweep(7)
	incoming=_sweep(8)
	for i in WAVE_SLOTS+MELEE_SLOTS:
		var n=MeshInstance3D.new()
		n.name="Stroke%d"%i
		n.layers=2
		n.mesh=forms[0]
		n.extra_cull_margin=.63
		n.material_override=material
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.hide()
		add_child(n)
		bank.append(n)
		styles.append(-1)
		ages.append(0.)

func protect(actor):
	# Project the drawn hand and body, not an estimated target point.
	# Shared by all the melee and flight surfaces, including a paused cut.
	var tell=actor.duel and actor.foe_move=="tell"
	if tell:
		var at=actor._eye(actor.enemy_pos,1.04)
		material.set_shader_parameter("guard",Vector4(at.x,at.y,at.z,1.))
		material.set_shader_parameter("tell_tip",actor.enemy.steel_point(true))
	elif guarded:material.set_shader_parameter("guard",Vector4.ZERO)
	guarded=tell
	material.set_shader_parameter("caster",actor._eye(actor.pos,1.35+actor.arc_height))

func _bind(i:int,k:int,point:Vector3,heading:Vector2):
	var mesh=bank[i]
	if styles[i]!=k:
		styles[i]=k
		mesh.mesh=incoming if k==8 else lunge if k==7 else forms[k]
	var forward=Vector3(heading.x,0.,heading.y)
	var across=forward.cross(Vector3.UP)
	if heading.x<0.:across=-across
	# On the front/back cels the wrist travels across the body. Roll the
	# vertical plane; leave the horizontal sweep parallel to the paving.
	if k in [0,3,4]:
		var roll=smoothstep(.26,1.,absf(heading.y))
		var skew=roll*(.74 if k in [0,3] else -.71)
		forward=(forward+Vector3.RIGHT*skew).normalized()
		across=forward.cross(Vector3.UP)
		if heading.x<0.:across=-across
		if roll>.5 and across.x*skew>0.:across=-across
	mesh.transform=Transform3D(Basis(forward,Vector3.UP,across),point)
	mesh.show()

func warm(at:Vector3):
	for i in bank.size():
		var k=i%7
		_bind(i,k,at,Vector2.RIGHT)
		bank[i].set_instance_shader_parameter("pass_info",Vector4(.14,.94,k,.13))
	active=WAVE_SLOTS

func end_flight(count:int):
	for i in range(count,active):bank[i].hide()
	active=count

func reset():
	for n in bank:n.hide()
	active=0
	guarded=false
	material.set_shader_parameter("guard",Vector4.ZERO)

func wave(i:int,foot:Vector3,w,strength:float,fx):
	var k=2 if w.deflected or w.hostile else w.ordinal
	_bind(i,8 if w.hostile or w.deflected else k,foot,w.axis)
	var mesh=bank[i]
	var palette=3 if w.hostile else style
	mesh.set_instance_shader_parameter("dye",Vector4(palette,k,1.,0.))
	mesh.set_instance_shader_parameter("pass_info",Vector4(w.age,strength,k,0.))
	_edge(fx,mesh,k,w.age,strength,palette,8 if w.hostile or w.deflected else k)

func slash(point:Vector3,heading:Vector2,k:int):
	var i=WAVE_SLOTS+cursor
	cursor=(cursor+1)%MELEE_SLOTS
	ages[i]=0.
	if k<4:uses[k+3]+=1
	_bind(i,k+3,point,heading)
	bank[i].set_instance_shader_parameter("dye",Vector4(style,k,1.,0.))
	bank[i].set_instance_shader_parameter("pass_info",Vector4(0.,1.,k+3,0.))

func _edge(fx,mesh,k,t,gain,palette,path=-1):
	if path<0:path=k
	# Flecks lift from the same parametric ridge as the underlying cut.
	var flying=k<3
	var q=0. if flying else clampf(t/LIVES[k-3],0.,1.)
	var push=1.-pow(1.-q,3.)
	var amount=24 if k in [2,6] else 17
	for j in amount:
		var phase=fposmod(.729*j+1.91*t,.999)
		var s=fposmod(.107+j*.618+t*(.48 if flying else 1.39),1.)
		if not flying and (s<q*q*.91 or s>.68+q*1.41):continue
		var d=(.42*phase-.09) if j%3 else -.086-.095*phase
		var point=_path(path,s,d)
		var tangent=mesh.basis*(_path(path,minf(s+.012,1.),d)-point)
		if not flying:point.x+=push*(.5 if k==7 else .175)
		var pos=mesh.transform*point
		fx.needle(pos+Vector3.UP*.28*phase*phase,tangent,phase,gain*sin(PI*s),palette,j)

func edges(fx):
	for i in range(WAVE_SLOTS,bank.size()):
		if bank[i].visible and styles[i]>=3:
			var k=styles[i]
			_edge(fx,bank[i],k,ages[i],1.-smoothstep(.23,1.,ages[i]/LIVES[k-3]),style)

func advance(dt:float):
	for i in range(WAVE_SLOTS,bank.size()):
		var mesh=bank[i]
		if not mesh.visible:continue
		var k=styles[i]
		if k<3:
			mesh.hide()
			continue
		ages[i]+=dt
		var q=ages[i]/LIVES[k-3]
		if q>=1.:mesh.hide()
		else:
			mesh.set_instance_shader_parameter("dye",Vector4(style,k,1.,0.))
			mesh.set_instance_shader_parameter("pass_info",Vector4(ages[i],1.-smoothstep(.35,1.,q),k,q))
