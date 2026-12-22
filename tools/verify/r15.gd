extends "res://tools/verify/r12.gd"
func ride(gap=3.2):
	fresh(g.land.npcs.dummy-Vector2(gap,0.))
	tap(KEY_SPACE)
	sim(.36)
	check(a.riding() and a.air.active and a.swords.blades.all(func(b):return b.visible),"three spirits, one mount")

func break_chain():
	for k in 3:
		ride()
		a.equip(k)
		sim(.05)
		var before=a.air.center
		tap(KEY_R)
		check(a.air.mode=="cut" and a.state=="break" and not a.riding(),"commit")
		a.tick(1./hz,true)
		check(a.air.center.distance_to(before)<.05,"continuous start")
		sim(.11)
		tap(KEY_R)
		var frames={}
		for n in hz:
			a.tick(1./hz,true)
			if a.state!="break":break
			check(a.air.active and a.hero.atlas==a.hero.AIR,"one visible physical sword")
			frames[a.hero.frame]=true
			if a.air.caught:
				check(a.arc_height<.01,"land at catch")
				var grip=a.air.center-a.air.leading*a.air.size*.31
				check(grip.distance_to(a.hero.steel_point(false))<.011,"palm on hilt")
		check(a.air.strikes==(2 if k==2 else 1),"contact count "+str(k))
		check(a.state=="swing" and a.swing==1 and a.chain==1 and not a.air.active,"queued return")
		check(a.air.caught and frames.size()>=8,"catch precedes cancel")
		sim(.11)
		tap(KEY_R)
		sim(.35)
		check(a.swing==2,"third")
		ride(7.)
		tap(KEY_R)
		sim(.82)
		check(a.air.strikes==0 and a.state=="idle" and a.armed,"whiff recovers")

func chain():
	for n in [1,2,3]:
		ride()
		if n>1:a._grant_shield()
		key(KEY_R,true)
		sim(a.EDGES[n-1]+.018)
		check(a.charge==n and a.air.mode=="summon","earned "+str(n))
		check(a.swords.blades.filter(func(b):return b.was_lit).size()==n-1,"only extra spirits light")
		if n==1:check(a.swords.blades.all(func(b):return b.travel==0.),"all three remain on back")
		key(KEY_R,false)
		sim(.14)
		check(a.air.wave!=null and a.air.wave.slot==3 and a.swords.docked()==3,"real sword leads")
		sim(2.1)
		check(a.waves.emitted==n and a.waves.recalled==n and a.air.wave==null and a.riding() and a.air.active,"recall "+str(n))
	ride()
	tap(KEY_SHIFT)
	sim(.117)
	check(a.air.mode=="slip" and a.can_slip() and a.arc_height>1.2,"sword dodge")
	sim(.23)
	check(a.riding() and a.air.mode=="" and a.dash_rest>0.,"dodge catches")
	tap(KEY_E)
	sim(.15)
	check(a.holding and a.air.mode=="ward","guard")
	sim(.5)
	check(not a.holding and a.riding() and a.air.mode=="","ward closes")
	ride()
	tap(KEY_2)
	sim(.12)
	check(a.air.mode=="rush" and a.arc_height>1.,"rush")
	sim(.96)
	check(a.riding() and flight.late==3 and flight.cooldown>0.,"rush returns")
	tap(KEY_3)
	sim(.32)
	check(a.air.mode=="array" and a.arc_height>1.,"array")
	sim(.93)
	check(flight.heart>0. and flight.hover and a.air.active,"heart catches")
	tap(KEY_3)
	sim(1.51)
	check(flight.impacts==1 and not a.air.active,"finish")

func reserves():
	for available in [0,1,2,3]:
		a.swords.count=available
		ride()
		a._grant_shield()
		key(KEY_R,true)
		sim(1.29)
		check(a.charge==mini(3,available+1),"available blade limit")
		key(KEY_R,false)
		sim(2.3)
		check(a.waves.recalled==mini(3,available+1) and a.swords.docked()==3,"no duplicated waves")
		tap(KEY_2)
		sim(1.11)
		check(a.riding() and flight.late==3 and a.air.pursuit.size()==available,"relay")
		tap(KEY_3)
		sim(1.25)
		check(a.air.chord==maxi(1,available) and flight.heart>0.,"staggered opening")
	ride()
	tap(KEY_R)
	sim(.13)
	for j in 12:
		tap(KEY_R)
		sim(.025)
	until(func():return a.state=="swing")
	check(a.swing==1 and a.air.strikes==2,"single buffered link")
	ride()
	key(KEY_R,true)
	sim(.46)
	key(KEY_R,false)
	sim(.15)
	tap(KEY_SPACE)
	sim(1.74)
	check(not a.riding() and a.air.wave==null,"space queued over returning sword")
	ride()
	tap(KEY_SHIFT)
	sim(.057)
	tap(KEY_R)
	sim(.36)
	check(a.air.mode=="cut","air input after dodge")

func spar():
	fresh()
	a.start_duel()
	tap(KEY_SPACE)
	sim(.37)
	a.command("guard")
	sim(.1)
	a.fx.begin(0.)
	a._incoming(0,Vector2.LEFT,true,false)
	a.fx.end()
	check(a.parries==1 and a.air.mode=="ward","air parry")
	sim(.38)
	a.command("guard_up")
	sim(.32)
	a.invulnerable=0.
	a.command("tap")
	sim(.15)
	a.fx.begin(0.)
	a._incoming(2,Vector2.LEFT,true,false)
	a.fx.end()
	check(a.state=="hit" and a.air.recall>0.,"interrupted")
	sim(.42)
	check(a.air.mode=="" and not a.air.active and not a.riding(),"interrupted recall")
	a.qi=0.
	a.command("dash")
	check(a.state!="dash","qi limit")

func run():
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.set_process(false)
	a=g.cast
	flight=a.flight
	check(g.preview=="practice" and g.savefile=="" and g.settings_file=="","isolated")
	if g.riding_practice:
		var distance=a.pos.distance_to(g.land.npcs.dummy)
		check(a.prefs.path=="" and distance<4. and flight.training,"R15 starts within reach")
		hz=60
		tap(KEY_SPACE)
		sim(.41)
		tap(KEY_R)
		sim(.85)
		check(a.air.strikes>0 and a.state=="idle","first cut without walking")
		a.swords.count=3
	for rate in [30,60,144]:
		hz=rate
		break_chain()
		chain()
		print("R15 RATE ",rate," checks=",checks," failures=",failed)
	hz=60
	reserves()
	spar()
	print("R15 CHECKS ",checks," failures=",failed)
	g.playing=false
	g.leave(int(failed>0))
