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
				check(a.swords.blades.all(func(b):return b.visible) and a.air.active,"three on back plus real sword")
				await shot("bearing"+direction_labels[j],true)
		tap(KEY_SPACE)
		step(47)
		check(not a.riding() and a.swords.blades[k].visible,"sheathed")

func strokes():
	for k in 3:
		reset_at(g.land.npcs.dummy-Vector2(3.4,0.),k)
		tap(KEY_SPACE)
		step(48)
		tap(KEY_R)
		step(22)
		await shot("depart%d"%k,true)
		step(8 if k!=1 else 17)
		await shot("hit%d"%k,true)
		tap(KEY_R)
		for j in 60:
			if a.state!="break" or a.air.caught:break
			step(1)
		await shot("receive%d"%k,true)
		step(19)
		check(a.state=="swing" and a.swing==1,"second cut")
		await shot("link%d"%k,true)
	for pair in [[KEY_SHIFT,"slip",14],[KEY_E,"ward",19],[KEY_R,"draw",62],[KEY_2,"rush",22],[KEY_3,"array",59]]:
		reset_at(FIELD)
		tap(KEY_SPACE)
		step(52)
		key(pair[0],true)
		step(pair[2])
		await shot(pair[1],true)
		key(pair[0],false)
		if pair[0]==KEY_R:
			step(31)
			await shot("wave",true)
		if pair[0]==KEY_2:
			step(34)
			await shot("relay",true)
		if pair[0]==KEY_3:
			step(25)
			await shot("rain",true)
	reset_at(FIELD,1)
	tap(KEY_SPACE)
	step(53)
	key(KEY_D,true)
	step(44)
	await shot("glide",true)
	key(KEY_D,false)
	tap(KEY_SPACE)
	step(19)
	await shot("landing",true)

func measure(_hz):
	# Offscreen wall time including actual GPU work. Warm a full cycle,
	# force a readback at the boundaries, never count PNG encoding.
	for turn in 3:
		reset_at(FIELD,turn)
		g.ink.show()
		await frame()
		view.get_texture().get_image()
		var times=[]
		var samples=[]
		var start=Time.get_ticks_usec()
		for i in 224:
			var at=Time.get_ticks_usec()
			match i:
				0:tap(KEY_SPACE)
				28:tap(KEY_R)
				43:tap(KEY_R)
				94:tap(KEY_2)
				142:tap(KEY_3)
			g._process(1./60.)
			samples.append(Time.get_ticks_usec()-at)
			RenderingServer.force_draw(false,1./60.)
			await process_frame
			times.append(Time.get_ticks_usec()-at)
		view.get_texture().get_image()
		var ms=(Time.get_ticks_usec()-start)/224000.
		times.sort()
		samples.sort()
		print("BENCH ",turn," ms ",ms," fps ",1000./ms," p50/p95/p99 cpu50 ",[times[112],times[212],times[221],samples[112]])
		check(a.flight.heart>0. and a.flight.late==3,"benchmark sequence")
