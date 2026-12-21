extends "res://tools/verify/r12.gd"
## Isolated practice. Sample the live pose and the production effect batches,
## independently of the real-renderer album and of the damage tests in R12.
var notes=[]

func chime(id,_at,_gain):
	if "_note" in id and id.begins_with("pofeng/"):notes.append(a.elapsed)

func check_wing(i:int):
	# Outside automatic aim range so the real input retains each heading.
	fresh(Vector2(-6.36,-.35))
	check(a.pos.distance_to(g.land.npcs.dummy)>a.WAVE_AIM,"unassisted aim")
	a._grant_shield()
	var dir=Vector2.RIGHT.rotated(i*PI/4.)
	a.turn_toward(a.pos+dir)
	notes.clear()
	key(KEY_R,true)
	var shown=[-1.,-1.,-1.]
	var valid=true
	for frame in ceili(1.38*hz):
		a.tick(1./hz,true)
		if a.state!="charge":continue
		for j in 3:
			var b=a.swords.blades[j]
			valid=valid and b.was_lit==(a.charge>j)
			if b.was_lit and shown[j]<0.:shown[j]=a.elapsed
	check(valid and a.charge==3 and a.facing.dot(dir)>.999,"live pose "+str([hz,i,dir,a.facing]))
	check(notes.size()==2,"two notes")
	var previous=0.
	var sign0=signf(a.swords.blades[0].angle)
	var base=a.swords.anchor
	var depth=[]
	for j in 3:
		var b=a.swords.blades[j]
		var angle=rad_to_deg(b.angle)*sign0
		check(angle>=30. and angle<=60. and angle-previous>10.,"parallel wing opens")
		previous=angle
		var socket=b.global_position-b.global_basis.y*.76-base
		var h=socket.dot(a.swords.UP)
		check(absf(socket.x)<.5 and h>.51 and h<1.07,"hilt near waist / shoulder")
		depth.append(socket.dot(a.swords.VIEW))
		var offset=shown[j]-a.EDGES[j]
		check(offset>=-.000001 and offset<=1./hz+.000001,"edge "+str([hz,i,j,shown]))
	check(depth[0]<0. and depth[1]<0. and depth[2]>.265,"over and under cel")
	var before=[]
	for b in a.swords.blades:before.append(b.rest)
	sim(.164)
	var dy=a.swords.blades[0].rest-before[0]
	for j in [1,2]:
		check((a.swords.blades[j].rest-before[j]-dy).length()<.0001,"common lift")
	key(KEY_R,false)
	sim(2.2)
	check(a.waves.emitted==3 and a.waves.recalled==3 and a.swords.docked()==3,"return all three")

func check_fall():
	fresh()
	open_heart()
	tap(KEY_3)
	var launch=-1.
	var contact=-1.
	var broke=-1.
	var recovery=-1.
	var cage=8 if g.rig.lite else 12
	var air=a.fx
	var dim=0.
	var held=false
	var paused=false
	var flashes=0
	var white=false
	for frame in ceili(2.*hz):
		var stopped=a.pause_hit>0.
		var before=flight.after
		a.tick(1./hz,true)
		g.rig.action_shot(a,1./hz)
		if stopped and flight.impacts and before==flight.after:paused=true
		dim=maxf(dim,g.rig.overcast)
		if air.shown==cage+1 and launch<0.:launch=a.elapsed
		if flight.impacts==1 and contact<0.:contact=a.elapsed
		if contact>=0.:
			var light=g.rig.mat.get_shader_parameter("still_air")
			if light is Vector3:
				if light.z>0. and not white:flashes+=1
				white=light.z>0.
			if flight.after<.287 and air.shown!=cage+1:
				check(false,"blade missing before break "+str([hz,flight.after,air.shown]))
				break
			if flight.after>.22 and flight.after<.292 and air.shown==cage+1:held=true
			if air.shown<=cage and broke<0.:broke=flight.after
			if flight.move=="" and recovery<0.:
				recovery=contact+flight.after
				check(g.rig.overcast==0. and g.rig.vista==0. and air.shown==0,"view restored before next action")
	check(launch>=.578 and launch<.588+1./hz+.00001,"airborne 140 ms window")
	check(contact>=.728-.000001 and contact<=.728+1./hz,"original impact")
	check(held and paused and broke>=.30-.000001 and broke<=.30+1./hz+.00001,"plant and break")
	check(recovery>=1.094-.000001 and recovery<=1.094+1./hz+.00001,"recovery "+str(recovery))
	check(dim>.99 and g.rig.overcast==0. and g.rig.vista==0. and air.shown==0,"clear circle and camera")
	check(flight.impacts==1 and flight.finishes==1 and flight.heart==0.,"single resolution")
	if g.rig.mat.get_shader_parameter("still_air") is Vector3:check(flashes==1,"one white flash")
	print("SKY TIME ",hz," Hz first/impact/break after/recovery ",[launch,contact,broke,recovery]," flashes ",flashes)

func run():
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.set_process(false)
	a=g.cast
	flight=a.flight
	check(g.preview=="practice" and flight.training and g.savefile=="","practice")
	a.sound.connect(chime)
	for rate in [30,60,120,144,240]:
		hz=rate
		for i in 8:check_wing(i)
		check_fall()
		await process_frame
	print("SKY CHECKS ",checks," failures=",failed)
	g.playing=false
	g.leave(int(failed>0))
