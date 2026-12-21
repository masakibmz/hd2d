extends SceneTree
## Independent scenarios use real InputEvents and the production state machine.
## The only resets are scene/duel starts. Hits, resources and timing come from play.
const Game=preload("res://code/ferry.gd")
var g
var a
var h
var dt=1./120.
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
func tell(kind,margin):
	for i in ceili(9.1/dt):
		if not a.duel:break
		if a.foe_move=="tell" and a.foe_kind==kind and a._windup()-a.foe_time<=margin:return
		await tick()
	check(false,"waiting for tell "+str(kind))

var measurements=[]
var prior=0.
var zoom
var last_mark=""
class Zoom:
	extends Node
	var game
	var close=0.
	var at=Vector2.INF
	var top=.7
	func _process(_delta):
		if close<=0.:return
		var p=game.cast.pos if not at.is_finite() else at
		var l=game.rig
		l.cam.position=Vector3(p.x,game.land.floor_at(p)+top,p.y)+l.FROM*close
		l.attr.dof_blur_far_distance=close+2.3
		l.attr.dof_blur_near_distance=close-2.18
func mark(label):
	print("SHOT ",Engine.get_frames_drawn()," ",label," ",a.pos," / ",a.state," ",a.swing," ",a.gait.phase," ",h.mode)
func tick():
	await RenderingServer.frame_post_draw
	now+=g.session_time-prior
	prior=g.session_time
	steps+=1
	if a.duel:
		var title=""
		if a.glyph=="卸" and a.glyph_age<.05:title="卸势"+str(a.parries)
		if a.vortex>0.:title="太极卸劲"
		if a.state=="execute":title="处决"
		if a.state=="thrust":title="流云贯日"
		if a.state=="hit":title="受击"
		if a.foe_move=="defeat":title="落败"
		if title!="" and last_mark!=title:
			last_mark=title
			mark(title)
func go(sec):
	var end=now+sec-.00001
	while now<end:await tick()
func fade(goal):
	var tween=create_tween()
	tween.tween_property(g.veil,"color:a",goal,.184)
	await go(.217)
func ward():
	tap(KEY_5)
	check(a.state=="art" and a.shield==0.,"5 begins without ward")
	for i in 96:
		if a.shield>0.:break
		await tick()
	check(a.shield==24. and a.art_step==2 and a.struck,"third stroke grants ward")
func charge(label,button,count,length):
	mark(label)
	var sent=a.waves.emitted
	var sound=cues.get("note1",0)
	event(button,true)
	await go(length)
	check(a.charge==count,label+" blades")
	event(button,false)
	await go(.56)
	check(a.waves.emitted==sent+count and cues.get("note1",0)==sound+int(count==3),label+" releases")
