extends SceneTree
## Deterministic input and resource regressions. All combat (including
## shield grants, overflow and hostile waves) comes from input and AI.
## Warps separate independent cases. No player save is used.
const Game=preload("res://code/ferry.gd")
const RATES=[30,60,120,144,240]
const KEYS=[KEY_S,KEY_D,KEY_W,KEY_A]
const FORMS=["rise","return","drive","moon"]
const DEPART=[.095,.159,.238]
const PRACTICE=Vector2(-3.25,2.72)
var g
var a
var held={}
var hz=120
var dt=1./120.
var failed=[]
var tests=0
var sounds=[]
var label="init"

func _initialize():
	call_deferred("run")

func check(truth,desc):
	tests+=1
	if truth:return
	var failure="%s/%s %s"%[hz,label,desc]
	if failure in failed:return
	failed.append(failure)
	if failed.size()<=35:print("FAIL ",failure," ",a.hero.animation," ",a.hero.frame," ",a.state," t=",a.elapsed," pos=",a.pos)

func event(k,down):
	var e
	if k in ["L","R"]:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT if k=="L" else MOUSE_BUTTON_RIGHT
		e.position=Vector2(945,385)
	else:
		e=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
	e.pressed=down
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	held[k]=down

func tap(k):
	event(k,true)
	event(k,false)

func release():
	for k in held:
		if held[k]:event(k,false)

func step(n=1):
	for i in n:a.tick(dt,true)

func audio(id,_at,_db):
	sounds.append([id.get_slice("_",1) if id.begins_with("pofeng/") else id,a.elapsed])

func heard(id):
	var total=0
	for sample in sounds:
		if sample[0]==id:total+=1
	return total

func mount(map,loc):
	release()
	g.mount(map,loc)
	a=g.cast
	if not a.sound.is_connected(audio):a.sound.connect(audio)
	g.ink.progress.quest="q3_duel"
	step(4)
	for actor in [a.hero,a.enemy]:
		if actor:
			check(actor is AnimatedSprite3D,"standard AnimatedSprite3D")
			check(actor.texture_filter==BaseMaterial3D.TEXTURE_FILTER_NEAREST,"nearest texels")
	check(a.find_children("*","SubViewport",true,false).is_empty(),"no actor render targets")
	for ghost in g.echo_bank:check(ghost.node is AnimatedSprite3D,"echoes reuse cels")

func start(point=PRACTICE,face=Vector2.RIGHT):
	release()
	a.facing=face
	a.warp(point)
	sounds.clear()

func atlas(role,frames):
	label=role
	var json=JSON.parse_string(FileAccess.get_file_as_string("res://assets/sprites/"+role+"/layout.json"))
	var marks=frames.get_meta("marks")
	check(frames.get_meta("sole")==Vector2i(64,93),"sole boundary")
	check(frames.get_animation_names().size()==json.clips.size()*3,"complete clips")
	var n=0
	var widest=0
	var lift=0
	for row in json.clips:
		for face in json.columns:
			var key=StringName(row[1]+"_"+face)
			check(frames.get_frame_count(key)==row[2],"length "+str(key))
			check(frames.get_animation_loop(key)==row[4],"loop "+str(key))
			check(frames.get_animation_speed(key)==row[3] and row[3]>=10 and row[3]<=14,"speed "+str(key))
			var p=marks[key]
			check(p.size()==row[2]*12,"marks "+str(key))
			for i in int(row[2]):
				var tex=frames.get_frame_texture(key,i)
				check(tex is AtlasTexture and tex.region==Rect2((int(json.columns[face])+i)*128,int(row[0])*128,128,128),"region "+str(key))
				check(tex.atlas.get_size()==Vector2(3072,128*json.clips.size()),"atlas size")
				if row[1] in ["walk","walk_armed"]:
					var m=i*12
					widest=maxi(widest,absi(p[m+6]-p[m+8]))
					lift=maxi(lift,absi(p[m+7]-p[m+9]))
				n+=1
	print("ATLAS ",role," clips=",frames.get_animation_names().size()," cells=",n," walk opening=",widest," lift=",lift)
	check(widest<=10 and lift<=2,"short walk stride")
	check(n==555,"all 555 images")

