extends SceneTree
## 按实际移动、选项与按键跑完一轮，从初见、切磋落败、重试到终章。
## End to end mechanics: route over the actual collision mesh without teleporting the character.
const Game=preload("res://code/ferry.gd")
var g
var folder
var navs={}
var nav
var down={}
var ok=0
var failures=[]
var t=0.
var total_distance=0.
var stepn=0
var cues={}
var shots=[]
var testdir=""
func _initialize():
	call_deferred("run")
func expect(x,line):
	if x:ok+=1
	else:
		failures.append(line)
		print("BAD ",line," ",g.land.map," ",g.cast.pos," near ",g.near," mode ",g.ink.mode)
func emit(k,on):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=on
	e.echo=false
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	down[k]=on
func tap(k):
	emit(k,true)
	emit(k,false)
func walk(v):
	var mask={KEY_A:v.x<-.37,KEY_D:v.x>.37,KEY_W:v.y<-.37,KEY_S:v.y>.37}
	for i in mask:
		if down.get(i,false)!=mask[i]:emit(i,mask[i])
func step(dt=1./60.):
	var q=g.cast.pos
	g._process(dt)
	total_distance+=q.distance_to(g.cast.pos)
	t+=dt
	stepn+=1
func wait_sim(n):
	for i in n:
		step()
		if i%15==14:await process_frame
func rest(n):
	for i in n:await process_frame
func pose(label):
	await RenderingServer.frame_post_draw
	var img=root.get_texture().get_image()
	img.save_png(folder.path_join(label+".png"))
	print("RECORD ",label," ",g.land.map," ",g.cast.pos," ",g.ink.progress.quest," ",g.near," ",g.ink.mode)
	shots.append(label)
func set_nav():
	if not navs.has(g.land.map):
		var source=get_script().resource_path.get_base_dir().path_join("navigator.gd")
		navs[g.land.map]=load(source).new().prepare(g.land,g.cast.pos,.122,.337)
	nav=navs[g.land.map]
func sounds(id,_a,_db):
	if id.begins_with("pofeng/") and "_wood" in id:id="wood"
	cues[id]=1+cues.get(id,0)
func go(key):
	set_nav()
	if not g.cast.sound.is_connected(sounds):g.cast.sound.connect(sounds)
	print("GO ",key," ",g.cast.pos," time ",snappedf(t,.01))
	for attempt in 4:
		var path=nav.path(g.cast.pos,key)
		if key in ["grocer","temple_cat","taoist"]:print("route ",path)
		if path.is_empty():
			print("Path empty ",key," retry ",attempt)
			walk(Vector2(0,1))
			await wait_sim(4)
		for j in range(1,path.size()):
			var maxlen=roundi(path[j].distance_to(g.cast.pos)/2.10*60.)+55
			for z in maxlen:
				var move=path[j]-g.cast.pos
				var left=move-g.cast.speed*.0445
				if left.length()<.07:break
				walk(left.normalized())
				step()
				if stepn%12==0:await process_frame
				if g.ink.blocked or g.transition:break
			walk(Vector2.ZERO)
			await wait_sim(10)
			if g.near==key:break
		walk(Vector2.ZERO)
		await wait_sim(13)
		if g.near==key:break
		if g.near=="swordsman" and key=="return":
			walk(Vector2.DOWN)
			await wait_sim(16)
			walk(Vector2.ZERO)
			await wait_sim(13)
	expect(g.near==key,"route_"+key)
	return g.near==key
func interact(key):
	await go(key)
	tap(KEY_F)
	await wait_sim(4)
func dialogue(key,pick=0):
	await interact(key)
	expect(g.ink.mode=="talk" and g.ink.speaker==key,"begin_"+key)
	for j in range(10):
		if g.ink.mode!="talk":break
		if g.ink.options.size()>0:
			tap(KEY_1+pick)
		else:tap(KEY_F)
		await wait_sim(5)
	expect(g.ink.mode=="explore","finished_"+key)
	await wait_sim(12)
func change(key,id):
	await interact(key)
	await settle(id)
func settle(id):
	for j in 180:
		if not g.transition:break
		step(.02)
		await process_frame
	expect(not g.transition and g.land.map==id and g.veil.color.a<.02,"transition_"+id)
	await wait_sim(27)
	if not g.cast.sound.is_connected(sounds):g.cast.sound.connect(sounds)