func run():
	dt=1./60.
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.savefile=OS.get_environment("HDWORK").path_join("rushes.json")
	h=g.ink
	a=g.cast
	zoom=Zoom.new()
	zoom.game=g
	zoom.process_priority=480
	root.add_child(zoom)
	Input.use_accumulated_input=false
	g.music.quiet(false)
	await frames(54)
	prior=g.session_time
	await fade(1.)
	g.playing=true
	h.explore()
	h.progress.quest="q3_duel"
	h.hide()
	zoom.close=8.24
	await go(.133)
	mark("街口待机")
	await fade(0.)
	await go(.82)
	mark("侧行八帧")
	event(KEY_D,true)
	await go(1.49)
	event(KEY_D,false)
	mark("收步")
	await go(.48)
	mark("正行")
	event(KEY_S,true)
	await go(.86)
	event(KEY_S,false)
	await go(.36)
	mark("背行")
	event(KEY_W,true)
	await go(.86)
	event(KEY_W,false)
	await go(.38)
	mark("疾跑与折返")
	event(KEY_SHIFT,true)
	event(KEY_D,true)
	await go(.52)
	event(KEY_D,false)
	event(KEY_A,true)
	await go(.986)
	stop_inputs()
	await go(.86)
	await fade(1.)
	g.mount("ridge",Vector2(-3.25,2.72))
	a=g.cast
	h.hide()
	zoom.at=Vector2(-2.13,2.72)
	zoom.close=7.91
	zoom.top=.89
	a.sound.connect(audio)
	event(KEY_D,true)
	await go(.12)
	stop_inputs()
	await go(.27)
	mark("四段连斩")
	await fade(0.)
	await go(.27)
	for j in 4:
		mark(["轻斜挑","反手斜斩","垫步低刺","满月重斩"][j])
		tap("L")
		await go(.23)
		check(a.state=="swing" and a.swing==j,"link "+str(j))
		if j<3:await go(.386)
	check(a.shield==24.,"fourth ward")
	h.show()
	await charge("第四剑接蓄力","L",3,1.49)
	await go(.57)
	h.hide()
	mark("收招接卸势")
	tap("L")
	await go(.395)
	tap(KEY_E)
	check(a.state=="guard","E cancel")
	await go(.58)
	mark("收招接闪避")
	tap("L")
	await go(.376)
	event(KEY_A,true)
	tap(KEY_SHIFT)
	check(a.state=="dash","shift cancel")
	await go(.19)
	event(KEY_A,false)
	await go(.063)
	event(KEY_D,true)
	tap("L")
	await go(.084)
	stop_inputs()
	check(a.state=="thrust","thrust")
	await go(.717)
	await fade(1.)
	a.warp(Vector2(-1.91,1.62))
	zoom.at=Vector2(-1.24,.91)
	zoom.close=8.57
	zoom.top=.73
	await go(.117)
	mark("四向闪避")
	await fade(0.)
	for key in [KEY_W,KEY_S,KEY_D,KEY_A]:
		event(key,true)
		tap(KEY_SHIFT)
		await go(.17)
		check(a.state=="dash","evade")
		event(key,false)
		await go(.473)
	event(KEY_D,true)
	await go(.12)
	stop_inputs()
	await go(.25)
	event("R",true)
	await go(.64)
	check(a.holding,"block")
	event("R",false)
	await go(.25)
	await fade(1.)
	a.warp(Vector2(-2.12,1.88))
	zoom.at=a.pos+Vector2(.41,0)
	zoom.close=6.22
	zoom.top=.84
	await go(.14)
	h.show()
	mark("无盾蓄力")
	await fade(0.)
	await go(.2)
	await charge("常态一刃",KEY_R,1,2.36)
	await go(.64)
	await fade(1.)
	a.warp(Vector2(-2.12,1.88))
	zoom.at=a.pos-Vector2(.38,0.)
	zoom.close=7.64
	await go(.11)
	mark("退亦有方")
	await fade(0.)
	await ward()
	await charge("引剑两鸣",KEY_R,3,1.60)
	await go(.5)
	await fade(1.)
	a.warp(Vector2(-2.81,1.88))
	zoom.at=Vector2(1.18,1.88)
	zoom.close=10.69
	zoom.top=1.015
	await go(.11)
	mark("五键至木桩")
	await fade(0.)
	await ward()
	await charge("三刃疾射与落墨","L",3,1.36)
	await go(1.02)
	check(a.waves.emitted==3 and a.fx.flower_time<.6,"hit post")
	await fade(1.)
	zoom.close=0.
	h.show()
	a.warp(Vector2(-2.01,.66))
	g.rig.tick(.01,a.pos,true)
	mark("真气盾接锋")
	await fade(0.)
	a.start_duel()
	await ward()
	await charge("盾内迎敌","L",3,1.44)
	await go(.24)
	check(a.hp==100. and a.shield==11. and a.waves.landed==3,"ward absorbed white and three impacts")
	await fade(1.)
	g.mount("ridge",Vector2(-2.12,1.88))
	a=g.cast
	await go(.23)
	g.veil.color.a=0.
	mark("与沈霜切磋")
	await bout()
	await go(.33)
	await fade(1.)
	h.explore()
	g.mount("town",Vector2(-3.19,-15.43))
	a=g.cast
	await go(.12)
	await fade(0.)
	mark("真形观")
	await go(.86)
	for k in [KEY_B,KEY_S]:
		tap(k)
		await go(.33)
		mark(["行囊","剑谱","纪事"][h.folio_page])
		await go(1.87 if h.folio_page==1 else 1.14)
	tap(KEY_ESCAPE)
	await go(.39)
	await fade(1.)
	g.mount("town",Vector2(.25,11.08))
	a=g.cast
	await go(.18)
	await fade(0.)
	mark("天时景致")
	tap(KEY_ESCAPE)
	await go(1.54)
	check(h.mode=="settings","settings")
	for title in ["暮秋黄昏","烟雨","月夜","晴昼"]:
		mark(title)
		tap(KEY_D)
		await go(.73)
		event(KEY_SPACE,true)
		await go(2.27 if title=="烟雨" else 1.69)
		event(KEY_SPACE,false)
		await go(.39)
	check(g.prefs.values.weather==0 and not g.rig.rain,"time loop")
	for title in ["键位掌法","声律观感助战"]:
		mark(title)
		tap(KEY_TAB)
		await go(2.28)
	check(h.settings_page==2,"all settings pages")
	tap(KEY_ESCAPE)
	await go(1.12)
	print("REEL ",checked," ",failed," ",cues)
	for line in measurements:print(line)
	g.playing=false
	g.leave(0 if failed.is_empty() else 1)

