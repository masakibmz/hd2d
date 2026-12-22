extends Node3D
## 游历入口。剧本和任务从 data 加载。世界、演出、镜头、声景和台本相互独立。
const SteelPool=preload("res://code/steel_pool.gd")
var sheets=SteelPool.new()
const Town=preload("res://code/town.gd")
const Annex=preload("res://code/annex.gd")
const Mountain=preload("res://code/mountain.gd")
const Land=preload("res://code/land.gd")
const Materials=preload("res://code/materials.gd")
const Lens=preload("res://code/lens.gd")
const Cast=preload("res://code/cast.gd")
const Ink=preload("res://code/ink.gd")
const Weather=preload("res://code/weather.gd")
const Music=preload("res://code/soundscape.gd")
const Scroll=preload("res://code/scroll.gd")
const Storage=preload("res://code/checkpoint.gd")
const Preferences=preload("res://code/preferences.gd")
var prefs=Preferences.new()
var settings_file=""
var settings_origin=""
var prior_window=Rect2i()
const SAVE="user://travel.json"
const START=Vector2(.0,.4)
const SPAWN={"town":START,"ridge":Vector2(0,4.6),"room":Vector2(0,3.18),
	"trail":Vector2(0,8.),"cliff":Vector2(0,4.1)}
var preview=""
var riding_practice="--r15-practice" in OS.get_cmdline_user_args()
var listening=riding_practice or "--r13-practice" in OS.get_cmdline_user_args() or "--r14-practice" in OS.get_cmdline_user_args()
var book:Dictionary
var mats
var land
var cast
var music
var rig
var ink
var air
var camera_roll
var veil
var near=""
var playing=false
var transition=false
var staging=false
var tea=0.
var active=false
var return_pos=Vector2.ZERO
var autosave=0.
var pending=false
var since_interact=0.
var last_dialogue=""
var dialogue_delay=0.
var narrator=false
var lost_focus=false
var cache={}
var ensembles={}
var echo_bank=[]
var qa=false
var savefile=SAVE
var saving:Thread
var queued_save=Callable()
var quitting=false
var warming=false
var opened_at=0
var just_arrived=0.
var full=false
var session_time=0.
var chat_wait=0.
var chatter_order=0
const STREET_LINES={
	"tea_master":["那斗笠客，茶都没喝完。","新沏的槐花茶，尝尝？"],
	"grocer":["瞧瞧新到的红绳。","客官，慢些走呀。"],
	"temple_cat":["喵呜……","喵。"],
	"guest1":["听说他一剑削了半树花。","那顶斗笠，眼熟得很。"],
	"guest2":["竹林里又有剑声了。","再添一碗罢。"]
}

func _use_lite() -> bool:
	var args=OS.get_cmdline_user_args()
	if "--quality" in args:return false
	if "--lite" in args:return true
	if ProjectSettings.has_setting("huaidu/lite"):
		return ProjectSettings.get_setting("huaidu/lite")
	# Keep the reference captures on their original settings. Select by the
	# actual rendering device, not the processor on a dual-GPU laptop.
	return not qa and "iris xe" in RenderingServer.get_video_adapter_name().to_lower().replace("(r)","")

