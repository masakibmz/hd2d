extends Control
## The supplied script owns dialogue, names and quest progression. Control hints
## and painting live in the drawing layers independently of movement.

signal action(key: String)

const IDS = ["q1_street","q2_temple","q3_duel","q4_done"]
const FRESH = {
	"quest":"q1_street", "coin":false, "pet":false, "tossed":false, "bamboo":false,
	"rank":"", "closing":false, "met_tea":false, "tea_leaf":false,
	"shen_lesson":"", "wen_lesson":"", "rubbing_read":false,
	"three_swords":false, "cliff_rank":"", "sword":"青萍"
}
const LOCS = {"town":"huaidu_town","ridge":"bamboo_ridge","trail":"trail","cliff":"cliff"}
const TASK_RECT = Rect2(31,76,345,54)
const POUCH=Rect2(382,77,93,52)
const FAREWELL_RECT = Rect2(1415,710,120,45)
const BODY_RECT = Rect2(260,579,1420,211)
const CLOSE_BOOK=Rect2(1640,710,185,65)
const DAY_KEYS = ["afternoon","dusk","night"]
var book: Dictionary
var prefs=preload("res://code/preferences.gd").new()
var progress: Dictionary = FRESH.duplicate()
var state: Dictionary = {"map":"town", "near":"", "anchor":Vector2.ZERO, "hp":100.0,
	"duel":false, "enemy_hp":100.0, "posture":100.0, "day":0, "rain":false}
var mode: String = "menu"
var blocked: bool:
	get: return mode!="explore"
var options: Array = []
var pick := 0
var detail := false
var detail_bounds := Rect2()
var has_save := false
var confirm_new := false
var armed_at := 0.0
var clock := 0.0
var elapsed := 0.0
var page_elapsed := 0.0
var silence := 0.0
var line_text := ""
var lines: Array = []
var page := 0
var speaker := ""
var response := -1
var won := false
var rank := ""
var districts={}
var chatter={}
var title_id := ""
var title_age := 20.0
var memo := ""
var memo_source := ""
var memo_age := 20.0
var memo_duration := 3.0
var bark_text := ""
var bark_age := 20.0
var pulse_time := 20.0
var prompt_age := 20.0
var prompt_id := ""
var mouse_pos := Vector2(-2000,-2000)
var _old_hp := 100.0
var _old_qi := 100.0
var _old_enemy_hp := 100.0
var _old_posture := 100.0
var _has_duel := false
var _duel_age := 0.0
var heads={}
var shown=0.
var writing_gate=0.
var turning=0.
var nav_heat=[1.,0.,0.,0.]
var folio_page=0
var chosen_item=0
var chosen_skill=0
var skill_start=0.

func _skill_count():
	return heads.moves.size()+(1+heads.flight.size() if progress.three_swords else 0)

func _select_skill(i):
	chosen_skill=posmod(i,_skill_count())
	skill_start=clock
	queue_redraw()
var last_tap=-1.
var leaf_lift=0.
var old_view={}
var tail=1.
var prompt_fade=0.
var prompt_last={}
var prompt_tail=1.
var details=0.
var cue=1.
var duel_fade=0.
var opening=0.
var old_battle={}
var hover_heat=0.
var manuscript=[]
var reveal_times=PackedFloat32Array()


func _ready():
	mouse_filter=Control.MOUSE_FILTER_IGNORE
	focus_mode=Control.FOCUS_NONE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

func setup(source:Dictionary,save_exists:bool):
	book=source
	heads=JSON.parse_string(FileAccess.get_file_as_string("res://data/卷册.json"))
	show_menu(save_exists)

func _switch(kind:String):
	if kind=="explore" and mode in ["well","talk","result","folio"]:
		old_view=slide()
		tail=0.
	elif kind=="menu" or kind!="explore":
		old_view={}
		tail=1.
	mode=kind
	turning=0.
	shown=0.
	writing_gate=0.
	nav_heat=[1.,0.,0.,0.]
	confirm_new=false
	detail=false
	pick=0
	elapsed=0.
	page_elapsed=0.
	options=[]
	prompt_age=0.
	queue_redraw()

