extends "res://tools/verify/journey.gd"
## --headless --fixed-fps 60 --script tools/verify/r10.gd [-- --lite]
## Reuse the original route finder and real input driver. Only the independent
## frame-rate cases start at fixed marks. No files from the player are read.
const POST=Vector2(-2.6,2.35)

func run():
	Input.use_accumulated_input=false
	g=Game.new()
	g.qa=true
	root.add_child(g)
	# Exercise the original progression without developer overrides.
	g.prefs.set_value("developer",false)
	g.set_process(false)
	if g.preview!="":
		var id="cliff" if g.preview=="practice" else g.preview
		expect(g.land.map==id and g.playing and g.ink.mode=="explore","preview route")
		expect(g.savefile=="" and g.prefs.path=="" and g.read_save().is_empty(),"preview isolated")
		expect((g.cast.swords!=null)==(id=="cliff"),"preview stage")
		if g.preview=="practice":expect(g.cast.pos==POST,"practice mark")
		print("PREVIEW ",g.preview," ",ok," checks ",failures)
		g.leave(int(not failures.is_empty()))
		return
	g.savefile="user://r10-check-%d.json"%Time.get_ticks_usec()
	var prior={"version":1,"map":"town","x":5.03,"z":-17.79,"hp":77.,"day":1,"rain":false,
		"progress":{"quest":"q4_done","bamboo":true,"closing":false,"pet":true,"coin":true,
		"tea_leaf":true,"rank":"S","met_tea":true}}
	var f=FileAccess.open(g.savefile,FileAccess.WRITE)
	f.store_string(JSON.stringify(prior))
	f.close()
	g.ink.show_menu(true)
	tap(KEY_F)
	await wait_sim(36)
	var h=g.ink
	expect(g.cast.hp==77. and h.progress.coin and h.progress.rank=="S","old flags")
	expect(not h.road_open() and h.progress.three_swords and not h.progress.rubbing_read and h.progress.cliff_rank=="","old defaults")
	await change("pass","ridge")
	expect(not g.land.marks.has("ascent") and g.cast.swords,"old locked north")
	await change("return","town")
	await dialogue("taoist")
	expect(h.road_open() and h.progress.quest=="q4_done","closing")
	await change("pass","ridge")
	expect(g.land.marks.has("ascent") and not g.land.dynamic.rail.visible,"unlocked north")
	# Cross beside Shen, who is a moving actor rather than a path obstacle.
	walk(Vector2.RIGHT)
	await wait_sim(49)
	walk(Vector2.ZERO)
	await wait_sim(12)
	navs.erase("ridge")
	await change("ascent","trail")
	if g.land.map=="trail":await climb()
	if g.land.map=="cliff":
		await match_and_return()
	if failures.is_empty():
		g.mount("cliff",POST)
		for hz in [30,60,120,144,240]:
			combat(hz)
			await process_frame
	g.playing=false
	print("R10 CHECKS ",ok," passed, ",failures.size()," failed ",failures)
	g.leave(int(not failures.is_empty()))

func examine_routes():
	set_nav()
	var area=g.land
	for marker in area.marks:
		var path=nav.path(g.cast.pos,marker)
		expect(nav.validate(path,marker),"walkable "+marker)
	if area.map=="cliff":
		for i in nav.points.size():
			if nav.inside(i) and nav.height[i]!=0.:
				expect(false,"nonflat court")
				break
		expect(area.permitted(Vector2.ZERO,4.7),"central radius")
	else:
		var prev=0.
		for i in 361:
			var sample=Vector2(0.,8.-.05*i)
			var height=area.floor_at(sample)
			expect(height>=prev-.00001 and height-prev<.17 and area.permitted(sample),"stairs")
			prev=height
		expect(is_equal_approx(prev,2.85),"summit")
	print("ROUTE ",area.map," ",nav.opens," samples; goals ",nav.glow)

