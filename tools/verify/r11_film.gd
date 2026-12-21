extends "res://tools/verify/r10_photos.gd"
## Capture under a hidden parent with r11_capture.ps1. MovieWriter keeps
## the 48 kHz audio clock. A separate offscreen viewport supplies the
## picture even when Windows stops presenting the minimized main window.
const PAPER=preload("res://code/lacquer.gd")
const START=Vector2(-2.6,2.35)
var card
var heading=""
var subheading=""
var strength=0.
var stream:FileAccess
var exposures=0

func _initialize():
	root.mode=Window.MODE_MINIMIZED
	call_deferred("run")

func expose():
	# Windows may suspend the normal draw callback for a hidden window.
	RenderingServer.force_draw(false,1./60.)
	var image=view.get_texture().get_image()
	stream.store_buffer(image.save_jpg_to_buffer(.967))
	exposures+=1
	if exposures==48:
		check(image.get_size()==view.size and image.get_pixel(480,360).g>.062,"offscreen frame")
		print("EXPOSURE ",exposures," ",image.get_size()," mode=",root.mode," pixel=",image.get_pixel(480,360))
	await process_frame

func _lettering():
	if strength<.002:return
	var hue=card._alpha(card.IVORY,strength)
	card._mist(137.,197.,297.,426.,card._alpha(card.SOOT,.69*strength))
	for j in heading.length():
		card._txt(heading[j],157.,111.+j*65.,61,hue,card.BRUSH,true,.84)
	for j in subheading.length():
		card._txt(subheading[j],95.,102.+j*27.,21,hue,card.SONG,true,.66)
	card._seal(141.,221.,29.,strength)

func _lens(center:Vector3,d:float):
	var r=g.rig
	r.cam.position=center+r.FROM*d
	r.attr.dof_blur_far_distance=d+1.87
	r.attr.dof_blur_near_distance=d-1.54

func _title(main,detail):
	heading=main
	subheading=detail
	print("CUT ",exposures," ",main," ",detail)

func _veil(frame_index,length):
	strength=smoothstep(2.,21.,frame_index)*(1.-smoothstep(104.,146.,frame_index))
	card.queue_redraw()
	g.veil.color.a=1.-smoothstep(0.,11.,minf(frame_index,length-frame_index-1.))

func _cast_blade(i):
	stage("cliff",START,[0,1,2][i],i==2)
	g.ink.equip(i)
	var a=g.cast
	a.turn_toward(g.land.npcs.dummy)
	step(51)
	g.ink.hide()
	_title(g.ink.progress.sword,g.ink.heads.blades[i].art)
	const LENGTH=312
	for j in LENGTH:
		match j:
			36:tap(KEY_5)
			97:key(KEY_R,true)
			181:
				check(a.charge==3 and a.fx.style==i,"blades")
				key(KEY_R,false)
		step(2)
		_veil(j,LENGTH)
		# A hard cut on release reveals the entire line to the post.
		if j<193:
			var drift=smoothstep(0.,168.,j)
			_lens(Vector3(-2.684+drift*.343,1.14,2.35),7.98-.671*drift)
		else:
			var home=smoothstep(262.,307.,j)
			_lens(Vector3(2.382-4.47*home,1.041,2.35),10.73-2.83*home)
		await expose()
	check(a.waves.emitted==3 and a.waves.back_hits==3 and a.swords.docked()==3,"complete "+heading)
	print("RETURN ",heading," ",a.waves.emitted," ",a.waves.back_hits," ",a.swords.docked())

func _melee():
	stage("ridge",Vector2(-3.45,1.88),0)
	g.ink.equip(0)
	var a=g.cast
	a.turn_toward(g.land.npcs.dummy)
	step(38)
	g.ink.hide()
	_title("问剑","四段连斩")
	const LENGTH=228
	for j in LENGTH:
		if j in [16,39,62,85]:tap(KEY_R)
		if j==112:key(KEY_R,true)
		if j==192:key(KEY_R,false)
		step(2)
		_veil(j,LENGTH)
		if j<201:_lens(a._eye(a.pos,1.19)+Vector3.RIGHT*.5,7.69)
		else:_lens(a._eye(a.pos,1.02)+Vector3.RIGHT*2.78,8.34)
		await expose()
	check(a.waves.emitted==3,"first chapter wave")

func _match():
	stage("cliff",Vector2.ZERO,1)
	g.ink.equip(0)
	var a=g.cast
	a.start_duel()
	g.ink.show()
	card.hide()
	_title("闻砚","听潮坪")
	var red=false
	var parried=false
	var gold=false
	var frames_left=1000
	const LENGTH=549
	for j in LENGTH:
		if j==119:tap(KEY_Q)
		if j==164:tap(KEY_5)
		if j==226:key(KEY_R,true)
		if j==303:key(KEY_R,false)
		if a.foe_move=="tell":
			if a.foe_kind==1:red=true
			if a.foe_kind==0 and a._golden() and not parried:
				tap(KEY_E)
				parried=true
			if a.foe_kind==2 and not gold and a.foe_time>a._windup()-.115:
				tap(KEY_SHIFT)
				frames_left=46
				gold=true
		step(2)
		frames_left-=1
		var left=mini(LENGTH-j-1,frames_left)
		g.veil.color.a=1.-smoothstep(0.,14.,minf(j,left))
		if left<31:g.music.fade_out(smoothstep(0.,31.,left))
		await expose()
		if left<=0:break
	print("TELLS ",red," ",a.parries," ",gold," ",a.dodge_count)
	check(red and a.parries>0 and gold,"red white gold")

func run():
	var folder_path=OS.get_environment("HDWORK")
	stream=FileAccess.open(folder_path.path_join("r11.mjpg"),FileAccess.WRITE)
	if not stream:
		quit(1)
		return
	view=SubViewport.new()
	view.size=Vector2i(1920,810)
	view.size_2d_override=view.size
	view.msaa_3d=Viewport.MSAA_2X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.own_world_3d=true
	root.add_child(view)
	g=Game.new()
	g.qa=true
	view.add_child(g)
	g.savefile=""
	g.set_process(false)
	var canvas=CanvasLayer.new()
	canvas.layer=8
	g.add_child(canvas)
	card=PAPER.new()
	canvas.add_child(card)
	card.draw.connect(_lettering)
	for i in 12:await expose()
	if g.warming:
		push_error("Opening veil did not clear")
		quit(1)
		return
	g.veil.color.a=1.
	g.playing=true
	g.ink.progress.merge({"quest":"q4_done","rank":"A","bamboo":true,"closing":true,"three_swords":true},true)
	for i in 3:await _cast_blade(i)
	await _melee()
	await _match()
	g.playing=false
	g.music.shutdown()
	for i in 8:await expose()
	stream.close()
	print("R11 FILM ",exposures," frames ",checks," checks ",failed," failures")
	quit(int(failed>0))
