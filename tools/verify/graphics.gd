extends SceneTree
## Run with --disable-render-loop --audio-driver Dummy --script tools/verify/graphics.gd
## and append either "-- --lite" or "-- --quality". Add --soak after the
## profile for five consecutive runs in the same process. With --headless, only
## verify simulation, profile selection and recovery from idle.
## Measurements are for the offscreen viewport, not monitor presentation time.
const Game=preload("res://code/ferry.gd")
const DT=1./30.
const N=90
var game
var view:SubViewport
var lite="--lite" in OS.get_cmdline_user_args()
var gpu_enabled=DisplayServer.get_name()!="headless"
var failed=false

func _initialize():
	root.mode=Window.MODE_MINIMIZED
	call_deferred("run")

func check(ok,description):
	if not ok:
		failed=true
		push_error(description)

func frame():
	if gpu_enabled:RenderingServer.force_draw(false,DT)
	await process_frame

func key(code,pressed):
	var e=InputEventKey.new()
	e.keycode=code
	e.physical_keycode=code
	e.pressed=pressed
	game._input(e)

func sample(section):
	var vp=view.get_viewport_rid()
	var gpu=[]
	var total=0.
	var primitives=0
	var calls=0
	var origin=game.cast.pos
	for i in range(-12,N):
		# Use identical simulation time and commands across different GPUs.
		if section=="walk":
			if i==0:key(KEY_D,true)
			if i==22:
				key(KEY_D,false)
				key(KEY_A,true)
			if i==61:
				key(KEY_A,false)
				key(KEY_D,true)
			if i==82:key(KEY_D,false)
		if section=="practice":
			if i==0:key(KEY_R,true)
			if i==41:key(KEY_R,false)
		game._process(DT)
		await frame()
		if section=="walk" and i==20:
			check(game.cast.pos.distance_to(origin)>1.,"No movement")
			if lite:check(game.rig.wind.still_time<.1,"Wind did not wake on movement")
		if i<0 or not gpu_enabled:continue
		var elapsed=RenderingServer.viewport_get_measured_render_time_gpu(vp)
		gpu.append(elapsed)
		total+=elapsed
		primitives+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
		calls+=RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	if section=="practice":check(game.cast.waves.emitted>0,"Charged sword did not fire")
	if lite and section=="town":check(game.rig.wind.still_time>2.5,"Grass did not settle")
	if not gpu_enabled:
		print("SIM ",section," ",game.cast.pos)
		return
	check(root.mode==Window.MODE_MINIMIZED,"Benchmark window not minimized")
	check(total>0.,"GPU timestamps unavailable")
	gpu.sort()
	print("GPU %s n=%d mean_ms=%.2f p95_ms=%.2f primitives=%d draws=%d"%[
		section,N,total/N,gpu[floori(.95*N)],primitives/N,calls/N])
	var folder=OS.get_environment("HDSHOTS")
	if not folder.is_empty():
		check(view.get_texture().get_image().save_png(folder.path_join(section+".png"))==OK,"Capture failed")

func run():
	if gpu_enabled and not RenderingServer.get_rendering_device():
		push_error("GPU timing requires a RenderingDevice.")
		quit(1)
		return
	view=SubViewport.new()
	view.size=Vector2i(1280,540) if lite else Vector2i(1920,810)
	view.size_2d_override=Vector2i(1920,810)
	view.size_2d_override_stretch=true
	view.msaa_3d=Viewport.MSAA_2X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.own_world_3d=true
	root.add_child(view)
	if gpu_enabled:RenderingServer.viewport_set_measure_render_time(view.get_viewport_rid(),true)
	game=Game.new()
	game.qa=true
	view.add_child(game)
	game.savefile="user://graphics_test.json"
	game.set_process(false)
	check(game.rig.sun.shadow_enabled!=lite,"Wrong graphics profile")
	if lite:
		check(Engine.max_fps==30 and is_equal_approx(view.scaling_3d_scale,.75),"Wrong frame cap or scale")
		check(view.msaa_3d==Viewport.MSAA_DISABLED,"MSAA still enabled")
	print("ADAPTER ",RenderingServer.get_video_adapter_name()," size=",view.size," scale=",view.scaling_3d_scale)
	Engine.max_fps=0
	for j in 14:await frame()
	check(not game.warming,"Warmup did not finish")
	game.playing=true
	game.ink.progress.quest="q3_duel"
	game.ink.explore()
	var repeat_route="--soak" in OS.get_cmdline_user_args()
	for cycle in (5 if repeat_route else 1):
		if repeat_route:
			game.mount("town",Game.START)
			print("CYCLE ",cycle+1," nodes=",get_node_count(),
				" textures=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED),
				" buffers=",RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED))
		await route()
	game.playing=false
	game.music.shutdown()
	for j in 12:await frame()
	print("GRAPHICS " if gpu_enabled else "SIMULATION ", "FAIL" if failed else "PASS")
	quit(1 if failed else 0)

func route():
	await sample("town")
	await sample("walk")
	game.mount("town",Vector2(.25,10.5))
	game.rig.day=2
	game.rig.rain=true
	game.rig.tick(.001,game.cast.pos,true)
	await sample("river")
	game.rig.day=0
	game.rig.rain=false
	game.mount("ridge",Vector2(-2.12,1.88))
	await sample("practice")
	game.mount("room",Vector2(0,3.18))
	await sample("room")