func climb():
	var h=g.ink
	var before=h.progress.duplicate()
	examine_routes()
	expect(g.cast.swords and h.mountain_step()==1,"read rubbing first")
	await interact("kettle")
	expect("添过水" in h.memo,"kettle")
	await interact("sandals")
	expect("孙记" in h.memo,"sandals")
	await interact("summit")
	expect(not g.transition and g.land.map=="trail","study first")
	await interact("rubbing")
	tap(KEY_F)
	await wait_sim(7)
	tap(KEY_1)
	await wait_sim(8)
	tap(KEY_ESCAPE)
	await wait_sim(35)
	expect(not h.progress.rubbing_read and g.cast.swords and h.mode=="explore","cancel")
	await dialogue("rubbing",1)
	expect(not h.progress.rubbing_read,"postpone")
	await wait_sim(23)
	await dialogue("rubbing")
	await wait_sim(58)
	expect(g.cast.swords and h.progress.three_swords and h.mountain_step()==2,"learn")
	if not g.cast.swords:return
	expect(g.cast.swords.get_parent()==g.cast.hero and g.cast.swords.blades.size()==3 and g.cast.swords.docked()==3,"mount")
	tap(KEY_B)
	expect(h.manuscript.size()==3+int(before.coin)+int(before.tea_leaf) and h.manuscript[-1].kind=="rubbing","rubbing follows held items")
	tap(KEY_TAB)
	expect(h.folio_page==1,"techniques")
	tap(KEY_ESCAPE)
	await wait_sim(24)
	tap(KEY_T)
	tap(KEY_Y)
	await wait_sim(137)
	expect(g.rig.rain_f>.96 and g.rig.dusk>.96 and g.air.paving.visible,"dusk rain")
	tap(KEY_V)
	var old=g.cast.pos
	await wait_sim(8)
	expect(g.rig.photo and old==g.cast.pos,"photo")
	tap(KEY_ESCAPE)
	g.save_now()
	var disk=g.read_save()
	g.playing=false
	h.show_menu(true)
	tap(KEY_F)
	await wait_sim(31)
	expect(disk.progress.three_swords and g.cast.swords and g.cast.pos.distance_to(old)<.02,"resume trail")
	expect(h.progress.coin==before.coin and h.progress.pet==before.pet and h.progress.tea_leaf==before.tea_leaf and h.progress.rank==before.rank,"resume first chapter")
	await change("summit","cliff")

func match_and_return():
	var h=g.ink
	var grade=h.progress.rank
	examine_routes()
	expect(g.cast.swords and g.cast.wenyan,"different opponent")
	if not g.cast.swords:return
	await interact("dummy")
	expect("回穿" in h.memo,"practice hint")
	await interact("swordsman")
	expect(h.speaker=="wenyan","name")
	tap(KEY_F)
	await wait_sim(8)
	tap(KEY_1)
	await wait_sim(8)
	tap(KEY_F)
	await wait_sim(9)
	var a=g.cast
	expect(a.duel and a.swords.docked()==3,"duel start")
	await practice_course()
	var forms=[]
	for i in 2200:
		if not a.duel:break
		if a.foe_move=="tell" and (forms.is_empty() or forms[-1]!=a.foe_kind):forms.append(a.foe_kind)
		step()
		if i%60==0:await process_frame
	expect(forms.slice(0,4)==[3,1,0,2],"tide rhythm")
	expect(h.mode=="result" and not h.won and h.speaker=="wenyan" and a.hp==100.,"loss")
	if h.mode!="result":return
	tap(KEY_F)
	await wait_sim(9)
	tap(KEY_1)
	await wait_sim(12)
	expect(a.duel and a.enemy_hp==100. and a.swords.docked()==3,"rematch")
	await wait_sim(104)
	tap(KEY_Q)
	await wait_sim(44)
	expect(a.waves.sent_back==1 and a.swords.docked()==3,"independent reflection")
	await wait_sim(20)
	tap(KEY_5)
	await wait_sim(65)
	emit(KEY_R,true)
	await wait_sim(79)
	expect(a.charge==3 and a.shield>0.,"duel three")
	emit(KEY_R,false)
	await wait_sim(69)
	expect(a.waves.emitted==3 and a.waves.back_hits>0,"duel hits")
	for i in 3500:
		if not a.duel:break
		if a.can_execute():tap(KEY_F)
		elif a._golden() and a._reachable() and not a.holding:tap(KEY_E)
		elif a.foe_move=="tell" and a.foe_kind==2 and a.foe_time>a._windup()-.15 and a.state!="dash":tap(KEY_SHIFT)
		elif a.foe_move=="tell" and a.foe_kind==3 and a.foe_time>a._windup()-.079:tap(KEY_Q)
		elif a.foe_move!="tell" and i%8==0 and a.pos.distance_to(a.enemy_pos)<2.04:tap(KEY_R)
		walk((a.enemy_pos-a.pos).normalized() if a.pos.distance_to(a.enemy_pos)>1.38 else Vector2.ZERO)
		step()
		if i%60==0:await process_frame
	walk(Vector2.ZERO)
	print("WENYAN ",forms," result=",h.won," ",h.rank," HP=",a.hp," parries=",a.parries," returns=",a.waves.back_hits)
	expect(h.won and h.speaker=="wenyan" and h.progress.cliff_rank!="","victory")
	expect(h.progress.bamboo and h.progress.rank==grade and h.progress.quest=="q4_done","independent rank")
	if not h.won:return
	tap(KEY_F)
	await wait_sim(8)
	tap(KEY_F)
	await wait_sim(45)
	g.save_now()
	var disk=g.read_save()
	expect(disk.map=="cliff" and disk.progress.cliff_rank==h.progress.cliff_rank,"cliff record")
	g.playing=false
	h.show_menu(true)
	tap(KEY_F)
	await wait_sim(26)
	expect(h.mountain_step()==3 and g.cast.swords.docked()==3,"cliff reload")
	await change("foothill","trail")
	expect(g.cast.swords and g.land.permitted(g.cast.pos),"return to trail")
	await change("downhill","ridge")
	expect(g.cast.swords and g.cast.enemy and not g.cast.wenyan,"Shen unchanged")
	walk(Vector2.LEFT)
	await wait_sim(58)
	walk(Vector2.ZERO)
	await wait_sim(11)
	await change("return","town")
	expect(h.progress.cliff_rank!="" and h.progress.rank==grade and g.cast.swords and g.cast.swords.docked()==3,"town keeps earned swords")
	await change("enter","room")
	expect(g.cast.swords and h.progress.three_swords,"room keeps earned swords")
	await change("exit","town")

