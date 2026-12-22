extends SceneTree
## Input, settings persistence and real Forward+ frames. Independent progress
## and configuration paths stay inside HDWORK. No test writes to user settings.
const Game=preload("res://code/ferry.gd")
const DT=1./60.
var g
var h
var p
var output=""
var work=""
var failures=[]
var checks=0
var seen={}
var offline=OS.get_cmdline_user_args().has("offscreen")

func _initialize():call_deferred("run")
func _process(_dt):
	if offline:RenderingServer.force_draw(false,DT)
	return false

func check(ok,title):
	checks+=1
	if not ok:
		failures.append(title)
		print("FAIL ",title," mode=",h.mode," page=",h.settings_page," state=",g.cast.state," v=",p.values)

func frames(n):
	for i in n:
		if DisplayServer.get_name()=="headless":await process_frame
		else:await RenderingServer.frame_post_draw

func advance(n):
	for i in n:g._process(DT)

func send(e):
	# A headless root has no matching OS window transform. Mouse samples
	# are already in canvas coordinates, like the SubViewport driver.
	if DisplayServer.get_name()=="headless" and e is InputEventMouse:
		g._input(e)
		return
	Input.parse_input_event(e)
	Input.flush_buffered_events()

func key(k,on):
	var e=InputEventKey.new()
	e.keycode=k
	e.physical_keycode=k
	e.pressed=on
	send(e)

func tap(k):
	key(k,true)
	key(k,false)

func mouse(pos,on,button=MOUSE_BUTTON_LEFT):
	var e=InputEventMouseButton.new()
	e.position=pos
	e.button_index=button
	e.pressed=on
	send(e)

func move(pos):
	var e=InputEventMouseMotion.new()
	e.position=pos
	send(e)

func click(pos,button=MOUSE_BUTTON_LEFT):
	mouse(pos,true,button)
	mouse(pos,false,button)

func shot(name):
	if name in seen:return
	seen[name]=true
	if DisplayServer.get_name()=="headless":return
	await frames(2)
	var img=root.get_texture().get_image()
	check(img.get_size()==Vector2i(1920,810),name+" dimensions")
	check(img.save_png(output.path_join(name+".png"))==OK,name+" saved")
	print("PHOTO ",name," ",h.mode," ",h.settings_page," sky=",g.rig.weights," rain=",g.rig.rain_f," pos=",g.cast.pos)

func page(i):
	click(h.tab_rect(i).get_center())
	advance(16)
	check(h.settings_page==i and h.mode=="settings","page "+str(i))

func choose(i,enabled):
	click(h.settings_choice_rect(i,enabled).get_center())
	advance(3)

func bind(id,code):
	click(h.settings_key_rect(id).get_center())
	check(h.settings_capture==id,"capture "+id)
	if code<0:click(Vector2(910,414),-code)
	else:tap(code)
	check(p.keys[id]==code and h.settings_capture=="","rebind "+id)
	advance(3)

func settings():
	tap(KEY_ESCAPE)
	advance(16)
	check(h.mode=="settings" and h.settings_page==0,"open Esc")

func resume():
	tap(KEY_ESCAPE)
	advance(21)
	check(h.mode=="explore" and not h.blocked,"resume")

func stage(id,at):
	g.mount(id,at)
	h.title_age=20.
	h.memo_age=20.
	h.progress.quest="q3_duel"
	advance(42)

