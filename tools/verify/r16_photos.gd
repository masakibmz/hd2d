extends "res://tools/verify/r10_photos.gd"
## Isolated render samples. Use the same hidden parent as r12_capture.ps1.
func _maps():
	g.ink.progress=g.ink.FRESH.duplicate()
	g.ink.progress.quest="q3_duel"
	for form in ["blade","parry","finish","trio","array","done"]:
		var sky=form in ["trio","array","done"]
		g.ink.progress.three_swords=sky
		g.ink.progress.bamboo=sky
		g.ink.progress["wen_lesson" if sky else "shen_lesson"]=form
		stage("cliff" if sky else "ridge",Vector2(0.,2.6))
		g._action("duel")
		step(122)
		match form:
			"parry":
				for i in 300:
					if g.cast.lesson.slow_now(g.cast):break
					step(1)
				step(9)
			"finish":
				tap(KEY_R)
				step(41)
			"trio":
				tap(KEY_SPACE)
				step(52)
				tap(KEY_5)
				step(20)
				key(KEY_R,true)
				step(234)
				check(g.cast.charge==3,"full draw")
		await shot("R16-"+form,true)
		if form=="trio":key(KEY_R,false)

	g.mount("cliff",Vector2(0.,2.6))
	g.ink.open_folio(1)
	g.ink._select_skill(8)
	step(80)
	await shot("R16-manual",true)

func _swords():pass
func _duel():pass