func show_menu(can_continue:bool):
	_switch("menu")
	has_save=can_continue
	if can_continue:
		options.append({"key":"continue","label":book.ui.btn_continue})
	options.append({"key":"new","label":book.ui.btn_start})
	options.append({"key":"settings","label":"设置"})
	options.append({"key":"quit","label":book.ui.btn_quit})
	title_age=20.
	bark_age=20.
	memo_age=20.

func explore():
	_switch("explore")
	speaker=""
	lines=[]
	response=-1
	line_text=""
	bark_age=20.

func map_record(map_id:String)->Dictionary:
	if map_id=="room":return book.teahouse_extra.teahouse
	return book.locations[LOCS.get(map_id,"huaidu_town")]

func quest()->Dictionary:
	if road_open():return book.mountain.steps[mountain_step()]
	return book.quests[progress.get("quest",IDS[0])]

func road_open()->bool:
	return progress.bamboo and progress.closing

func mountain_step()->int:
	if progress.cliff_rank!="":return 3
	if progress.rubbing_read:return 2
	return 1 if state.map=="trail" else 0

func opponent(map_id:String)->String:
	return "wenyan" if map_id=="cliff" else "swordsman"

const INSPECT_NAMES={
	"stone_well":"石井","waterwheel":"水车","tea_banner":"茶幡","laundry":"晒布",
	"archway":"牌楼","kettle":"茶壶","sandals":"草鞋","dummy":"木桩","stele":"古碑"
}

func hint(key:String)->String:
	if book.mountain.gates.has(key):return book.mountain.gates[key]
	if key=="swordsman":return book.dialogues[opponent(state.map)].name
	if key=="rubbing":return "细看断碑" if progress.rubbing_read else "对照残拓"
	match key:
		"enter":return book.teahouse_extra.teahouse.enter
		"exit":return book.teahouse_extra.teahouse.leave
		"return":return book.ui.prompt_return_town
		"pass":return book.ui.prompt_enter_ridge
		"temple_cat":return book.ui.prompt_pet_cat
		"tea_cup":return book.ui.prompt_drink_tea
		"storyteller":return book.ui.prompt_talk
		"stone_well":
			if progress.get("coin",false):return book.ui.prompt_toss_coin
	if book.inspects.has(key):return book.ui.prompt_inspect+INSPECT_NAMES.get(key,"")
	if book.dialogues.has(key):return book.dialogues[key].name
	return ""

func banner(map_id:String):
	tail=1.
	old_view={}
	chatter={}
	title_id=map_id
	if districts.has(map_id) and map_id!="room":
		title_age=20.
		return
	districts[map_id]=true
	title_age=0.
	action.emit("district")
	memo_age=20.
	queue_redraw()

func notice(line:String,duration:float=3.6):
	memo=line
	memo_source=prompt_id
	memo_duration=maxf(duration,.3)
	memo_age=0.
	queue_redraw()

func bark(key:String):
	bark_text=book.dialogues[opponent(state.map)].duel_barks.get(key,"")
	bark_age=0.
	queue_redraw()

func _advance(target:String):
	if IDS.find(progress.get("quest",IDS[0]))+1!=IDS.find(target):return false
	progress.quest=target
	pulse_time=0.
	detail=false
	return true

func _begin(s:String):
	_switch("talk")
	speaker=s
	response=-1
	var script=book.dialogues[s]
	if s in ["swordsman","wenyan"]:
		_pages(script.before_duel)
	elif s=="temple_cat" and progress.get("pet",false):
		_pages(script.after_pet)
	elif s=="taoist" and progress.get("bamboo",false):
		_pages(script.after_duel)
	elif s=="tea_master" and progress.get("met_tea",false):
		_pages(script.repeat)
	else:
		_pages(script.first)

func _pages(texts:Array):
	lines=texts
	page=0
	_page_change()

