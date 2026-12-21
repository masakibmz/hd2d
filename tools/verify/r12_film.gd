extends "res://tools/verify/r11_film.gd"
## One real-time take. --headless exercises the identical input timeline
## without encoding. Only the first three studies use a fixed lens.
var rehearsal=DisplayServer.get_name()=="headless"

func expose():
	if rehearsal:
		exposures+=1
		if exposures%120==0:await process_frame
	else:await super.expose()

func hear(id,_at,_volume):
	if id in ["chime1","chime2","chime3","release_wave","crosswind","undertow","array","drop","fracture","wood"]:
		print("CUE ",exposures," ",id)

func _study(i):
	stage("cliff",START,i,i==2)
	g.ink.equip(i)
	var a=g.cast
	if not a.sound.is_connected(hear):a.sound.connect(hear)
	a.turn_toward(g.land.npcs.dummy)
	step(46)
	g.ink.hide()
	_title(g.ink.progress.sword,["无名剑法","沉岳金石","绯影惊鸿"][i])
	var lead=88 if i==0 else 23
	if i!=0:
		tap(KEY_5)
		step(112)
	var release=lead+86
	var length=release+126
	for j in length:
		if i==0 and j==23:tap(KEY_5)
		if j==lead:key(KEY_R,true)
		if j==release:
			check(a.charge==3 and a.fx.style==i and a.hero.grip==Vector2(3.,-26.),"hands")
			key(KEY_R,false)
		step(2)
		_veil(j,length)
		var u=smoothstep(0.,float(release),float(j))
		if j<release+4:
			_lens(Vector3(-2.82+.33*u,1.019,2.35),7.31-2.04*u)
		else:
			var home=smoothstep(release+81.,release+122.,j)
			_lens(Vector3(2.21-3.63*home,1.032,2.35),10.049-2.96*home)
		await expose()
	check(a.waves.emitted==3 and a.waves.back_hits==3 and a.swords.docked()==3,"three waves "+heading)
	print("RETURN ",heading," ",a.waves.emitted," ",a.waves.back_hits)

func _lesson():
	stage("cliff",Vector2(2.55,2.35))
	g.ink.equip(0)
	var a=g.cast
	var f=a.flight
	f.training=true
	f.reset()
	a.turn_toward(g.land.npcs.dummy)
	step(46)
	card.hide()
	_title("御剑","松手留势")
	const LENGTH=473
	for j in LENGTH:
		match j:
			31:tap(KEY_2)
			55:tap(KEY_R)
			119:tap(KEY_3)
			207:key(KEY_2,true)
			244:key(KEY_2,false)
			271:
				check(f.strikes==2 and f.force==4,"lift stops with four")
				tap(KEY_R)
			307:tap(KEY_2)
			356:
				check(f.strikes==3 and f.hover,"resume")
				tap(KEY_3)
		step(2)
		g.veil.color.a=1.-smoothstep(0.,11.,minf(j,LENGTH-j-1))
		await expose()
	check(f.impacts==1 and f.finishes==1 and a.arc_height==0. and f.late==3,"manual finish")
	print("LIFT ",f.strikes," hits=",f.impacts," silence=",g.music.hush)

func _battle():
	stage("cliff",Vector2.ZERO,1)
	g.ink.equip(1)
	var a=g.cast
	var f=a.flight
	f.training=false
	a.start_duel()
	_title("闻砚","听潮坪")
	var parried=false
	var red=false
	var gold=false
	var opened=-1
	var attack=-1
	var impact=-1
	var phase=""
	var ran=0
	for j in 1010:
		ran=j
		if j==119:tap(KEY_Q)
		if j==164:tap(KEY_5)
		if j==226:key(KEY_R,true)
		if j==303:key(KEY_R,false)
		if a.foe_move=="tell" and opened<0:
			if a.foe_kind==1:red=true
			if a.foe_kind==0 and a._golden() and not parried:
				tap(KEY_E)
				parried=true
			if a.foe_kind==2 and not gold and a.foe_time>a._windup()-.112:
				tap(KEY_SHIFT)
				gold=true
		if opened<0 and gold and f.can_open() and a.state=="idle":
			opened=j
			tap(KEY_3)
		if attack<0 and f.heart>0. and j>opened+74:
			attack=j
			key(KEY_2,true)
		if impact<0 and (f.impacts>0 or a.ending()):
			impact=j
			key(KEY_2,false)
		step(2)
		if f.move!=phase:
			phase=f.move
			print("LINK ",j," ",phase," ",a.enemy_hp," ",a.hp," ",f.force," ",a.foe_move)
		var left=mini(1009-j,impact+68-j if impact>=0 else 1010)
		g.veil.color.a=1.-smoothstep(0.,14.,minf(j,left))
		if left<31:g.music.fade_out(smoothstep(0.,31.,left))
		await expose()
		if left<=0:break
	print("TELLS ",red," parries=",a.parries," gold=",gold," opened=",opened," attack=",attack," impact=",impact," ran=",ran)
	check(red and a.parries>0 and gold and attack>=0 and impact>attack,"Wenyan to fall")
	key(KEY_2,false)

func run():
	var folder_path=OS.get_environment("HDWORK")
	if not rehearsal:stream=FileAccess.open(folder_path.path_join("r12.mjpg"),FileAccess.WRITE)
	if not rehearsal and not stream:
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
	for i in 3:await _study(i)
	await _lesson()
	await _battle()
	g.playing=false
	g.music.shutdown()
	for i in 8:await expose()
	if stream:stream.close()
	print("R12 FILM ",exposures," frames ",checks," checks ",failed," failures")
	quit(int(failed>0))
