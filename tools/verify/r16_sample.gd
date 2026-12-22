extends "res://tools/verify/r10_photos.gd"
## Isolated animation sampler. No recording code in the game or export.
const Kit=preload("res://code/lessons.gd")
const Rig=preload("res://code/returning_swords.gd")
var a
var takes={}
var cels=[]
var origin
var sounds=[]
var when=0.
var scale0

func xy(v):
	return [roundi(v.x*scale0),roundi(-v.dot(Rig.UP)*scale0)]

func pose(h,p):
	var cel=h.sprite_frames.get_frame_texture(h.animation,h.frame)
	var src=[cel.atlas.resource_path.trim_prefix("res://"),int(cel.region.position.x),int(cel.region.position.y),
		h.equipment if h.atlas==h._base_atlas else -1]
	if not cels.has(src):cels.append(src)
	return [cels.find(src),int(h.flip_h)]+xy(p-origin)

func steel(p,axis,layer):
	return xy(p-origin)+xy(axis)+[layer]

func sample():
	var sole=a._point(a.pos)+Vector3.UP*a.arc_height
	var blades=[]
	if a.air.active:blades.append(steel(a.air.center,a.air.leading*a.air.size,int((a.air.center-sole).dot(Rig.VIEW)>.23)))
	else:blades.append([])
	if a.swords:
		for b in a.swords.blades:
			blades.append(steel(b.global_position,b.global_basis.y,int((b.global_position-sole).dot(Rig.VIEW)>.23)+2*int(b.was_lit)))
	var waves=[]
	for w in a.waves.active:
		if w.fired and w.slot<0:waves.append(xy(a._eye(w.p)-origin)+[int(w.hostile)])
	var flock=[]
	if a.fx.flock and a.fx.shown:
		var mesh=a.fx.flock.multimesh
		for i in a.fx.shown:
			var paint=mesh.get_instance_custom_data(i)
			if paint.a==1. or paint.r<.1:continue
			var xf=mesh.get_instance_transform(i)
			flock.append(steel(xf.origin-xf.basis.x*.5,xf.basis.x,roundi(paint.r*100)))
	return [roundi(when*1000.),pose(a.hero,sole),pose(a.enemy,a._point(a.enemy_pos)),blades,
		xy(a.hero.steel_point(false,a.shadow_caster)-origin),a.charge,roundi(a.arc_height*scale0),waves,
		a.foe_kind if a.foe_move=="tell" else -1,flock,a.fx.style,
		xy(a.enemy.steel_point(false)-origin)+xy(a.enemy.steel_point(true)-origin),
		xy(a.hero.socket_point(a.hero.fingers,a.shadow_caster)-origin)]

func cue(id,_at,gain):
	if id.begins_with("pofeng/") or id in ["parry","guard","slip","taiji","reflect","execute1","execute2","execute3","swing0","swing1","swing2","swing3","dash","draw","spark","hit","release_wave","tell0","tell1","tell2","tell3"]:
		sounds.append([roundi(when*1000.),id,gain])

func setup_take(form,sky):
	var h=g.ink
	h.progress=h.FRESH.duplicate()
	h.progress.three_swords=sky
	h.progress.bamboo=sky
	h.progress.quest="q4_done" if sky else "q3_duel"
	var district="cliff" if sky else "ridge"
	g.mount(district,Vector2(0.,2.6))
	h.explore()
	h.progress["wen_lesson" if sky else "shen_lesson"]=form
	a=g.cast
	g._action("duel")
	if form=="done":
		a.duel=false
		a.warp(Vector2(-1.,.1))
		a.enemy_pos=Vector2(1.55,.1)
		a.turn_toward(a.enemy_pos)
		a._pose()
	if a.swords:a.swords.pick_rng.seed=191
	origin=a._point(a.pos)
	scale0=10./a.hero.pixel_size
	when=0.
	sounds=[]
	a.sound.connect(cue)

func release_take():
	a.sound.disconnect(cue)
	g._release_controls()