func _leaf_sound():
	# The source line is immutable. Store a reveal time for each glyph,
	# with short rests at the supplied punctuation.
	shown=0.
	writing_gate=.109
	var age=.034
	reveal_times.clear()
	for token in line_text:
		reveal_times.append(age)
		age+=.027 if token not in ["，","。","？","！","、","—"] else .086
	nav_heat=[1.,0.,0.,0.]
	turning=0.
	action.emit("paper")

func _reveal():
	shown=float(line_text.length())
	writing_gate=42.
	queue_redraw()

func slide():
	return {"mode":mode,"speaker":speaker,"text":line_text,"options":options,"pick":pick,"heats":nav_heat.duplicate(),"count":lines.size(),"page":page,"shown":shown,"page_age":page_elapsed,"age":elapsed,"success":won,"grade":rank,"leaf":folio_page,"item":chosen_item,"skill":chosen_skill}

func _page_change():
	line_text=lines[page]
	_leaf_sound()
	options=[]
	pick=0
	page_elapsed=0.
	if mode=="talk" and response<0 and page==lines.size()-1:
		var closed=speaker=="temple_cat" and progress.get("pet",false)
		closed=closed or (speaker=="taoist" and progress.get("bamboo",false))
		if not closed:options=book.dialogues[speaker].choices
	if mode=="result" and not won and page==lines.size()-1:
		options=book.dialogues[speaker].choices.duplicate(true)
		options[0].label="再战一场"
	queue_redraw()

func interact(key:String):
	if blocked or key=="":return
	detail=false
	memo_age=20.
	title_age=20.
	if key=="swordsman":key=opponent(state.map)
	if key=="rubbing" and progress.rubbing_read:
		notice(book.mountain.again)
		return
	if key=="dummy" and state.map=="cliff":
		notice(prefs.text(book.mountain.practice),7.)
		return
	if book.dialogues.has(key):
		if key=="swordsman" and progress.quest not in ["q3_duel","q4_done"]:
			notice(quest().detail)
			return
		_begin(key)
		return
	match key:
		"ascent":
			if road_open():action.emit("trail")
			else:notice(quest().detail)
		"downhill":action.emit("ridge")
		"summit":
			if progress.rubbing_read:action.emit("cliff")
			else:notice(book.mountain.steps[1].detail)
		"foothill":action.emit("trail")
		"storyteller":
			notice("\n".join(book.teahouse_extra.storyteller.lines),4.3)
			# The approach event can fire before this frame's anchor is committed.
			memo_source="storyteller"
		"pass":
			if progress.quest in ["q3_duel","q4_done"]:action.emit("ridge")
			else:notice(quest().detail)
		"exit","return":action.emit("town")
		"enter":action.emit("room")
		"tea_cup":
			progress.tea_leaf=true
			action.emit("tea")
			notice(book.inspects.tea_cup,4.15)
		"stone_well":
			if progress.get("coin",false):
				_switch("well")
				line_text=book.inspects.stone_well
				_leaf_sound()
				options=[{"label":book.ui.prompt_toss_coin},{"label":farewell()}]
			else:notice(book.inspects.well_no_coin)
		_:
			if book.inspects.has(key):notice(prefs.text(book.inspects[key]),6.8 if key=="dummy" else 3.93)
	queue_redraw()

func farewell()->String:
	return book.dialogues.tea_master.choices[-1].label

func duel_result(victory:bool,grade:String):
	_switch("result")
	won=victory
	rank=grade if book.ui.duel_ranks.has(grade) else "B"
	speaker=opponent(state.map)
	response=-1
	bark_age=20.
	title_age=20.
	memo_age=20.
	var swordsman=book.dialogues[speaker]
	if won:
		var grade_key="cliff_rank" if speaker=="wenyan" else "rank"
		var grade_order=["B","A","S"]
		if grade_order.find(rank)>grade_order.find(progress[grade_key]):progress[grade_key]=rank
		if speaker=="swordsman":
			var first=not progress.bamboo
			progress.bamboo=true
			_advance("q4_done")
			if first:
				progress.three_swords=true
				action.emit("learn")
			_pages(swordsman.on_player_win if first else swordsman.rematch_win)
		else:
			pulse_time=0.
			_pages(swordsman.on_player_win)
		action.emit("saved")
	else:
		_pages(swordsman.on_player_lose)

