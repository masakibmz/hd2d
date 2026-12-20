extends CanvasLayer
const MASK=preload("res://code/cast_depth.gd")
const EDGE=preload("res://shaders/cast_edge.gdshader")
var cam:Camera3D
var body
var fallback:AnimatedSprite3D
var effect
var comp:Compositor
var view:Texture2DRD
var material:ShaderMaterial
var canvas:ColorRect

func setup(camera,hero,backup):
	cam=camera
	body=hero
	fallback=backup
	layer=2
	process_priority=520
	if RenderingServer.get_rendering_device()==null:
		set_process(false)
		return
	effect=MASK.new()
	comp=Compositor.new()
	comp.compositor_effects=[effect]
	cam.compositor=comp
	canvas=ColorRect.new()
	canvas.mouse_filter=Control.MOUSE_FILTER_IGNORE
	canvas.visible=false
	material=ShaderMaterial.new()
	material.shader=EDGE
	canvas.material=material
	add_child(canvas)

func _exit_tree():
	if is_instance_valid(cam) and cam.compositor==comp:cam.compositor=null
	if view:view.texture_rd_rid=RID()

func _process(_dt):
	if not effect or not is_instance_valid(cam) or not is_instance_valid(body):return
	if not body.is_visible_in_tree() or not cam.is_current():
		canvas.visible=false
		return
	if cam.compositor!=comp:cam.compositor=comp
	var viewport=cam.get_viewport().get_visible_rect().size
	var center=body.global_position
	var pos=cam.unproject_position(center)
	var cell_px=body.pivot.x*2.
	var width=body.pixel_size*cell_px
	# With a yawed paper silhouette the two shoulders can be half a metre
	# apart in view depth. Compare the scene to each point on the paper.
	var source_x=body.global_basis.x*width
	var source_y=-body.global_basis.y*width
	var back=cam.global_transform.basis.z
	var distance=maxf(.1,(cam.global_position-center).dot(back))
	var slope=Vector2(-source_x.dot(back),-source_y.dot(back))/distance
	var u=(cam.unproject_position(center+source_x)-pos)*(1.+slope.x)
	var v=(cam.unproject_position(center+source_y)-pos)*(1.+slope.y)
	var det=u.cross(v)
	if absf(det)<.01:
		canvas.visible=false
		return
	var z=cam.near/(cam.far-cam.near)
	var planes=Vector4(z*cam.far,z,distance,.092)
	var rid=effect.coordinates(pos/viewport,u/viewport,v/viewport,slope,planes)
	if not rid.is_valid():
		fallback.visible=true
		canvas.visible=false
		return
	if not view:
		view=Texture2DRD.new()
		view.texture_rd_rid=rid
		material.set_shader_parameter("hidden",view)
	fallback.visible=false
	material.set_shader_parameter("sprites",body.atlas)
	material.set_shader_parameter("cell",body.cell)
	material.set_shader_parameter("side",cell_px)
	material.set_shader_parameter("mirror",body.flip_h)
	var box=(u.abs()+v.abs())*(1.001/(1.-.5*(absf(slope.x)+absf(slope.y))))
	canvas.size=box
	canvas.position=pos-box*.5
	material.set_shader_parameter("solve_u",Vector2(v.y,-v.x)*box/det)
	material.set_shader_parameter("solve_v",Vector2(-u.y,u.x)*box/det)
	material.set_shader_parameter("slope",slope)
	canvas.visible=true