func record(form):
	var sky=form in Kit.SKY or form=="chase"
	var extra=form in ["combo","ground","chase","counter"]
	setup_take("done" if extra else form,sky)
	var frames=[]
	var actions=[]
	var slow=-1
	var done=-1
	var hold=-1
	var draw=-1
	var order=[]
	var finish=-1
	if form=="chase":
		a.flight.force=6
		tap(KEY_3)
	for n in 480:
		var ms=roundi(when*1000.)
		if a.lesson and a.lesson.slow_now(a) and slow<0:slow=n
		if n==18:
			match form:
				"blade":
					tap(KEY_BRACKETRIGHT)
					actions.append([ms,"swap"])
				"shield":tap(KEY_5)
				"finish","combo":tap(KEY_R)
				"ride","single","trio":tap(KEY_SPACE)
				"pass":tap(KEY_2)
				"array":tap(KEY_3)
				"ground":key(KEY_R,true)
				"counter":tap(KEY_SHIFT)
		if slow>=0 and n==slow+18:
			match form:
				"guard":a.command("guard",2)
				"parry":tap(KEY_E)
				"evade":tap(KEY_SHIFT)
				"reflect":tap(KEY_Q)
			actions.append([ms,form])
		match form:
			"blade":
				if n==46:tap(KEY_R)
			"finish":
				if n==61:tap(KEY_F)
			"ride":
				if n==92:tap(KEY_SPACE)
			"single":
				if n==58:key(KEY_R,true)
			"trio":
				if n==56:tap(KEY_5)
				if n==67:key(KEY_R,true)
			"array":
				if n==96:tap(KEY_2)
				if n==139:tap(KEY_3)
			"ground":
				if n==64:key(KEY_R,false)
			"chase":
				if n==73:key(KEY_2,true)
				if n==126:key(KEY_2,false)
			"counter":
				if n==33:tap(KEY_R)
			"combo":
				if n in [43,68,93]:tap(KEY_R)
		if form in ["single","trio"] and a.air.mode=="summon":
			if draw<0:
				draw=ms-roundi(a.elapsed*1000.)
				order=a.swords.order.duplicate()
			if a.state=="charge" and not sounds.any(func(s):return s[1] in ["pofeng/0_single","pofeng/0_charge"]):
				sounds.append([ms,"pofeng/0_single" if form=="single" else "pofeng/0_charge",-6.,ms-draw])
			if a.charge==a.charge_limit:
				if hold<0:hold=n
				if n==hold+12:key(KEY_R,false)
		frames.append(sample())
		if done<0 and a.lesson and a.lesson.passed:
			done=ms
			finish=n+48
		if extra:finish={"combo":146,"ground":114,"chase":164,"counter":98}[form]
		if finish>=0 and n>=finish:break
		when+=(Kit.SLOW if a.lesson and a.lesson.slow_now(a) else 1.)/60.
		a.tick(1./60.,true)
	check(extra or done>0,"course "+form)
	print("TAKE ",form," ",frames.size()," completed=",done," draw=",draw," order=",order," cues=",actions)
	takes[form]={"frames":frames,"slow":frames[slow][0] if slow>=0 else -1,"actions":actions,
		"done":done,"draw":draw,"order":order,"sounds":sounds,"title":Kit.TITLES.get(form,form)}
	release_take()

func _maps():
	if not lite:
		# Double-resolution clean plates for the close lens. The lite take
		# remains a separate, unmodified point of reference.
		view.size=Vector2i(2560,1080)
		for sky in [false,true]:
			setup_take("trio" if sky else "blade",sky)
			step(138)
			a.hide()
			for dusk in [0,1]:
				g.prefs.sky(dusk,false)
				g.rig.tick(.016,a.pos,true,true,a.enemy_pos)
				g.air.tick(.016)
				await frame()
				await shot("lens-%s-%d"%[g.land.map,dusk])
			a.show()
			release_take()
		return
	for form in Kit.GROUND+Kit.SKY+["combo","ground","chase","counter"]:
		record(form)
		await process_frame
	var names={}
	for id in g.prefs.keys:names[id]=g.prefs.label(id)
	names.ride=g.prefs.label("ride")
	var file=FileAccess.open(OS.get_environment("HDWORK").path_join("forms.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"takes":takes,"cels":cels,"keys":names,"edges":a.EDGES,"notes":a.NOTES,"rate":Kit.SLOW,
		"course":Kit.GROUND+Kit.SKY,"moves":g.ink.heads.moves+[g.ink.heads.returning]+g.ink.heads.flight}))
	file.close()
	for form in ["blade","parry","evade","reflect","trio"]:
		var sky=form=="trio"
		setup_take(form,sky)
		step(122)
		if form in ["blade","trio"]:
			a.hide()
			await shot("plate-"+g.land.map)
			a.show()
		if form in ["parry","evade","reflect"]:
			for j in 360:
				if a.lesson.slow_now(a):break
				step(1)
			step(20)
		if sky:
			tap(KEY_SPACE)
			step(52)
			tap(KEY_5)
			step(20)
			key(KEY_R,true)
			step(234)
		await shot(form,true)
		release_take()
	g.mount("cliff",Vector2(0.,2.6))
	g.ink.open_folio(1)
	step(80)
	await shot("folio",true)

func _swords():pass
func _duel():pass
