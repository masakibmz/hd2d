extends "res://tools/verify/sky_study.gd"
# Native, live lens. Do not set a photo centre or change the distance.
func wings():
	for k in 3:
		reset_at(FIELD,k)
		tap(KEY_SPACE)
		step(69)
		check(a.riding() and a.hero.atlas==a.hero.BOARDING,"double footing")
		await shot("ride%d"%k,true)
		if k==0:
			for j in range(1,8):
				var d=Vector2.RIGHT.rotated(PI*j/4.)
				a.turn_toward(a.pos+d)
				step(30)
				var basis=a.fx.flock.multimesh.get_instance_transform(0).basis
				check(basis.x.normalized().dot(a.fx.ride_axis(d))>.999,"blade projection")
				var slope=signf(d.y)*3 if j%2 else 0.
				check(a.hero.feet[0].y==slope and a.hero.feet[1].y==-slope,"projected contact")
				check(not a.swords.blades[k].visible,"single body")
				await shot("bearing"+direction_labels[j],true)
		tap(KEY_SPACE)
		step(47)
		check(not a.riding() and a.swords.blades[k].visible,"sheathed")

func strokes():
	pass
