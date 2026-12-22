extends "res://tools/verify/r10_photos.gd"
## Run with --headless --fixed-fps 60 --script tools/verify/r12.gd -- --r12-practice
const START_MARK=Vector2(-2.6,2.35)
var a
var flight
var hz=120
var dummy_hits=0

func note(id,_at,_gain):
	if id=="wood" or "_wood" in id:dummy_hits+=1

func sim(time):
	for i in ceili(time*hz):
		a.tick(1./hz,true)

func until(test,timeout=2.):
	for i in ceili(timeout*hz):
		if test.call():return true
		a.tick(1./hz,true)
	check(false,"timeout "+str([hz,a.state,flight.move,a.elapsed,flight.force,a.intent.pending]))
	return false

func fresh(at=START_MARK):
	g._release_controls()
	a.warp(at)
	a.turn_toward(g.land.npcs.dummy)
	dummy_hits=0

func open_heart():
	tap(KEY_3)
	check(flight.move=="gather","gather")
	until(func():return flight.heart>0.)
	check(flight.force==6 and flight.hover and not a.busy and a.arc_height>1.,"immediate handoff")

func test_chain():
	fresh()
	tap(KEY_2)
	check(flight.move=="pass" and a.can_slip(),"evade window")
	sim(.32)
	check(a.pos.distance_to(g.land.npcs.dummy)<1.6 and flight.late==0,"arrive before swords")
	tap(KEY_R)
	sim(.97)
	check(flight.late==3 and dummy_hits==5 and a.waves.emitted==0,"one pass + three late hits + one light")
	tap(KEY_2)
	check(flight.move=="","cooldown")
	fresh()
	open_heart()
	key(KEY_2,true)
	until(func():return flight.strikes>=2)
	key(KEY_2,false)
	sim(.52)
	check(flight.strikes==2 and flight.force==4 and flight.finishes==0 and a.state=="idle","lift stops at two")
	tap(KEY_R)
	check(flight.move=="sweep","air normal")
	sim(.156)
	tap(KEY_2)
	sim(.86)
	check(flight.strikes==3 and flight.force==3 and flight.hover,"tap resume")
	tap(KEY_3)
	tap(KEY_3)
	sim(1.59)
	check(flight.finishes==1 and flight.impacts==1 and not a.busy and a.arc_height==0. and flight.heart==0.,"early exit")
	check(flight.force==6 and a.swords.docked()==3,"training reset")
	for manual in [false,true]:
		fresh()
		open_heart()
		key(KEY_2,true)
		until(func():return flight.strikes==6,4.)
		if manual:
			tap(KEY_3)
			tap(KEY_3)
		until(func():return flight.impacts>0)
		key(KEY_2,false)
		sim(.94)
		check(flight.strikes==6 and flight.finishes==1 and flight.impacts==1 and dummy_hits==8,"end once "+str(manual))
		check(g.land.permitted(a.pos) and a.arc_height==0. and a.swords.docked()==3 and a.state=="idle","legal landing")
		print("CYCLE ",hz," manual=",manual," cuts=",flight.strikes," falls=",flight.impacts," wood=",dummy_hits," end=",a.pos)
	fresh()
	open_heart()
	key(KEY_2,true)
	until(func():return flight.strikes==1)
	tap(KEY_ESCAPE)
	var stamp=[flight.move,a.elapsed,a.pos,flight.heart,flight.force]
	for i in 14:g._process(1./hz)
	check(g.ink.mode=="settings" and stamp==[flight.move,a.elapsed,a.pos,flight.heart,flight.force],"pause")
	key(KEY_2,false)
	tap(KEY_ESCAPE)
	sim(.95)
	check(flight.strikes==1 and flight.force==5 and flight.move=="","no auto-run on resume")
	key(KEY_2,true)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	key(KEY_2,false)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	sim(.84)
	check(flight.strikes==2 and flight.force==4,"focus clears hold")
	for at in [Vector2(8.94,2.29),Vector2(7.1,4.93),Vector2(-8.78,-2.22)]:
		fresh(at)
		open_heart()
		key(KEY_2,true)
		until(func():return flight.impacts>0,6.)
		key(KEY_2,false)
		sim(.69)
		check(g.land.permitted(a.pos) and a.pos.distance_to(g.land.npcs.dummy)>.66 and a.arc_height==0.,"corner "+str(at))

