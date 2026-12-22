extends "res://tools/verify/r10.gd"
## Play the first two chapters through the real dialogue and input path.
func run():
	Input.use_accumulated_input=false
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.set_process(false)
	g.savefile=OS.get_environment("HDWORK").path_join("r16-travel.json")
	var h=g.ink
	var args=OS.get_cmdline_user_args()
	g.prefs.set_value("guidance",2 if "--no-guide" in args else 1 if "--brief" in args else 0)
	tap(KEY_ENTER)
	await wait_sim(45)
	expect(g.playing and not g.prefs.values.developer and not g.cast.swords,"fresh story")
	for i in 3:
		expect(h.blade_index()==i and g.cast.fx.style==i,"starting blade "+str(i))
		tap(KEY_BRACKETRIGHT)
	# Reload a genuine partial record before starting over for the full route.
	g.mount("ridge",Vector2(0.,2.5))
	h.progress.quest="q3_duel"
	g._action("duel")
	tap(KEY_BRACKETLEFT)
	var key=InputEventKey.new()
	key.keycode=KEY_J
	expect(g.prefs.rebind("attack_alt",key)=="","bind sword")
	var cue=g.cast.lesson.ui(g.cast)
	expect(cue["keys"]==([] if g.prefs.values.guidance==2 else ["J"]),"live key stamp")
	g.prefs.reset_keys()
	tap(KEY_R)
	await wait_sim(24)
	expect(h.progress.shen_lesson=="shield","first checkpoint")
	g.playing=false
	g._resume()
	g._action("duel")
	expect(g.cast.lesson and g.cast.lesson.form=="shield" and not h.progress.bamboo,"reload next form")
	var legacy=g.read_save()
	legacy.progress.bamboo=true
	legacy.progress.three_swords=true
	legacy.progress.cliff_rank="A"
	for field in ["shen_lesson","wen_lesson","rubbing_read"]:legacy.progress.erase(field)
	var old=FileAccess.open(g.savefile,FileAccess.WRITE)
	old.store_string(JSON.stringify(legacy))
	old.close()
	g.playing=false
	g._resume()
	expect(h.progress.shen_lesson=="done" and h.progress.wen_lesson=="done" and h.progress.rubbing_read,"legacy course migration")
	g._start()
	await wait_sim(28)
	expect(h.progress.shen_lesson=="" and not g.cast.lesson,"new journey resets lessons")
	await dialogue("tea_master")
	await dialogue("taoist")
	await change("pass","ridge")
	expect(h.progress.quest=="q3_duel" and not g.cast.lesson,"explore first")
	await dialogue("swordsman")
	var a=g.cast
	await practice_course()
	if not a.lesson:
		g.prefs.set_value("developer",true)
		tap(KEY_SPACE)
		expect(not a.riding() and not a.swords,"no early ride in exam")
		g.prefs.set_value("developer",false)
		await_form(func():return not a.duel,55.)
		expect(h.mode=="result" and not h.won and not h.progress.bamboo and not h.progress.three_swords,"defeat")
		await wait_sim(30)
		tap(KEY_F)
		await wait_sim(12)
		tap(KEY_1)
		await wait_sim(12)
		expect(a.duel and not a.lesson and not a.swords and a.hp==100. and h.progress.shen_lesson=="done","retry exam only")
		for i in 3300:
			if not a.duel:break
			var to=a.enemy_pos-a.pos
			walk(to.normalized() if to.length()>1.29 else Vector2.ZERO)
			if a._golden() and a._reachable() and not a.holding:tap(KEY_E)
			elif a.can_execute():tap(KEY_F)
			elif a.foe_move!="tell" and to.length()<1.67 and i%7==0:tap(KEY_R)
			step()
		walk(Vector2.ZERO)
		expect(h.won and h.progress.bamboo and h.progress.three_swords and a.swords and h.progress.rank!="","reward")
		print("SHEN ",h.progress)
		if h.won:
			for i in 4:
				await wait_sim(18)
				tap(KEY_F)
			await wait_sim(26)
			expect(h.mode=="explore" and not h.road_open() and not h.progress.rubbing_read,"return to town")
			tap(KEY_SPACE)
			await wait_sim(24)
			expect(a.riding(),"earned ride")
			tap(KEY_SPACE)
			await wait_sim(30)
			await change("return","town")
			await dialogue("taoist")
			await change("pass","ridge")
			walk(Vector2.RIGHT)
			await wait_sim(49)
			walk(Vector2.ZERO)
			await wait_sim(12)
			navs.erase("ridge")
			await change("ascent","trail")
			if g.land.map=="trail":await climb()
			if g.land.map=="cliff":await match_and_return()
	g.playing=false
	print("R16 STORY ",ok," failures=",failures.size()," ",failures)
	g.leave(int(not failures.is_empty()))
