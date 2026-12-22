extends RefCounted
## Each checkpoint names the next unfinished form. The instructor borrows
## normal attacks and collisions, never the match result or victory path.
const GROUND=["blade","shield","guard","parry","evade","reflect","finish"]
const SKY=["ride","single","trio","pass","array"]
const FEEDS={"guard":0,"parry":1,"evade":2,"reflect":3}
const TITLES={"blade":"换剑试锋","shield":"退亦有方","guard":"横剑格挡","parry":"迎锋卸势",
	"evade":"闪身避锋","reflect":"太极回送","finish":"破势处决","ride":"踏剑起落",
	"single":"一刃去来","trio":"悬剑凝气","pass":"踏浪惊鸿","array":"万剑朝宗"}
const PRAISE={"blade":"剑合手了。","shield":"末剑落稳，盾就成了。","guard":"挡住了。留意白条，格挡要耗气。",
	"parry":"好！这一卸，削的是我的势。","evade":"好身法。","ride":"落得轻，没惊动松针。",
	"single":"去时伤身，回时削势。","trio":"三剑齐归。","pass":"人已过，剑还在身后。"}
const SLOW=.24
var course:Array
var index=0
var form:String
var initial_style=0
var stage=0
var delay=0.
var passed=false
var feedback=""
var ready=false
var timer=0.

func _init(mountain:bool,checkpoint:String):
	course=SKY if mountain else GROUND
	index=maxi(0,course.find(checkpoint))
	form=course[index]

func begin(a):
	a.prefs.held.clear()
	var span=5.0 if form in ["reflect","ride","single","trio","pass","array"] else 1.48
	a.warp(Vector2(-span*.5,.24))
	a.enemy_pos=Vector2(span*.5,-.24)
	a.enemy_dir=a._toward(a.enemy_pos,a.pos)
	a.facing= -a.enemy_dir
	a.gait.clear(a._dir_index(a.facing))
	a.foe_gait.clear(a._dir_index(a.enemy_dir))
	a.heal()
	a.armed=true
	a.enemy_hp=100.
	a.posture=4. if form=="finish" else 100.
	a.foe_hurt=0.
	a.hero_hurt=0.
	a.foe_guard=false
	a._set_foe("idle")
	if form=="array":a.flight.force=a.flight.MAX_FORCE
	initial_style=a.fx.style
	stage=0
	timer=0.
	delay=0.
	feedback=""
	passed=false
	ready=false
	a._pose()

func allows(key):
	if delay>0.:return false
	match form:
		"blade":return key=="attack"
		"shield":return key=="art"
		"guard":return key=="guard"
		"parry":return key in ["guard","parry"]
		"evade":return key=="dash"
		"reflect":return key=="taiji"
		"finish":return key in ["attack","execute"]
		"ride":return key=="ride"
		"single":return not ready and key in ["ride","attack"]
		"trio":return not ready and key in ["ride","attack","art"]
		"pass":return key=="flight"
		"array":return key in ["flight","ultimate"]
	return false

func success(a):
	if delay>0.:return
	passed=true
	delay=1.27
	feedback=PRAISE.get(form,"这一剑，原物奉还。")
	var next="done"
	if index+1<course.size():next=course[index+1]
	else:
		delay=2.3
		feedback="招式都练过了。各退三步，这回分个胜负。"
	a.lesson_saved.emit(next)

func retry(line):
	if delay>0.:return
	delay=1.32
	feedback=line

# Only called from the combat event that actually connected.
func contact(a,event):
	if delay>0.:return
	if event==form:success(a)
	elif form=="guard" and event=="parry":retry("卸得巧。这回早些按住，试试格挡。")
	elif form=="parry" and event=="guard":retry("早了些。等红光一闪，再接剑。")
	elif form=="trio" and event=="mounted_ward":stage=1
	elif form=="array":
		if event=="gather":stage=1
		elif event in a.flight.CHASE and stage>=1:stage=2
		elif event=="fall":
			if stage==2:success(a)
			else:retry("收得早了。先追一剑，再收阵。")