func test_drawings():
	var body=a.hero
	var layout=body.ANCHORS.get_meta("sky")
	var total=0
	var used={}
	for role in body.HERO.get_animation_names():
		for j in body.HERO.get_frame_count(role):
			used[body.HERO.get_frame_texture(role,j).region]=true
	for row in layout:
		var label=String(row[0])
		var key=StringName(label.get_slice("_",0))
		var face=["front","side","back"].find(label.get_slice("_",1))
		for j in body.sprite_frames.get_frame_count(label):
			var rect=body.sprite_frames.get_frame_texture(label,j).region
			check(not used.has(rect),"reserved cell "+label)
			used[rect]=true
			body._select(key,j,face)
			var points=[]
			for k in 3:
				body.equip(k)
				check(body.grip.distance_to(body.tip)>10. and body.grip.y<0. and body.tip.y<=-1.,"edge and grip "+label)
				points.append(body.tip)
			check(points[0]!=points[2],"length of jade and scarlet "+label)
			total+=1
	print("SKY ",total," cels, ",3*total," equipment sets")
	check(total==174 and used.size()==729,"nonoverlap")
	a.equip(0)
	for hand in [0,1,2,3]:
		body._pull(3.,0.,hand)
		var axis=(body.tip-body.grip).normalized()
		var delta=body.fingers-body.grip
		check(axis.dot(delta)<-6. and absf(axis.cross(delta))<1.,"both palms behind guard")
		check(body.atlas==body.TINGMING and not body.flip_h,"native four views")
	fresh()

func test_release():
	fresh()
	tap(KEY_5)
	sim(1.08)
	key(KEY_R,true)
	sim(1.29)
	key(KEY_R,false)
	var log0=[]
	var launch=[]
	var arrival=[]
	var frames=0
	var count=0
	var heard=0
	for i in 4:
		key(KEY_R,true)
		for n in ceili(.856*hz):
			frames+=1
			a.tick(1./hz,true)
			if a.waves.emitted>launch.size():
				launch.append(snappedf(float(frames)/hz,.001))
				if count<3:
					for blade in a.waves.active:
						if blade.ordinal!=count or not blade.fired:continue
						check(is_equal_approx(a.elapsed-blade.age,[.095,.375,.685][count]),"exact beat "+str(hz))
						check(a.hero.clip==&"cleave" and a.hero.frame==[2,4,10][count],"registered pose")
						heard+=1
					count+=1
			if dummy_hits>arrival.size():arrival.append(snappedf(float(frames)/hz,.001))
		log0.append([a.state,a.charge,snappedf(a.elapsed,.01),a.waves.emitted])
		key(KEY_R,false)
	sim(2.36)
	print("REPEAT ",hz," ",log0," shots=",launch," sound=",arrival," recalled=",a.waves.recalled)
	check(heard==3 and absf(launch[1]-launch[0]-.28)<.06 and absf(launch[2]-launch[1]-.31)<.06,"perceived cadence "+str(hz))
	check(a.waves.emitted>=7 and a.waves.emitted==a.waves.recalled and a.swords.docked()==3,"repeat %d"%hz)

func test_misc():
	fresh()
	open_heart()
	sim(16.39)
	check(flight.heart==0. and flight.impacts==0 and a.arc_height==0. and not a.busy,"natural expiry")
	flight.training=false
	fresh(g.land.npcs.dummy-Vector2(1.25,0.))
	tap(KEY_3)
	check(flight.move=="gather" and flight.force==6,"free practice can open empty")
	fresh(g.land.npcs.dummy-Vector2(1.25,0.))
	tap(KEY_5)
	sim(1.25)
	print("FORCE ",flight.force," hits=",dummy_hits)
	check(flight.force==dummy_hits and flight.force>0,"contact grants")
	key(KEY_R,true)
	sim(1.32)
	key(KEY_R,false)
	sim(1.94)
	check(flight.force==6 and a.swords.docked()==3,"three + three")
	flight.training=true
	fresh()
	open_heart()
	key(KEY_2,true)
	sim(.28)
	# This assertion exercises story unlocks. Developer mode also enables swords on the ridge.
	var developer=g.prefs.values.developer
	g.prefs.values.developer=false
	g.mount("ridge",Vector2(0,4.6))
	key(KEY_2,false)
	g.prefs.values.developer=developer
	check(flight.heart==0. and flight.move=="" and g.cast.swords and g.cast.swords.docked()==3,"new district")
	g.mount("cliff",START_MARK)
	check(g.cast.flight.heart==0. and not g.cast.intent.flight and g.cast.arc_height==0.,"no inherited hold")

