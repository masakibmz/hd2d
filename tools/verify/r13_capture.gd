extends "res://tools/verify/r11_film.gd"
## Native 60 Hz motion and simultaneous stereo Blades and Master recordings.
## Run via r13_capture.ps1 only, under the hidden parent.
var takes=[]
var current={}
var work=OS.get_environment("HDWORK")
var bus_tap=AudioEffectCapture.new()
var raw:FileAccess

func _read_mix():
	var frames=bus_tap.get_frames_available()
	if frames:raw.store_buffer(bus_tap.get_buffer(frames).to_byte_array())

func expose():
	RenderingServer.force_draw(false,1./60.)
	stream.store_buffer(view.get_texture().get_image().save_jpg_to_buffer(.94))
	exposures+=1
	await process_frame
	_read_mix()

func hear(id,_at,gain):
	if not current.is_empty() and id.begins_with("pofeng/"):
		current.events.append([exposures-current.start,id,gain])

func study(style,kind,hold,cuts):
	var miss=kind=="air"
	var mark=Vector2(-5.92,-1.17) if miss else START
	stage("cliff",mark,style,false)
	var a=g.cast
	if not a.sound.is_connected(hear):a.sound.connect(hear)
	g.ink.equip(style)
	a.turn_toward(mark+Vector2.RIGHT)
	step(22)
	g.ink.hide()
	if kind!="single":
		tap(KEY_5)
		step(117)
	for i in 96:
		step(2)
		await expose()
	check(a.fx.style==style and (a.shield>0.)==(kind!="single"),"shield + style")
	var length=hold+(143 if cuts==3 else 111)
	current={"style":style,"kind":kind,"start":exposures,"hold":hold,"frames":length,"events":[]}
	for j in length:
		if j==0:key(KEY_R,true)
		if j==hold:
			check(a.charge==(2 if kind=="cancel" else cuts),"ready "+kind)
			if kind=="cancel":tap(KEY_SHIFT)
			key(KEY_R,false)
		step(2)
		var zoom=smoothstep(0.,float(hold),float(j))
		var follow=0. if cuts==0 else smoothstep(hold+1.,hold+14.,float(j))*(1.-smoothstep(hold+86.,hold+121.,float(j)))
		_lens(Vector3(mark.x-.27+.35*zoom+4.78*follow,1.04,mark.y),lerpf(7.38-2.17*zoom,10.51,follow))
		await expose()
	check(a.waves.emitted==cuts and a.waves.recalled==cuts and a.waves.back_hits==(0 if miss else cuts),"returns "+kind)
	print("TAKE ",JSON.stringify(current))
	takes.append(current)
	current={}

func run():
	if work.is_empty() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	stream=FileAccess.open(work.path_join("frames.mjpg"),FileAccess.WRITE)
	raw=FileAccess.open(work.path_join("blades.f32"),FileAccess.WRITE)
	view=SubViewport.new()
	view.size=Vector2i(1280,540)
	view.size_2d_override=Vector2i(1920,810)
	view.size_2d_override_stretch=true
	view.msaa_3d=Viewport.MSAA_2X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.own_world_3d=true
	root.add_child(view)
	g=Game.new()
	g.qa=true
	view.add_child(g)
	g.savefile=""
	g.set_process(false)
	bus_tap.buffer_length=2.
	AudioServer.add_bus_effect(AudioServer.get_bus_index(g.music.sends.Blades),bus_tap)
	for i in 15:await expose()
	check(not g.warming and AudioServer.get_mix_rate()==48000.,"mixer and shaders ready")
	g.playing=true
	g.ink.progress.merge({"quest":"q4_done","rank":"A","bamboo":true,"closing":true,"three_swords":true},true)
	for i in 3:
		await study(i,"full",86,3)
		if OS.has_environment("R13_SMOKE"):break
		await study(i,"short",54,2)
		await study(i,"single",86,1)
		await study(i,"air",86,3)
		await study(i,"cancel",54,0)
		await study(i,"long",203,3)
	g.playing=false
	g.music.shutdown()
	for i in 8:await expose()
	check(bus_tap.get_discarded_frames()==0 and raw.get_position()>0,"continuous capture")
	print("R13 MIX frames=",exposures," samples=",raw.get_position()/8," failures=",failed)
	var out=FileAccess.open(work.path_join("takes.json"),FileAccess.WRITE)
	out.store_string(JSON.stringify(takes))
	out.close()
	stream.close()
	raw.close()
	quit(int(failed>0))
