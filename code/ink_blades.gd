extends Node3D
## Seven fixed sweeps. X is flight, Y height, Z the depth of the cut.
## The surfaces and their single shared pipeline are made under the veil.
const BRUSH=preload("res://shaders/blade_wash.gdshader")
const GRAIN=preload("res://assets/vfx/brush/xuan.png")
const LIVES=[.207,.236,.188,.327]
const WAVE_SLOTS=12
const MELEE_SLOTS=4
const ROWS=48
const COLS=[-.12,0.,.095,.24,.48,.72,1.]
var forms:Array[ArrayMesh]=[]
var bank:Array[MeshInstance3D]=[]
var ages=PackedFloat32Array()
var styles=PackedInt32Array()
var active=0
var cursor=0
var uses=PackedInt32Array([0,0,0,0,0,0,0])

func _path(k:int,t:float,d:float)->Vector3:
	var bulge=sin(PI*t)
	var tail=maxf(0.,d)
	var u=2.*t-1.
	match k:
		0: # dry ascending stroke, long broken whiskers at its lower heel
			return Vector3(-1.18+1.63*t+.33*bulge-1.59*d,
				.082+1.46*t-.24*tail*t,-.56*u+.13*bulge+tail*.26)
		1: # counter-cut, folding upward at the head of the wake
			return Vector3(-.88+1.26*t+.43*bulge-1.38*d,
				1.79-1.71*t+.28*tail,u*.61-.09*bulge-tail*.31)
		2: # a longer sweep breaking diagonally through a bank of wash
			return Vector3(-1.81+2.34*t+.782*bulge-3.55*d,
				.044+2.21*t+tail*(.44-t*.95)+.18*tail*sin(10.*t),-.92*u+.16*sin(TAU*t)+.41*tail)
		3:
			return Vector3(-.57+2.16*t+.48*bulge-.77*d,
				.098+1.25*t+.28*d,.41-1.08*t+.24*bulge-.41*d)
		4:
			return Vector3(-.25+1.82*t+.61*bulge-.82*d,
				1.71-1.65*t-.074*d,-.63+1.52*t+.097*d)
		5:
			return Vector3(.22+2.13*t,.503+.095*t-.25*d-.017*bulge,
				.051-.052*t+.48*d)
		_:
			var a=-2.74+4.92*t
			var r=1.86-.97*d
			return Vector3(.1+cos(a)*r,.96+.79*cos(a+.88)-d*.087,sin(a)*r*.71)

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

func setup():
	var mat=ShaderMaterial.new()
	mat.shader=BRUSH
	mat.render_priority=6
	mat.set_shader_parameter("paper",GRAIN)
	for k in 7:forms.append(_sweep(k))
	for i in WAVE_SLOTS+MELEE_SLOTS:
		var n=MeshInstance3D.new()
		n.name="Stroke%d"%i
		n.layers=2
		n.mesh=forms[0]
		n.extra_cull_margin=.45
		n.material_override=mat
		n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.hide()
		add_child(n)
		bank.append(n)
		styles.append(-1)
		ages.append(0.)

func _bind(i:int,k:int,point:Vector3,heading:Vector2):
	var mesh=bank[i]
	if styles[i]!=k:
		styles[i]=k
		mesh.mesh=forms[k]
	var forward=Vector3(heading.x,0.,heading.y)
	var across=forward.cross(Vector3.UP)
	if heading.x<0.:across=-across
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

func wave(i:int,foot:Vector3,w,strength:float):
	var k=2 if w.deflected else w.ordinal
	_bind(i,k,foot,w.axis)
	bank[i].set_instance_shader_parameter("pass_info",Vector4(w.age,strength,k,0.))

func slash(point:Vector3,heading:Vector2,k:int):
	var i=WAVE_SLOTS+cursor
	cursor=(cursor+1)%MELEE_SLOTS
	ages[i]=0.
	uses[k+3]+=1
	_bind(i,k+3,point,heading)
	bank[i].set_instance_shader_parameter("pass_info",Vector4(0.,1.,k+3,0.))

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
		else:mesh.set_instance_shader_parameter("pass_info",Vector4(ages[i],1.-smoothstep(.35,1.,q),k,q))