func slow_now(a):
	if delay>0.:return false
	if form=="reflect":
		for w in a.waves.active:
			if w.hostile and not w.hit_body and w.p.distance_to(a.pos)<3.38:return true
	elif a.foe_move=="tell":
		var remaining=a._windup()-a.foe_time
		if form=="guard":return remaining<.51
		if form=="parry":return remaining<=a.parry_window()
		if form=="evade":return remaining<=a.EVADE_WINDOW
	return false

func tick(a,dt):
	if delay>0.:
		delay-=dt
		if delay>0.:return
		if passed:
			index+=1
			if index==course.size():
				a.lesson=null
				a.prefs.held.clear()
				a._open_bout()
				return
			form=course[index]
		begin(a)
		return
	timer+=dt
	if FEEDS.has(form):
		if a.foe_move=="idle" and timer>=1.35:
			a.foe_kind=FEEDS[form]
			a._set_foe("tell")
		elif a.foe_move in ["strike","recover","stopped"]:
			if form!="reflect":retry("看我的剑尖。再接一次。")
			elif a.waves.active.is_empty() or timer>6.:retry("等剑气近身，再借我的力。")
		return
	match form:
		"shield":
			if a.art_cool>0. and a.state!="art":retry("靠近一步，末剑也要打中。")
		"finish":
			if a.foe_move=="broken" and a.foe_time>a.EXHAUSTION and a.state!="execute":retry("气竭只一瞬。贴近了再出手。")
		"ride":
			if a.ride_height>=1.:stage=1
			if stage==1 and not a.riding():success(a)
		"single","trio":
			var count=1 if form=="single" else 3
			if a.air.mode=="edict" and a.charge_echo==count and (count==1 or stage==1):ready=true
			if form=="trio" and a.air.mode=="summon" and a.charge_limit<3:
				retry("没起盾，只能引一刃。先按 {art}，连斩时再蓄力。")
				return
			if a.waves.emitted and a.waves.active.is_empty() and a.state!="wave":
				if ready and a.waves.emitted==count and a.waves.landed==count and a.waves.back_hits==count:success(a)
				else:retry("让剑走个来回。站稳了，等剑痕亮齐再松手。")
			elif form=="trio" and a.art_cool>0. and a.shield<=0. and not ready and a.state not in ["art","prime","charge","wave"]:
				retry("踏上剑再起盾，趁盾还在就开始蓄力。")
			elif a.state=="break" or (a.state=="wave" and a.air.mode!="edict" and not ready):
				retry("先踏稳脚下的剑，再按住出剑。")
		"pass":
			if a.flight.cooldown>0. and a.flight.move=="":retry("离得远了些。近前再试。")
		"array":
			if a.flight.openings and a.flight.heart<=0. and a.flight.move=="":retry("阵散了。开阵后先追击，再落剑。")