func _ready():
	opened_at=Time.get_ticks_msec()
	for district in ["ridge","trail","cliff","practice"]:
		if "--r10-"+district in OS.get_cmdline_user_args():preview=district
	if "--r11-practice" in OS.get_cmdline_user_args():preview="practice"
	if listening or "--r12-practice" in OS.get_cmdline_user_args():preview="practice"
	if preview!="":
		savefile=""
	elif OS.get_cmdline_user_args().has("--lab") or qa:
		qa=true
		savefile="user://proof.json"
	else:settings_file=Preferences.PATH
	mats=Materials.new()
	mats.lite=_use_lite()
	if not qa:_fit_desktop()
	book=JSON.parse_string(FileAccess.get_file_as_string("res://data/文案剧本.json"))
	get_window().title=book.meta.title+"　"+book.meta.chapter
	get_tree().auto_accept_quit=false
	music=Music.new()
	music.name="Soundscape"
	add_child(music)
	rig=Lens.new()
	rig.prefs=prefs
	rig.name="Photographer"
	add_child(rig)
	rig.setup(mats)
	sheets.name="TemperedInk"
	add_child(sheets)
	sheets.setup(rig.cam,mats.lite)
	var ui=CanvasLayer.new()
	ui.layer=6
	ui.name="Ink"
	add_child(ui)
	ink=Ink.new()
	ink.prefs=prefs
	ui.add_child(ink)
	var restore=read_save()
	prefs.restore(settings_file,restore)
	prefs.changed.connect(_preference)
	ink.setup(book,not restore.is_empty())
	ink.action.connect(_action)
	_preference("all")
	camera_roll=Scroll.new()
	add_child(camera_roll)
	camera_roll.setup(rig)
	var covers=CanvasLayer.new()
	covers.layer=10
	add_child(covers)
	veil=ColorRect.new()
	veil.color=Color(.015,.021,.019,.0)
	veil.mouse_filter=Control.MOUSE_FILTER_IGNORE
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	covers.add_child(veil)
	# Prepare the two smaller sets under the splash. A first crossing should
	# take the same time as a return, even on a cold start.
	mount("room",SPAWN.room)
	mount("ridge",SPAWN.ridge)
	mount("town",START)
	_update_ui(0.)
	if DisplayServer.get_name()!="headless":
		warming=true
		ink.warm_type=true
		veil.color.a=1.
		cast.fx.prewarm(cast._point(cast.pos))
		sheets.warm(cast._eye(cast.pos))
		RenderingServer.frame_post_draw.connect(_warmed,CONNECT_ONE_SHOT)
	elif preview!="":_preview()
	print("HUAIDU ",Engine.get_version_info().string," | ",RenderingServer.get_current_rendering_method()," | ",RenderingServer.get_video_adapter_name()," | start ms ",Time.get_ticks_msec()-opened_at)

func _warmed():
	# Compile the actual opaque, alpha and light variants for each cached
	# district under the opening veil. Never advance the AI or the save.
	ink.queue_redraw()
	cast.fx.wipe()
	for district in ["room","ridge","town"]:
		mount(district,SPAWN[district])
		cast.fx.prewarm(cast._point(cast.pos))
		sheets.warm(cast._eye(cast.pos))
		await RenderingServer.frame_post_draw
		cast.fx.wipe()
		await RenderingServer.frame_post_draw
	if preview!="":_preview()
	_update_ui(0.)
	veil.color.a=0.
	warming=false

func _preview():
	# Standalone practice, with no reads or writes to either player file.
	playing=true
	ink.progress.merge({"quest":"q4_done","bamboo":true,"closing":true,"rank":"A",
		"rubbing_read":preview in ["cliff","practice"],"three_swords":preview in ["cliff","practice"],
		"shen_lesson":"done","wen_lesson":"done"},true)
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--sword="):
			var key=arg.trim_prefix("--sword=")
			for i in ink.heads.blades.size():
				var label=ink.heads.blades[i].name
				if key==str(i+1) or key==label:ink.progress.sword=label
	var id="cliff" if preview=="practice" else preview
	var mark=Vector2(3.94,2.35) if riding_practice else Vector2(-2.6,2.35)
	mount(id,mark if preview=="practice" else SPAWN[id])
	ink.explore()
	ink.banner(id)
	if preview=="practice":
		cast.turn_toward(land.npcs.dummy)
		cast.gait.clear(cast._dir_index(cast.facing))
		if cast.swords:cast.swords.reset(cast)
		if riding_practice:
			for arg in OS.get_cmdline_user_args():
				if cast.swords and arg in ["--spirits=0","--spirits=1","--spirits=2","--spirits=3"]:
					cast.swords.count=int(arg.trim_prefix("--spirits="))
			ink.notice(prefs.text("空格御剑　{art} 起盾，连斩时按住 {attack_alt}，三刃亮齐后松手　[ / ] 换剑"),5.)
		elif cast.flight.training and not listening:
			ink.notice(prefs.text("{flight} 突进　{ultimate} 开阵　按住 {flight} 追斩，松手留势　再按 {ultimate} 收剑"),5.)
		else:ink.notice(prefs.text("[ / ] 换剑　　按 {art} 起盾，长按 {attack_alt} 听到第二响松手出三刃。"),5.)
	_update_ui(0.)

func _fit_desktop():
	var win=get_window()
	if DisplayServer.get_name()=="headless" or win.mode!=Window.MODE_WINDOWED or win.is_embedded():return
	var work=DisplayServer.screen_get_usable_rect(win.current_screen)
	if work.size.x<640 or work.size.y<360:return
	var max_width=minf(work.size.x-36.,(work.size.y-78.)*64./27.)
	if mats.lite:max_width=minf(max_width,1280.)
	if win.size.x>max_width:
		var scale0=maxi(10,floori(max_width/64.))
		win.size=Vector2i(64,27)*scale0
		win.position=work.position+(work.size-win.size)/2