func combat(hz):
	var a=g.cast
	var dt=1./hz
	var w=a.waves
	for n in [1,2,3]:
		a.warp(POST)
		g.ink.explore()
		if n>1:
			tap(KEY_5)
			for i in ceili(1.08*hz):step(dt)
			expect(a.shield==24.,"shield")
		emit(KEY_R,true)
		for i in ceili(([1.49,.87,1.31][n-1])*hz):step(dt)
		expect(a.charge==n and a.swords.docked()==3,"blades %d"%n)
		var before=cues.get("wood",0)
		emit(KEY_R,false)
		var paused=false
		var frozen=false
		var early=false
		var gaps=0
		for i in ceili(2.24*hz):
			step(dt)
			gaps=maxi(gaps,3-a.swords.docked())
			if w.emitted==n and not paused and n==3:
				paused=true
				var at=w.active[0].p
				var sword=a.swords.blades[0].global_transform
				tap(KEY_ESCAPE)
				for j in 17:step(dt)
				expect(g.ink.mode=="settings" and at==w.active[0].p and a.swords.blades[0].global_transform.is_equal_approx(sword),"pause %d"%hz)
				tap(KEY_ESCAPE)
			if n==3 and not frozen and w.active.size()>0 and w.active[0].back>.26:
				frozen=true
				var b=a.swords.blades[w.active[0].slot]
				var held=b.global_transform
				tap(KEY_ESCAPE)
				for k in 9:step(dt)
				expect(held.is_equal_approx(b.global_transform),"return freeze")
				tap(KEY_ESCAPE)
			if w.emitted<n and w.recalled>0:early=true
		expect(not early and gaps==n and w.emitted==n,"gaps %d"%n)
		if n==3:expect(frozen,"return freeze exercised")
		expect(w.recalled==n and w.back_hits==n and w.active.is_empty() and a.swords.docked()==3,"returns %d"%n)
		expect(cues.get("wood",0)-before==2*n,"wood %d"%n)
	# Fire with our back to the post, recall from maximum reach and move.
	a.warp(Vector2(5.31,-.51))
	walk(Vector2.LEFT)
	emit(KEY_R,true)
	for i in ceili(.55*hz):step(dt)
	emit(KEY_R,false)
	for i in ceili(.22*hz):step(dt)
	walk(Vector2.DOWN)
	for i in ceili(1.65*hz):step(dt)
	walk(Vector2.ZERO)
	expect(w.emitted==1 and w.recalled==1 and w.back_hits==0,"range")
	# Repeated buffered release from maximum range must never double-book
	# one shoulder slot or create an invisible second projectile.
	a.warp(POST)
	tap(KEY_5)
	for i in ceili(hz*1.1):step(dt)
	emit(KEY_R,true)
	for i in ceili(hz*1.29):step(dt)
	emit(KEY_R,false)
	for n in 4:
		emit(KEY_R,true)
		for i in ceili(hz*.856):
			step(dt)
			var slots={}
			for q in w.active:
				if q.slot<0:continue
				if slots.has(q.slot):expect(false,"duplicate")
				slots[q.slot]=true
			expect(slots.size()+a.swords.docked()==3,"conservation")
		emit(KEY_R,false)
	for i in ceili(2.36*hz):step(dt)
	expect(w.emitted>=7 and w.emitted==w.recalled and a.swords.docked()==3,"repeat")
	a.warp(POST)
	emit(KEY_R,true)
	for i in ceili(.65*hz):step(dt)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	emit(KEY_R,false)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	for i in ceili(.47*hz):step(dt)
	expect(w.emitted==0 and a.swords.docked()==3 and a.state=="idle","release")
	print("SWORDS ",hz," Hz cumulative checks ",ok," failures ",failures.size())
