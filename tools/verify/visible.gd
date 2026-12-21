extends SceneTree
## Independent scenarios use real InputEvents and the production state machine.
## The only resets are scene/duel starts. Hits, resources and timing come from play.
const Game=preload("res://code/ferry.gd")
var g
var a
var h
var dt=1./60.
var folder
var failed=[]
var checked=0
var cues={}
var now=0.
var steps=0
var keys={}
var case_name=""


func _initialize():call_deferred("run")

func event(k,on):
	var e
	if k in ["L","R"]:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT if k=="L" else MOUSE_BUTTON_RIGHT
		e.position=Vector2(945,385)
		e.pressed=on
	else:
		e=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=on
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	keys[k]=on
func tap(k):
	event(k,true)
	event(k,false)
func stop_inputs():
	for k in keys:
		if keys[k]:event(k,false)
func audio(id,_p,_db):
	if id.begins_with("pofeng/"):id=id.get_slice("_",1)
	cues[id]=cues.get(id,0)+1
func check(ok,what):
	checked+=1
	if not ok:
		var label=case_name+" / "+what
		if not label in failed:
			failed.append(label)
			measurements.append("".join(["FAIL ",label," ",describe()]))
func describe():
	return [snappedf(now,.001),a.state,a.foe_move,a.foe_kind,snappedf(a.foe_time,.001),a.pos,a.enemy_pos,a.hp,a.qi,a.posture,a.enemy_hp,a.parries,a.waves.emitted,a.waves.landed,a.waves.sent_back,a.dodge_count,a.execute_count]
func frames(n=2):
	for j in n:await RenderingServer.frame_post_draw
var pics={}
func photo(label):
	if pics.has(label):return
	var image=root.get_texture().get_image()
	check(image.save_png(folder.path_join(label+".png"))==OK,"save "+label)
	pics[label]=1
	print("PHOTO ",label," ",a.pos," ",a.state," ",a.elapsed," ",a.foe_move," ",a.foe_time)
var measurements=[]
var prior=0.
var section=""
func tick():
	await RenderingServer.frame_post_draw
	now+=g.session_time-prior
	prior=g.session_time
	steps+=1

func go(sec):
	var end=now+sec
	while now<end:await tick()

func until_ward():
	for i in 122:
		if a.shield>0.:break
		await tick()
	check(a.shield==24. and a.cut_frame,"actual ward contact")

func full_draw(slot):
	event(slot,true)
	for i in 143:
		await tick()
		if a.charge==3:break
	check(a.charge==3 and a.charge_limit==3,"three blades")

func trio(slot,label):
	event(slot,false)
	for j in 87:
		await tick()
		if a.waves.emitted==3:break
	check(a.waves.emitted==3,"three cuts "+label)
	photo(label)
	await go(.18)
	photo(label+"飞行")
	await go(1.1)