func move_check():
	for f in 4:
		label="jog %d"%f
		start([Vector2(0,.4),Vector2(0,.4),Vector2(0,3.55),Vector2(2.21,.4)][f],Vector2.DOWN)
		event(KEYS[f],true)
		var cels={}
		var first
		var end
		var contacts=0
		for j in range(1,hz+1):
			step()
			if j==ceili(hz*.2):first=a.pos
			if j>ceili(hz*.2) and a.gait.contact:contacts+=1
			if a.hero.clip==&"run" and a.hero.look==f:
				cels[a.hero.frame]=true
				check(a.hero.flip_h==(f==3),"mirror")
				check(a.shadow_caster.animation==a.hero.animation and a.shadow_caster.frame==a.hero.frame,"consistent shadow")
		end=a.pos
		check(cels.size()==8,"eight jog cels")
		var speed=first.distance_to(end)/((hz-ceili(hz*.2))*dt)
		check(absf(speed-3.4)<.012,"jog speed "+str(speed))
		check(contacts in [2,3],"natural footstep count")
		release()
		cels.clear()
		for j in ceili(.31*hz):
			step()
			if a.hero.clip==&"close":cels[a.hero.frame]=true
		check(cels.size()==2 and a.hero.clip==&"idle","close and settle")
		check(end.distance_to(a.pos)<.10,"jog coast only")
	label="obstacle"
	start(Vector2(.0,.4),Vector2.UP)
	event(KEY_W,true)
	step(ceili(1.7*hz))
	var touches=a.gait.stride_id
	var here=a.pos
	step(ceili(.34*hz))
	check(here.distance_to(a.pos)<.014 and a.gait.stride_id==touches and not a.walking,"blocked feet stop")
	release()
	label="sprint"
	start(Vector2(.0,.4))
	event(KEY_SHIFT,true)
	event(KEY_D,true)
	var run={}
	for j in hz:
		step()
		if a.hero.clip==&"run":run[a.hero.frame]=true
	check(run.size()==8,"run cycle")
	event(KEY_D,false)
	event(KEY_A,true)
	var turn={}
	for j in ceili(.88*hz):
		step()
		if a.hero.clip==&"reverse":turn[a.hero.frame]=true
	check(turn.size()==5,"reverse")
	check(a.hero.look==3 and a.hero.flip_h,"exit turn")
	release()
	var brake={}
	for j in ceili(.51*hz):
		step()
		if a.hero.clip==&"brake":brake[a.hero.frame]=true
	check(brake.size()==5 and a.hero.clip==&"idle","brake and settle")

func travel_check():
	label="travel"
	start(Vector2(0.,.4))
	g.ink.progress.three_swords=false
	tap(KEY_SPACE)
	check(not a.riding(),"ride locked")
	g.ink.progress.three_swords=true
	tap(KEY_SPACE)
	step(ceili(.1*hz))
	check(a.hero.clip==&"cel_mount" and a.arc_height>0.,"lift")
	step(ceili(.25*hz))
	check(a.riding() and a.arc_height>1. and a.hero.clip==&"cel_float","hover on release")
	check(a.fx.flock and a.fx.flock.visible and a.hero.atlas==a.hero.BOARDING,"sword and pose")
	event(KEY_D,true)
	step(ceili(.35*hz))
	check(a.hero.clip==&"cel_glide" and a.pos.x>2. and a.speed.x>8.5,"moving on sword")
	tap(KEY_SPACE)
	step(ceili(.35*hz))
	check(not a.riding() and a.arc_height==0. and not a.fx.flock.visible,"touchdown")
	tap(KEY_SPACE)
	step(ceili(.3*hz))
	tap(KEY_R)
	step()
	check(not a.riding() and a.hero.atlas!=a.hero.WIND,"attack dismounts")
	start(Vector2(-5.,.4))
	event(KEY_D,true)
	event(KEY_SHIFT,true)
	step(ceili(.8*hz))
	check(is_equal_approx(a.speed.x,6.2) and not a.soaring(),"sprint first")
	step(ceili(.7*hz))
	check(a.hero.clip==&"soar" and is_equal_approx(a.speed.x,7.5) and a.qi==100.,"long stride")
	release()
	step(ceili(.25*hz))
	check(not a.soaring() and a.speed==Vector2.ZERO,"stop light step")
	g.ink.progress.three_swords=false

