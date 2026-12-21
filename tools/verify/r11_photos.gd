extends "res://tools/verify/r10_photos.gd"
## One set of native 1920x810 Forward+ readbacks, using the normal input
## driver. Leave the project QA quality at its default. No image compositing.
const START=Vector2(-2.6,2.35)
const NEAR=Vector3(-2.91,1.064,2.35)
const PLATE=Vector3(1.069,1.31,2.35)
var only=OS.get_environment("R11_FRAMES").split(",",false)

func take(label,center=null,distance=14.,ui=false):
	if only.size()>0 and not label.left(2) in only:return
	var a=g.cast
	var marks=[]
	for w in a.waves.active:
		if w.slot<0:continue
		marks.append([w.ordinal,snappedf(w.age,.001),w.hit_dummy,snappedf(w.back,.001),a.swords.blades[w.slot].previous])
	print("MARK ",label," ",g.ink.progress.sword," ",marks)
	await shot(label,ui,center,distance)

func run():
	if DisplayServer.get_name()=="headless" or folder.is_empty() or lite:
		push_error("R11 requires a GPU and HDSHOTS.")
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
	await _gear()
	for i in 3:await _launch(i)
	await _tells()
	await _sweeps()
	g.playing=false
	g.music.shutdown()
	for i in 7:await frame()
	check(count==(only.size() if only.size() else 16),"capture count")
	print("R11 STILLS ",count," checks=",checks," failures=",failed)
	quit(int(failed>0))

func _gear():
	stage("cliff",START)
	var h=g.ink
	g.cast.turn_toward(g.land.npcs.dummy)
	step(66)
	await take("01_悬背",NEAR,6.71)
	tap(KEY_B)
	tap(KEY_1)
	step(46)
	check(h.mode=="folio" and h.manuscript[h.chosen_item].kind=="blade","blade tab")
	tap(KEY_BRACKETRIGHT)
	step(46)
	check(g.cast.fx.style==1 and h.progress.sword=="玄岳","change from folio")
	await take("02_行囊名剑",null,14.,true)
	var e=InputEventMouseButton.new()
	e.position=h.blade_rect(2).get_center()
	e.button_index=MOUSE_BUTTON_LEFT
	e.pressed=true
	g._input(e)
	e.pressed=false
	g._input(e)
	check(g.cast.fx.style==2 and h.progress.sword=="残红","mouse selection")
	# Isolated round trip, followed by the old field-less format.
	g.savefile="user://r11-%d.json"%Time.get_ticks_usec()
	g.save_now()
	var disk=g.read_save()
	check(disk.progress.sword=="残红","disk")
	h.progress.sword="青萍"
	g.playing=false
	g._resume()
	check(h.progress.sword=="残红" and g.cast.fx.style==2 and g.cast.swords!=null,"round trip")
	disk.progress.erase("sword")
	var f=FileAccess.open(g.savefile,FileAccess.WRITE)
	f.store_string(JSON.stringify(disk))
	f.close()
	g.playing=false
	g._resume()
	check(h.progress.sword=="青萍" and g.cast.fx.style==0 and h.progress.rank=="A","old record")
	g.savefile=""

func _launch(which):
	stage("cliff",START)
	var a=g.cast
	a.turn_toward(g.land.npcs.dummy)
	step(66)
	if which>0:tap(KEY_BRACKETRIGHT)
	check(a.fx.style==which and g.sheets.brush.style==which,"matching steel")
	tap(KEY_5)
	step(125)
	key(KEY_R,true)
	step(55)
	check(a.charge==1 and a.charge_limit==3,"first")
	var pitch=(a.hero.tip-a.hero.grip).angle()
	check(a.hero.equipment==which and pitch<-.21 and a.hero.grip.x==15.,"draw from raised guard")
	if which==0:await take("03_一刃压锋",NEAR,7.3)
	step(50)
	var second=(a.hero.tip-a.hero.grip).angle()
	check(a.charge==2 and second>pitch and second<-.04 and a.hero.grip.x==9.,"elbow comes in")
	step(50)
	var third=(a.hero.tip-a.hero.grip).angle()
	check(third>second and absf(third)<.06 and a.hero.grip.x==3.,"level by third blade")
	print("STANCE ",g.ink.progress.sword," ",rad_to_deg(pitch)," ",rad_to_deg(second)," ",rad_to_deg(third)," tip=",a.hero.tip)
	check(a.charge==3,"third")
	if which==0:await take("04_三刃锁定",NEAR,7.3)
	key(KEY_R,false)
	step(18)
	if which==0:await take("05_离背破空",Vector3(-2.08,1.11,2.35),7.43)
	step(32)
	await take(["10_青萍","11_玄岳","12_残红"][which],PLATE,9.76)
	step(13)
	if which==0:await take("06_去程流丝",Vector3(2.856,1.07,2.35),5.96)
	check(a.waves.emitted==3 and a.swords.docked()==0,"three outgoing swords")
	for i in 145:
		if a.waves.active[2].hit_dummy:break
		step(1)
	check(a.waves.active[2].hit_dummy,"third contact")
	if which==0:await take("07_穿刺剑花",Vector3(6.53,1.099,2.35),6.79)
	for i in 100:
		if a.waves.active[1].back>.5:break
		step(1)
	if which==0:await take("08_化气折返",Vector3(3.207,1.32,2.35),8.77)
	for i in 95:
		if a.waves.recalled>0:break
		step(1)
	step(11)
	if which==0:await take("09_回肩凝剑",Vector3(-1.45,1.06,2.35),7.12)
	step(75)
	check(a.waves.recalled==3 and a.waves.back_hits==3 and a.swords.docked()==3,"returned")

func _tells():
	stage("cliff",Vector2(.0,.026),1)
	g.ink.equip(0)
	tap(KEY_F)
	step(18)
	tap(KEY_F)
	step(164)
	tap(KEY_1)
	step(17)
	tap(KEY_F)
	step(242)
	var a=g.cast
	check(a.duel,"Wenyan challenge")
	tap(KEY_Q)
	step(89)
	tap(KEY_5)
	step(125)
	key(KEY_R,true)
	step(153)
	check(a.foe_move=="tell" and a.foe_kind==1,"red")
	await take("13_闻砚迟红",null,14.,true)
	key(KEY_R,false)
	for i in 300:
		if a.foe_kind==0 and a._golden():break
		step(1)
	check(a.foe_kind==0 and a._golden(),"white")
	tap(KEY_E)
	step(42)
	check(a.parries==1,"white parry")
	for i in 416:
		if a.foe_move=="tell" and a.foe_kind==2 and a.foe_time>a._windup()-.131:break
		step(1)
	check(a.foe_kind==2 and a.foe_move=="tell","gold")
	await take("14_闻砚金斩",null,14.,true)

func _sweeps():
	stage("ridge",Vector2(-3.45,1.88))
	var a=g.cast
	var target=g.land.npcs.dummy
	a.turn_toward(target)
	step(48)
	for i in 4:
		tap(KEY_R)
		for j in 40:
			step(1)
			if a.cut_frame:break
		check(a.swing==i and a.struck,"normal attack "+str(i))
		step(7)
		var center=a._eye(a.pos,1.29)+Vector3.RIGHT*(.37 if i==3 else .56)
		if i==1:await take("16_纵剑回斩",center,7.09)
		if i==3:await take("15_横扫满月",center,7.63)
		step(33)
