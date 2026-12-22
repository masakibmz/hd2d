extends "res://tools/verify/r10_photos.gd"

func _maps():
	for face in [0,2]:
		await _draws(face)

func _draws(face):
	var prefix="front-" if face==0 else "back-"
	for mounted in [false,true]:
		for count in [1,3]:
			stage("town",g.START)
			var a=g.cast
			a.turn_toward(a.pos+(Vector2.DOWN if face==0 else Vector2.UP))
			step(42)
			if not mounted and count==1:await shot(prefix+"town",true)
			if mounted:
				tap(KEY_SPACE)
				step(51)
			if count==3:a._grant_shield()
			key(KEY_R,true)
			# Force the right socket for a reproducible single draw.
			if count==1:
				a.swords.order.erase(2)
				a.swords.order.push_front(2)
			step(186)
			check(a.hero.look==face and a.charge==count,"charge direction")
			await shot(prefix+("mounted" if mounted else "ground")+str(count),true,a._eye(a.pos,.95+a.arc_height),10.)
			key(KEY_R,false)
			step(252)
			check(a.swords.docked()==3,"all docked")

func _swords():pass
func _duel():pass