func sword_check():
	start()
	for k in 4:
		label="swing %d"%(k+1)
		tap("L")
		var frames={}
		var strikes=0
		for i in ceili(.693*hz):
			step()
			if a.state!="swing":break
			check(a.swing==k and String(a.hero.clip)==FORMS[k],"combo order")
			if a.cut_frame:
				strikes+=1
				check(a.hero.frame==[1,1,1,2][k],"strike cel")
				check(absf(a.HIT[k]-a.elapsed)<=dt+.00001,"contact offset")
				check(a.shield==(24. if k==3 else 0.),"shield only on fourth contact")
			frames[a.hero.frame]=true
		check(strikes==1,"one strike")
		check(frames.size()==8 and a.state=="idle","four + four")
	for k in 4:
		for index in range(4,8):
			for key in ["L",KEY_E,KEY_SHIFT]:
				label="cancel %d.%d %s"%[k,index,key]
				start(Vector2(-5.15,2.77))
				for j in k:
					tap("L")
					step(ceili(.354*hz))
				tap("L")
				step(ceili((index+.1)*hz/12.))
				check(a.state=="swing" and a.swing==k and a.hero.frame==index,"cancel start")
				tap(key)
				step()
				if key is String:check(a.state=="swing" and a.swing==(k+1)%4,"link")
				elif key==KEY_E:check(a.state=="guard" and a.hero.clip==&"parry","parry")
				elif key==KEY_SHIFT:check(a.state=="dash" and a.hero.clip==&"dodge","evade")
	label="buffer"
	for key in ["L",KEY_E,KEY_SHIFT]:
		start()
		tap("L")
		step(maxi(1,floori(.058*hz)))
		tap(key)
		check(a.state=="swing" and a.swing==0,"cannot cancel burst")
		step(ceili(.333*hz))
		check((a.state=="swing" and a.swing==1) if key is String else a.state==("guard" if key==KEY_E else "dash"),"consume buffered cancel")

func earn_by_art():
	var contacts=[]
	var at=a.pos
	tap(KEY_5)
	check(a.state=="art" and a.art_step==0 and a.art_cool==6.,"digit 5 starts the art")
	check(a.shield==0.,"no shield on press")
	var retreat=0.
	for i in ceili(1.18*hz):
		step()
		retreat=maxf(retreat,at.x-a.pos.x)
		if a.state=="art" and a.cut_frame and a.art_step not in contacts:
			var j=contacts.size()
			contacts.append(a.art_step)
			check(j<3 and a.swing==[0,1,3][j],"three distinct art forms")
			check(a.hero.frame==[1,1,2][j],"art contact frame")
			check(a.sword_ui().art_step==j,"art HUD")
		if a.shield>0.:break
	check(contacts==[0,1,2] and a.art_step==2 and a.cut_frame,"shield at final art cut only")
	check(retreat>.91 and a.pos.x>at.x-.2,"withdraw then step back in")
	check(a.shield==24. and a.shield_time==3. and a.charge_limit==3,"art grants ward")
	check(heard("swing0")==1 and heard("swing1")==1 and heard("swing3")==1,"three art whooshes")

func earn_by_four():
	for k in 4:
		tap("L" if k%2==0 else KEY_R)
		check(a.state=="swing" and a.swing==k,"four-cut route "+str(k))
		if k<3:step(ceili(.35*hz))
		else:
			for i in ceili(.19*hz):
				if a.shield>0.:break
				step()
		check(a.shield==(24. if k==3 else 0.),"fourth cut grants once")
	check(a.cut_frame and a.shield_time==3. and a.sword_ui().chain==3,"award on contact")