func landscapes():
	stage("town",Vector2(.25,11.08))
	settings()
	var baseline=g.cast.pos
	for i in 4:
		if i>0:settings()
		var last=g.rig.weights
		var wet=g.rig.rain_f
		click(h.settings_weather_rect(i).get_center())
		advance(1)
		check(g.rig.weights.distance_to(last)<.1 and absf(wet-g.rig.rain_f)<.06,"smooth initial "+str(i))
		advance(145)
		var preset=p.WEATHER[i]
		check(p.values.weather==i and g.rig.day==[0,1,0,2][i],"chosen "+preset)
		check(g.rig.weights.distance_to([Vector3.RIGHT,Vector3.UP,Vector3.RIGHT,Vector3.BACK][i])<.01,"light "+preset)
		check((g.rig.rain_f>.99)==(i==2) and g.air.rain.visible==(i==2),"streaks "+preset)
		check(g.air.drizzle.visible==(i==2) and g.rig.reflected==(not g.rig.lite),"eaves & water "+preset)
		check(g.air.paving.visible==(i==2) and g.air.paving.multimesh.instance_count>50,"paving "+preset)
		check((g.music.beds.rain.volume_db> -45.)==(i==2),"rain bed "+preset)
		check((g.air.glow[0][0].visible)==(i==1 or i==3),"lantern "+preset)
		check(g.cast.pos==baseline and not g.active,"no movement in settings")
		print("LIGHT ",preset," key=",g.rig.sun.light_energy," ambient=",g.rig.env.ambient_light_energy," lamps=",g.rig.all_lights[0].light_energy," rain_db=",g.music.beds.rain.volume_db)
		await shot("设置·"+preset)
		if i==2:
			key(KEY_SPACE,true)
			advance(8)
			check(h._setting_peek==KEY_SPACE,"hold to preview")
			await shot("按住观景")
			key(KEY_SPACE,false)
			advance(2)
			check(h._setting_peek==0,"preview released")
		resume()
		await shot("渡口·"+preset)
		tap(KEY_V)
		advance(6)
		await shot("留景·"+preset)
		tap(KEY_V)
		advance(10)
	# Existing hotkeys can still combine rain and a night or autumn sky.
	tap(KEY_Y)
	advance(137)
	check(p.values.weather==2 and g.rig.rain_f>.98 and g.rig.dark>.98,"Y rain over night")
	await shot("渡口·雨夜")
	tap(KEY_T)
	tap(KEY_Y)
	advance(140)
	check(p.values.weather==0 and g.rig.day==0 and not g.rig.rain,"T Y clear")
	stage("town",Vector2.ZERO)
	settings()
	tap(KEY_DOWN)
	advance(140)
	check(p.values.weather==1,"day by keyboard")
	await shot("设置·天时景致")
	resume()
	await shot("槐渡镇·暮秋黄昏")
	tap(KEY_Y)
	advance(140)
	await shot("槐渡镇·檐雨")
	tap(KEY_Y)
	stage("ridge",Vector2(-2.,1.88))
	settings()
	click(h.settings_weather_rect(2).get_center())
	advance(140)
	resume()
	check(g.air.paving.visible and g.air.paving.multimesh.instance_count>50,"ridge rain")
	await shot("试剑坪·雨落青石")
	stage("room",Vector2(0.,2.2))
	check(not g.air.rain and not g.air.paving and not g.air.drizzle,"interior kept dry")
	tap(KEY_Y)
	tap(KEY_T)
	advance(144)

