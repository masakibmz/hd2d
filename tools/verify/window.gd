extends SceneTree
## Validate native window modes and settings across two separate processes.
## Run twice with the same HDWORK, adding -- restart on the second invocation.
const Game=preload("res://code/ferry.gd")
var g
var p
var h
var work=OS.get_environment("HDWORK")
var shots=OS.get_environment("HDSHOTS")
var failures=[]
var count=0
func _initialize():call_deferred("run")

func tap(k):
	for on in [true,false]:
		var e=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=on
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func click(at):
	for on in [true,false]:
		var e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT
		var ratio=minf(root.size.x/1920.,root.size.y/810.)
		e.position=at*ratio+(Vector2(root.size)-Vector2(1920,810)*ratio)*.5
		e.pressed=on
		Input.parse_input_event(e)
		Input.flush_buffered_events()

func frames(n):
	for i in n:await RenderingServer.frame_post_draw

func check(ok,label):
	count+=1
	if not ok:
		print("FAIL ",label," ",root.mode," ",root.position," ",root.size," ",p.values)
		failures.append(label)

func capture(label):
	await frames(2)
	var img=root.get_texture().get_image()
	check(img.get_size()==Vector2i(1920,810) and img.save_png(shots.path_join(label+".png"))==OK,label)
	print("WINDOW ",label," ",img.get_size()," measured FPS ",Engine.get_frames_per_second())

func run():
	var restart="restart" in OS.get_cmdline_user_args()
	var path=work.path_join("native.cfg")
	if not restart:
		var clean=Game.Preferences.new()
		clean.path=path
		clean.reset_keys()
		clean.flush()
	g=Game.new()
	g.qa=true
	g.settings_file=path
	root.add_child(g)
	g.savefile=work.path_join("native.json")
	p=g.prefs
	h=g.ink
	Input.use_accumulated_input=false
	await frames(36)
	if restart:
		check(p.values.fps and p.values.closeup and p.values.assist and not p.values.shake,"restart options")
		check(p.keys.art==KEY_6 and g.cast.assist and g.rig.closeup and not g.rig.shake_enabled,"restart hooks")
		check(g.rig.day==2 and not g.rig.rain and p.values.music==65,"restart sky & music")
		check(root.mode==Window.MODE_WINDOWED and not g.full,"saved window")
		g.playing=true
		h.explore()
		g.mount("ridge",Vector2(-2.12,1.88))
		await frames(40)
		tap(KEY_6)
		await frames(5)
		check(g.cast.state=="art","remapped key after restart")
	else:
		g.playing=true
		h.explore()
		h.progress.quest="q3_duel"
		await frames(32)
		tap(KEY_ESCAPE)
		await frames(33)
		check(h.mode=="settings","Esc")
		click(h.settings_weather_rect(3).get_center())
		check(p.values.weather==3,"click sky")
		tap(KEY_TAB)
		click(h.settings_key_rect("art").get_center())
		tap(KEY_6)
		check(p.keys.art==KEY_6,"remapped art")
		tap(KEY_TAB)
		check(h.settings_page==2,"display tab")
		var box=h.settings_slider_rect(1)
		click(box.position+Vector2(box.size.x*.65,17.))
		check(p.values.music==65,"slider")
		var geometry=Rect2i(root.position,root.size)
		var screen=DisplayServer.screen_get_size(root.current_screen)
		click(h.settings_choice_rect(0,true).get_center())
		await frames(6)
		print("WINDOW native ",root.mode," screen ",screen," window ",root.size," restore ",geometry)
		check(g.full and p.values.fullscreen and root.mode==Window.MODE_FULLSCREEN,"borderless")
		check(DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN and root.size==screen,"native dimensions")
		click(h.settings_choice_rect(4,true).get_center())
		check(g.cast.assist,"letterboxed fullscreen pointer")
		click(h.settings_choice_rect(4,false).get_center())
		check(not g.cast.assist,"letterboxed return to standard")
		if g.full:tap(KEY_F11)
		await frames(10)
		check(not p.values.fullscreen and root.mode==Window.MODE_WINDOWED and root.size==geometry.size,"restore via F11")
		print("WINDOW restored ",root.mode," geometry ",Rect2i(root.position,root.size))
		for i in [1,2,3,4]:click(h.settings_choice_rect(i,i!=2).get_center())
		tap(KEY_ESCAPE)
		check(h.mode=="explore" and p.values.fps and p.values.closeup and p.values.assist and not p.values.shake,"live options")
		await frames(355)
		await capture("月夜·近景与帧率")
		tap(KEY_ESCAPE)
		tap(KEY_TAB)
		tap(KEY_TAB)
		# Let the previous PNG readback leave the one-second FPS sample.
		await frames(330)
		await capture("设置·实测帧率")
		tap(KEY_ESCAPE)
		check(not p.dirty and FileAccess.file_exists(path),"flush")
	print("WINDOW checks=",count," restart=",restart," failures=",failures)
	g.playing=false
	g.leave(0 if failures.is_empty() else 1)