func _window_mode(on:bool):
	full=on
	if DisplayServer.get_name()=="headless":return
	var win=get_window()
	if win.is_embedded():return
	var fullscreen=win.mode in [Window.MODE_FULLSCREEN,Window.MODE_EXCLUSIVE_FULLSCREEN]
	if fullscreen==on:return
	if on:
		prior_window=Rect2i(win.position,win.size)
		win.mode=Window.MODE_FULLSCREEN
	else:
		win.mode=Window.MODE_WINDOWED
		if prior_window.has_area():
			win.size=prior_window.size
			win.position=prior_window.position
		if not qa:_fit_desktop()

# Keep the test override out of story flags, dialogue and save records.
func _swords_enabled():
	if cast.duel and cast.story_match:
		if not cast.wenyan and not ink.progress.bamboo:return false
		if cast.wenyan and ink.progress.cliff_rank=="":return true
	return prefs.values.dev_swords if prefs.values.developer else ink.progress.three_swords

func _sync_swords(awaken=false):
	var enabled=_swords_enabled()
	var district=land.map!="room" if prefs.values.developer else land.map in ["ridge","trail","cliff"]
	if not enabled:cast._land()
	cast.ride_only=false
	cast.set_swords(enabled and district,awaken)

func _preference(id):
	var v=prefs.values
	if id in ["all","weather"]:
		rig.day=v.day
		rig.rain=v.weather==2
		pending=playing
	if id in ["all","master","music","ambient","sfx","mute"]:
		music.mix_settings(v)
	if id in ["all","fullscreen"]:_window_mode(v.fullscreen)
	rig.closeup=v.closeup
	rig.shake_enabled=v.shake
	if not v.shake:rig.shake=0.
	if cast:
		cast.assist=v.assist
		if id in ["all","developer","dev_swords"]:_sync_swords()
	if id=="keys":
		ink.prompt_last={}
		ink.prompt_tail=1.
	ink.queue_redraw()

func _release_controls():
	prefs.held.clear()
	if cast:cast.command("release")

func _settings():
	if ink.mode not in ["menu","explore"] or transition or rig.photo:return
	settings_origin=ink.mode
	_release_controls()
	ink.settings_ingame=settings_origin=="explore"
	ink._switch("settings")
	ink.settings_open()
	music.ui("page")

func _close_settings(main_menu=false):
	ink.settings_blur()
	_release_controls()
	var saved=prefs.flush()
	if main_menu or settings_origin=="menu":
		if main_menu:_store(true)
		ink.show_menu(playing or ink.has_save)
	else:
		ink.explore()
		ink.memo_age=20.
		ink.silence=.13
		if not saved:ink.notice("设置暂未写入，请检查磁盘空间与目录权限。")
	music.ui("page")

func _notification(what):
	if what==NOTIFICATION_WM_CLOSE_REQUEST:
		leave()
	elif what==NOTIFICATION_APPLICATION_FOCUS_OUT:
		lost_focus=true
		_release_controls()
		if ink and ink.mode=="settings":ink.settings_blur()
		prefs.flush()
	elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
		lost_focus=false

func _build(id):
	if cache.has(id):return cache[id]
	var folder=Node3D.new()
	folder.name=id
	folder.visible=false
	folder.process_mode=Node.PROCESS_MODE_DISABLED
	add_child(folder)
	var tile=Land.new(id,folder)
	if id=="town":Town.new(mats).build(tile)
	elif id in ["trail","cliff"]:Mountain.new(mats).build(tile)
	else:Annex.new(mats).build(tile)
	cache[id]=tile
	return tile

func _free_start(id,location):
	if not location.is_finite():return SPAWN[id]
	if land.permitted(location):return location
	# A character can return to a place vacated when the player saved.
	# Search the same tread first, and leave invalid map coordinates alone.
	if not land.bounds.grow(2.85).has_point(location):return SPAWN[id]
	var y0=land.floor_at(location)
	for ring in 13:
		var radius=.056*(ring+1)
		for i in 24:
			var q=location+Vector2.DOWN.rotated(i*TAU/24.)*radius
			if absf(land.floor_at(q)-y0)>.073:continue
			if land.permitted(q):return q
	return SPAWN[id]