func bindings():
	stage("ridge",Vector2(4.62,1.88))
	check(g.near=="dummy","training prompt")
	await shot("木桩·默认交互")
	settings()
	page(1)
	await shot("设置·键位掌法")
	click(h.settings_key_rect("art").get_center())
	tap(KEY_R)
	check(h.settings_capture=="art" and p.keys.art==KEY_5 and h._setting_error,"reject conflict")
	advance(5)
	await shot("设置·按键冲突")
	tap(KEY_ESCAPE)
	check(h.mode=="settings" and h.settings_capture=="","escape only cancels capture")
	for k in p.keys:
		var prior=p.keys[k]
		bind(k,KEY_F9)
		bind(k,prior)
	check(p.keys==p.BINDINGS,"all slots roundtrip")
	bind("attack",KEY_J)
	bind("mute",-MOUSE_BUTTON_LEFT)
	resume()
	click(h.POUCH.get_center())
	check(h.mode=="folio" and not p.values.mute,"UI before global mouse shortcuts")
	tap(KEY_ESCAPE)
	advance(21)
	click(Vector2(934,418))
	check(p.values.mute,"mouse mute outside UI")
	click(Vector2(934,418))
	settings()
	page(1)
	tap(KEY_BACKSPACE)
	check(not p.values.mute and p.keys==p.BINDINGS,"reset by keyboard")
	bind("interact",KEY_G)
	bind("art",KEY_6)
	bind("attack",KEY_J)
	bind("attack_alt",-MOUSE_BUTTON_LEFT)
	bind("parry",KEY_K)
	bind("guard",KEY_L)
	bind("dash",KEY_SPACE)
	bind("flight",KEY_7)
	bind("ultimate",-MOUSE_BUTTON_MIDDLE)
	bind("taiji",KEY_2)
	bind("taiji_alt",KEY_H)
	bind("task",KEY_N)
	bind("bag",KEY_I)
	bind("right",KEY_U)
	advance(196)
	await shot("设置·改键后")
	resume()
	check(h.prompt_visible() and h.prompt_id=="dummy","updated prompt")
	await shot("木桩·新交互")
	tap(KEY_F)
	check(h.memo_age>=h.memo_duration,"old interact disabled")
	tap(KEY_G)
	advance(21)
	check("J" in h.memo and "6" in h.memo and "空格" in h.memo,"dummy text updated")
	await shot("木桩·改键教学")
	tap(KEY_TAB)
	check(not h.detail,"old task disabled")
	tap(KEY_N)
	check(h.detail,"new task")
	tap(KEY_N)
	tap(KEY_B)
	check(h.mode=="explore","old folio disabled")
	tap(KEY_I)
	advance(18)
	tap(KEY_S)
	advance(18)
	check(h.mode=="folio" and h.folio_page==1,"manual via remap")
	tap(KEY_RIGHT)
	check(h.chosen_skill==1 and h.folio_page==1,"manual keyboard")
	move(Vector2(750.,122.+3.*73.))
	check(h.chosen_skill==3,"manual pointer")
	await shot("剑谱·改键后")
	tap(KEY_I)
	advance(20)
	stage("ridge",Vector2(-3.,1.88))
	var a=g.cast
	var x=a.pos.x
	key(KEY_U,true)
	advance(26)
	key(KEY_U,false)
	check(a.pos.x>x+.55,"remapped direction")
	tap(KEY_5)
	check(a.state=="idle","old art disabled")
	tap(KEY_6)
	advance(11)
	check(a.state=="art" and a.shield==0.,"new art")
	await shot("试剑坪·改键武学")
	advance(32)
	check(a.shield==24.,"new key grants shield")
	var t=a.shield_time
	tap(KEY_ESCAPE)
	advance(80)
	check(h.mode=="settings" and a.shield_time==t,"pause freezes shield")
	resume()
	key(KEY_J,true)
	mouse(Vector2(904,389),true)
	advance(78)
	key(KEY_J,false)
	check(a.state=="charge" and a.charge==3,"two independent attack slots")
	mouse(Vector2(904,389),false)
	advance(17)
	check(a.waves.emitted==2 and a.waves.awaiting_cut(),"third sword waits for its own stroke")
	# Hit stops pause the combat clock while the input driver keeps ticking.
	for i in 45:
		advance(1)
		if a.waves.emitted==3:
			print("Third release at frame ",18+i," combat time ",a.elapsed)
			break
	check(a.waves.emitted==3 and a.state=="wave" and absf(a.elapsed-a.last_cut())<=DT+.00001,"last release launches")
	await shot("试剑坪·改键三刃")
	advance(64)
	key(KEY_L,true)
	advance(28)
	check(a.holding and a.state=="guard","hold remapped guard")
	key(KEY_L,false)
	advance(3)
	tap(KEY_K)
	check(a.state=="guard" and a.block_age<.04,"remapped parry")
	advance(19)
	tap(KEY_SPACE)
	check(a.state=="dash","remapped dash")
	advance(18)
	tap(KEY_J)
	check(a.state=="thrust","remapped chase")
	advance(49)
	a.start_duel()
	tap(KEY_H)
	check(a.cooldown>0. and a.vortex>0.,"remapped taiji alt")
	advance(55)
	await shot("对阵·改键战斗栏")
	key(KEY_J,true)
	advance(20)
	tap(KEY_ESCAPE)
	key(KEY_J,false)
	var duel_clock=a.match_age
	advance(60)
	check(a.intent.primary==0 and a.match_age==duel_clock and a.waves.emitted==0,"pause cancels held attack")
	resume()
	check(a.waves.emitted==0,"no attack leaked out of pause")
	stage("town",Vector2(.25,11.08))

