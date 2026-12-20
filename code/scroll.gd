extends Node
const Seal=preload("res://assets/ui/lacquer/chop.png")
var taking=false
var last_path=""
var stamp_ui:Sprite2D

func _ready():
	var preview=CanvasLayer.new()
	preview.layer=8
	add_child(preview)
	stamp_ui=Sprite2D.new()
	stamp_ui.texture=Seal
	stamp_ui.centered=false
	stamp_ui.position=Vector2(49.,702.)
	stamp_ui.scale=Vector2.ONE*(64.5/Seal.get_width())
	stamp_ui.rotation=-.031
	stamp_ui.modulate=Color(1.,1.,1.,0.)
	preview.add_child(stamp_ui)
func _fade(dt):
	var k=move_toward(stamp_ui.modulate.a,0.,dt*1.42)
	stamp_ui.modulate.a=k
func _process(dt):
	_fade(dt)
	if writer and not writer.is_alive():
		var err=writer.wait_to_finish()
		writer=null
		_complete(err)
const DIMS=Vector2i(3840,1620)
var frame:SubViewport
var eye:Camera3D
var writer:Thread
var pending_path=""
var writing=false

func setup(rig):
	# Only the shutter explicitly requests a render. No per-shot scene creation.
	frame=SubViewport.new()
	frame.size=DIMS
	frame.world_3d=rig.cam.get_world_3d()
	frame.msaa_3d=Viewport.MSAA_4X
	frame.render_target_update_mode=SubViewport.UPDATE_DISABLED
	add_child(frame)
	eye=Camera3D.new()
	eye.attributes=rig.cam.attributes
	eye.fov=rig.cam.fov
	eye.near=rig.cam.near
	eye.far=rig.cam.far
	eye.cull_mask=rig.cam.cull_mask
	eye.current=true
	frame.add_child(eye)
	var wash=ColorRect.new()
	wash.size=DIMS
	wash.material=rig.mat
	frame.add_child(wash)
	var seal=TextureRect.new()
	seal.texture=Seal
	seal.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
	seal.position=Vector2(99,1407)
	seal.size=Vector2(129,129)
	seal.modulate=Color(1.,1.,1.,.889)
	seal.rotation=-.031
	frame.add_child(seal)

func take(rig,folder=""):
	if taking or writing or not RenderingServer.get_rendering_device():return
	taking=true
	writing=true
	eye.global_transform=rig.cam.global_transform
	frame.render_target_update_mode=SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	taking=false
	if folder.is_empty():
		folder=ProjectSettings.globalize_path("res://screenshots") if OS.has_feature("editor") else OS.get_executable_path().get_base_dir().path_join("screenshots")
	DirAccess.make_dir_recursive_absolute(folder)
	var shot=Time.get_datetime_string_from_system(false,true).replace(":","-").replace(" ","_")
	var base=folder.path_join(shot)
	var path=base+".png"
	var n=1
	while FileAccess.file_exists(path):
		path=base+"_"+str(n)+".png"
		n+=1
	pending_path=path
	RenderingServer.call_on_render_thread(_request_pixels.bind(frame.get_texture().get_rid()))

func _request_pixels(texture:RID):
	var rd=RenderingServer.get_rendering_device()
	var rid=RenderingServer.texture_get_rd_texture(texture)
	var err=rd.texture_get_data_async(rid,0,_pixels_ready)
	if err!=OK:_complete.call_deferred(err)

func _pixels_ready(bytes:PackedByteArray):
	_start_write.call_deferred(bytes)

func _start_write(bytes:PackedByteArray):
	if bytes.size()!=DIMS.x*DIMS.y*4:
		_complete(ERR_INVALID_DATA)
		return
	writer=Thread.new()
	var err=writer.start(_save.bind(bytes,pending_path),Thread.PRIORITY_LOW)
	if err!=OK:
		writer=null
		_complete(err)

static func _save(bytes:PackedByteArray,path:String):
	var image=Image.create_from_data(DIMS.x,DIMS.y,false,Image.FORMAT_RGBA8,bytes)
	return image.save_png(path)

func _complete(err):
	if err==OK:
		last_path=pending_path
		stamp_ui.modulate.a=1.
		print("Photo ",last_path," ",DIMS)
	else:push_warning("Photo save failed: "+error_string(err))
	writing=false

func _exit_tree():
	if writer:writer.wait_to_finish()