func test_bindings():
	var old=ConfigFile.new()
	var path=OS.get_environment("HDWORK").path_join("old-keys.cfg")
	old.set_value("game","version",1)
	old.set_value("keys","art",KEY_2)
	old.set_value("keys","taiji",KEY_3)
	old.set_value("keys","mute",KEY_G)
	check(old.save(path)==OK,"legacy file")
	var saved=g.Preferences.new()
	saved.restore(path)
	check(saved.keys.art==KEY_2 and saved.keys.taiji==KEY_3 and saved.keys.mute==KEY_G,"preserve occupied 2 / 3")
	check(saved.keys.flight!=saved.keys.ultimate and saved.keys.flight==KEY_4 and saved.keys.ultimate==KEY_6,"migrate")
	var click=InputEventMouseButton.new()
	click.position=Vector2(960.,410.)
	click.button_index=MOUSE_BUTTON_MIDDLE
	var e=InputEventKey.new()
	e.keycode=KEY_X
	check(g.prefs.rebind("flight",click)=="" and g.prefs.rebind("ultimate",e)=="","remap")
	fresh()
	tap(KEY_2)
	tap(KEY_3)
	check(a.state=="idle","release original hotkeys")
	tap(KEY_X)
	until(func():return flight.heart>0.)
	click.pressed=true
	g._input(click)
	until(func():return flight.strikes>=2)
	click.pressed=false
	g._input(click)
	sim(.6)
	check(flight.strikes==2 and flight.force==4 and not a.intent.flight,"mouse release")
	tap(KEY_X)
	sim(1.53)
	check(flight.impacts==1 and flight.heart<=0.,"second key")
	g.prefs.reset_keys()

func test_duel():
	g.mount("cliff",START_MARK)
	g.ink.explore()
	a=g.cast
	flight=a.flight
	a.start_duel()
	flight.force=0
	tap(KEY_3)
	check(flight.force==0 and not a.busy,"duel requires force")
	flight.force=flight.MAX_FORCE
	step(122)
	tap(KEY_2)
	step(124)
	check(flight.late==3 and a.enemy_hp<96. and a.world.permitted(a.pos),"sparring pass")
	tap(KEY_3)
	step(34)
	check(flight.move=="gather" and g.rig.wrist>.92 and g.music.hush>.81 and g.rig.overcast>.5,"camera catches hand")
	step(116)
	check(flight.heart>0. and a.arc_height>.95,"sparring rise")
	key(KEY_2,true)
	step(61)
	key(KEY_2,false)
	step(45)
	var left=flight.force
	check(left>0 and left<6,"mid-release")
	tap(KEY_3)
	step(73)
	check(flight.move=="fall" and g.rig.vista>.96 and g.rig.stillness>.6,"sword drop")
	step(149)
	check(flight.impacts==1 and flight.heart==0. and a.arc_height==0.,"sparring conclusion")
	check(g.rig.hush==0. and g.music.hush==0. and g.rig.vista==0. and g.rig.wrist==0. and g.rig.stillness==0. and g.rig.overcast==0.,"normal sound + camera")
	print("SPARRING hp=",a.hp," foe=",a.enemy_hp," left=",left," impacts=",flight.impacts)
	for won in [true,false]:
		g.mount("cliff",START_MARK)
		g.ink.explore()
		a=g.cast
		flight=a.flight
		a.start_duel()
		tap(KEY_3)
		step(143)
		if won:
			a.enemy_hp=1.
			tap(KEY_3)
			step(116)
		else:
			a.hp=1.
			# The opponent remains live for this whole drill.
			for i in 600:
				if a.ending():break
				step(1)
		check(a.ending() and a.victory==won,"outcome "+str(won))
		check(flight.move=="" and not flight.hover and flight.heart==0. and a.swords.docked()==3,"clear after outcome")
		step(242)
		check(g.ink.mode=="result" and not a.duel and not a.busy and not a.intent.flight,"result")
		check(g.rig.vista==0. and g.rig.in_air==0. and g.music.hush==0.,"presentation cleanup")
	g.mount("cliff",START_MARK)
	g.ink.explore()
	a=g.cast
	flight=a.flight
	a.start_duel()
	tap(KEY_3)
	step(33)
	g.mount("trail",Vector2(0.,8.))
	step(1)
	check(g.rig.hush==0. and g.music.hush==0. and not g.cast.wenyan and flight.move=="","reset from close shot")