func mount(id,location):
	var hp=cast.hp if is_instance_valid(cast) else 100.
	_release_controls()
	rig.set_photo(false)
	rig.chair=false
	tea=0.
	narrator=false
	ink.visible=true
	if is_instance_valid(cast):
		cast.flight.reset()
		cast.fx.wipe()
		land.root.visible=false
		land.root.process_mode=Node.PROCESS_MODE_DISABLED
	rig.threshold=0.
	land=_build(id)
	land.root.visible=true
	land.root.process_mode=Node.PROCESS_MODE_INHERIT
	rig.activate(land)
	if id=="town":_open_tea(0.)
	if id=="ridge":
		land.marks.swordsman.p=land.npcs.swordsman
		var open=ink.road_open()
		land.dynamic.rail.visible=not open
		if open:
			if not land.dynamic.has("road"):Mountain.new(mats).north_road(land)
			land.mark("ascent",0.,-5.3,1.55,1.45)
		else:land.marks.erase("ascent")
		if land.dynamic.has("road"):land.dynamic.road.visible=open
	if id=="cliff":land.marks.swordsman.p=land.npcs.swordsman
	location=_free_start(id,location)
	if ensembles.has(id):
		cast=ensembles[id][0]
		air=ensembles[id][1]
		cast.reenter(location)
	else:
		cast=Cast.new()
		cast.prefs=prefs
		cast.name="Players"
		land.root.add_child(cast)
		cast.setup(land,location,rig.cam,echo_bank,sheets)
		cast.tremor.connect(rig.jolt)
		cast.bark.connect(ink.bark)
		cast.sound.connect(music.play)
		cast.result.connect(_duel_end)
		cast.lesson_saved.connect(_lesson_saved)
		air=Weather.new()
		air.name="Breath"
		land.root.add_child(air)
		air.setup(land,rig)
		ensembles[id]=[cast,air]
	cast.hp=clampf(hp,1.,100.)
	cast.flight.training=id=="cliff" and (listening or "--r12-practice" in OS.get_cmdline_user_args())
	cast.flight.reset()
	cast.assist=prefs.values.assist
	var blade=ink.blade_index()
	ink.progress.sword=ink.heads.blades[blade].name
	cast.equip(blade)
	rig.tick(.001,cast.pos,true)
	air.tick(.001)
	if id in ["trail","cliff"]:
		cast.turn_toward(cast.pos+Vector2.UP)
	elif id=="ridge" or id=="room":cast.turn_toward(Vector2(0,-5.))
	elif absf(cast.pos.x-5.03)<.1:cast.turn_toward(cast.pos+Vector2.DOWN)
	_sync_swords()
	get_window().title=book.meta.title+"　"+(book.mountain.chapter if id in ["trail","cliff"] else book.meta.chapter)
	near=""
	last_dialogue=""
	dialogue_delay=0.
	music.listener=cast.pos
	if land.arena and playing:music.play("draw",cast.hero.position,-7.)
	just_arrived=.32
	chat_wait=.38
	ink.chatter={}

func _open_tea(k):
	if not land or land.map!="town":return
	var doors=land.dynamic.leaves
	doors[0].rotation.y=1.357*smoothstep(.0,.89,k)
	doors[1].rotation.y=-1.296*smoothstep(.117,1.,k)
	var light=land.dynamic.entry_lamp
	light.visible=k>.012
	light.light_energy=k*2.07
	rig.threshold=k

func change_map(destination):
	if quitting or transition or camera_roll.taking:return
	transition=true
	var previous=land.map
	var spawn=SPAWN[destination]
	if destination=="town":
		spawn=Vector2(5.03,-15.03) if previous=="ridge" else Vector2(2.59,-.622)
	elif destination=="ridge" and previous=="trail":spawn=Vector2(0,-3.48)
	elif destination=="trail" and previous=="cliff":spawn=Vector2(0,-7.665)
	if previous=="room" or destination=="room":music.play("door_close" if previous=="room" else "door",cast.hero.position,-6.)
	_release_controls()
	var opening=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	var entering=destination=="room" and previous=="town"
	if entering:opening.tween_method(_open_tea,0.,1.,.43)
	opening.tween_property(veil,"color:a",1.,.292).set_delay(.287 if entering else 0.)
	await opening.finished
	# The veil is opaque. Detach the old set, restore the new one, then
	# draw the first lit frame separately from updating the scene tree.
	staging=true
	var layers=rig.cam.cull_mask
	rig.cam.cull_mask=0
	land.root.visible=false
	rig.sub.render_target_update_mode=SubViewport.UPDATE_DISABLED
	await _crossing_frame()
	mount(destination,spawn)
	if previous in ["trail","cliff"] and destination!="cliff":cast.turn_toward(cast.pos+Vector2.DOWN)
	await _crossing_frame()
	rig.cam.cull_mask=layers
	staging=false
	var departing=previous=="room" and destination=="town"
	if departing:_open_tea(1.)
	ink.explore()
	ink.banner(destination)
	await _crossing_frame()
	var t=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	t.tween_property(veil,"color:a",0.,.391)
	if departing:t.tween_method(_open_tea,1.,0.,.424).set_delay(.171)
	await t.finished
	transition=false
	_store(true)