func _finish():
	var dirty=false
	var begin_duel=false
	var coin_awarded=false
	if speaker=="taoist" and progress.get("bamboo",false) and not progress.get("closing",false):
		progress.closing=true
		dirty=true
	if response>=0 and mode=="talk":
		var answer=book.dialogues[speaker].choices[response]
		if response==0 and speaker in ["tea_master","grocer"]:
			dirty=_advance("q2_temple")
			if speaker=="tea_master" and not progress.get("met_tea",false):
				progress.met_tea=true
				dirty=true
		elif answer.has("reward_item") and speaker=="temple_cat" and not progress.get("pet",false):
			progress.pet=true
			progress.coin=true
			coin_awarded=true
			dirty=true
			notice(answer.reward_item,2.94)
		elif answer.has("advance_quest"):
			dirty=_advance(answer.advance_quest)
		elif answer.get("action","")=="start_duel":
			begin_duel=true
		elif answer.get("action","")=="rubbing" and road_open() and not progress.rubbing_read:
			progress.rubbing_read=true
			pulse_time=0.
			notice(book.mountain.again,5.)
			dirty=true
	explore()
	silence=.135
	if dirty:action.emit("saved")
	if coin_awarded:action.emit("cat")
	if begin_duel:action.emit("duel")

func _decide():
	if pick<0 or pick>=options.size():return
	var option=options[pick]
	action.emit("tick")
	match mode:
		"menu":
			if option.key=="new":
				# A saved journey cannot be replaced by a stray key or double-click.
				if has_save and not confirm_new:
					confirm_new=true
					armed_at=clock
					queue_redraw()
					return
				if confirm_new and clock-armed_at<.23:return
				progress=FRESH.duplicate()
				pulse_time=20.
			action.emit(option.key)
		"well":
			if pick==0 and progress.get("coin",false):
				progress.coin=false
				progress.tossed=true
				action.emit("saved")
				action.emit("coin")
				notice(book.inspects.well_toss_coin,4.25)
			explore()
			silence=.135
		"talk","result":
			if speaker=="taoist" and option.has("advance_quest") and progress.quest=="q1_street":
				explore()
				notice(quest().detail)
				silence=.135
				return
			if mode=="result" and option.get("action","")=="start_duel":
				explore()
				action.emit("duel")
				return
			mode="talk"
			response=pick
			_pages(option.reply)

func _continue():
	if not options.is_empty():
		_decide()
	elif page+1<lines.size():
		page+=1
		_page_change()
	else:
		_finish()

func _back():
	if mode=="menu":
		if has_save:action.emit("continue")
		return
	# Cancelling mid-speech never awards an unheard branch. A completed last
	# line with no selection pending can also be dismissed with Escape.
	if options.is_empty() and page+1>=lines.size() and mode!="result" and speaker not in ["swordsman","wenyan","rubbing"]:
		_finish()
	else:
		explore()
	silence=.16

func option_rect(i:int)->Rect2:
	return slot(mode,options,i)

func slot(kind,picks,i):
	if kind=="menu":
		var first=415. if picks.size()>2 else 445.
		return Rect2(121.,first+float(i)*70.,365.,61.)
	var span=318.
	for opt in picks:
		span=maxf(span,98.+27.*opt.label.length())
	return Rect2(1688.-span,554.-float(picks.size()-i)*61.,span,55.)

func blade_index()->int:
	for i in heads.blades.size():
		if heads.blades[i].name==progress.sword:return i
	return 0

func equip(i:int):
	var choice=heads.blades[posmod(i,heads.blades.size())].name
	if choice==progress.sword:return
	progress.sword=choice
	if mode=="folio":
		chosen_item=0
		turning=0.
	action.emit("equip")
	queue_redraw()

func blade_rect(i:int)->Rect2:
	return Rect2(1043.+190.*i,467.,174.,62.)

