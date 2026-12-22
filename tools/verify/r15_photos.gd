extends "res://tools/verify/sky_study.gd"
# Native, live lens. Do not set a photo centre or change the distance.
# Paired native-camera exposures for the first spirit clearing the shoulder.
# Use the same slot and exact combat times on both sides of a revision.
func departure():
	reset_at(FIELD,2)
	a.swords.pick_rng.seed=150
	tap(KEY_SPACE)
	step(58)
	key(KEY_R,true)
	var slot=a.swords.order[0]
	print("LEAD ",slot)
	step(18)
	for n in 33:
		if n>0:step(2)
		check(a.air.active and a.swords.order[0]==slot and a.waves.emitted==0,"same spirit")
		await shot("draw%02d"%n,true)
	key(KEY_R,false)

func wings():
	if OS.has_environment("HD_DEPARTURE"):return
	if OS.has_environment("HD_GESTURES"):return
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

func condensation():
	for d in [0,2,4,6]:
		reset_at(OPEN)
		var dir=Vector2.RIGHT.rotated(PI*d/4.)
		a.turn_toward(a.pos+dir)
		tap(KEY_SPACE)
		step(55)
		tap(KEY_5)
		step(150)
		check(a.state=="idle" and a.shield>0. and a.riding(),"cast 5 on sword")
		key(KEY_R,true)
		step(75)
		if d==2:await shot("firstS",true)
		step(52)
		if d==2:await shot("secondS",true)
		step(59)
		check(a.charge==3 and a.air.active and a.swords.blades.all(func(b):return b.travel>.99 and b.was_lit),"three clear of back")
		check(a.hero.look==a._dir_index(dir),"hold faces "+direction_labels[d])
		await shot("hold"+direction_labels[d],true)
		key(KEY_R,false)
		step(15)
		if d==2:await shot("pointS",true)
		step(20)
		if d==2:await shot("sweepS",true)
		step(51)
		if d==2:await shot("pressS",true)
		step(227)
		check(a.swords.docked()==3 and a.waves.recalled==3 and a.riding(),"spirits return to back")
	for n in [1,2,3]:
		reset_at(FIELD,n-1)
		a.swords.pick_rng.seed=148
		tap(KEY_SPACE)
		step(58)
		if n>1:
			tap(KEY_5)
			step(150)
			check(a.shield>0. and a.riding(),"earn shield from the third cut")
		key(KEY_R,true)
		step([80,126,183][n-1])
		check(a.charge==n and a.swords.blades.filter(func(b):return b.travel>.99).size()==n,"selected reserves")
		await shot(["draw","pair","trio"][n-1],true)
		key(KEY_R,false)
		for j in 180:
			if a.waves.emitted==n and a.elapsed>=a.last_cut()+.018:break
			step(1)
		check(a.waves.emitted==n and a.elapsed<a.last_cut()+.035,"release captured at contact")
		await shot(["wave","split","press"][n-1],true)
		if n==3:
			for j in 220:
				if a.waves.recalled==3:break
				step(1)
			check(a.swords.docked()==3 and a.riding(),"back on shoulders")
			await shot("home",true)

func duel_ward():
	reset_at(FIELD,2)
	a.start_duel()
	tap(KEY_SPACE)
	step(47)
	tap(KEY_5)
	step(12)
	await shot("wardFirst",true)
	step(11)
	key(KEY_R,true)
	step(19)
	await shot("wardSecond",true)
	step(41)
	check(a.air.mode=="mantle" and a.shield>0. and a.riding(),"ward on third")
	await shot("wardThird",true)
	step(22)
	check(a.air.mode=="summon" and a.charge_limit==3,"buffered attack")
	for n in 240:
		if a.charge==3:break
		step(1)
	step(20)
	check(a.charge==3 and a.riding(),"charge under attack")
	await shot("wardDraw",true)
	key(KEY_R,false)
	for n in 150:
		if a.waves.emitted==3:break
		step(1)
	await shot("wardRelease",true)
	step(170)
	check(a.duel and a.waves.landed==3 and a.waves.recalled==3 and a.waves.back_hits==3,"three real contacts and returns")
	await shot("wardHome",true)
	print("LIVE WARD ",a.hp," ",a.enemy_hp," ",a.waves.landed," ",a.waves.back_hits)

func strokes():
	if OS.has_environment("HD_DEPARTURE"):
		await departure()
		return
	await condensation()
	if OS.has_environment("HD_GESTURES"):
		await duel_ward()
		return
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
	for pair in [[KEY_SHIFT,"slip",14],[KEY_E,"ward",19],[KEY_2,"rush",22],[KEY_3,"array",59]]:
		reset_at(FIELD)
		tap(KEY_SPACE)
		step(52)
		key(pair[0],true)
		step(pair[2])
		await shot(pair[1],true)
		key(pair[0],false)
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
	await duel_ward()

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