func _crossing_frame():
	if DisplayServer.get_name()=="headless":await get_tree().process_frame
	else:await RenderingServer.frame_post_draw

func _lesson_saved(next):
	ink.progress["wen_lesson" if cast.wenyan else "shen_lesson"]=next
	_store(true)

func _duel_end(won,rank):
	_release_controls()
	if not won:cast.heal()
	ink.duel_result(won,rank)
	_sync_swords()

# Explicit saves, reload, replacement of a chapter and shutdown are barriers.
# Regular walking and the first result frame need not block on disk rotation.
func _wait_for_save(flush=true):
	if saving:
		if not saving.wait_to_finish():pending=true
		saving=null
	# Coalesce automatic snapshots while the previous rotation is in flight.
	# Only explicit file operations, read-back and exit are synchronous.
	if queued_save.is_valid():
		var job=queued_save
		queued_save=Callable()
		_write_snapshot(job,not flush)

func _exit_tree():
	prefs.flush()
	_wait_for_save()

func _read_record(path):
	return Storage.read(path,SPAWN.keys(),book.quests.keys())

func read_save():
	if savefile.is_empty():return {}
	_wait_for_save()
	for f in [savefile,savefile+".last",savefile+".before"]:
		var record=_read_record(f)
		if not record.is_empty():return record
	return {}

func save_now():
	_store(false)

func _store(background):
	if savefile.is_empty():return
	if not background:_wait_for_save()
	if not playing or not is_instance_valid(cast) or transition:return
	var here=return_pos if tea>0. else cast.pos
	if cast.duel or not land.permitted(here):here=SPAWN[land.map]
	var data={"version":1,"map":land.map,"x":here.x,"z":here.y,
		"hp":100. if cast.duel else maxf(1.,cast.hp),"day":rig.day,"rain":rig.rain,
		"mute":music.muted,"progress":ink.progress}
	var job=Storage.write.bind(savefile,JSON.stringify(data,"\t"),SPAWN.keys(),book.quests.keys())
	autosave=0.
	pending=false
	if saving:
		queued_save=job
	else:
		_write_snapshot(job,background)

func _write_snapshot(job:Callable,background:bool):
	if background:
		saving=Thread.new()
		if saving.start(job,Thread.PRIORITY_LOW)==OK:return
		saving=null
	if not job.call():pending=true

func _resume():
	if playing:
		ink.explore()
		ink.silence=.186
		return
	var record=read_save()
	if record.is_empty():
		_start()
		return
	playing=true
	ink.progress=ink.FRESH.duplicate()
	for key in ink.progress:
		if record.progress.has(key) and typeof(record.progress[key])==typeof(ink.progress[key]):
			ink.progress[key]=record.progress[key]
	# Until R15 the mountain flag meant the rubbing had already been read.
	var story=ink.progress
	if not record.progress.has("rubbing_read"):story.rubbing_read=story.three_swords
	if story.bamboo:
		story.three_swords=true
		story.shen_lesson="done"
	if story.cliff_rank!="":story.wen_lesson="done"
	_preference("weather")
	var start=Vector2(record.x,record.z)
	mount(record.map,start)
	cast.hp=clampf(float(record.get("hp",100)),1.,100.)
	ink.explore()
	ink.banner(land.map)
	ink.silence=.22