func unshielded_check():
	for key in ["L",KEY_R]:
		label="unshielded "+str(key)
		start()
		event(key,true)
		step(ceili(.24*hz))
		event(key,false)
		step(ceili(.74*hz))
		check(a.swing==0 and a.waves.emitted==0 and heard("swing0")==1,"before the first edge is a light cut")
		start()
		event(key,true)
		var poses={}
		for i in hz*4:
			step()
			if a.charge==1:poses[String(a.hero.clip)+str(a.hero.frame)]=true
		var ui=a.sword_ui()
		check(ui.charge_value==1. and ui.charge_limit==1 and a.charge==1,"long hold capped")
		check(heard("note0")==1 and heard("note1")==0,"one chime only")
		check(poses.size()==2 and poses.has("charge2") and poses.has("tighten1"),"held first edge breathes")
		event(key,false)
		var cuts={}
		for i in ceili(.5*hz):
			step()
			if a.hero.clip==&"release":cuts[a.hero.frame]=true
		check(a.waves.emitted==1 and cuts.keys()==[0,1],"one launch and one contact")
	label="source latches"
	start()
	event("L",true)
	step(ceili(.21*hz))
	event(KEY_R,true)
	step(ceili(.33*hz))
	event("L",false)
	check(a.state=="charge" and a.charge==1,"one input still held")
	event(KEY_R,false)
	step(ceili(.54*hz))
	check(a.waves.emitted==1 and heard("cut0")==1,"release on final key-up")
	label="back-to-back draws"
	start()
	event(KEY_R,true)
	step(ceili(.47*hz))
	event(KEY_R,false)
	event("L",true)
	step(ceili(.72*hz))
	check(a.charge==1 and a.waves.emitted==1 and heard("note0")==2,"next attack survives release recovery")
	event("L",false)
	step(ceili(.32*hz))
	check(a.waves.emitted==2 and a.intent.primary==0,"second input releases second wave")

func charge_check():
	label="distant aim"
	start(Vector2(-4.78,1.88),Vector2.UP)
	event(KEY_R,true)
	step(ceili(1.28*hz))
	var held_face=a.hero.look
	check(held_face==1,"facing downrange at full charge")
	event(KEY_R,false)
	step()
	check(a.hero.look==held_face and a.hero.clip==&"release","no turn at release")
	step(ceili(1.61*hz))
	for n in range(1,4):
		label="charge %d"%n
		start(Vector2(-2.12,1.88))
		earn_by_art()
		step(ceili(.24*hz))
		sounds.clear()
		var key="L" if n==2 else KEY_R
		event(key,true)
		var rings=[]
		var grip=[]
		var states={}
		var previous=100
		var hip=-100
		for j in ceili((a.EDGES[n-1]+(.32 if n==3 else .062))*hz):
			step()
			if a.state=="charge":
				var id=String(a.hero.clip)+str(a.hero.frame)
				states[id]=true
				check(a.hero.grip.x<=previous,"draws inward "+id)
				previous=a.hero.grip.x
				if a.charge>rings.size():
					rings.append(a.elapsed)
					grip.append(a.hero.grip.x)
					check(a.hero.hip.y>=hip,"weight descends")
					hip=a.hero.hip.y
					check(absf(a.elapsed-a.EDGES[rings.size()-1])<=dt+.00001 and a.charge_flash>.99,"edge exposure")
		check(heard("note0")==int(n>=2) and heard("note1")==int(n==3),"notes independent of blades")
		check(a.charge==n and rings.size()==n,"charge level")
		if n==3:
			check(states.size()==14,"6 keys, 6 passing drawings and full pair "+str(states.keys()))
			check(grip==[7.,1.,-3.],"two-hand draw contour "+str(grip))
			var cel=a.hero.frame
			step_pause(12)
			check(a.hero.frame==cel,"paused full loop")
		event(key,false)
		var launched=[]
		var precise=[]
		var record=[]
		var settles={}
		for j in ceili(.4*hz):
			step()
			if a.hero.clip==&"release":check(a.hero.frame<=n,"no unlaunched cuts")
			else:settles[String(a.hero.clip)]=true
			if a.waves.emitted>launched.size():
				var i=launched.size()
				launched.append(a.elapsed)
				var wave=a.waves.active[i]
				check(wave.rate==[14.8,14.05,13.45][i],"independent launch speed")
				precise.append(snappedf(a.elapsed-wave.age,.0001))
				check(absf(a.elapsed-wave.age-DEPART[i])<.00001,"sub-frame launch offset")
				check(absf(a.elapsed-DEPART[i])<=dt+.00001,"displayed launch")
				check(a.hero.clip==&"release" and a.hero.frame==i+1,"launch pose "+str(i))
				check(sounds[-1][0]=="cut%d"%i,"launch sound "+str(i))
				record.append(a.hero.frame)
		check(launched.size()==n and a.waves.emitted==n,"actual emitted count")
		check(settles.has(["rise","return","settle"][n-1]),"recovery follows last cut")
		check(a.shield==24.,"casting does not consume the shield")
		if n==3:print("TIMING ",hz," drawn=",states.size()," grip=",grip," rings=",rings," launches=",launched," offsets=",precise," release=",record)
		step(ceili(1.14*hz))
		check(a.waves.active.is_empty() and a.waves.reserve.size()==12,"retire waves")
		check(heard("wood0")+heard("wood1")+heard("wood2")==n,"each cut reaches the post once")

