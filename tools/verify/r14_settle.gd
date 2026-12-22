extends "res://tools/verify/sky_study.gd"
## Sample the actual post impact, all three returning blades and the handoff to ready.
## Keep a single lens and fixed target, including between recover and ready.
func wings():
	reset_at(FIELD)
	tap(KEY_5)
	step(133)
	key(KEY_R,true)
	step(180)
	check(a.charge==3,"full draw")
	key(KEY_R,false)
	for i in 230:
		step(1)
		if a.follow_through>=0.:break
	check(a.follow_through>=0. and a.waves.emitted==3,"recovering")
	var center=a._eye(a.pos,.90)
	var anchor=a.pos
	var tick=0
	var last=&""
	var last_frame=-1
	var still=0
	while tick<=165:
		var h=a.hero
		if h.clip!=last or h.frame!=last_frame:
			var pixel=h.pixel_size
			var cam=g.rig.cam
			var top=cam.unproject_position(h.global_transform*Vector3.UP*pixel*24.)
			var base=cam.unproject_position(h.global_transform*Vector3.DOWN*pixel*24.)
			print("POSE ",tick," ",h.clip," ",h.frame," grips=",h.grip," ",h.fingers," feet=",h.feet,
				" px=",pixel," height48=",snappedf(base.distance_to(top),.01)," dist=",g.rig.frame_distance," recalled=",a.waves.recalled)
			check(anchor.distance_to(a.pos)<.00001,"root motion during recovery")
			await shot("pose%02d"%still,false,center,6.6)
			still+=1
			last=h.clip
			last_frame=h.frame
			if h.clip==&"ready" and a.waves.recalled==3:break
		tick+=1
		step(1)
	check(last==&"ready" and a.waves.recalled==3,"returned")

func strokes():
	pass