func _start():
	# One protected pre-restart record is kept separate from routine autosaves.
	if ink.has_save:
		var prior=read_save()
		if not prior.is_empty():
			var archive=FileAccess.open(savefile+".before",FileAccess.WRITE)
			if archive:
				archive.store_string(JSON.stringify(prior,"\t"))
				archive.close()
	_release_controls()
	_preference("weather")
	if playing or land.map!="town":
		mount("town",START)
	else:
		cast.warp(START)
		rig.tick(.016,START,true)
	cast.heal()
	playing=true
	ink.progress=ink.FRESH.duplicate()
	cast.equip(ink.blade_index())
	_sync_swords()
	ink.explore()
	ink.districts.clear()
	ink.banner("town")
	ink.silence=.198
	pending=true
	save_now()

func _meet():
	if ink.blocked or rig.photo or cast.duel or cast.busy or tea>0. or since_interact<.141 or just_arrived>0.:return
	var key=land.interact(cast.pos)
	if key.is_empty() or (key=="dummy" and (cast.flight.heart>0. or cast.flight.pass_age<1.)):return
	since_interact=0.
	_release_controls()
	if land.marks.has(key):
		cast.turn_toward(land.marks[key].p)
		cast.speed=Vector2.ZERO
		cast.walking=false
	ink.interact(key)
func _action(key):
	match key:
		"tick":
			music.ui("select")
		"paper":music.ui("page")
		"district":music.arrival(land.map)
		"writing":music.ui("ink")
		"interact":_meet()
		"settings":_settings()
		"settings_back":_close_settings()
		"main_menu":_close_settings(true)
		"new":_start()
		"continue":_resume()
		"saved":
			pending=true
			_store(true)
		"quit":leave()
		"town","ridge","room","trail","cliff":change_map(key)
		"learn":
			_sync_swords(true)
			music.play("chime3",cast.hero.position,-8.)
		"equip":
			var blade=ink.blade_index()
			cast.equip(blade)
			if not cast.duel:
				if cast.state not in ["prime","charge"]:music.play("chime%d"%(blade+1),cast.hero.position,-13.)
				if ink.mode=="explore":
					ink.notice("%s　·　%s"%[ink.progress.sword,ink.heads.blades[blade].art],1.33)
				_store(true)
			else:pending=true
		"duel":
			ink.detail=false
			ink.memo_age=16.
			_release_controls()
			var story=preview==""
			var checkpoint=ink.progress.wen_lesson if cast.wenyan else ink.progress.shen_lesson
			cast.start_duel(checkpoint if story else "done",story)
			_sync_swords()
			_update_ui(0.)
		"tea":
			return_pos=cast.pos
			tea=3.77
			cast.warp(Vector2(1.479,-1.046))
			cast.facing=Vector2.LEFT
			cast.command("sit")
			cast.heal()
			rig.chair=true
			music.play("cup",cast.hero.position,-8.)
			pending=true
		"coin":
			music.play("coin",cast.hero.position,-4.9)
			air.toss(cast.pos)
		"cat":music.play("cat",cast.hero.position,-12.)
func _stand():
	ink.memo_age=20.
	rig.chair=false
	tea=0.
	cast.command("stand")
	cast.warp(return_pos)
	ink.silence=.17
	_update_ui(0.)
	_store(true)
func _photograph(on):
	if ink.blocked or transition:return
	ink.detail=false
	ink.memo_age=20.
	ink.title_age=20.
	ink.visible=not on
	_release_controls()
	rig.set_photo(on)
func _system_shortcut(act):
	if act=="fullscreen":
		prefs.set_value("fullscreen",not full)
	elif act=="mute":
		prefs.set_value("mute",not music.muted)
		if playing:_store(true)
	else:return false
	return true

