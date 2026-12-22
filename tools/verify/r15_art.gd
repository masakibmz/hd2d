extends "res://tools/verify/r12.gd"
# Exercise physical events through the game's bindings. Never inject a
# ward or reset combat resources in the middle of a bout.
func primary(mouse,down):
	if not mouse:
		key(KEY_R,down)
		return
	var e=InputEventMouseButton.new()
	e.button_index=MOUSE_BUTTON_LEFT
	e.position=Vector2(960,405)
	e.pressed=down
	g._input(e)

func begin_bout():
	g.mount("cliff",START_MARK)
	g.ink.explore()
	a=g.cast
	flight=a.flight
	a.start_duel()
	check(a.duel and a.wenyan and a.shield==0.,"live opponent")
	tap(KEY_SPACE)
	sim(.39)

func cast_chain(count,mouse):
	begin_bout()
	tap(KEY_5)
	check(a.art_step==0 and a.air.mode=="mantle" and a.art_cool==a.ART_COOLDOWN,"mounted 5")
	var struck=[]
	var slot_seen={}
	var sent=false
	for n in 2*hz:
		if n==roundi(hz*.19):primary(mouse,true)
		a.tick(1./hz,true)
		check(a.riding() and a.air.active and a.arc_height>.8,"continuous board on 5")
		if a.state=="art":
			check(a.hero.atlas==a.hero.AIR and not a.armed,"no hand duplicate")
			if a.cut_frame:struck.append(a.art_step)
			if struck.size()<3:check(a.shield==0.,"no early shield")
			if struck.size()==3:check(a.shield==a.SHIELD_MAX,"third strike grants")
			for j in 3:
				if a.swords.blades[j].ward_mix>.1:slot_seen[j]=true
		if a.air.mode=="summon":
			sent=true
			break
	check(sent and struck==[0,1,2] and slot_seen.size()==3 and a.charge_limit==3,"buffer into shielded draw")
	until(func():return a.charge==count)
	check(a.state=="charge" and a.riding(),"draw survives enemy")
	primary(mouse,false)
	for n in 3*hz:
		a.tick(1./hz,true)
		if a.waves.recalled==count:break
	check(a.waves.emitted==count and a.waves.recalled==count,"correct actual reserve")
	check(a.waves.landed>0 and a.enemy_hp<100. and a.foe_step>0,"real collision while opponent attacks")
	print("BOUT ",hz," mouse=",mouse," blades=",count," landed=",a.waves.landed," back=",a.waves.back_hits," ward=",a.shield," hp=",a.hp," foe=",a.enemy_hp," scars=",a.scars," riding=",a.riding())

func run():
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.set_process(false)
	a=g.cast
	flight=a.flight
	check(g.riding_practice and g.savefile=="" and g.settings_file=="","isolated")
	for rate in [30,60,144]:
		hz=rate
		cast_chain(2,true)
		cast_chain(3,false)
	hz=60
	begin_bout()
	tap(KEY_5)
	sim(.557)
	tap(KEY_SHIFT)
	sim(.5)
	check(a.shield==0. and a.riding() and a.art_cool>0.,"dodge before third, no ward")
	tap(KEY_5)
	check(a.state!="art","cooldown")
	begin_bout()
	tap(KEY_5)
	sim(.31)
	a.fx.begin(0.)
	a._incoming(2,Vector2.LEFT,true,false)
	a.fx.end()
	sim(.43)
	check(not a.riding() and a.shield==0. and a.swords.blades.all(func(b):return b.ward_mix==0.),"interrupt before third")
	begin_bout()
	tap(KEY_5)
	sim(1.32)
	check(a.riding() and a.state=="idle" and a.shield>0. and not a.armed,"finish on blade")
	primary(false,true)
	sim(.32)
	check(a.charge_limit==3,"manual draw after 5")
	primary(false,false)
	print("R15 ART ",checks," failures=",failed)
	g.playing=false
	g.leave(int(failed>0))
