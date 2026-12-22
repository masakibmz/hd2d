extends "res://tools/verify/journey.gd"
## Explore with the story unlock and no practice overrides.
func run():
	Input.use_accumulated_input=false
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.set_process(false)
	g.savefile=""
	g.playing=true
	g.ink.progress.merge({"quest":"q4_done","three_swords":true,"bamboo":true,"shen_lesson":"done"},true)
	for map in ["town","room","trail"]:
		g.mount(map,g.SPAWN[map])
		g.ink.explore()
		await wait_sim(40)
		var a=g.cast
		expect(not a.duel and not a.riding() and a.swords and a.swords.docked()==3,map+" on foot")
		tap(KEY_SPACE)
		await wait_sim(25)
		expect(a.riding(),map+" ride")
		tap(KEY_SPACE)
		await wait_sim(35)
		expect(not a.riding() and a.swords and a.swords.docked()==3,map+" after landing")
		tap(KEY_R)
		expect(a.armed and a.state=="swing",map+" tap")
		await wait_sim(120)
		expect(not a.armed and a.state=="idle" and a.swords.docked()==3,map+" sheathe")
		tap(KEY_E)
		expect(a.holding,map+" parry")
		await wait_sim(28)
		tap(KEY_Q)
		expect(a.vortex>0.,map+" taiji")
		await wait_sim(30)
		tap(KEY_SHIFT)
		expect(a.state=="dash",map+" dash")
		await wait_sim(35)
		tap(KEY_2)
		expect(a.flight.move=="pass",map+" pass")
		await wait_sim(60)
		expect(g.land.permitted(a.pos),map+" landing")
		tap(KEY_3)
		expect(a.flight.move=="gather",map+" open")
		await wait_sim(70)
		tap(KEY_2)
		await wait_sim(32)
		expect(a.flight.strikes==1,map+" chase")
		tap(KEY_3)
		await wait_sim(100)
		expect(a.flight.finishes==1 and a.flight.heart==0. and g.land.permitted(a.pos),map+" fall")
		tap(KEY_5)
		await wait_sim(66)
		emit(KEY_R,true)
		await wait_sim(80)
		expect(a.charge==3,map+" shield draw")
		emit(KEY_R,false)
		var cuts=[]
		for i in 120:
			step()
			if a.waves.emitted>cuts.size():cuts.append(i)
		expect(cuts.size()==3 and cuts[1]-cuts[0]>=16 and cuts[2]-cuts[1]>=18,map+" spaced cuts "+str(cuts))
		expect(a.waves.recalled==3 and a.swords.docked()==3,map+" dock")
	print("ROAM ",ok," failures=",failures)
	g.playing=false
	g.leave(int(not failures.is_empty()))