func step_pause(n):
	for j in n:a.tick(dt,false)

func routes_check():
	for key in [KEY_R,"L"]:
		for art in [true,false]:
			label=("art" if art else "fourth")+" immediate hold "+str(key)
			start(Vector2(-4.14,1.88))
			if art:earn_by_art()
			else:earn_by_four()
			event(key,true)
			step(ceili(1.38*hz))
			check(a.state=="charge" and a.charge==3 and a.charge_limit==3,"immediate hold enters three-blade stance")
			check(heard("note0")==1 and heard("note1")==1,"each note exactly once")
			event(key,false)
			step(ceili(.47*hz))
			check(a.waves.emitted==3 and a.wave_cuts==3,"three cuts after award")
	label="art at post"
	start(a.world.npcs.dummy-Vector2(1.2,0.))
	earn_by_art()
	check(heard("wood")==3 and a.pause_hit>0.,"three post collisions with local hit-stop")
	var timer=a.shield_time
	var rest=a.art_cool
	step_pause(ceili(.43*hz))
	check(a.shield_time==timer and a.art_cool==rest,"paused shield and cooldown")
	step()
	check(a.shield_time==timer and a.art_cool==rest,"hit-stop preserves timers")
	label="buffer from first art cut"
	start()
	tap(KEY_5)
	step(ceili(.12*hz))
	event("L",true)
	step(ceili(1.85*hz))
	check(a.shield>0. and a.charge==3,"early held input waits for ward")
	event("L",false)
	step(ceili(.11*hz))
	check(a.waves.emitted==1,"one active cut before buffered parry")
	tap(KEY_E)
	step(ceili(.165*hz))
	check(a.waves.emitted==3 and a.state=="guard" and not a.waves.awaiting_cut(),"parry cannot hide unfinished release")
	label="refresh"
	start()
	earn_by_art()
	step(ceili(.57*hz))
	for i in 4:
		tap("L")
		step(ceili((.35 if i<3 else .21)*hz))
	check(a.shield==24. and a.shield_time>2.85,"ward refreshed, never stacked")
	label="expiry"
	start()
	earn_by_art()
	step(ceili(3.06*hz))
	check(a.shield==0. and a.shield_time==0. and a.charge_limit==1,"expires in three combat seconds")
	tap(KEY_5)
	check(a.state!="art" and a.art_cool>0.,"cannot recast before cooldown")
	event(KEY_R,true)
	step(ceili(1.48*hz))
	check(a.charge==1 and a._charge_value()==1.,"post-expiry draw limited")
	event(KEY_R,false)
	step(ceili(1.16*hz))
	tap(KEY_5)
	check(a.state=="art" and a.art_cool==6.,"recast after six seconds")
	label="lock on draw"
	start()
	earn_by_art()
	step(ceili(2.72*hz))
	event("L",true)
	step(ceili(1.38*hz))
	check(a.shield_time==0. and a.shield==0. and a.charge_limit==3 and a.charge==3,"expired protection, retained draw")
	event("L",false)
	step(ceili(.49*hz))
	check(a.waves.emitted==3 and a.charge_limit==1,"draw qualification ends after release")
	for key in [KEY_E,KEY_SHIFT]:
		label="cancel before last art contact "+str(key)
		start()
		tap(KEY_5)
		step(ceili(.54*hz))
		check(a.art_step==2 and not a.struck and a.shield==0.,"final wind-up not awarded")
		tap(key)
		check(a.state==("guard" if key==KEY_E else "dash"),"art cancelled immediately")
		step(ceili(.72*hz))
		check(a.shield==0. and a.art_cool>0.,"cancelled art has no shield")
		label="cancel active charge "+str(key)
		start()
		earn_by_art()
		event(KEY_R,true)
		step(ceili(.92*hz))
		tap(key)
		event(KEY_R,false)
		step(ceili(.77*hz))
		check(a.waves.emitted==0 and a.intent.primary==0 and a.charge==0,"no delayed discharge")
	label="focus and district"
	start()
	earn_by_art()
	event(KEY_R,true)
	step(ceili(.95*hz))
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	step_pause(ceili(.55*hz))
	g.notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	event(KEY_R,false)
	step(ceili(.44*hz))
	check(a.state=="idle" and a.waves.emitted==0 and a.intent.primary==0,"lost focus cancels draw")
	check(a.shield>0.,"ward survives view-only pause")
	mount("town",Vector2(0,.4))
	mount("ridge",PRACTICE)
	check(a.shield==0. and a.art_cool==0. and a.charge_limit==1 and a.charge_echo==0,"re-entry clears ward and pending cuts")

