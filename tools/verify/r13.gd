extends "res://tools/verify/r12.gd"
## --headless --fixed-fps 60 --script tools/verify/r13.gd -- --r13-practice
var cues=[]
var marks=[]

func heard(id,_at,db):
	if id.begins_with("chime"):check(false,"legacy chime during draw")
	if not id.begins_with("pofeng/"):return
	cues.append([id.get_slice("_",1),int(id.get_slice("/",1).left(1)),db])
	if "_note" in id:marks.append(a.elapsed)

func tally(kind,style=-1,db=0.):
	var count=0
	for cue in cues:
		if cue[0].begins_with(kind) and (style<0 or cue[1]==style) and (db==0. or cue[2]==db):count+=1
	return count

func begin(ward=true,at=START_MARK):
	g.ink.explore()
	a.duel=false
	fresh(at)
	a.heal()
	if ward:a._grant_shield()
	cues.clear()
	marks.clear()
	key(KEY_R,true)

func imports():
	var count=0
	for id in g.music.effects:
		if not id.begins_with("pofeng/"):continue
		count+=1
		var clip=g.music.effects[id][0]
		check(clip is AudioStreamWAV and clip.stereo and clip.mix_rate==48000 and clip.format==AudioStreamWAV.FORMAT_16_BITS,"PCM "+id)
		if id.ends_with("_charge") or id.ends_with("_single"):
			check(clip.loop_mode==AudioStreamWAV.LOOP_FORWARD and clip.loop_end-clip.loop_begin==32640 and clip.loop_end*4==clip.data.size(),"loop frames "+id)
		else:check(clip.loop_mode==AudioStreamWAV.LOOP_DISABLED,"one shot "+id)
	check(count==57 and g.music.wind.bus==g.music.sends.Blades,"complete kit")

func timing(style):
	a.equip(style)
	begin()
	key(KEY_R,true)
	a.command("attack",8)
	sim(1.45)
	key(KEY_R,false)
	check(a.state=="charge" and a.charge==3,"two sources, still held")
	check(tally("note0",style)==1 and tally("note1",style)==1 and marks.size()==2,"two attacks exactly")
	if marks.size()==2:
		for i in 2:
			var offset=marks[i]-[.655,1.215][i]
			check(offset>=-.000001 and offset<=1./hz+.000001,"note window "+str(hz))
		check(absf(marks[1]-marks[0]-.56)<=1./hz+.000001,"spacing")
	if style==0:print("R13 ",hz," Hz notes=",marks)
	a.command("attack_up",8)
	sim(2.18)
	for j in 3:
		check(tally("cut"+str(j),style)==1 and tally("back"+str(j),style)==1,"launch and return")
		check(tally("wood"+str(j),style,-6.)==1 and tally("wood"+str(j),style,-20.)==1,"wood and light return")
	check(a.waves.emitted==3 and a.swords.docked()==3 and cues.size()==14,"three swords")

func short_draws():
	for row in [[.11,0,0],[.48,1,0],[.72,1,1],[.90,2,1],[1.14,2,1]]:
		begin()
		sim(row[0])
		key(KEY_R,false)
		sim(1.6)
		check(tally("note")==row[2] and tally("cut")==row[1] and a.waves.emitted==row[1],"early release "+str(row))
	begin(false)
	sim(2.75)
	check(a.charge==1 and marks.size()==1 and absf(marks[0]-.396)<=1./hz,"unshielded")
	key(KEY_R,false)
	sim(1.9)
	check(tally("cut")==1 and tally("back")==1 and tally("wood")==2,"one cut")

func interruptions():
	for reason in ["dash","parry","focus","settings","overflow","menu","map","win","loss"]:
		begin()
		step(101)
		check(g.music.wind.playing and marks.size()==1,"wind before "+reason)
		match reason:
			"dash":tap(KEY_SHIFT)
			"parry":tap(KEY_E)
			"focus":
				g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
				g._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
			"settings","menu":
				tap(KEY_ESCAPE)
				if reason=="menu":g._close_settings(true)
			"overflow":a._incoming(2,Vector2.LEFT,true,false)
			"map":g.mount("ridge",Vector2(0.,4.6))
			"win","loss":
				a.duel=true
				a._finish(reason=="win")
		key(KEY_R,false)
		step(94)
		check(not g.music.wind.playing and marks.size()==1 and tally("cut")==0,"stop "+reason)
		g.playing=true
		g.mount("cliff",START_MARK)
		g.ink.explore()
		a=g.cast
		if not a.sound.is_connected(heard):a.sound.connect(heard)

func contacts():
	for guarded in [false,true]:
		begin()
		a.duel=true
		a.enemy_pos=Vector2(3.,2.35)
		a.enemy_hp=100.
		a.posture=100.
		a._set_foe("idle")
		a.foe_guard=guarded
		sim(1.4)
		key(KEY_R,false)
		sim(2.15)
		var kind="guard" if guarded else "body"
		check(tally(kind,-1,-6.)==3 and tally(kind,-1,-20.)==3 and tally("wood")==0,"six real "+kind+" contacts")
		check(a.waves.landed==3 and a.waves.back_hits==3 and a.enemy_hp<100. and a.posture<70.,"damage + posture")
		a.foe_guard=false
	begin(true,Vector2(-5.92,-1.17))
	a.turn_toward(a.pos+Vector2.RIGHT)
	sim(1.42)
	key(KEY_R,false)
	sim(2.17)
	check(tally("cut")==3 and tally("back")==3 and cues.size()==8,"air has no impact")
	begin()
	sim(1.37)
	key(KEY_R,false)
	sim(.14)
	a._incoming(2,Vector2.LEFT,true,false)
	sim(2.)
	check(tally("cut")==1 and tally("back")==1 and tally("wood")==2,"interrupt cancels only unfired cuts")

func run():
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.set_process(false)
	a=g.cast
	if not a.flight.training:
		push_error("Use -- --r13-practice")
		quit(1)
		return
	check(g.preview=="practice" and g.savefile=="" and g.settings_file=="" and g.prefs.path=="","isolated practice")
	a.sound.connect(heard)
	imports()
	for rate in [30,60,120,144,240]:
		hz=rate
		for i in 3:timing(i)
		short_draws()
		await process_frame
	hz=120
	begin()
	step(684)
	check(marks.size()==2 and g.music.wind.playing and a.charge==3 and a.shield==0.,"held after shield expires")
	key(KEY_R,false)
	step(2)
	check(not g.music.wind.playing,"wind stops on release")
	interruptions()
	g.ink.equip(0)
	begin()
	step(103)
	tap(KEY_BRACKETRIGHT)
	step(72)
	check(tally("note",0)==1 and tally("note",1)==1 and a.charge==3,"switch sword, no replay")
	key(KEY_R,false)
	step(39)
	tap(KEY_BRACKETRIGHT)
	step(226)
	check(tally("back0",1)==1 and tally("back1",1)==1 and tally("back2",2)==1,"flying blades keep their launch sound")
	contacts()
	print("R13 CHECKS ",checks," failures=",failed)
	g.playing=false
	g.leave(int(failed>0))
