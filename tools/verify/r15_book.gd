extends "res://tools/verify/r12.gd"
# Export the combat sampler and four weapon transforms at 60 Hz.
# Positions in tenths of a native hero texel. Y down, Z toward the camera.
const RIG=preload("res://code/returning_swords.gd")
const ACTIONS={
	"chain":104,"cut":67,"one":178,"two":185,"three":274,"aegis":298,
	"evade":51,"guard":64,"rush":83,"array":82,"pass":75,
	"gather":85,"chase":87,"fall":89,"mount":117,"pivot":104,"glide":69
}
var base:Vector3
var book={}
var frames=[]
var names=[]
var labels=[]
var masks={}
var scale0=1.
var max_turn={}
var spirit_turn=0.

func pt(v):
	return [roundi(v.x*scale0),roundi(-v.dot(RIG.UP)*scale0)]

func sword(p,line,layer):
	var result=pt(p-base)
	result.append_array(pt(line))
	result.append(layer)
	return result

func sample():
	var h=a.hero
	var sole=a._point(a.pos)+Vector3.UP*a.arc_height
	var info=String(h.clip)
	if not names.has(info):names.append(info)
	var state=a.air.mode
	if state=="":state=flight.move if flight.move!="" else a.state
	if not labels.has(state):labels.append(state)
	var row=[names.find(info),h.frame,h.look,labels.find(state)]
	row.append_array(pt(sole-base))
	row.append(roundi(a.arc_height*scale0*RIG.UP.y))
	if a.air.active:
		row.append(sword(a.air.center,a.air.leading*a.air.size,int((a.air.center-sole).dot(RIG.VIEW)>.23)))
	else:row.append([])
	for b in a.swords.blades:
		row.append(sword(b.global_position,b.global_basis.y,int((b.global_position-sole).dot(RIG.VIEW)>.23)+int(b.was_lit)*2))
	var array=[]
	if a.fx.flock and a.fx.shown:
		var flock=a.fx.flock.multimesh
		for i in a.fx.shown:
			var data=flock.get_instance_custom_data(i)
			if data.a==1. or data.r<.08:continue
			var xf=flock.get_instance_transform(i)
			array.append(sword(xf.origin-xf.basis.x*.5,xf.basis.x,roundi(data.r*100)))
	row.append(array)
	row.append(roundi(a.elapsed*1000.))
	if a.air.mode in ["summon","edict"] or a.air.lead_wave or a.swords.docked()<3:
		row.append([a.charge if a.air.mode=="summon" else 0,3-a.swords.docked(),a.waves.recalled])
	frames.append(row)
	if h.atlas==h._base_atlas:masks[info]=true

func play(key,k,d):
	var dir=Vector2.RIGHT.rotated(d*PI/4.)
	var at=Vector2(1.,1.)
	fresh(at)
	g.land.npcs.dummy=at+dir*3.28
	a.gait.clear(a._dir_index(dir))
	a.turn_toward(at+dir)
	a.equip(k)
	a.cycle=0.
	a.swords.reset(a)
	base=a._point(at)
	scale0=10./a.hero.pixel_size
	frames=[]
	if key not in ["pass","gather","fall","chase","mount"]:
		tap(KEY_SPACE)
		sim(.4)
	if key in ["fall","chase"]:
		open_heart()
		sim(.23)
	if key in ["two","three"]:
		tap(KEY_5)
		sim(1.24)
		check(a.riding() and a.shield>0. and a.state=="idle","earned mounted ward")
	a.swords.pick_rng.seed=148+d+k*37
	for n in ACTIONS[key]:
		if n==6:
			match key:
				"chain","cut":tap(KEY_R)
				"mount":tap(KEY_SPACE)
				"one","two","three":key(KEY_R,true)
				"aegis":tap(KEY_5)
				"evade":tap(KEY_SHIFT)
				"guard":a.command("guard")
				"pass","rush":tap(KEY_2)
				"chase":key(KEY_2,true)
				"gather","array","fall":tap(KEY_3)
		if key=="mount" and n==85:tap(KEY_SPACE)
		if key=="glide" and n in [6,38]:
			for action in ["left","right","up","down"]:
				var heading={"right":Vector2.RIGHT,"left":Vector2.LEFT,"up":Vector2.UP,"down":Vector2.DOWN}[action]
				if dir.dot(heading)>.4:key(g.prefs.keys[action],n==6)
		if key=="pivot":
			if n==8:a.turn_toward(a.pos-dir)
			if n==56:a.turn_toward(a.pos+dir)
		if key=="aegis" and n==18:key(KEY_R,true)
		if key=="chain" and n==18:tap(KEY_R)
		if key=="guard" and n==36:a.command("guard_up")
		if key=="chase" and n==57:key(KEY_2,false)
		if n=={"one":77,"two":72,"three":137,"aegis":147}.get(key,-1):key(KEY_R,false)
		a.tick(1./60.,true)
		sample()
		if key in ["one","two","three","aegis"]:
			var feet=a.hero.feet
			var slope=signf(dir.y)*3 if d%2 else 0.
			check(feet[0].y==slope and feet[1].y==-slope and a.air.active and a.air.leading.dot(a.fx.ride_axis(dir))>.999,"mounted throughout "+key)
	if key=="aegis":check(a.waves.emitted==3 and a.waves.recalled==3 and a.riding(),"5 into mounted triple")
	if key=="chain":check(a.chain==1,"link")
	if key in ["one","two","three"]:check(a.waves.emitted==["","one","two","three"].find(key),key)
	if key=="array":check(a.air.chord==3,"array")
	if key=="fall":check(flight.impacts==1,"finish")
	var worst=0.
	for j in range(1,frames.size()):
		if key in ["one","two","three"]:
			for slot in range(8,11):
				var prev=frames[j-1][slot]
				var next=frames[j][slot]
				var turn=Vector2(prev[2],prev[3]).angle_to(Vector2(next[2],next[3]))
				spirit_turn=maxf(spirit_turn,absf(rad_to_deg(turn)))
		var p=frames[j-1][7]
		var q=frames[j][7]
		if p.size() and q.size():
			var angle=Vector2(p[2],p[3]).angle_to(Vector2(q[2],q[3]))
			worst=maxf(worst,absf(rad_to_deg(angle)))
	max_turn[key]=maxf(max_turn.get(key,0.),worst)
	check(worst<90.,"discontinuous turn "+str([key,k,d,worst]))
	return frames

func run():
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.set_process(false)
	a=g.cast
	flight=a.flight
	check(g.preview=="practice" and g.savefile=="" and g.settings_file=="","isolated")
	hz=60
	for k in 3:
		for d in 8:
			for key0 in ACTIONS:
				if d%2 and key0 not in ["mount","pivot","glide","one","two","three","aegis"]:continue
				book["%s_%d_%d"%[key0,k,d]]=play(key0,k,d)
			print("TRACKS ",book.size()," failures=",failed)
			await process_frame
	var file=FileAccess.open(OS.get_environment("HDWORK").path_join("tracks.json"),FileAccess.WRITE)
	file.store_string(JSON.stringify({"clips":names,"states":labels,"takes":book,"legacy":masks.keys()}))
	file.close()
	print("MAX TURN ",max_turn," spirits ",spirit_turn)
	check(spirit_turn<90.,"no instant reversal on spirit return")
	print("R15 BOOK ",book.size()," ",checks," failures=",failed," legacy ",masks.keys())
	g.playing=false
	g.leave(int(failed>0))