func bout():
	a.start_duel()
	event(KEY_A,true)
	event("L",true)
	await go(1.29)
	event(KEY_A,false)
	await go(.008)
	event("L",false)
	await tell(0,.12)
	tap("R")
	await go(.47)
	check(a.parries==1 and a.hp==100.,"first parry")
	check(a.waves.landed==1,"single contact")
	await tell(1,.113)
	tap(KEY_E)
	await go(.513)
	check(a.parries==2,"second parry")
	await tell(3,.051)
	for i in ceili(1.72/dt):
		if not a.waves.active.is_empty() and a.waves.active[0].p.distance_to(a.pos)<3.15:break
		await tick()
	tap(KEY_1)
	await go(1.16)
	check(a.waves.sent_back==1 and a.foe_move=="broken","return to caster")
	event(KEY_D,true)
	for i in ceili(1.46/dt):
		if a.pos.distance_to(a.enemy_pos)<1.89:break
		await tick()
	event(KEY_D,false)
	await go(.33)
	tap(KEY_F)
	await go(.986)
	check(a.execute_count==1,"finish")
	await tell(2,.112)
	tap(KEY_SHIFT)
	await go(.247)
	tap("L")
	await go(.842)
	check(a.dodge_count==1 and a.hp==100.,"evade")
	for j in 4:
		tap("L" if j%2==0 else KEY_R)
		await go([.36,.36,.36,.42][j])
	# Continue in the same bout if contact varied with the real frame rate.
	for i in 35:
		if not a.duel or a.ending():break
		if a.foe_move=="tell" and a._windup()-a.foe_time<.21:
			if a.foe_kind<2:tap(KEY_E)
			else:tap(KEY_SHIFT)
			await go(.325)
		else:
			var offset=(a.enemy_pos-a.pos).normalized()
			var dirx=KEY_D if offset.x>0 else KEY_A
			var diry=KEY_S if offset.y>0 else KEY_W
			if abs(offset.x)>.39:event(dirx,true)
			if abs(offset.y)>.39:event(diry,true)
			tap("L")
			await go(.269)
			stop_inputs()
	for i in ceili(3./dt):
		if not a.duel:break
		await tick()
	check(h.mode=="result" and h.won,"victory by input")
	measurements.append("".join(["RESULT ",describe()," ",h.progress]))
	await go(.61)

