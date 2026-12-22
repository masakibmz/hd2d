extends "res://tools/verify/r12.gd"
## --headless --fixed-fps 60 --script tools/verify/r14.gd -- --r14-practice [--lite]
const OPEN=Vector2(-6.36,-.35)
const DIRECTIONS=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT]
const TINT=["青萍","玄岳","残红"]

func check_cels():
	var h=a.hero
	var atlas=h.TINGMING
	var used={}
	for style in 3:
		a.equip(style)
		for face in 4:
			var feet=[]
			for idx in 40:
				if idx<12:
					var entry=h.PULL[idx]
					h._select(&"charge" if entry>=0 else &"tighten",entry if entry>=0 else -entry-1,face)
				elif idx<14:h._select(&"full",idx-12,face)
				elif idx<27:h._select(&"cleave",idx-14,face)
				else:h._select(&"recover",idx-27,face)
				var id=style*160+face*40+idx
				var cel=h.sprite_frames.get_frame_texture(h.animation,h.frame)
				check(h.atlas==atlas and cel.atlas==atlas and not h.flip_h,"native four views")
				check(int(h.cell.x+h.cell.y*20)==id and h.grid==Vector2i(20,24),"sheet slot")
				check(not used.has(cel.region),"unique exposure")
				used[cel.region]=true
				if idx<27 and idx>0:check(feet==h.feet,"both feet planted through third cut")
				if idx>=27:
					check(h.feet[0]==feet[0] or h.feet[1]==feet[1],"weight on one foot")
					for foot in 2:check(h.feet[foot].distance_to(feet[foot])<4.5,"no foot snap")
				feet=h.feet.duplicate()
				var axis=(h.tip-h.grip).normalized()
				var delta=h.fingers-h.grip
				if idx<=31:check(axis.dot(delta)<-6. and absf(axis.cross(delta))<1.,"hands on one hilt")
				if idx==12:
					check(h.grip==[Vector2(14,-25),Vector2(-3,-26),Vector2(-17,-27),Vector2(4,-26)][face],"approved full stance")
					check((h.tip-h.grip).dot(DIRECTIONS[face])>0.,"blade direction")
	check(used.size()==480,"all cels")
	a.equip(0)
	fresh(OPEN)

func check_back():
	for i in 8:
		fresh(OPEN)
		var dir=Vector2.RIGHT.rotated(i*PI/4.)
		a.turn_toward(a.pos+dir)
		sim(.28)
		var rig=a.swords
		var face=a.hero.look
		var rake=[0.,-12.,0.,12.][face]
		var span=13. if face%2 else 28.
		for j in 3:
			var b=rig.blades[j]
			var delta=b.rest-rig.anchor
			check(absf(rad_to_deg(b.angle)+rake+span*[0,-1,1][j])<.01,"symmetric back")
			if face%2==0:check((delta.dot(rig.VIEW)>0.)==(face==2),"front and back depth")
			check(not b.was_lit and b.travel==0. and b.global_basis.y.dot(rig.UP)>0.,"tip up")
		if face%2==0:
			check(absf((rig.blades[0].rest-rig.anchor).x)<.025,"middle on spine")
			check(rig.blades[1].rest.x<rig.anchor.x and rig.blades[2].rest.x>rig.anchor.x,"opposite wings")
		var held=rig.blades[0].global_transform
		for n in 5:a.tick(1./hz,false)
		check(held.is_equal_approx(rig.blades[0].global_transform),"back paused")