func read_book(item,size,check_skills=false):
	var start=g.cast.pos
	tap(KEY_B)
	await wait_sim(23)
	var h=g.ink
	expect(h.mode=="folio" and h.manuscript.size()==size and h.manuscript[h.chosen_item].kind==item,"opened_"+item)
	await pose("bag_"+item)
	if check_skills:
		tap(KEY_TAB)
		await wait_sim(16)
		expect(h.folio_page==1,"skill_change")
		await pose("parry_manual")
		tap(KEY_S)
		expect(h.folio_page==2,"journal")
		await wait_sim(18)
		await pose("journal")
		tap(KEY_S)
		expect(h.folio_page==0 and h.chosen_item==size-1,"return_bag")
	tap(KEY_ESCAPE)
	await wait_sim(18)
	expect(h.mode=="explore" and g.cast.pos.distance_to(start)<.01,"folio_exit_"+item)
func await_form(predicate,seconds=5.):
	for i in int(seconds*60):
		if predicate.call():return true
		step()
	expect(false,"timeout "+str(g.cast.battle_ui().get("lesson",{})))
	return false

func practice_course():
	var a=g.cast
	var h=g.ink
	var name="wen_lesson" if a.wenyan else "shen_lesson"
	var course=a.Lessons.SKY if a.wenyan else a.Lessons.GROUND
	var start=h.progress.duplicate()
	for form in course:
		if not a.lesson or a.lesson.form!=form:
			expect(false,"missing "+form)
			return
		var guidance=g.prefs.values.guidance
		var cue=a.lesson.ui(a)
		expect(cue["keys"].is_empty()==(guidance==2),"prompt mode "+form)
		expect(a.lesson.delay==0. and not a.lesson.passed,"direct control "+form)
		print("FORM ",form," ",a.lesson.hint(a))
		match form:
			"blade":
				tap(KEY_SPACE)
				tap(KEY_2)
				expect(not a.riding() and not a.swords,"story ground only")
				tap(KEY_R)
				await wait_sim(49)
				expect(not a.lesson.passed and a.enemy_hp<100.,"original sword does not count")
				tap(KEY_BRACKETRIGHT)
				tap(KEY_R)
			"shield":tap(KEY_5)
			"guard":
				var e=InputEventMouseButton.new()
				e.button_index=MOUSE_BUTTON_RIGHT
				e.pressed=true
				g._input(e)
				await_form(func():return a.lesson.passed)
				e.pressed=false
				g._input(e)
			"parry","evade","reflect":
				if form=="parry":
					await_form(func():return a.lesson.delay>0.)
					expect(not a.lesson.passed and h.progress[name]==form,"miss retries only current lesson")
					await_form(func():return a.lesson.delay<=0.)
				await_form(func():return a.lesson.slow_now(a))
				# The instructor can change state while the projectile travels.
				if form=="parry":
					expect(is_equal_approx(g.rig.lesson_rate,.24 if guidance==0 else 1.),"camera only")
				var wave=a.waves.active[0] if form=="reflect" else null
				var before=wave.age if wave else a.foe_time
				step()
				var after=wave.age if wave else a.foe_time
				expect(is_equal_approx(after-before,1./60.),"real-time "+form)
				tap({"parry":KEY_E,"evade":KEY_SHIFT,"reflect":KEY_Q}[form])
			"finish":
				tap(KEY_R)
				await_form(func():return a.can_execute())
				tap(KEY_F)
			"ride":
				tap(KEY_SPACE)
				await_form(func():return a.ride_height==1.)
				tap(KEY_SPACE)
			"single","trio":
				tap(KEY_SPACE)
				await wait_sim(24)
				if form=="trio":
					tap(KEY_5)
					await wait_sim(12)
				emit(KEY_R,true)
				await_form(func():return a.charge==(3 if form=="trio" else 1))
				var charged=a.lesson.ui(a)
				expect(a.notes==(2 if form=="trio" else 1),"charge notes "+form)
				expect(charged.lights.size()==(0 if guidance==2 else a.charge),"lit swords "+form)
				if guidance!=2:expect(charged.fill==1. and charged.thread==(guidance==0),"completed ring "+form)
				emit(KEY_R,false)
			"pass":tap(KEY_2)
			"array":
				tap(KEY_3)
				await_form(func():return a.flight.heart>0.)
				tap(KEY_2)
				await_form(func():return a.flight.strikes==1)
				tap(KEY_3)
		if not await_form(func():return a.lesson.passed):return
		expect(a.duel and not a.ending() and a.grade=="" and h.mode=="explore","no verdict "+form)
		for key in ["quest","bamboo","rank","cliff_rank","three_swords","rubbing_read"]:
			expect(h.progress[key]==start[key],"no reward "+key)
		expect(g.read_save().progress[name]==h.progress[name],"durable form "+form)
		await_form(func():return not a.lesson or a.lesson.form!=form)
		await process_frame
	expect(g.rig.lesson_focus==0. and g.rig.lesson_rate==1.,"restore camera and colour")
	expect(h.progress[name]=="done" and a.duel and not a.lesson,"formal bout")
	expect(a.hp==100. and a.enemy_hp==100. and a.posture==100. and a.qi==100. and a.shield==0. and a.art_cool==0. and a.cooldown==0.,"resources")
	expect(a.slow==0. and a.pause_hit==0. and a.parries==0 and a.dodge_count==0 and a.execute_count==0 and a.scars==0 and a.match_age==0. and a.foe_step==0,"reset stats")
	expect(a.waves.active.is_empty() and not a.riding() and not a.flight.force and not a.flight.heart and a.foe_move=="pursue","reset formation")