func audio_and_view():
	settings()
	page(2)
	var original=g.rig.distance
	var ids=["master","music","sfx","ambient"]
	for i in 4:
		var box=h.settings_slider_rect(i)
		var amount=[83,61,92,74][i]
		mouse(box.get_center(),true)
		move(box.position+Vector2(box.size.x*amount*.01,17.))
		advance(3)
		check(p.values[ids[i]]==amount,"drag "+ids[i])
		mouse(box.position+Vector2(box.size.x*amount*.01,17.),false)
	var v=p.values
	for title in ["Score","Court","Blades","Feet","Paper","Life","Air"]:
		var slot=AudioServer.get_bus_index(g.music.sends[title])
		var gain=db_to_linear(AudioServer.get_bus_volume_db(slot))
		var expected=.61 if title in ["Score","Court"] else .74 if title=="Air" else .92
		check(absf(gain-expected)<.0001,"bus "+title)
	check(absf(db_to_linear(AudioServer.get_bus_volume_db(g.music.bus))-.83)<.0001,"master gain")
	click(h.SETTINGS_MUTE.get_center())
	check(g.music.muted and AudioServer.is_bus_mute(g.music.bus),"mute on panel")
	var master=h.settings_slider_rect(0)
	click(master.position+Vector2(.83*master.size.x,17.))
	advance(20)
	check(not g.music.muted and not AudioServer.is_bus_mute(g.music.bus),"drag master unmutes")
	var air=h.settings_slider_rect(3)
	click(air.position+Vector2(0,17))
	check(AudioServer.is_bus_mute(AudioServer.get_bus_index(g.music.sends.Air)) and not AudioServer.is_bus_mute(g.music.bus),"silence ambience only")
	click(air.position+Vector2(.74*air.size.x,17.))
	choose(1,true)
	choose(2,false)
	for mode in [1,2,0]:
		choose(5,mode)
		check(g.prefs.values.guidance==mode,"lesson guidance "+str(mode))
	choose(4,true)
	g.rig.jolt(.16)
	advance(110)
	check(g.rig.distance<original*.8 and g.rig.shake==0.,"closeup and shake disabled")
	check(g.cast.assist and is_equal_approx(g.cast.parry_window(),.284),"assist")
	await shot("设置·声律观感助战")
	choose(3,true)
	check(v.fps,"FPS on")
	resume()
	advance(50)
	check(FileAccess.file_exists(g.settings_file),"configuration written")
	var again=Game.Preferences.new()
	again.restore(g.settings_file)
	check(again.values==p.values and again.keys==p.keys and again.keys.art==KEY_6,"persist and reload")
	print("CFG ",again.path," ",again.values," keys=",again.keys)
	settings()
	# This run manually advances many logic ticks between draws. Capture
	# the live FPS indicator only in window.gd's real-time render loop.
	page(2)
	choose(3,false)
	var pre_reset=p.values.duplicate()
	page(1)
	click(h.SETTINGS_RESET.get_center())
	advance(15)
	check(p.keys==p.BINDINGS and p.values==pre_reset,"reset only bindings")
	await shot("设置·恢复默认")
	page(2)
	choose(1,false)
	choose(2,true)
	choose(3,false)
	choose(4,false)
	choose(1,true)
	resume()
	advance(81)
	await shot("渡口·近景")
	settings()
	page(2)
	choose(1,false)
	page(0)
	click(h.settings_weather_rect(0).get_center())
	resume()
	advance(142)
	check(g.rig.distance>original*.99,"standard camera restored")
	stage("ridge",Vector2(-2.,1.88))
	check(not g.cast.assist,"assist follows district switch")
	tap(KEY_B)
	advance(18)
	tap(KEY_S)
	advance(18)
	await shot("剑谱·真气盾")
	tap(KEY_ESCAPE)
	advance(19)
	settings()
	tap(KEY_HOME)
	advance(34)
	check(h.mode=="menu" and g.playing,"Esc to settings then main menu")
	await shot("菜单·继续游历")
	tap(KEY_ENTER)
	advance(20)
	check(h.mode=="explore" and g.playing,"back to game")

func stability():
	var alt=Game.Preferences.new()
	var path=work.path_join("recovery-%d.cfg"%Time.get_ticks_usec())
	alt.restore(path,{"day":2,"mute":true,"rain":true})
	check(alt.values.day==2 and alt.values.weather==2 and alt.values.mute,"travel fallback")
	alt.set_value("sfx",42)
	check(alt.flush(),"first save")
	alt.set_value("sfx",74)
	check(alt.flush() and FileAccess.file_exists(path+".last"),"retained previous settings")
	var c=ConfigFile.new()
	c.set_value("game","version",202)
	c.save(path)
	alt.restore(path)
	check(alt.values.sfx==42 and alt.values.day==2 and alt.values.weather==2,"recover unknown version")
	c.set_value("game","version",1)
	c.set_value("game","music",104)
	c.set_value("game","master",-5)
	c.set_value("game","closeup",2.)
	c.set_value("keys","art",KEY_J)
	c.set_value("keys","attack",KEY_F)
	c.save(path)
	alt.restore(path)
	check(alt.values.music==100 and alt.values.master==0 and not alt.values.closeup,"type and range recovery")
	check(alt.keys==alt.BINDINGS,"conflicting keymap recovery")
	c.set_value("keys","attack",KEY_ESCAPE)
	c.save(path)
	alt.restore(path)
	check(alt.keys==alt.BINDINGS,"reserved key recovery")
	stage("ridge",Vector2(-1.,1.88))
	key(KEY_R,true)
	advance(49)
	check(g.cast.charge==1,"charging before focus out")
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	key(KEY_R,false)
	g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	advance(33)
	check(g.cast.waves.emitted==0 and p.held.is_empty(),"no focus out discharge")
	for i in 10:
		settings()
		tap(KEY_TAB)
		click(h.settings_key_rect("art").get_center())
		g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
		g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
		check(h.settings_capture=="" and h._setting_drag<0 and not p.dirty,"blur clean")
		resume()
	check(p.keys==p.BINDINGS and g.cast.waves.emitted==0,"no inherited keystrokes")