func check_walk():
	fresh(OPEN)
	a._draw_sword()
	var dirs=[KEY_D,KEY_S,KEY_A,KEY_W]
	var paths=[[0],[0,1],[1],[1,2],[2],[2,3],[3],[3,0],[2],[0]]
	var prior=[]
	var rig=a.swords
	for path in paths:
		for j in 4:key(dirs[j],j in path)
		for n in 21:
			a.tick(1./hz,true)
			var current=[]
			for i in 3:
				var b=rig.blades[i]
				current.append(b.rest-rig.anchor)
				if not prior.is_empty():
					check(current[i].distance_to(prior[i])<.37,"pivot continuity")
				check(not b.was_lit and b.flight==null and not b.chasing,"walking sockets")
			prior=current
		check(a.gait.traveling and a.hero.clip==&"run_armed","jogging "+str(path))
		if path==[3]:
			check(a.hero.look==2 and absf(prior[0].x)<.12,"north on spine")
	for k in dirs:key(k,false)
	sim(.32)
	check(not a.gait.traveling and rig.docked()==3,"planted after stop")

func check_motion():
	for face in 4:
		fresh(OPEN)
		a.turn_toward(a.pos+DIRECTIONS[face])
		sim(.32)
		a._grant_shield()
		key(KEY_R,true)
		var rig=a.swords
		var previous=[]
		for b in rig.blades:previous.append(b.rest)
		var indices={}
		var seen=[false,false,false]
		var h=a.hero
		for n in ceili(1.6*hz):
			a.tick(1./hz,true)
			indices[int(h.cell.x+h.cell.y*20)%40]=true
			check(h.look==face and h.atlas==h.TINGMING and not h.flip_h,"actual view")
			check(a.contour.animation==h.animation and a.shadow_caster.frame==h.frame and a.shadow_caster.animation==h.animation,"outline and shadow")
			check(h.material_override.get_shader_parameter("equipment")==-1 and a.contour.material_override.get_shader_parameter("sprites")==h.TINGMING,"no legacy patch")
			for j in 3:
				var b=rig.blades[j]
				var delta=b.rest-previous[j]
				check(Vector2(delta.x,delta.dot(rig.UP)).length()<13./hz,"continuous departure")
				previous[j]=b.rest
				if face%2==0 and j>0:check(b.offset.x*rig.SIDE[j]>0.,"wing stays on its side")
				if b.travel>.1 and b.travel<.9:seen[j]=true
		for j in 3:
			var x=rig.blades[j].offset.x/a.hero.pixel_size
			if face%2==0:
				check(absf(x)<4. if j==0 else x*rig.SIDE[j]>20.,"ground socket %d/%d"%[face,j])
			else:check(absf(x-rig.ORBIT[face][j][0])<2.1,"side stance preserved")
		check(indices.size()==14 and seen==[true,true,true],"all pull drawings and arcs")
		for style in 3:
			a.equip(style)
			a.tick(1./hz,true)
			check(int(h.cell.y/8)==style and a.charge==3 and rig.style==style,"live equip "+TINT[style])
		key(KEY_R,false)
		var poses={}
		var returned=0
		for n in ceili(1.94*hz):
			a.tick(1./hz,true)
			if h.atlas==h.TINGMING:poses[int(h.cell.x+h.cell.y*20)%40]=true
			if a.waves.recalled>returned:returned=a.waves.recalled
			var in_air=0
			for b in rig.blades:
				if b.flight:in_air+=1
				check(b.global_transform.is_finite(),"finite flight")
			check(in_air+returned==a.waves.emitted,"single visible owner")
		check(poses.size()==26 and a.waves.emitted==3 and returned==3,"three cuts and follow-through")
		check(h.atlas!=h.TINGMING and h.material_override.get_shader_parameter("equipment")==2 and h.flip_h==(face==3),"travel restored")
		a.equip(0)

