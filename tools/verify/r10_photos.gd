extends SceneTree
## Forward+ readbacks. Use --disable-render-loop --audio-driver Dummy.
## A close photo changes the lens only. All attacks use the production input path.
const Game=preload("res://code/ferry.gd")
const DT=1./120.
var g
var view:SubViewport
var folder=OS.get_environment("HDSHOTS")
var lite="--lite" in OS.get_cmdline_user_args()
var checks=0
var failed=0
var count=0

func _initialize():
	root.mode=Window.MODE_MINIMIZED
	call_deferred("run")

func check(ok,label):
	checks+=1
	if not ok:
		failed+=1
		push_error(label)

func frame():
	RenderingServer.force_draw(false,DT)
	await process_frame

func key(k,down):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=down
	g._input(e)

func tap(k):
	key(k,true)
	key(k,false)

func step(n):
	for j in n:g._process(DT)

func stage(id,at,day=0,rain=false):
	g.prefs.sky(day,rain)
	g.mount(id,at)
	g.ink.explore()
	g.ink.title_age=20.
	g.ink.memo_age=20.
	g.ink.tail=1.
	g.ink.prompt_tail=1.
	g.ink.duel_fade=0.
	g.ink.show()
	g.rig.shake=0.
	step(59)
	check(g.cast.pos.distance_to(at)<.001,"Bad photo position "+id)

func shot(label,ui=false,center=null,distance=14.):
	g.ink.visible=ui
	var r=g.rig
	if center!=null:
		r.cam.position=center+r.FROM*distance
		r.attr.dof_blur_far_distance=distance+1.79
		r.attr.dof_blur_near_distance=distance-1.48
	g.ink.queue_redraw()
	await frame()
	await frame()
	var image=view.get_texture().get_image()
	check(image.get_size()==view.size and image.save_png(folder.path_join(label+".png"))==OK,label)
	var a=g.cast
	print("R10 FRAME ",label," ",g.land.map," ",a.pos," ",a.state," ",a.charge," ",a.waves.emitted,
		" ",a.swords.docked() if a.swords else -1," ",a.waves.back_hits," ",a.foe_move," ",a.foe_kind)
	g.ink.show()
	count+=1

func _maps():
	stage("ridge",Vector2(0.,-4.62))
	check(g.near=="ascent","north gate")
	await shot("01_竹林北口",true)
	stage("trail",Vector2(0.,5.63))
	await shot("02_出镇山阶")
	stage("trail",Vector2(-1.39,.167))
	await shot("03_残碑亭午后")
	stage("trail",Vector2(-2.62,-.57),1,false)
	await shot("04_破檐斜照",false,Vector3(-3.,3.11,-2.04),11.42)
	stage("trail",Vector2(1.672,-.429),2,true)
	await shot("05_山亭雨夜")
	stage("trail",Vector2(-2.75,-.66),0,true)
	check(g.near=="rubbing","reach rubbing")
	tap(KEY_F)
	step(192)
	await shot("06_对照残拓",true)
	tap(KEY_F)
	step(22)
	tap(KEY_1)
	step(24)
	tap(KEY_F)
	step(23)
	tap(KEY_F)
	step(124)
	check(g.ink.progress.rubbing_read and g.cast.swords!=null,"read rubbing by input")
	await shot("07_剑意化三",true)
	stage("cliff",Vector2(0.,2.82))
	await shot("08_听潮坪午后")
	stage("cliff",Vector2(.83,-3.41),1)
	await shot("09_松涛暮色")
	stage("cliff",Vector2(-2.52,.77),2,true)
	await shot("10_云崖雨夜")
	stage("cliff",Vector2(.15,1.21),1,true)
	await shot("11_湿石烟雨")
	stage("trail",Vector2(.58,-6.873),0,true)
	await shot("34_北坡入雾")
	stage("trail",Vector2(3.231,-.476),1,false)
	await shot("35_茶火与草鞋",false,Vector3(3.43,2.49,-.74),9.86)
	stage("cliff",Vector2(1.975,-3.79),0,false)
	await shot("36_断崖远岫")

func _swords():
	stage("cliff",Vector2(-2.6,2.35))
	var a=g.cast
	a.turn_toward(g.land.npcs.dummy)
	step(51)
	var p=Vector3(-2.95,1.,2.35)
	await shot("12_悬背待机",false,p,6.44)
	await shot("13_木桩起势",true)
	key(KEY_R,true)
	step(84)
	check(a.charge==1 and a.charge_limit==1,"one without shield")
	await shot("14_无盾一响",true,p,7.15)
	key(KEY_R,false)
	step(38)
	await shot("15_一剑出背",false,Vector3(-.61,.942,2.35),7.91)
	step(162)
	tap(KEY_5)
	step(125)
	check(a.shield>0.,"shield")
	key(KEY_R,true)
	step(55)
	await shot("16_一刃",false,p,7.76)
	step(50)
	await shot("17_二刃",false,p,7.76)
	step(51)
	check(a.charge==3,"three blades")
	await shot("18_三刃亮锋",true,p,7.76)
	key(KEY_R,false)
	step(40)
	check(a.waves.emitted==4 and a.swords.docked()==0,"three airborne")
	await shot("19_三剑离背",false,Vector3(.135,.953,2.35),8.34)
	step(26)
	await shot("20_三剑去程",true,Vector3(2.34,.944,2.35),10.54)
	step(55)
	await shot("21_斩桩折锋",false,Vector3(6.45,1.03,2.35),7.98)
	step(45)
	await shot("22_回锋穿桩",false,Vector3(3.34,1.06,2.35),10.16)
	step(27)
	await shot("23_弧线归剑",false,Vector3(.21,1.15,2.35),8.75)
	step(58)
	check(a.swords.docked()==3 and a.waves.back_hits==4,"all returned")
	await shot("24_三剑归位",false,Vector3(-2.03,1.,2.35),6.44)
	tap(KEY_B)
	step(31)
	await shot("25_四岳残拓",true)
	tap(KEY_TAB)
	step(31)
	await shot("26_剑谱",true)
	tap(KEY_TAB)
	step(31)
	await shot("37_第二章纪事",true)
	tap(KEY_ESCAPE)