func _input(event):
	if warming or not is_instance_valid(cast) or not is_instance_valid(ink):return
	if event is InputEventKey and event.echo:return
	if quitting or (lost_focus and not qa):return
	if ink.mode=="settings":
		ink.settings_input(event)
		return
	var code=prefs.code_of(event)
	if code==0:
		ink.handle(event)
		return
	var act=prefs.action_of(code)
	# The two attack slots may both be mouse buttons, or both keys. A
	# release belongs to the accepted slot, never to the device class.
	var source=2 if act=="attack" else 1
	if not event.pressed:
		if prefs.held.erase(code):
			if act in ["attack","attack_alt"]:cast.command("attack_up",source)
			elif act=="guard":cast.command("guard_up",source)
			elif act=="flight":cast.command("flight_up")
		return
	if transition or camera_roll.taking:return
	var key=code if code>0 else KEY_NONE
	# Primary pointer gestures on a page or prompt always belong to the
	# painted canvas, even after binding M or F11 to a mouse button.
	var ui_pointer=code in [-MOUSE_BUTTON_LEFT,-MOUSE_BUTTON_RIGHT] and not rig.photo
	if key==KEY_ENTER and event.alt_pressed:act="fullscreen"
	if not ui_pointer and _system_shortcut(act):return
	if tea>0. and not rig.photo and (act=="interact" or key in [KEY_ESCAPE,KEY_SPACE]):
		_stand()
		return
	if key==KEY_ESCAPE and not rig.photo and ink.mode in ["menu","explore"]:
		_settings()
		return
	if act=="interact" and not ink.blocked and not rig.photo and dialogue_delay>0.:
		if not last_dialogue.is_empty() and land.interact(cast.pos)==last_dialogue:
			dialogue_delay=.317
			return
	if act=="bag" and ink.mode=="explore" and not rig.photo:
		if cast.busy or cast.duel or tea>0.:return
		_release_controls()
	var dialog=ink.mode in ["talk","result","well"]
	if ink.handle(event):
		if ink.mode=="folio":_release_controls()
		if dialog and not ink.blocked:
			last_dialogue=land.interact(cast.pos)
			dialogue_delay=.378
		return
	if ink.blocked:return
	if ui_pointer and _system_shortcut(act):return
	if act=="photo" or (key==KEY_ESCAPE and rig.photo):
		_photograph(not rig.photo)
		return
	if act=="snapshot":
		camera_roll.take(rig)
		return
	if act=="time":
		prefs.sky((rig.day+1)%3,rig.rain)
		if not rig.photo:ink.notice(book.time_of_day[ink.DAY_KEYS[rig.day]],1.69)
		return
	if act=="rain":
		prefs.sky(rig.day,not rig.rain)
		return
	if act in ["up","down","left","right"] or key in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT]:
		prefs.held[code]=true
		return
	if rig.photo:
		if code in [-MOUSE_BUTTON_WHEEL_UP,-MOUSE_BUTTON_WHEEL_DOWN]:
			rig.adjust(-.049 if code==-MOUSE_BUTTON_WHEEL_UP else .049)
		if key==KEY_HOME:
			rig.photo_zoom=1.
			rig.desired_pan=Vector2.ZERO
			rig.aperture=1.
			rig.focus_bias=0.
		return
	if tea>0.:return
	if key==(KEY_SPACE if prefs.action_of(KEY_SPACE)=="" else KEY_COMMA):
		if _swords_enabled() and land.map!="room":
			if not cast.swords and not cast.busy and cast.state=="idle" and not cast.sit:
				cast.set_swords(true)
				cast.ride_only=cast.swords!=null
			cast.toggle_ride()
		elif prefs.values.developer and not prefs.values.dev_swords:
			ink.notice("请在设置的助战页开启三剑",1.33)
		else:
			ink.notice("屋内不宜御剑" if land.map=="room" else "胜过沈霜后，方可御剑",1.33)
		return
	if key in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT]:
		ink.equip(ink.blade_index()+(-1 if key==KEY_BRACKETLEFT else 1))
		return
	if act in ["attack","attack_alt","guard","dash","flight","ultimate"]:
		if prefs.held.has(code):return
		prefs.held[code]=true
	match act:
		"interact":
			if cast.duel:
				if cast.can_execute():cast.command("execute")
			else:_meet()
		"attack","attack_alt":cast.command("attack",source)
		"art":cast.command("art")
		"flight","ultimate":
			if cast.can_use_flight():cast.command(act)
		"dash":
			if cast.duel or land.arena or cast.riding():cast.command("dash")
		"parry":cast.command("parry")
		"guard":cast.command("guard",source)
		"taiji","taiji_alt":
			if cast.duel:cast.command("taiji")

func _street(dt):
	if not active or cast.duel or cast.busy or land.arena or ink.detail:
		ink.chatter={}
		return
	chat_wait-=dt
	if ink.chatter.is_empty():
		if chat_wait>0.:return
		var closest=5.1
		var who=""
		for key in STREET_LINES:
			if not land.npcs.has(key):continue
			var distance=cast.pos.distance_to(land.npcs[key])
			if distance<closest:
				closest=distance
				who=key
		if who.is_empty():return
		ink.chatter={"id":who,"line":STREET_LINES[who][chatter_order%2],"t":0.,"at":Vector2.ZERO}
		if who=="temple_cat":music.play("cat",land.npcs[who],-18.)
		chatter_order+=1
		chat_wait=8.7+fmod(chatter_order*5.41,4.2)
	var chat=ink.chatter
	var p=land.npcs[chat.id]
	chat.t+=dt
	if chat.t>=2.18 or p.distance_to(cast.pos)>6.4:
		ink.chatter={}
		return
	var head=land.spot(p.x,p.y,1.16 if chat.id=="temple_cat" else 1.91)
	chat.at=rig.cam.unproject_position(head)
	if chat.at.x<24. or chat.at.x>1896. or chat.at.y<85.:ink.chatter={}