func bout():
	mount("ridge",PRACTICE)
	a.start_duel()
	sounds.clear()

func duel_motion():
	label="duel movement"
	bout()
	g.ink.progress.three_swords=false
	tap(KEY_SPACE)
	check(not a.riding(),"locked in duel before learning")
	g.ink.progress.three_swords=true
	tap(KEY_SPACE)
	step(ceili(.32*hz))
	check(a.riding() and a.air.active and a.swords.docked()==3,"unlocked aerial duel")
	tap(KEY_SPACE)
	step(ceili(.36*hz))
	check(not a.riding() and not a.air.active and not a.swords,"land back in ground-only district")
	g.ink.progress.three_swords=false
	# Test movement before the first enemy strike, as in the original bout.
	# The additional mount and landing above consumed 680 ms of its windup.
	bout()
	event(KEY_A,true)
	step(ceili(.14*hz))
	check(is_equal_approx(a.speed.x,-5.3),"strafe")
	event(KEY_A,false)
	event(KEY_D,true)
	step(ceili(.065*hz))
	check(is_equal_approx(a.speed.x,5.3),"reverse")
	event("R",true)
	step(ceili(.14*hz))
	check(a.holding and is_equal_approx(a.speed.x,2.5),"guard")
	release()
	step(ceili(.35*hz))
	event(KEY_A,true)
	event(KEY_R,true)
	step(ceili(.25*hz))
	check(a.state=="charge" and is_equal_approx(a.speed.x,-1.8),"charging")
	release()

func tell(kind,margin):
	for i in 6*hz:
		if a.foe_move=="tell" and a.foe_kind==kind and a._windup()-a.foe_time<=margin:return
		step()
	check(false,"missing tell "+str(kind))