func check_cancel():
	fresh()
	a._grant_shield()
	key(KEY_R,true)
	sim(.93)
	a.command("release")
	key(KEY_R,false)
	sim(.48)
	for b in a.swords.blades:check(not b.was_lit and b.travel==0. and not b.strip.visible,"cancel returns")
	check(a.waves.emitted==0,"no extra throw")
	fresh()
	a._grant_shield()
	key(KEY_R,true)
	sim(1.4)
	key(KEY_R,false)
	until(func():return a.hero.clip==&"recover")
	check(not a.busy and a.state=="idle","recovery never blocks")
	tap(KEY_R)
	sim(.06)
	check(a.state=="swing" and a.hero.atlas!=a.hero.TINGMING,"interrupt follow-through")
	fresh()
	tap(KEY_2)
	var seen=[false,false,false]
	# The post freezes combat on each cut. Check the actual return time, not a wall second.
	for n in ceili(hz*1.4):
		a.tick(1./hz,true)
		for j in 3:
			var b=a.swords.blades[j]
			if b.chasing and flight.pass_age>flight.LATE[j]:seen[j]=true
			check(not b.flight,"pursuit visual only")
			if flight.late and flight.pass_age>=flight.LATE[j]+.26:
				check(not b.chasing and not b.strip.visible,"slot returned on time %d"%j)
		if flight.late==3 and flight.pass_age>=.923:break
	check(seen==[true,true,true] and flight.late==3 and a.waves.back_hits==0 and a.waves.emitted==0,"visible return without extra damage")
	check(flight.late==3 and flight.pass_age>=.923,"return deadline")
	for b in a.swords.blades:check(not b.chasing and not b.strip.visible,"all blades at rest")

func check_single():
	fresh(OPEN)
	var rig=a.swords
	rig.pick_rng.seed=148
	var previous=-1
	var seen={}
	for n in 9:
		a.turn_toward(a.pos+DIRECTIONS[n%4])
		key(KEY_R,true)
		sim(.43)
		var slot=rig.order[0]
		seen[slot]=true
		check(a.charge==1 and slot!=previous,"single draw changes slots")
		check(rig.blades[slot].travel>.99 and rig.blades[slot].was_lit,"single ready at first note")
		previous=slot
		sim(.95)
		for j in 3:
			var b=rig.blades[j]
			check(is_equal_approx(b.travel,float(j==slot)) and b.was_lit==(j==slot),"only selected blade leaves back")
		key(KEY_R,false)
		until(func():return a.waves.emitted==n+1)
		check(rig.blades[slot].flight!=null and rig.docked()==2,"selected blade launches")
		until(func():return a.waves.recalled==n+1 and a.state=="idle")
		check(rig.docked()==3,"single returns")
	check(seen.size()==3,"all three slots available")
	key(KEY_R,true)
	sim(.54)
	a.command("release")
	key(KEY_R,false)
	sim(.48)
	for b in rig.blades:check(b.travel==0. and not b.was_lit,"single cancel")
	check(a.waves.emitted==9,"cancel does not fire")

func check_rider():
	fresh(OPEN)
	tap(KEY_SPACE)
	sim(.35)
	check(a.fx.steel.get_shader_parameter("riders")==a.fx.RIDERS and a.fx.RIDERS!=g.ink.ARMORY,"dedicated riding plates")
	for school in [1,2,0]:
		g.ink.equip(school)
		sim(.12)
		check(a.riding() and a.fx.style==school and a.fx.flock.visible,"change sword in flight "+TINT[school])
	for i in 8:
		var heading=Vector2.RIGHT.rotated(i*PI/4.)
		a.turn_toward(a.pos+heading)
		sim(.05)
		var axis=a.fx.ride_axis(a.facing)
		var screen=Vector2(axis.x,-axis.dot(a.fx.UP))
		var expected=Vector2(heading.x,heading.y*sin(deg_to_rad(34.))).normalized()
		check(a.riding() and a.fx.flock.visible and screen.distance_to(expected)<.001,"ride heading %d"%i)
	tap(KEY_SPACE)
	sim(.35)

func run():
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.set_process(false)
	a=g.cast
	flight=a.flight
	check(g.preview=="practice" and flight.training and g.savefile=="" and g.settings_file=="","isolated")
	hz=60
	check_cels()
	check_back()
	check_walk()
	check_rider()
	check_single()
	check_motion()
	check_cancel()
	print("R14 CHECKS ",checks," lite=",g.rig.lite," failures=",failed)
	g.playing=false
	g.leave(int(failed>0))