func assets_held():
	# All three temperaments share one equipment slot. Quest items retain
	# their original number keys, including the fifth (the rubbing).
	var things=[{"kind":"blade","name":"随身名剑"}]
	if progress.tea_leaf:
		things.append({"kind":"tea","name":"槐花清茶","note":"临走时添的一包茶。粗陶碗里一泡，便是槐渡满街的花香。"})
	if progress.coin:
		var d=book.dialogues.temple_cat.choices[0]
		things.append({"kind":"coin","name":d.reward_item,"note":d.reply[-1]})
	if progress.bamboo:
		var victory=book.dialogues.swordsman.on_player_win
		things.append({"kind":"bamboo","name":"槐渡竹牌","note":victory[1]})
	if road_open():
		things.append({"kind":"rubbing","name":"四岳残拓","note":book.mountain.again if progress.rubbing_read else book.mountain.steps[0].detail})
	return things

func open_folio(leaf=0):
	_switch("folio")
	folio_page=leaf
	manuscript=assets_held()
	chosen_item=manuscript.size()-1
	_select_skill(0)
	memo_age=30.
	title_age=30.
	leaf_lift=0.
	action.emit("paper")

func _turn_page(i):
	if folio_page==i:return
	folio_page=i
	leaf_lift=0.
	turning=0.
	action.emit("paper")
	queue_redraw()

func _select_entry(i):
	if folio_page!=0 or i<0 or i>=manuscript.size() or chosen_item==i:return
	chosen_item=i
	turning=0.
	action.emit("tick")
	queue_redraw()

func tab_rect(i):
	return Rect2(128.,276.+i*79.,300.,61.)

func item_rect(i):
	return Rect2(618.,245.+i*76.,252.,59.)

func _folio_hit(click):
	if CLOSE_BOOK.has_point(mouse_pos):
		if click:_folio_input(KEY_ESCAPE,MOUSE_BUTTON_NONE)
		return
	for i in 3:
		if tab_rect(i).has_point(mouse_pos):
			_turn_page(i)
			return
	if folio_page==1 and mouse_pos.x>=618. and mouse_pos.x<1660.:
		var learned=progress.three_swords
		var i=roundi((mouse_pos.y-(94. if learned else 122.))/(45.5 if learned else 73.))
		if i>=0 and i<_skill_count() and i!=chosen_skill:_select_skill(i)
	if folio_page==0:
		if click and chosen_item==0:
			for i in heads.blades.size():
				if blade_rect(i).has_point(mouse_pos):
					equip(i)
					return
		for j in manuscript.size():
			if item_rect(j).has_point(mouse_pos):_select_entry(j)

func _folio_input(key,mouse,action_id=""):
	if folio_page==0 and (key in [KEY_BRACKETLEFT,KEY_BRACKETRIGHT] or (chosen_item==0 and key in [KEY_ENTER,KEY_KP_ENTER])):
		equip(blade_index()+(-1 if key==KEY_BRACKETLEFT else 1))
	elif key>=KEY_1 and key<=KEY_5:
		_select_entry(key-KEY_1)
	elif key==KEY_ESCAPE or (action_id=="bag" and mouse!=MOUSE_BUTTON_LEFT) or mouse==MOUSE_BUTTON_RIGHT:
		action.emit("paper")
		explore()
		silence=.156
	elif mouse==MOUSE_BUTTON_LEFT:_folio_hit(true)
	elif key==KEY_UP or action_id=="up":_turn_page(posmod(folio_page-1,3))
	elif key==KEY_DOWN or action_id in ["down","task"]:_turn_page((folio_page+1)%3)
	elif key in [KEY_LEFT,KEY_RIGHT] or action_id in ["left","right"] or mouse in [MOUSE_BUTTON_WHEEL_UP,MOUSE_BUTTON_WHEEL_DOWN]:
		var step=-1 if key==KEY_LEFT or action_id=="left" or mouse==MOUSE_BUTTON_WHEEL_UP else 1
		if folio_page==0 and manuscript.size()>1:_select_entry(posmod(chosen_item+step,manuscript.size()))
		elif folio_page==1 and mouse==MOUSE_BUTTON_NONE:_select_skill(chosen_skill+step)
		else:_turn_page(posmod(folio_page+step,3))
	return true