func hint(a):
	if delay>0.:return feedback
	var now=slow_now(a)
	match form:
		"blade":
			if a.fx.style==initial_style:return "青萍、玄岳、残红都在行囊里。按 [ 或 ] 换一把。"
			return "靠近我，轻点 {attack} 或 {attack_alt}，试试这把剑。"
		"shield":return "近身按 {art}，让第三剑打中我，真气自会护身。"
		"guard":return "稳住，别松手。" if a.holding else "现在按住 {guard}，用剑身挡我这一斩。"
		"parry":return "此刻！点 {parry} 卸势。" if now else "先松手。等红光一闪，点 {parry} 迎刃卸势。"
		"evade":return "此刻！按 {dash} 闪身。" if now else "金招挡不住。等重剑将落，按 {dash} 闪身。"
		"reflect":return "按 {taiji} 或 {taiji_alt}，把剑气送回来！" if now else "别走开。等青色剑气近身，用 {taiji} 或 {taiji_alt} 回送。"
		"finish":
			if a.state=="execute":return "收住剑锋。"
			if a.foe_move=="broken":return "趁我气竭，靠近按 {interact} 处决。"
			return "看血条下的白线。近身轻点 {attack} 或 {attack_alt}，破我的势。"
		"ride":
			if stage:return "再按 {ride}，等双脚落地。"
			return "按 {ride} 起剑，站稳了再落地。"
		"single","trio":
			if a.waves.emitted or a.state=="wave":return "站稳，看剑穿身而过，再循原路归来。"
			if not a.riding():return "按 {ride} 起剑，这一式要在剑上使。"
			if form=="trio" and a.state!="art" and stage==0:return "在剑上按 {art} 起盾，连斩时按住 {attack_alt} 或 {attack}。"
			if a.charge>=(1 if form=="single" else 3):return "松手出剑！"
			if form=="single":return "按住 {attack_alt} 或 {attack}，一刃亮起就松手。"
			return "按住 {attack_alt} 或 {attack}，等三刃齐亮再松手。"
		"pass":return "按 {flight} 踏浪，从我身侧穿过去。"
		"array":
			if stage==2:return "再按 {ultimate}，一剑开天。"
			if stage==1:return "点 {flight} 追斩，击中后松手留势。"
			return "剑势六痕已满。按 {ultimate} 开阵。"
	return ""

func prompting(a):
	if delay>0. or ready:return false
	if form=="finish" and a.foe_move=="broken":return a.state!="execute"
	if form=="guard":return true
	if FEEDS.has(form):return slow_now(a)
	return a.state not in ["execute","wave","swing","dash"] and (a.state!="art" or form=="trio")

# Begin tracking the wind-up before the short input window opens.
func framing(a):
	if delay>0.:return false
	if form in ["parry","evade","reflect"] and a.foe_move=="tell":
		return a._windup()-a.foe_time<.59
	return prompting(a)

func action(a):
	match form:
		"blade":return "switch" if a.fx.style==initial_style else "attack_alt"
		"shield":return "art"
		"evade":return "dash"
		"reflect":return "taiji"
		"finish":return "interact" if a.foe_move=="broken" else "attack_alt"
		"single","trio":
			if not a.riding():return "ride"
			if form=="trio" and stage==0 and a.state!="art":return "art"
			return "attack_alt"
		"pass":return "flight"
		"array":return "flight" if stage==1 else "ultimate"
	return form

func ui(a):
	var mode=a.prefs.values.guidance
	var data={"skills":form in ["shield","reflect","trio","pass","array"],"keys":[],"lights":[],"mark":"","hold":false,"fill":0.,"time":timer}
	if mode==2:return data
	var cam=a.camera
	var wrist=a.hero.steel_point(false,a.shadow_caster)
	data.hand=cam.unproject_position(wrist)
	data.tip=cam.unproject_position(a.hero.steel_point(true,a.shadow_caster))
	if delay>0.:
		if mode==0:data.mark="成" if passed else "试"
		return data
	var key=action(a)
	if a.state in ["prime","charge"] and a.swords:
		for i in mini(a.charge,3):
			var blade=a.swords.blades[a.swords.order[i]]
			data.lights.append(cam.unproject_position(blade.global_position))
		data.thread=mode==0
	if not prompting(a) and not FEEDS.has(form):return data
	data["keys"]=["[","]"] if key=="switch" else [a.prefs.label(key)]
	data.now=prompting(a)
	data.hold=form=="guard" or (form in ["single","trio"] and key=="attack_alt")
	if form=="guard" and a.holding:
		data.fill=clampf(timer/(1.35+a._windup()),0.,1.)
	elif data.hold:
		data.fill=clampf(a._charge_value()/(3. if form=="trio" else 1.),0.,1.)
	return data