func incoming_check():
	label="duel reset and fourth cut"
	start()
	earn_by_art()
	a.start_duel()
	check(a.art_cool==0. and a.shield==0. and a.charge_limit==1,"practice ward cannot carry into duel")
	for k in 4:
		tap("L")
		for i in hz:
			step()
			if a.state!="swing" or a.elapsed>=.35 or a.shield>0.:break
		check(a.swing==k and a.struck,"fourth route in duel "+str(k))
	check(a.cut_frame and a.shield==24. and a.shield_time==3.,"fourth actual sword in duel")
	event("L",true)
	for i in 2*hz:
		step()
		if a.charge==3:break
	check(a.charge==3 and a.shield==11. and a.hp==100.,"fourth-cut ward absorbs and charges")
	event("L",false)
	for i in hz:
		step()
		if a.waves.landed==3:break
	check(a.waves.emitted==3 and a.waves.landed==3,"three waves hit the opponent")
	label="shield absorption"
	bout()
	tap(KEY_5)
	step(ceili(.74*hz))
	check(a.shield==24. and a.battle_ui().charge_limit==3,"duel grants ward")
	event(KEY_R,true)
	for i in 2*hz:
		step()
		if a.shield<24.:break
	check(a.shield==11. and a.hp==100. and a.scars==0 and a.state=="charge","13 absorbed without interruption")
	step(ceili(.71*hz))
	check(a.charge==3,"draw completes through full absorption")
	tell(1,.135)
	step(ceili(.25*hz))
	check(a.shield==0. and a.hp==91. and a.scars==1 and a.state=="hit","20 through 11 leaves 9 damage")
	release()
	step(ceili(.52*hz))
	check(a.charge==0 and a.waves.emitted==0 and a.intent.primary==0,"overflow cancels hold")
	label="interrupted art"
	bout()
	tell(0,.10)
	tap(KEY_5)
	step(ceili(1.1*hz))
	check(a.scars==1 and a.shield==0. and a.art_step==-1,"enemy interrupts before grant")
	label="interrupted release"
	bout()
	tap(KEY_5)
	step(ceili(.77*hz))
	event("L",true)
	tell(1,.14)
	check(a.charge==3 and a.shield==11.,"ready before overflow")
	event("L",false)
	step(ceili(.74*hz))
	check(a.scars==1 and a.waves.emitted==1 and a.waves.landed==1,"hit cancels only unlaunched cuts")
	check(not a.waves.awaiting_cut(),"no ghost waves")
	for easy in [false,true]:
		label="assist "+str(easy)
		bout()
		a.assist=easy
		tell(0,.249)
		check(a._golden()==easy,"telegraph window follows assist")
		tap(KEY_E)
		step(ceili(.39*hz))
		check(a.parries==int(easy),"same 220–249 ms input tests both windows")
	a.assist=false
	label="rival single"
	bout()
	event(KEY_A,true)
	tap(KEY_SHIFT)
	step(ceili(.91*hz))
	release()
	tell(3,.11)
	var releases={}
	var settle=false
	for i in ceili(.56*hz):
		step()
		if a.enemy.clip==&"release":releases[a.enemy.frame]=true
		if a.enemy.clip==&"rise":settle=true
	check(heard("release_wave")==1 and releases.keys()==[1] and settle,"one rival launch and one cut")
	print("WARD ",hz," art+fourth, 1/2/3 contacts, locked draw, AI absorption, overflow, assist and rival checked")
	mount("ridge",PRACTICE)

func evade_check():
	for f in 4:
		label="evade %d"%f
		start(Vector2(-1.1,1.2))
		event(KEYS[f],true)
		tap(KEY_SHIFT)
		var cells={}
		for j in ceili(.311*hz):
			step()
			if a.state=="dash":
				check(a.hero.clip==&"dodge" and a.hero.look==f,"immediate facing")
				cells[a.hero.frame]=true
		check(cells.size()==4,"four dodge exposures")
		release()
		tap("L")
		var thrust={}
		for j in ceili(.43*hz):
			step()
			if a.state=="thrust":thrust[a.hero.frame]=true
		check(thrust.size()==4,"dash followup")
	label="parry and block"
	start()
	event("R",true)
	var guard={}
	var parry={}
	for j in ceili(.77*hz):
		step()
		if a.hero.clip==&"parry":parry[a.hero.frame]=true
		if a.hero.clip==&"guard":guard[a.hero.frame]=true
	release()
	step()
	check(guard.size()==4 and parry.size()==3 and not a.holding,"block after parry")

func run():
	g=Game.new()
	g.qa=true
	root.add_child(g)
	# Exercise the original progression without developer overrides.
	g.prefs.set_value("developer",false)
	g.savefile=OS.get_environment("HDWORK").path_join("clockwork.json")
	Input.use_accumulated_input=false
	for i in 24:await process_frame
	g.playing=true
	g.ink.explore()
	g.ink.title_age=20.
	g.set_process(false)
	a=g.cast
	atlas("hero",a.Fighter.HERO)
	atlas("rival",a.Fighter.RIVAL)
	for rate in RATES:
		hz=rate
		dt=1./float(rate)
		label="district"
		mount("town",Vector2(0,.4))
		move_check()
		travel_check()
		mount("ridge",PRACTICE)
		sword_check()
		unshielded_check()
		charge_check()
		routes_check()
		evade_check()
		incoming_check()
		duel_motion()
		check(g.sheets.brush.bank.size()==16 and g.sheets.steals==0,"pooled effects")
		print("RATE ",hz," checks=",tests," errors=",failed.size())
		await process_frame
	release()
	print("CLOCKWORK tests=",tests," failures=",failed.size())
	g.playing=false
	g.leave(0 if failed.is_empty() else 1)