func _select(which):
	if pick==which:return
	confirm_new=false
	pick=which
	turning=0.
	action.emit("tick")
	queue_redraw()

func prompt_visible()->bool:
	if mode!="explore" or detail or state.get("duel",false) or title_age<=1.5:return false
	if memo_age<memo_duration and prompt_id==memo_source:return false
	return not prompt_id.is_empty() and not hint(prompt_id).is_empty()

func prompt_rect()->Rect2:
	return Rect2()

func has_back_link(picks:Array)->bool:
	# A scripted farewell still has a spoken response. The unobtrusive
	# return link must also allow leaving without selecting a response.
	return not picks.is_empty()

func _option_hit(p:Vector2)->int:
	for i in options.size():
		if option_rect(i).grow_individual(26.,0.,16.,0.).has_point(p):return i
	return -1

func handle(event:InputEvent)->bool:
	if not visible or book.is_empty():return false
	if event is InputEventMouseMotion:
		mouse_pos=event.position
		if mode=="folio":
			_folio_hit(false)
			if folio_page==0 and chosen_item==0:queue_redraw()
			return true
		var idx=_option_hit(mouse_pos)
		if idx>=0:_select(idx)
		return blocked
	var key=KEY_NONE
	var mouse=MOUSE_BUTTON_NONE
	if event is InputEventKey:
		if not event.pressed or event.echo:return blocked
		key=event.keycode if event.keycode!=KEY_NONE else event.physical_keycode
	elif event is InputEventMouseButton:
		if not event.pressed:return blocked
		mouse_pos=event.position
		mouse=event.button_index
		if event.double_click and blocked:return true
	else:return false
	var action_id=prefs.action_of(prefs.code_of(event))
	if mode=="folio":return _folio_input(key,mouse,action_id)
	if mode=="explore":
		if state.get("duel",false):return false
		if silence>0. and (action_id=="interact" or mouse==MOUSE_BUTTON_LEFT):return true
		if mouse==MOUSE_BUTTON_LEFT and POUCH.has_point(mouse_pos):
			if state.get("available",true):open_folio()
			return true
		if mouse==MOUSE_BUTTON_LEFT and prompt_visible() and prompt_rect().grow(4.).has_point(mouse_pos):
			if not event.double_click:action.emit("interact")
			return true
		var task_hover=TASK_RECT.grow(5).has_point(mouse_pos) or (detail and detail_bounds.has_point(mouse_pos))
		if action_id=="task" or (mouse==MOUSE_BUTTON_LEFT and task_hover):
			detail=not detail
			action.emit("paper")
			if detail:title_age=20.
			queue_redraw()
			return true
		if action_id=="bag":
			if state.get("available",true):open_folio()
			return true
		return false
	var confirm=action_id=="interact" or key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	if key==KEY_ESCAPE or (mouse==MOUSE_BUTTON_RIGHT and not confirm):
		action.emit("paper")
		_back()
		return true
	if mode in ["talk","well","result"]:
		var body_click=mouse==MOUSE_BUTTON_LEFT and BODY_RECT.has_point(mouse_pos) and not (has_back_link(options) and FAREWELL_RECT.has_point(mouse_pos))
		if (body_click or key==KEY_SPACE) and shown<float(line_text.length()):
			last_tap=clock
			_reveal()
			return true
		if mouse==MOUSE_BUTTON_LEFT or confirm:
			if clock-last_tap<.067:return true
			last_tap=clock
	if mouse==MOUSE_BUTTON_LEFT:
		if mode!="menu" and has_back_link(options) and FAREWELL_RECT.has_point(mouse_pos):
			_back()
			return true
		var idx=_option_hit(mouse_pos)
		if idx>=0:
			pick=idx
			_decide()
		elif options.is_empty() or confirm:
			_continue()
		return true
	if not options.is_empty():
		var delta=0
		if key in [KEY_UP,KEY_LEFT] or action_id in ["up","left"] or mouse==MOUSE_BUTTON_WHEEL_UP:delta=-1
		if key in [KEY_DOWN,KEY_RIGHT] or action_id in ["down","right","task"] or mouse==MOUSE_BUTTON_WHEEL_DOWN:delta=1
		if delta:
			_select(posmod(pick+delta,options.size()))
			return true
		if mode!="menu" and key>=KEY_1 and key<=KEY_3 and key-KEY_1<options.size():
			pick=key-KEY_1
			_decide()
			return true
	if confirm:
		_continue()
		return true
	if key==KEY_F12:return false
	return true

