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
		check(a.swords.blades.filter(func(b):return b.was_lit).size()==n,"one spirit for each edge")
		if n==1:check(a.swords.blades.filter(func(b):return b.travel==0.).size()==2,"other two remain on back")
		key(KEY_R,false)
		sim(.14)
		check(a.air.lead_wave!=null and a.air.lead_wave.slot==a.swords.order[0] and a.swords.docked()==2,"first spirit launches")
		sim(2.1)
		check(a.waves.emitted==n and a.waves.recalled==n and a.air.lead_wave==null and a.riding() and a.air.active,"recall "+str(n))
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
		check(a.charge==available,"available blade limit")
		key(KEY_R,false)
		sim(2.3)
		check(a.riding() and a.waves.recalled==available and a.swords.docked()==3,"no duplicated waves")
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
	check(not a.riding() and a.air.lead_wave==null,"space queued over returning sword")
	ride()
	tap(KEY_SHIFT)
	sim(.057)
	tap(KEY_R)
	sim(.36)
	check(a.air.mode=="cut","air input after dodge")

var chimes=[]
var cuts=[]

func record(id,_at,_gain):
	if not id.begins_with("pofeng/"):return
	if "_note" in id:chimes.append(a.elapsed)
	if "_cut" in id:cuts.append(a.elapsed)

func support():
	var rig=a.air
	var dir=a.fx.ride_axis(a.ride_dir)
	var sole=Vector3(a.pos.x,a.ground_y+.047+a.arc_height,a.pos.y)
	var gap=sole-rig.center
	var above=gap.dot(rig.UP)-gap.dot(dir)*dir.dot(rig.UP)
	var depth=[.031,.049,.027][a.fx.style]*rig.size*(1.-pow(dir.dot(rig.UP),2.))
	check(a.riding() and rig.active and rig.leading.dot(dir)>.9999 and absf(above-depth)<.001 and absf(gap.dot(dir))<rig.size*.4,"feet over the real blade")
	check(a.hero.feet[0].y==0 and a.hero.feet[1].y==0,"both boots remain planted")

func suspension():
	a.sound.connect(record)
	a.swords.pick_rng.seed=148
	for cap in [0,1,2,3]:
		a.swords.count=cap
		ride()
		a._grant_shield()
		chimes.clear()
		cuts.clear()
		key(KEY_R,true)
		var edge_times=[]
		for i in ceili(hz*1.56):
			a.tick(1./hz,true)
			support()
			if a.charge>edge_times.size():edge_times.append(a.elapsed)
			for j in 3:
				var b=a.swords.blades[a.swords.order[j]]
				check(b.was_lit==(j<a.charge) and (j<a.charge or b.travel==0.),"no unearned sword leaves the back")
		check(edge_times.size()==cap and a.charge_limit==cap,"reserve cap")
		for j in edge_times.size():check(absf(edge_times[j]-a.EDGES[j])<1./hz+.00001,"edge time")
		check(chimes.size()==(2 if cap else 0),"shield notes")
		for j in chimes.size():check(absf(chimes[j]-a.NOTES[j])<1./hz+.00001,"note time")
		var order=a.swords.order.duplicate()
		key(KEY_R,false)
		var fired={}
		for i in ceili(hz*2.15):
			a.tick(1./hz,true)
			support()
			for w in a.waves.active:
				if not w.fired:continue
				fired[w.slot]=true
				check(w.slot==order[w.ordinal] and a.swords.blades[w.slot].flight==w,"stable ownership")
		check(cuts.size()==cap and fired.size()==cap and a.waves.recalled==cap,"no missing or duplicated blade")
		for j in cuts.size():check(absf(cuts[j]-[.095,.262,.685][j])<=1./hz+.00001,"wave timing")
		check(a.waves.back_hits==cap and a.swords.docked()==3 and a.swords.blades.all(func(b):return b.travel==0.),"return contact and home")
		print("CHARGE ",hz," ",cap," ",edge_times," ",chimes," ",cuts)
	ride()
	var seen={}
	var previous=-1
	for j in 7:
		chimes.clear()
		key(KEY_R,true)
		sim(.62)
		var slot=a.swords.order[0]
		seen[slot]=true
		check(a.charge==1 and slot!=previous and chimes.size()==1 and absf(chimes[0]-.396)<=1./hz+.00001,"single chime and random slot")
		previous=slot
		check(a.swords.blades[slot].travel>.99 and a.swords.blades.filter(func(b):return b.travel==0.).size()==2,"two remain")
		key(KEY_R,false)
		sim(.14)
		check(a.air.lead_wave!=null and a.air.lead_wave.slot==slot,"locked random slot")
		sim(1.37)
	check(seen.size()==3,"each slot can lead")
	ride()
	a._grant_shield()
	key(KEY_R,true)
	sim(.941)
	tap(KEY_SHIFT)
	key(KEY_R,false)
	sim(.5)
	check(a.riding() and a.waves.emitted==0 and a.swords.blades.all(func(b):return b.travel==0. and not b.was_lit),"withdraw on dodge")
	ride()
	key(KEY_R,true)
	sim(.61)
	key(KEY_R,false)
	sim(.18)
	tap(KEY_R)
	check(a.intent.pending=="attack" and a.air.lead_wave!=null,"old return lock")
	until(func():return a.air.mode=="cut")
	check(a.waves.recalled==1,"buffered break starts after return")
	a.sound.disconnect(record)

func check_departure():
	for d in [Vector2.RIGHT,Vector2.LEFT,Vector2.DOWN,Vector2.UP]:
		fresh(Vector2(-6.36,-.35))
		a.turn_toward(a.pos+d)
		tap(KEY_SPACE)
		sim(.4)
		for slot in 3:
			# Exercise every socket's individual resting angle.
			key(KEY_R,true)
			a.swords.order.erase(slot)
			a.swords.order.push_front(slot)
			var b=a.swords.blades[slot]
			var start=b.offset
			var high=0.
			var prior=b.angle
			for tick in 39:
				a.tick(1./60.,true)
				var delta=b.offset/a.hero.pixel_size
				high=maxf(high,delta.dot(a.UP))
				check(absf(angle_difference(prior,b.angle))<.99,"guard turns without a flip")
				prior=b.angle
				if tick==20:
					check((b.offset-start).dot(a.UP)>.16 and b.travel==0. and not b.was_lit,"slide while sheathed")
				if a.elapsed>.395 and absf(delta.x)<11.:
					check(delta.dot(a.UP)>51. or b.offset.dot(a.VIEW)<.1,"blade clears face")
			var x=b.offset.x/a.hero.pixel_size
			check(absf(x)<4. if slot==0 else x*a.swords.SIDE[slot]>20.,"single hover stays on socket side")
			check(high>60. and b.travel==1. and b.was_lit,"draw above shoulder, then settle")
			key(KEY_R,false)
			sim(1.62)
		a._grant_shield()
		key(KEY_R,true)
		sim(1.52)
		for slot in 3:
			var x=a.swords.blades[slot].offset.x/a.hero.pixel_size
			check(absf(x)<4. if slot==0 else x*a.swords.SIDE[slot]>20.,"trio hover stays on socket side")
		key(KEY_R,false)
		sim(2.)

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
		suspension()
		chain()
		print("R15 RATE ",rate," checks=",checks," failures=",failed)
	hz=60
	check_departure()
	reserves()
	spar()
	print("R15 CHECKS ",checks," failures=",failed)
	g.playing=false
	g.leave(int(failed>0))