func _update_ui(dt):
	near=land.interact(cast.pos) if not cast.duel and not cast.busy and not transition and tea<=0. and just_arrived<=0. else ""
	if near=="dummy" and (cast.flight.heart>0. or cast.flight.pass_age<1.):near=""
	var anchor=Vector2.ZERO
	if near!="":
		var m=land.marks[near]
		var q=land.spot(m.p.x,m.p.y,m.up)
		if near in ["pass","return","exit"]:q=cast.hero.position+Vector3.UP*1.186
		anchor=rig.cam.unproject_position(q)
	if near=="storyteller" and not narrator and playing and not transition and not rig.photo and not ink.blocked:
		ink.interact("storyteller")
		narrator=true
	elif near!="storyteller" and land.map=="room" and cast.pos.distance_to(land.npcs.storyteller)>2.4:
		narrator=false
	var data={"map":land.map,"near":near,"anchor":anchor,"hp":cast.hp,"duel":cast.duel,
		"player_at":rig.cam.unproject_position(cast.hero.position+Vector3.UP*.69),
		"enemy_hp":cast.enemy_hp,"posture":cast.posture,"day":rig.day,"rain":rig.rain,
		"available":not cast.busy and tea<=0. and not transition and not rig.photo}
	if cast.duel:data.merge(cast.battle_ui())
	elif land.arena or cast.armed or cast.shield_time>0.:
		data.merge(cast.sword_ui())
	_street(dt)
	ink.tick(dt,data)
func _process(delta):
	if warming or staging:return
	if saving and not saving.is_alive():_wait_for_save(false)
	if not cast or not is_instance_valid(cast):return
	if quitting or camera_roll.taking:return
	var dt=minf(delta,.067)
	prefs.advance(dt)
	session_time+=dt
	just_arrived=maxf(0.,just_arrived-dt)
	since_interact+=dt
	dialogue_delay=maxf(0.,dialogue_delay-dt)
	if lost_focus and not qa:
		music.setting=.29
		music.tick(dt,cast,rig,ink.mode=="menu")
		return
	music.setting=1.
	if tea>0. and not rig.photo:
		tea-=dt
		if tea<=0.:_stand()
	active=playing and not transition and not rig.photo and not ink.blocked and tea<=0.
	var previous_z=cast.pos.y
	cast.tick(delta if active else dt,active)
	if active and land.map=="town" and ink.progress.quest in ["q3_duel","q4_done"]:
		if previous_z> -20.437 and cast.pos.y<= -20.437 and absf(cast.pos.x-5.03)<1.118:
			change_map("ridge")
	rig.finisher=cast.focus
	rig.action_shot(cast,dt)
	rig.duel_intro=1.-smoothstep(0.,.8,cast.match_age) if cast.duel else 0.
	rig.tick(dt,cast.pos,false,cast.duel,cast.enemy_pos)
	air.tick(dt)
	_update_ui(dt)
	music.tick(dt,cast,rig,ink.mode=="menu")
	if active and not cast.duel and not savefile.is_empty():
		autosave+=dt
		if cast.walking:pending=true
		if pending and autosave>7.:_store(true)


func leave(exit_code=0):
	if quitting:return
	quitting=true
	prefs.flush()
	save_now()
	# A last high-resolution frame may have taken longer than a timer's duration.
	# Drain audio playbacks over a minimum number of real mixer and game frames.
	var tree=get_tree()
	var fade=create_tween().set_parallel(true).set_trans(Tween.TRANS_SINE)
	fade.tween_property(veil,"color:a",1.,.16)
	fade.tween_method(music.fade_out,1.,0.,.16)
	await fade.finished
	fade=null
	music.shutdown()
	var start=Time.get_ticks_msec()
	var ticks=0
	while ticks<13 or Time.get_ticks_msec()-start<200:
		await tree.process_frame
		ticks+=1
	tree.quit(exit_code)