func developer_controls():
	var progress=h.progress.duplicate(true)
	var origin=g.cast.pos
	check(not p.values.developer and not g.cast.swords,"story permissions on first launch")
	var legacy=ConfigFile.new()
	legacy.set_value("game","version",1)
	legacy.set_value("game","developer",true)
	legacy.set_value("game","music",39)
	var old=Game.Preferences.new()
	var path=work.path_join("r15.cfg")
	legacy.save(path)
	old.restore(path)
	check(not old.values.developer and old.values.music==39,"legacy default does not grant test swords")
	settings()
	page(2)
	choose(6,true)
	resume()
	check(p.values.developer and p.values.dev_swords and g.cast.swords and not h.progress.three_swords,"new game test swords")
	tap(KEY_SPACE)
	advance(20)
	check(g.cast.riding() and g.cast.arc_height>1.,"ride from town without quest")
	settings()
	page(2)
	choose(7,false)
	check(not g.cast.swords and not g.cast.riding() and g.cast.arc_height==0.,"disable while riding")
	resume()
	var disk=Game.Preferences.new()
	disk.restore(g.settings_file)
	check(disk.values.developer and not disk.values.dev_swords,"persist override")
	tap(KEY_SPACE)
	advance(12)
	check(not g.cast.riding(),"ride blocked")
	settings()
	page(2)
	choose(6,false)
	choose(7,true)
	check(not p.values.dev_swords and not g.cast.swords,"developer lock")
	choose(6,true)
	tap(KEY_DOWN)
	tap(KEY_RIGHT)
	check(g.cast.swords and g.cast.swords.docked()==3,"enable via keyboard")
	resume()
	check(h.progress==progress and not g.read_save().progress.three_swords,"no quest mutation")
	g.mount("ridge",Vector2(-2.,1.88))
	advance(24)
	tap(KEY_2)
	advance(3)
	check(g.cast.flight.move=="pass","ridge flight")
	settings()
	page(2)
	choose(7,false)
	resume()
	advance(90)
	check(not g.cast.swords and g.cast.state=="idle" and g.cast.arc_height==0.,"finish active pass before disabling")
	p.set_value("dev_swords",true)
	key(KEY_R,true)
	advance(38)
	key(KEY_R,false)
	advance(10)
	check(g.cast.waves.emitted==1 and g.cast.swords.docked()<3,"blade in flight")
	p.set_value("dev_swords",false)
	check(g.cast.swords!=null,"retain active return slot")
	advance(180)
	check(not g.cast.swords and g.cast.waves.active.is_empty(),"disable after return")
	g.cast.start_duel()
	settings()
	page(2)
	choose(7,true)
	check(g.cast.duel and g.cast.can_use_flight(),"enable during duel")
	resume()
	tap(KEY_2)
	advance(3)
	check(g.cast.flight.move=="pass","duel pass")
	g.mount("cliff",Vector2(-2.6,2.35))
	p.set_value("dev_swords",false)
	h.progress.three_swords=true
	p.set_value("developer",false)
	check(g.cast.swords!=null,"restore earned swords")
	p.set_value("developer",true)
	check(not g.cast.swords and h.progress.three_swords,"override earned swords")
	h.progress=progress
	p.set_value("dev_swords",true)
	g.mount("town",origin)
	advance(24)

func run():
	work=OS.get_environment("HDWORK")
	output=OS.get_environment("HDSHOTS")
	g=Game.new()
	g.qa=true
	g.settings_file=work.path_join("settings-%d.cfg"%Time.get_ticks_usec())
	root.add_child(g)
	g.savefile=work.path_join("travel-%d.json"%Time.get_ticks_usec())
	h=g.ink
	p=g.prefs
	Input.use_accumulated_input=false
	g.set_process(false)
	await frames(15)
	h.show_menu(false)
	advance(61)
	await shot("菜单·初入槐渡")
	settings()
	tap(KEY_ESCAPE)
	check(h.mode=="menu" and not g.playing,"settings from title")
	tap(KEY_ENTER)
	advance(71)
	check(g.playing and h.mode=="explore","start")
	developer_controls()
	await landscapes()
	await bindings()
	await audio_and_view()
	stability()
	print("SETTINGS checks=",checks," failures=",failures.size()," shots=",seen.size()," ",failures)
	g.playing=false
	g.leave(0 if failures.is_empty() else 1)
