extends "res://tools/verify/r11_photos.gd"

func run():
	only=OS.get_environment("R12_FRAMES").split(",",false)
	if DisplayServer.get_name()=="headless" or folder.is_empty() or lite:
		push_error("R12 requires a GPU and HDSHOTS.")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(folder)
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
	Engine.max_fps=0
	for i in 15:await frame()
	check(not g.warming and not g.rig.lite,"default capture")
	g.playing=true
	g.ink.progress.merge({"quest":"q4_done","rank":"A","bamboo":true,"closing":true,"three_swords":true},true)
	if not OS.has_environment("R12_CORE"):
		await _flight_gallery()
	if not OS.has_environment("R12_FLIGHT"):await _ground_gallery()
	if not only.is_empty():check(count==only.size(),"requested readbacks")
	g.playing=false
	g.music.shutdown()
	for i in 7:await frame()
	print("R12 STILLS ",count," checks=",checks," failures=",failed)
	quit(int(failed>0))

func _ground_gallery():
	await _hands()
	await _charge_gallery()
	await _tells()
	g.cast.hp=13.
	g.cast.qi=7.
	g.cast.posture=0.
	g.cast._set_foe("broken")
	g.cast.qi_wait=2.
	step(192)
	await take("15_破势",null,14.,true)
	stage("ridge",Vector2(-3.45,1.88))
	g.cast.heal()
	step(13)
	await take("16_练剑",null,14.,true)
	tap(KEY_B)
	tap(KEY_DOWN)
	step(26)
	check(g.ink.mode=="folio" and g.ink.folio_page==1,"open manual")
	await take("39_剑谱",null,14.,true)
	tap(KEY_ESCAPE)
	step(28)
	tap(KEY_ESCAPE)
	tap(KEY_TAB)
	step(33)
	check(g.ink.settings_page==1 and g.ink.mode=="settings","open bindings")
	await take("40_改键",null,14.,true)
	tap(KEY_ESCAPE)

func _hands():
	for i in 3:
		stage("cliff",Vector2(.09,5.85))
		g.ink.equip(i)
		var a=g.cast
		a.turn_toward(g.land.npcs.dummy)
		step(42)
		tap(KEY_5)
		step(122)
		key(KEY_R,true)
		step(53)
		var crop=a._point(a.pos,1.087)
		crop.x-=.16
		if i==0:await take("01_引剑",crop,4.03)
		step(52)
		if i==0:await take("02_屈肘",crop,4.03)
		step(53)
		check(a.charge==3 and a.hero.grip==Vector2(-3,-26),"guard")
		await take(["03_青萍蓄势","04_玄岳蓄势","05_残红蓄势"][i],crop,4.03)
		key(KEY_R,false)

func _charge_gallery():
	for i in 3:
		stage("cliff",START)
		g.ink.equip(i)
		var a=g.cast
		a.turn_toward(g.land.npcs.dummy)
		step(42)
		tap(KEY_5)
		step(122)
		key(KEY_R,true)
		step(158)
		key(KEY_R,false)
		step(16)
		if i==0:await take("06_斜挑",Vector3(-1.87,1.24,2.35),7.11)
		step(29)
		await take(["07_青萍回风","08_玄岳石浪","09_残红交影"][i],Vector3(1.52,1.04,2.35),11.25)
		step(26)
		if i==0:await take("10_拧身",NEAR,6.42)
		step(20)
		if i==0:await take("11_反斩",Vector3(-.93,1.24,2.35),9.58)
		step(21)
		if i==0:await take("12_剑气",Vector3(2.17,1.04,2.35),10.72)
		step(210)
		check(a.waves.emitted==3 and a.waves.back_hits==3 and a.swords.docked()==3,"return")

func _to(id,t):
	var a=g.cast
	for n in 672:
		if a.flight.move==id and a.elapsed>=t:return
		step(1)
	check(false,"missed "+id+" "+str(t))

func _flight_gallery():
	for i in 3:
		stage("cliff",Vector2(2.6,2.35),i,i==2)
		g.ink.equip(i)
		var a=g.cast
		a.flight.training=true
		a.flight.reset()
		a.turn_toward(g.land.npcs.dummy)
		step(58)
		if i==0:
			await take("17_御剑练习",null,14.,true)
			tap(KEY_2)
			step(41)
			await take("18_踏浪惊鸿",null,14.,true)
			step(16)
			await take("19_三锋追身")
			step(80)
		tap(KEY_3)
		await _to("gather",.29)
		if i==0:await take("20_并指")
		await _to("gather",.594)
		await take(["21_万剑朝宗","22_玄岳列阵","23_残红列阵"][i])
		await _to("gather",.694)
		if i==0:await take("24_落阵")
		step(79)
		if i==0:await take("25_剑心通明",null,14.,true)
		key(KEY_2,true)
		await _to("dive",.096)
		if i==0:await take("26_俯冲")
		await _to("cross",.145)
		if i==0:await take("27_穿身",null,14.,true)
		await _to("lift",.26)
		key(KEY_2,false)
		if i==0:await take("28_回挑")
		step(50)
		check(a.flight.strikes==3 and a.flight.force==3,"release after lift")
		if i==0:
			tap(KEY_R)
			step(19)
			await take("29_空中普攻",null,14.,true)
			step(66)
		tap(KEY_3)
		await _to("fall",.209)
		if i==0:await take("30_合锋")
		await _to("fall",.535)
		await take(["31_一剑开天","32_乌金","33_绯锋"][i])
		await _to("fall",.728)
		if i==0:await take("34_石破")
		await _to("fall",.847)
		await take(["35_回风","36_石浪","37_交影"][i])
		step(115)
		check(a.flight.impacts==1 and a.arc_height==0. and a.state=="idle","land")
		if i==0:await take("38_收势",null,14.,true)