func test_main():
	expect(g.ink.mode=="menu","title")
	tap(KEY_ENTER)
	await wait_sim(43)
	expect(g.playing and g.ink.progress.quest=="q1_street","new_game")
	await pose("first")
	tap(KEY_TAB)
	expect(g.ink.detail,"show_details")
	tap(KEY_TAB)
	expect(not g.ink.detail,"close_details")
	await dialogue("tea_master")
	expect(g.ink.progress.quest=="q2_temple","tea_q2")
	await pose("asked")
	await change("enter","room")
	await pose("indoor")
	await go("storyteller")
	expect(g.narrator and g.ink.memo==("\n".join(g.book.teahouse_extra.storyteller.lines)),"storyteller_lines")
	await pose("storyteller")
	await change("exit","town")
	await interact("tea_cup")
	expect(g.tea>0. and g.cast.hp==100. and g.cast.sit,"tea_break")
	await wait_sim(45)
	await pose("tea_break")
	tap(KEY_F)
	await wait_sim(17)
	expect(not g.cast.sit and g.tea<=0.,"tea_done")
	await interact("stone_well")
	expect(g.ink.memo==g.book.inspects.well_no_coin,"no_coin")
	await go("fisherman")
	await pose("quay")
	await dialogue("fisherman",0)
	await interact("laundry")
	expect(g.ink.memo==g.book.inspects.laundry,"laundry")
	await go("grocer")
	await dialogue("grocer",1)
	await go("temple_cat")
	tap(KEY_F)
	await wait_sim(79)
	await pose("cat")
	for j in 3:
		tap(KEY_F)
		await wait_sim(7)
	expect(g.ink.progress.coin and g.ink.progress.pet,"coin")
	await wait_sim(21)
	await read_book("coin",3)
	await dialogue("taoist")
	expect(g.ink.progress.quest=="q3_duel","temple_q3")
	await interact("stone_well")
	expect(g.ink.mode=="well","well_choice")
	tap(KEY_1)
	await wait_sim(39)
	expect(g.ink.progress.tossed and not g.ink.progress.coin,"wish")
	await pose("toss")
	await wait_sim(64)
	await read_book("tea",2)
	await interact("waterwheel")
	expect(g.ink.memo==g.book.inspects.waterwheel,"waterwheel")
	await interact("tea_banner")
	expect(g.ink.memo==g.book.inspects.tea_banner,"tea_banner")
	await interact("archway")
	expect(g.ink.memo==g.book.inspects.archway,"archway")
	await change("pass","ridge")
	await interact("stele")
	expect(g.ink.memo==g.book.inspects.stele,"stele")
	await go("dummy")
	tap(KEY_F)
	await wait_sim(19)
	expect("退亦有方" in g.ink.memo and "第二响松手出三刃" in g.ink.memo,"dummy teaching")
	await pose("training")
	emit(KEY_R,true)
	await wait_sim(101)
	expect(g.cast.charge==1,"unshielded")
	emit(KEY_R,false)
	await wait_sim(79)
	expect(g.cast.waves.emitted==1,"single blade")
	for k in 4:
		tap(KEY_R)
		for j in 65:
			step()
			if g.cast.struck and (g.cast.elapsed>=.36 or k==3):break
		expect(g.cast.state=="swing" and g.cast.swing==k,"training sword "+str(k+1))
		if k==0:await pose("chips")
	expect(g.cast.shield==24. and g.cast.cut_frame,"fourth sword shield")
	emit(KEY_R,true)
	await wait_sim(105)
	expect(g.cast.charge==3,"hold at fourth strike")
	await pose("charged_fourth")
	emit(KEY_R,false)
	await wait_sim(105)
	expect(g.cast.waves.emitted==4,"fourth grants three")
	await wait_sim(95)
	tap(KEY_5)
	await wait_sim(73)
	expect(g.cast.shield>0. and g.cast.art_cool>0.,"art shield")
	await pose("martial")
	emit(KEY_R,true)
	await wait_sim(88)
	emit(KEY_R,false)
	await wait_sim(107)
	expect(g.cast.waves.emitted==7 and cues.get("wood",0)>=10,"wood and two trios")
	await dialogue("swordsman")
	expect(g.cast.duel,"duel")
	expect(g.cast.shield==0. and g.cast.art_cool==0.,"clean entry")
	await practice_course()
	await pose("duelbegin")
	for i in 3200:
		if not g.cast.duel:break
		step()
		if i%9==0:await process_frame
	expect(g.ink.mode=="result" and not g.ink.won,"lose")
	await wait_sim(92)
	await pose("defeat")
	for j in 2:
		tap(KEY_F)
		await wait_sim(8)
	expect(g.cast.duel and g.cast.hp==100.,"rematch")
	var had_hit=false
	var snapshots=0
	for i in 3300:
		if not g.cast.duel:break
		var to=(g.cast.enemy_pos-g.cast.pos)
		walk(to.normalized() if to.length()>1.29 else Vector2.ZERO)
		if g.cast._golden() and g.cast._reachable():
			emit(KEY_E,true)
			step()
			if g.cast.parries and not had_hit:
				await pose("parry")
				had_hit=true
			emit(KEY_E,false)
		elif g.cast.can_execute():tap(KEY_F)
		elif g.cast.foe_move!="tell" and to.length()<1.67 and i%7==0:
			tap(KEY_R)
		step()
		if i%8==0:await process_frame
	walk(Vector2.ZERO)
	await wait_sim(14)
	expect(had_hit and cues.has("parry"),"parry")
	expect(g.ink.mode=="result" and g.ink.won and g.ink.progress.bamboo and g.ink.progress.quest=="q4_done","victory")
	await wait_sim(74)
	await pose("won")
	for j in 4:
		tap(KEY_F)
		await wait_sim(13)
	expect(g.ink.mode=="explore","won_close")
	await wait_sim(89)
	await read_book("bamboo",3,true)
	await change("return","town")
	await dialogue("taoist")
	expect(g.ink.progress.closing,"chapter_end")
	await pose("ending")
	tap(KEY_V)
	expect(g.rig.photo and not g.ink.visible,"photo_mode")
	tap(KEY_T)
	tap(KEY_T)
	tap(KEY_Y)
	await wait_sim(138)
	expect(g.rig.dark>.95 and g.rig.rain_f>.95,"weather")
	await pose("night")
	tap(KEY_BRACKETRIGHT)
	emit(KEY_EQUAL,true)
	await wait_sim(21)
	emit(KEY_EQUAL,false)
	expect(g.rig.photo_zoom<.95,"zoom")
	g.camera_roll.take(g.rig,folder)
	for i in 480:
		if not g.camera_roll.writing:break
		await process_frame
	expect(FileAccess.file_exists(g.camera_roll.last_path),"photo_file")
	if FileAccess.file_exists(g.camera_roll.last_path):
		expect(Image.load_from_file(g.camera_roll.last_path).get_size()==Vector2i(3840,1620),"hires")
	tap(KEY_V)
	tap(KEY_ESCAPE)
	await wait_sim(16)
	expect(g.ink.mode=="settings","open_settings")
	tap(KEY_TAB)
	tap(KEY_TAB)
	await wait_sim(13)
	expect(g.ink.settings_page==2,"sound_settings")
	tap(KEY_ESCAPE)
	await wait_sim(13)
	expect(g.ink.mode=="explore" and g.rig.day==2 and g.rig.rain,"weather_survives_menu")
	tap(KEY_M)
	expect(g.music.muted and AudioServer.is_bus_mute(g.music.bus),"muted")
	tap(KEY_M)
	expect(not g.music.muted and not AudioServer.is_bus_mute(g.music.bus),"unmute")
	await wait_sim(22)
	g.save_now()
	var d=g.read_save()
	expect(d.get("progress",{}).get("closing",false) and d.get("rain",false),"saved")
	g.playing=false
	g.ink.show_menu(true)
	tap(KEY_F)
	await wait_sim(21)
	expect(g.playing and g.ink.progress.quest=="q4_done" and g.ink.progress.closing and g.rig.day==2,"continue")
	await pose("reload")
func run():
	testdir=OS.get_environment("HDWORK")
	folder=testdir+"/route_run"
	DirAccess.make_dir_recursive_absolute(folder)
	Input.use_accumulated_input=false
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.set_process(false)
	g.savefile=folder+"/journey_"+str(Time.get_ticks_usec())+".json"
	g.ink.show_menu(false)
	await rest(12)
	await test_main()
	for k in down:emit(k,false)
	print("VERDICT PASS ",ok," FAIL ",failures.size()," ",failures," meters ",roundi(total_distance)," time ",roundi(t)," cues ",cues," records ",shots.size())
	g.playing=false
	g.leave(0 if failures.is_empty() else 1)