func _duel():
	stage("cliff",Vector2(.0,.026),1)
	tap(KEY_F)
	step(18)
	tap(KEY_F)
	step(164)
	await shot("27_拓碑人",true)
	tap(KEY_1)
	step(17)
	tap(KEY_F)
	step(162)
	var a=g.cast
	check(a.duel and a.foe_move=="tell" and a.foe_kind==3,"wenyan opening")
	await shot("28_听潮问剑",true)
	step(80)
	tap(KEY_Q)
	step(48)
	await shot("29_太极还潮",true)
	step(41)
	tap(KEY_5)
	step(125)
	key(KEY_R,true)
	step(153)
	await shot("30_迟红听鸣",true)
	key(KEY_R,false)
	step(39)
	await shot("31_御剑对拆",true)
	for i in 260:
		if a.foe_move=="tell" and a.foe_kind==0 and a._golden():break
		step(1)
	check(a.foe_kind==0 and a._golden(),"quick white")
	await shot("32_贴身读招",true)
	tap(KEY_ESCAPE)
	step(38)
	await shot("33_切磋设置",true)
	tap(KEY_ESCAPE)
	tap(KEY_E)
	step(42)
	check(a.parries==1,"parry")
	await shot("38_借势卸白",true)
	for i in 416:
		if a.foe_move=="tell" and a.foe_kind==2 and a.foe_time>a._windup()-.131:break
		step(1)
	check(a.foe_kind==2 and a.foe_move=="tell","gold")
	await shot("39_金招将至",true)

func _strip():
	# Native simulation samples, no image interpolation or compositing.
	g.ink.progress.three_swords=true
	stage("cliff",POST)
	var dir=folder.path_join("逐帧")
	DirAccess.make_dir_recursive_absolute(dir)
	var samples=[]
	var a=g.cast
	a.turn_toward(g.land.npcs.dummy)
	step(63)
	g.ink.hide()
	for i in 218:
		match i:
			12:key(KEY_R,true)
			31:key(KEY_R,false)
			86:tap(KEY_5)
			116:key(KEY_R,true)
			158:key(KEY_R,false)
		step(4)
		var r=g.rig
		var d=10.27
		r.cam.position=Vector3(2.017,.958,2.35)+r.FROM*d
		r.attr.dof_blur_far_distance=d+1.79
		r.attr.dof_blur_near_distance=d-1.48
		await frame()
		var file=dir.path_join("%03d.jpg"%i)
		check(view.get_texture().get_image().save_jpg(file,.924)==OK,"save frame")
		samples.append([a.swords.docked(),a.charge,a.waves.emitted,a.waves.back_hits,snappedf(a.shield_time,.1)])
	var log=FileAccess.open(dir.path_join("frames.js"),FileAccess.WRITE)
	log.store_string("const frames="+JSON.stringify(samples)+";")
	log.close()
	check(a.waves.emitted==4 and a.swords.docked()==3 and a.waves.back_hits==4,"strip end")
	print("STRIP ",samples.size()," frames @ 30")

const POST=Vector2(-2.6,2.35)
func _performance():
	var vp=view.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp,true)
	g.ink.progress.three_swords=true
	for sample in ["trail","cliff","practice","duel"]:
		stage("trail" if sample=="trail" else "cliff",Vector2(-.46,.56) if sample=="trail" else POST,2,true)
		if sample=="duel":g.cast.start_duel()
		var gpu=[]
		var total=0.
		for i in range(-14,120):
			if sample in ["practice","duel"]:
				if i==0:tap(KEY_5)
				if i==31:key(KEY_R,true)
				if i==71:key(KEY_R,false)
			g._process(1./30.)
			await frame()
			if i>=0:
				var ms=RenderingServer.viewport_get_measured_render_time_gpu(vp)
				gpu.append(ms)
				total+=ms
		gpu.sort()
		check(total>0.,"timestamps")
		print("GPU %s n=120 mean_ms=%.2f p95_ms=%.2f emitted=%d"%[sample,total/120.,gpu[114],g.cast.waves.emitted])

func run():
	if DisplayServer.get_name()=="headless" or folder.is_empty():
		push_error("Set HDSHOTS and run with GPU.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(folder)
	view=SubViewport.new()
	view.size=Vector2i(1280,540) if lite else Vector2i(1920,810)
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
	Engine.max_fps=0
	for i in 15:await frame()
	check(not g.warming,"startup")
	g.playing=true
	g.ink.progress.merge({"quest":"q4_done","rank":"A","bamboo":true,"closing":true,"three_swords":true},true)
	if "--bench" in OS.get_cmdline_user_args():
		await _performance()
	elif "--strip" in OS.get_cmdline_user_args():
		await _strip()
	else:
		await _maps()
		await _swords()
		await _duel()
	g.playing=false
	g.music.shutdown()
	for i in 7:await frame()
	print("R10 PHOTOS frames=",count," checks=",checks," failures=",failed)
	quit(int(failed>0))