func test_breaks():
	fresh()
	tap(KEY_3)
	sim(.67)
	key(KEY_2,true)
	until(func():return flight.strikes==1)
	key(KEY_2,false)
	sim(.43)
	check(flight.force==5 and flight.move=="","buffer during gather")
	key(KEY_2,true)
	until(func():return flight.following and not flight.hit)
	key(KEY_2,false)
	sim(.26)
	check(flight.force==4 and flight.strikes==2 and flight.move=="","cancel a held follow-up before contact")
	for i in 4:
		tap(KEY_2)
		sim(.53)
	check(flight.force==0 and flight.strikes==6 and flight.impacts==0 and flight.heart>0.,"tap spends just one, even last")
	tap(KEY_3)
	sim(1.56)
	check(flight.impacts==1 and flight.force==6 and a.state=="idle","manual empty finish")
	fresh()
	open_heart()
	key(KEY_2,true)
	until(func():return flight.strikes==5,4.)
	until(func():return flight.move=="lift" and not flight.hit)
	# Queue 3 one combat tick before the last strike. The automatic
	# condition and the key edge must select a single transition.
	until(func():return a.elapsed+1./hz>=flight.BEAT.lift[0])
	tap(KEY_3)
	sim(1.87)
	key(KEY_2,false)
	check(flight.strikes==6 and flight.finishes==1 and flight.impacts==1,"same update, single decision")
	fresh()
	open_heart()
	key(KEY_2,true)
	until(func():return flight.strikes==1)
	g.qa=false
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	var stamp=[a.pos,flight.heart,a.elapsed]
	step(150)
	check(stamp==[a.pos,flight.heart,a.elapsed],"lost focus freezes battle")
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	g.qa=true
	key(KEY_2,false)
	sim(.62)
	check(flight.force==5 and flight.move=="","no extra on focus")
	fresh()
	tap(KEY_5)
	sim(1.1)
	key(KEY_R,true)
	sim(1.28)
	check(a.hero.grip==Vector2(-3,-26) and a.hero.fingers.x<=-10 and a.hero.fingers.y<a.hero.grip.y,"pommel hand")
	key(KEY_R,false)
	until(func():return a.waves.emitted==3)
	tap(KEY_3)
	check(a.swords.docked()<3,"swords already afield")
	sim(1.68)
	check(flight.heart>0. and a.waves.emitted==3 and a.waves.recalled==3 and a.waves.back_hits==3,"separate array")
	tap(KEY_E)
	sim(.028)
	check(a.state=="guard" and not flight.hover and a.arc_height==0.,"ground parry from hover")

func run():
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.set_process(false)
	if g.preview!="practice" or not g.cast.flight.training:
		push_error("Use -- --r12-practice")
		quit(1)
		return
	check(g.savefile=="" and g.settings_file=="" and g.prefs.path=="" and g.read_save().is_empty(),"isolated entry")
	a=g.cast
	flight=a.flight
	a.sound.connect(note)
	test_drawings()
	for rate in [30,60,120,144,240]:
		hz=rate
		test_release()
		test_chain()
		await process_frame
	hz=60
	test_breaks()
	test_bindings()
	test_misc()
	test_duel()
	print("R12 CHECKS ",checks," failures=",failed)
	g.playing=false
	g.leave(int(failed>0))