func _reading(dt):
	if mode not in ["talk","well","result"]:return
	var was=floori(shown)
	var size_chars=reveal_times.size()
	while shown<size_chars and page_elapsed>=reveal_times[floori(shown)]:
		shown=floori(shown)+1.
	if shown<size_chars:
		var i=floori(shown)
		var start=reveal_times[i-1] if i>0 else 0.
		shown=i+clampf((page_elapsed-start)/maxf(.001,reveal_times[i]-start),0.,.9999)
	if floori(shown)>was and page_elapsed>writing_gate and dt<.28:
		action.emit("writing")
		writing_gate=page_elapsed+.112+fmod(float(was)*.0183,.065)

func tick(dt:float,new_state:Dictionary):
	if prompt_visible() and new_state.get("near","")!=prompt_id:
		prompt_last={"anchor":state.anchor,"label":hint(prompt_id),"rect":prompt_rect(),"gain":prompt_fade}
		prompt_tail=0.
	if _has_duel and not new_state.get("duel",false):old_battle=state.duplicate()
	state=new_state
	clock+=dt
	if confirm_new and clock-armed_at>6.:confirm_new=false
	elapsed+=dt
	silence=maxf(0.,silence-dt)
	page_elapsed+=dt
	turning+=dt
	leaf_lift+=dt
	opening+=dt
	_reading(dt)
	for i in nav_heat.size():
		nav_heat[i]=lerpf(nav_heat[i],1. if i==pick else 0.,1.-exp(-dt*23.))
	tail=minf(1.,tail+dt/.162)
	if tail>=1.:old_view={}
	prompt_tail=minf(1.,prompt_tail+dt/.147)
	if prompt_tail>=1.:prompt_last={}
	details=move_toward(details,1. if detail else 0.,dt*6.3)
	duel_fade=move_toward(duel_fade,1. if state.duel else 0.,dt*4.73)
	memo_age+=dt
	title_age+=dt
	bark_age+=dt
	pulse_time+=dt
	prompt_age+=dt
	var near=state.get("near","")
	if prompt_id!=near:
		prompt_id=near
		prompt_age=0.
		prompt_fade=0.
	prompt_fade=move_toward(prompt_fade,1. if prompt_visible() else 0.,dt*7.81)
	hover_heat=lerpf(hover_heat,float(prompt_visible() and prompt_rect().grow(5.).has_point(mouse_pos)),1.-exp(-dt*23.))
	if state.get("duel",false):
		if not _has_duel:
			_duel_age=0.
			_old_enemy_hp=100.
			_old_posture=100.
			_old_hp=100.
		_duel_age+=dt
		_old_hp=maxf(state.hp,move_toward(_old_hp,state.hp,dt*49.))
		_old_enemy_hp=maxf(state.enemy_hp,move_toward(_old_enemy_hp,state.enemy_hp,dt*42.))
		_old_posture=maxf(state.posture,move_toward(_old_posture,state.posture,dt*67.))
	else:
		_old_hp=state.hp
	var qi=new_state.get("qi",100.)
	_old_qi=maxf(qi,move_toward(_old_qi,qi,dt*73.))
	_has_duel=state.get("duel",false)
	if visible and _page_animating(dt):queue_redraw()

func _page_animating(_dt):
	return true

