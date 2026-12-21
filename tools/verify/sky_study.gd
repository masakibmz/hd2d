extends "res://tools/verify/r10_photos.gd"
## Hidden SubViewport. The practice launcher supplies the real --r12-practice flag.
const FIELD=Vector2(2.6,2.35)
const OPEN=Vector2(-6.36,-.35)
var a
var bench=OS.has_environment("HD_BENCH")
var direction_labels=["E","SE","S","SW","W","NW","N","NE"]

func run():
	if folder.is_empty() or DisplayServer.get_name()=="headless":
		quit(1)
		return
	view=SubViewport.new()
	view.size=Vector2i(1920,810)
	view.size_2d_override=view.size
	view.msaa_3d=Viewport.MSAA_2X
	view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
	view.own_world_3d=true
	root.add_child(view)
	g=Game.new()
	g.qa=true
	view.add_child(g)
	g.set_process(false)
	for i in 15:await frame()
	a=g.cast
	check(not g.warming and g.preview=="practice" and a.flight.training and g.savefile=="" and g.settings_file=="","isolated practice")
	check(g.rig.lite==lite,"quality")
	var hz=Engine.max_fps if OS.get_environment("HD_BENCH")=="target" else 60
	Engine.max_fps=0
	if bench:await measure(hz)
	else:
		await wings()
		await strokes()
	g.playing=false
	print("SKY STUDY ",count," images ",checks," checks lite=",lite," failures=",failed)
	g.leave(int(failed>0))

func reset_at(mark,style=0):
	g._release_controls()
	a.warp(mark)
	g.ink.explore()
	g.ink.equip(style)
	a.turn_toward(mark+Vector2.RIGHT)
	step(32)

func wings():
	for i in 8:
		reset_at(OPEN)
		tap(KEY_5)
		step(133)
		var dir=Vector2.RIGHT.rotated(i*PI/4.)
		a.turn_toward(a.pos+dir)
		key(KEY_R,true)
		step(59)
		if i==0:await shot("edge1",false,a._point(a.pos,1.13),5.25)
		step(50)
		if i==0:await shot("edge2",false,a._point(a.pos,1.13),5.25)
		step(57)
		check(a.charge==3 and a.facing.dot(dir)>.999 and a.swords.docked()==3,"direction "+direction_labels[i])
		await shot("wing_"+direction_labels[i],false,a._point(a.pos,1.13),5.25)
		key(KEY_R,false)
		step(227)
	for style in 3:
		reset_at(FIELD,style)
		tap(KEY_5)
		step(133)
		key(KEY_R,true)
		step(171)
		await shot("ready%d"%style,true)
		key(KEY_R,false)
		step(24)
		await shot("sweep%d"%style,false,Vector3(5.,1.18,2.35),7.23)
		step(16)
		await shot("trail%d"%style,false,Vector3(5.,1.18,2.35),7.23)
		step(228)
		reset_at(FIELD,style)
		tap(KEY_2)
		step(39)
		await shot("chase%d"%style,false,Vector3(6.83,1.16,2.35),6.59)
		step(29)
		await shot("pursuit%d"%style,false,Vector3(6.83,1.16,2.35),6.59)
		step(46)
		check(a.flight.late==3,"independent late cuts")

func strokes():
	for style in 3:
		reset_at(FIELD,style)
		tap(KEY_3)
		step(162)
		check(a.flight.heart>0.,"heart")
		if style==0:await shot("rider",false,a._eye(a.pos,1.62),6.89)
		tap(KEY_3)
		for stamp in [.48,.55,.682,.733,.868,.932,1.01,1.045]:
			for n in 200:
				if a.elapsed>=stamp:break
				step(1)
			check(a.flight.move=="fall" and a.flight.impacts==int(stamp>.728),"fall "+str(stamp))
			var cage=8 if lite else 12
			if stamp>=.55 and stamp<1.04:
				var giant=stamp>.588
				check(a.fx.shown==cage+int(giant),"cage and sword count "+str(stamp))
				if giant:
					var info=a.fx.flock.multimesh.get_instance_custom_data(cage)
					var pose=a.fx.flock.multimesh.get_instance_transform(cage)
					check(is_equal_approx(pose.basis.x.length(),a.fx.GIANT) and is_equal_approx(info.a,float(a.fx.Shape.FALL)),"solid blade")
					if stamp>.728:check(is_equal_approx(info.b,1./3.),"buried third")
			var exposure=g.rig.mat.get_shader_parameter("still_air")
			if stamp==.55:check(is_equal_approx(exposure.y,.30) and exposure.z==0.,"overcast")
			if stamp==1.045:check(exposure.z>.2 and a.fx.shown<=cage,"one shatter")
			print("EXPOSURE ",style," ",stamp," elapsed ",a.elapsed," after ",a.flight.after," dim / flash ",exposure)
			await shot("fall%d_%03d"%[style,roundi(stamp*1000)])
		for n in 120:
			if a.flight.after>=.398:break
			step(1)
		check(g.rig.overcast==0. and g.rig.vista==0. and a.fx.shown==0,"cage released")
		await shot("break%d"%style)
		step(40)
		check(a.flight.impacts==1 and a.flight.finishes==1 and a.state=="idle","single finish")
		if style==0:await shot("clear")

func measure(hz):
	# Replay the same 6.9 s input at the normal target step or stress the
	# renderer with two 120 Hz updates per frame. Drain at each boundary.
	var samples=[]
	var nframes=roundi(6.9*hz)
	var switch_at=[0,65,150,219,260,326].map(func(n):return roundi(n*hz/60.))
	print("RATE ",hz," frames=",nframes," transitions=",switch_at)
	for turn in 5:
		reset_at(FIELD,turn%3)
		g.ink.show()
		await frame()
		view.get_texture().get_image()
		var elapsed=0
		var cpu=0
		var draws=0
		var primitives=0
		var phases=[0,0,0,0,0,0]
		var total=[0,0,0,0,0,0]
		var times=[]
		var part=0
		for n in nframes:
			var t=Time.get_ticks_usec()
			var event=switch_at.find(n)
			if event>=0:
				part=event
				match event:
					0:tap(KEY_5)
					1:key(KEY_R,true)
					2:key(KEY_R,false)
					3:tap(KEY_2)
					4,5:tap(KEY_3)
			if hz==60:step(2)
			else:g._process(1./hz)
			var cost=Time.get_ticks_usec()-t
			phases[part]+=cost
			total[part]+=1
			cpu+=cost
			RenderingServer.force_draw(false,DT if hz==60 else 1./hz)
			await process_frame
			var shown=Time.get_ticks_usec()-t
			elapsed+=shown
			times.append(shown)
			draws+=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
			primitives+=view.get_render_info(Viewport.RENDER_INFO_TYPE_VISIBLE,Viewport.RENDER_INFO_PRIMITIVES_IN_FRAME)
		var drain=Time.get_ticks_usec()
		view.get_texture().get_image()
		elapsed+=Time.get_ticks_usec()-drain
		check(a.flight.impacts==1 and a.waves.emitted==3 and a.flight.late==3,"bench sequence")
		samples.append([cpu,elapsed,draws,primitives].map(func(v):return float(v)/nframes))
		for i in 6:phases[i]=roundi(float(phases[i])/total[i])
		times.sort()
		print("PHASE ",turn," ward charge waves pass seal fall ",phases," frame_us p50 p95 p99 ",[times[int(nframes*.5)],times[int(nframes*.95)],times[int(nframes*.99)]])
		print("BENCH ",turn," cpu_us frame_us draws primitives ",samples.back())
	print("BENCH summary ",JSON.stringify(samples))