func run():
	folder=OS.get_environment("HDSHOTS")
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.savefile=OS.get_environment("HDWORK").path_join("motions.json")
	h=g.ink
	a=g.cast
	Input.use_accumulated_input=false
	await frames(23)
	check(g.sheets.warmed and not g.warming,"warmed")
	check(g.sheets.bank.size()==22,"22 pairs")
	check(g.sheets.get_child_count()==45,"44 sprites and brush pool")
	for name in g.sheets.LIST:
		var n=g.sheets.LIST[name][2]
		check(g.sheets.film.get_frame_count(name)==n,"frames "+name)
		for i in n:
			var frame=g.sheets.film.get_frame_texture(name,i)
			check(frame.atlas and Rect2(Vector2.ZERO,frame.atlas.get_size()).encloses(frame.region),"atlas "+name)
	var count=0
	for key in g.music.effects:
		if key in ["cloth","wing"]:continue
		for item in g.music.effects[key]:
			check(item and item.resource_path.begins_with("res://assets/audio/pofeng/" if key.begins_with("pofeng/") else "res://assets/audio/sfx/"),"audio "+key)
			count+=1
	check(count==91+57,"all samples")
	check(g.sheets.brush.bank.size()==16 and g.sheets.brush.forms.size()==7,"brush pool")
	var body=a.hero
	var first=body.samples
	await frames(120)
	check(body.samples-first>=19 and body.samples-first<=21,"idle samples")
	print("WARM ",g.sheets.bank.size()," ",g.sheets.get_child_count()," cues ",count," idle ",body.samples-first)
	g.playing=true
	h.explore()
	h.progress.quest="q3_duel"
	prior=g.session_time
	section="town"
	a.warp(Vector2(5.03,-18.08))
	g.rig.tick(.01,a.pos,true)
	event(KEY_W,true)
	await go(.265)
	photo("穿过牌楼")
	check(a.sight.canvas.visible and not a.contour.visible and a.sight.body==a.hero,"depth outline")
	stop_inputs()
	await go(.31)
	a.warp(Vector2(.25,12.93))
	g.rig.tick(.01,a.pos,true)
	event(KEY_D,true)
	await go(.487)
	photo("踏水")
	check(g.sheets.triggers.splash>0 and g.sheets.triggers.ripples>0,"water response")
	stop_inputs()
	await go(.38)
	a.warp(Vector2(-1.96,-8.21))
	g.rig.tick(.01,a.pos,true)
	event(KEY_W,true)
	await go(.696)
	photo("上石阶")
	stop_inputs()
	await go(.38)
	event(KEY_S,true)
	await go(.478)
	photo("下石阶")
	stop_inputs()
	await go(.56)
	g.mount("ridge",Vector2(-2.12,1.88))
	a=g.cast
	a.sound.connect(audio)
	section="practice"
	await go(.42)
	event(KEY_R,true)
	await go(2.45)
	photo("无盾久蓄")
	check(a.charge==1 and cues.get("note0",0)==1 and not cues.has("note1"),"unshielded ring")
	event(KEY_R,false)
	await go(.318)
	photo("常态一刃")
	check(a.waves.emitted==1 and a.hero.clip==&"rise","single recovery")
	await go(1.1)
	a.warp(Vector2(-3.45,1.88))
	await go(.46)
	photo("武学前")
	tap(KEY_5)
	await go(.145)
	photo("五键起手")
	await go(.246)
	photo("五键回击")
	await until_ward()
	photo("五键授盾")
	await full_draw(KEY_R)
	photo("实机两鸣")
	await trio(KEY_R,"五键三刃")
	a.warp(Vector2(3.79,1.88))
	g.rig.tick(.01,a.pos,true)
	await go(.49)
	for k in 4:
		tap("L")
		for j in 64:
			await tick()
			if a.state=="swing" and a.struck and (a.elapsed>.36 or k==3):break
		check(a.state=="swing" and a.swing==k and a.struck,"practice contact "+str(k+1))
		if k<3:check(a.shield==0.,"no early shield")
		photo("木桩普攻"+str(k+1))
	check(a.shield==24. and a.shield_time==3.,"fourth contact")
	await full_draw("L")
	photo("第四剑接蓄力")
	await trio("L","第四剑三刃")
	check(cues.get("wood",0)+cues.get("wood0",0)+cues.get("wood1",0)+cues.get("wood2",0)>=7,"four cuts and three independent contacts")
	a.warp(Vector2(4.04,1.88))
	g.rig.tick(.01,a.pos,true)
	await go(.4)
	tap("L")
	await go(.44)
	tap(KEY_E)
	check(a.state=="guard","parry cancel")
	await go(.099)
	photo("收招转卸势")
	await go(.48)
	tap("L")
	await go(.436)
	event(KEY_A,true)
	tap(KEY_SHIFT)
	check(a.state=="dash","dodge cancel")
	await go(.105)
	photo("收招转闪避")
	check(a.fx.echoes.size()>=1 and a.fx.echoes[0].node.is_visible_in_tree(),"echo visible")
	await go(.11)
	event(KEY_A,false)
	tap("L")
	await go(.10)
	check(a.state=="thrust","thrust linked")
	photo("回身一刺")
	await go(.76)
	section="duel"
	a.start_duel()
	tap(KEY_5)
	await until_ward()
	event(KEY_R,true)
	for j in 126:
		await tick()
		if a.shield<24.:break
	check(a.hp==100. and a.shield==11. and a.state=="charge","shield absorbs white attack")
	photo("真气盾承伤")
	await go(.16)
	photo("护体不断蓄")
	for j in 105:
		if a.charge==3:break
		await tick()
	photo("对阵两响")
	await trio(KEY_R,"对阵三刃")
	check(a.waves.landed==3,"three duel impacts")
	g.mount("ridge",Vector2(-2.12,1.88))
	a=g.cast
	a.start_duel()
	var prior_guards=cues.get("guard",0)
	event("R",true)
	for j in 610:
		if cues.get("guard",0)>prior_guards:break
		await tick()
	check(cues.get("guard",0)>prior_guards and a.parries==0 and a.holding and a.hp<100.,"ordinary guard")
	photo("常规格挡")
	event("R",false)
	for j in 4000:
		if a.foe_move=="win" and a.foe_time>.41:
			photo("主角沉膝")
			break
		if not a.duel:break
		await tick()
	check(not a.victory and a.hero.clip==&"kneel","defeat kneel")
	for j in 350:
		if h.mode=="result":break
		await tick()
	check(h.mode=="result" and not h.won,"result")
	print("CHECKS ",checked," FAILED ",failed," ",cues)
	for line in measurements:
		if line.begins_with("FAIL"):print(line)
	g.playing=false
	g.leave(0 if failed.is_empty() else 1)
