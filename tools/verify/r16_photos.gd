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
			"parry":step(121)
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

func _swords():pass
func _duel():pass
