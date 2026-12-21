extends SceneTree
## Independent scenarios use real InputEvents and the production state machine.
## The only resets are scene/duel starts. Hits, resources and timing come from play.
const Game=preload("res://code/ferry.gd")
var g
var a
var h
var dt=1./144.
var failed=[]
var checked=0
var cues={}
var now=0.
var steps=0
var keys={}
var case_name=""

func _initialize():call_deferred("run")

func event(k,on):
	var e
	if k in ["L","R"]:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT if k=="L" else MOUSE_BUTTON_RIGHT
		e.position=Vector2(945,385)
		e.pressed=on
	else:
		e=InputEventKey.new()
		e.keycode=k
		e.physical_keycode=k
		e.pressed=on
	Input.parse_input_event(e)
	Input.flush_buffered_events()
	keys[k]=on
func tap(k):
	event(k,true)
	event(k,false)
func stop_inputs():
	for k in keys:
		if keys[k]:event(k,false)
func audio(id,_p,_db):
	if id.begins_with("pofeng/"):id=id.get_slice("_",1)
	cues[id]=cues.get(id,0)+1
func check(ok,what):
	checked+=1
	if not ok:
		var label=case_name+" / "+what
		if not label in failed:
			failed.append(label)
			measurements.append("".join(["FAIL ",label," ",describe()]))
func describe():
	return [snappedf(now,.001),a.state,a.foe_move,a.foe_kind,snappedf(a.foe_time,.001),a.pos,a.enemy_pos,a.hp,a.qi,a.posture,a.enemy_hp,a.parries,a.waves.emitted,a.waves.landed,a.waves.sent_back,a.dodge_count,a.execute_count]
func frames(n=2):
	for j in n:await RenderingServer.frame_post_draw
func tell(kind,margin):
	for i in ceili(9.1/dt):
		if not a.duel:break
		if a.foe_move=="tell" and a.foe_kind==kind and a._windup()-a.foe_time<=margin:return
		await tick()
	check(false,"waiting for tell "+str(kind))

# Wall time, with production processing, matchmaking and real render frames.
# No captures, driver waits or synchronous data transfers during sampling.
var measurements=[]
var compiler=PackedInt32Array([0,0,0,0,0])
var samples={}
var cpu_start=0
var draw_start=0
func processing():cpu_start=Time.get_ticks_usec()
func draw_begin():draw_start=Time.get_ticks_usec()
var section=""
var last=0
var trace=[]
var peak_nodes=0
var long_run=false
var profile=false
var viewport:RID
var drop_limit=0.
var prior=0.
func tick():
	await RenderingServer.frame_post_draw

	var ts=Time.get_ticks_usec()
	for i in 5:
		var value=RenderingServer.get_rendering_info(6+i)
		if compiler[i]!=value:
			measurements.append("".join(["PIPE ",i," ",value," ",section," ",steps," ",a.state," ",a.foe_move]))
			compiler[i]=value
	if last:
		var ms=(ts-last)*.001
		if ms>10.:measurements.append("".join(["SLOW ",steps," ",snappedf(ms,.001)," ",section," ",a.state," ",a.foe_move," ",a.foe_kind," ",snappedf(a.foe_time,.001)," ",g.sheets.high_water," ",RenderingServer.get_rendering_info(0)," wait/us=",cpu_start-last," cpu/us=",draw_start-cpu_start," submit/us=",ts-draw_start]))
		if not samples.has(section):samples[section]=[]
		samples[section].append(ms)
		var gpu=RenderingServer.viewport_get_measured_render_time_gpu(viewport) if profile else -1.
		var render_cpu=RenderingServer.viewport_get_measured_render_time_cpu(viewport) if profile else -1.
		trace.append([section,ms,g.cast.state,g.cast.foe_move,g.cast.pos.x,g.cast.pos.y,g.cast.fx.items.size(),g.cast.fx.echoes.size(),get_node_count(),(cpu_start-last)*.001,(draw_start-cpu_start)*.001,(ts-draw_start)*.001,gpu,render_cpu,compiler[4],g.cast.shield,g.cast.charge,g.cast.waves.active.size()])
	last=ts
	now+=g.session_time-prior
	prior=g.session_time
	steps+=1
	peak_nodes=maxi(peak_nodes,get_node_count())
	if g.cast.fx.spare.size()+g.cast.fx.items.size()!=248:
		check(false,"particle pool invariant")
	if g.cast.fx.echoes.size()>4 or g.echo_bank.size()!=4:check(false,"echo cap")
	if g.cast.waves.active.size()+g.cast.waves.reserve.size()!=12:check(false,"wave cap")
func go(sec):
	var end=now+sec
	while now<end:await tick()

func report(key,values):
	var all=values.duplicate()
	all.sort()
	var n=all.size()
	var avg=all.reduce(func(x,y):return x+y,0.)/n
	var slow=all.filter(func(x):return x>16.667).size()
	print("LIVE ",key," frames=",n," meanFPS=%.2f minFPS=%.2f p50=%.3f p95=%.3f p99=%.3f maxMS=%.3f >16.67ms=%d"%[1000./avg,1000./all[-1],all[n/2],all[floori(n*.95)],all[floori(n*.99)],all[-1],slow])

func run():

	long_run="soak" in OS.get_cmdline_user_args()
	profile="profile" in OS.get_cmdline_user_args()
	viewport=root.get_viewport_rid()
	if profile:RenderingServer.viewport_set_measure_render_time(viewport,true)
	g=Game.new()
	g.qa=true
	root.add_child(g)
	print("FORMAT ",root.size," FPS ",Engine.max_fps," VSync ",DisplayServer.window_get_vsync_mode())
	g.savefile=OS.get_environment("HDWORK").path_join("release_live_save.json")
	h=g.ink
	a=g.cast
	Input.use_accumulated_input=false
	process_frame.connect(processing)
	RenderingServer.frame_pre_draw.connect(draw_begin)
	await frames(32)
	g.playing=true
	h.explore()
	h.progress.quest="q3_duel"
	prior=g.session_time
	section="town"
	await tick()
	var test_start=Time.get_ticks_usec()
	h.banner("town")
	measurements.append("".join(["first inputs us ",Time.get_ticks_usec()-test_start]))
	if "book" in OS.get_cmdline_user_args():
		section="folio"
		for k in [KEY_B,KEY_S,KEY_S,KEY_W,KEY_W,KEY_ESCAPE]:
			tap(k)
			await go(.31)
		section="settings"
		for k in [KEY_ESCAPE,KEY_D,KEY_D,KEY_D,KEY_D,KEY_TAB,KEY_TAB,KEY_ESCAPE]:
			tap(k)
			await go(.64)
		check(h.mode=="explore" and not g.rig.rain and g.rig.day==0,"settings return")
		section="town"
	event(KEY_SHIFT,true)
	for i in (9 if long_run else 3):
		for k in [KEY_D,KEY_A,KEY_W,KEY_S,KEY_D,KEY_A]:
			event(k,true)
			await go(.235 if k in [KEY_W,KEY_S] else .394)
			event(k,false)
	event(KEY_D,true)
	await go(1.23)
	event(KEY_D,false)
	event(KEY_W,true)
	await go(2.51)
	measurements.append("".join(["RUN ",a.pos]))
	stop_inputs()
	await go(.23)
	section="crossing"
	g.change_map("ridge")
	while g.transition:await tick()
	a=g.cast
	a.sound.connect(audio)
	await go(.4)
	section="practice"
	var loops=4 if long_run else 2
	for n in loops:
		var start_count=a.waves.emitted
		event(KEY_R,true)
		await go(1.36)
		event(KEY_R,false)
		await go(.51)
		check(a.waves.emitted==start_count+1,"single blade")
		for i in 4:
			tap("L")
			drop_limit=now+1.
			while now<drop_limit and (a.state!="swing" or not a.struck or (i<3 and a.elapsed<.35)):await tick()
			check(a.swing==i and a.struck,"practice chain")
		check(a.shield==24.,"fourth ward")
		await charged("L",start_count+4)
		tap(KEY_5)
		await ward()
		await charged(KEY_R,start_count+7)
		for k in [KEY_W,KEY_S,KEY_A,KEY_D]:
			event(k,true)
			tap(KEY_SHIFT)
			await go(.19)
			event(k,false)
			if k==KEY_A:tap("L")
			await go(.43)
		await go(.22)
	measurements.append("".join(["PRACTICE ",cues]))
	check(cues.get("note1",0)==loops*2 and cues.get("note0",0)==loops*3 and cues.get("dash",0)==loops*4,"repeated actions")
	section="duel"
	await ward_duel()
	for fight in (3 if long_run else 1):
		case_name="bout "+str(fight+1)
		if fight>0:h.explore()
		await bout()
	check(g.sheets.steals==0 and g.sheets.brush.bank.size()==16,"stable pool")
	check(not g.sheets.brush.uses.has(0),"all seven meshes used")
	check(cues.has("execute3") and cues.has("reflect"),"combat recordings")
	save_metrics("soak.csv" if long_run else "release_frames.csv")

func ward():
	var end=now+1.6
	while a.shield<24. or a.state!="art" or a.art_step!=2 or not a.struck:
		if now>end:
			check(false,"art ward timeout")
			return
		await tick()
	check(a.shield==24.,"fifth key ward")

func charged(slot,expected):
	event(slot,true)
	var end=now+2.33
	while now<end and a.charge!=3:await tick()
	check(a.charge==3,"three blades")
	event(slot,false)
	await go(.82)
	check(a.waves.emitted==expected,"three real launches")

func ward_duel():
	case_name="ward duel"
	a.start_duel()
	tap(KEY_5)
	await ward()
	await charged("L",3)
	check(a.hp==100. and a.shield==11. and a.waves.landed==3,"absorbed hit and three impacts")
	g.mount("ridge",Vector2(-2.12,1.88))
	a=g.cast
	await go(.32)

func bout():
	a.start_duel()
	event(KEY_A,true)
	event("L",true)
	await go(1.29)
	event(KEY_A,false)
	await go(.008)
	event("L",false)
	await tell(0,.12)
	tap("R")
	await go(.47)
	check(a.parries==1 and a.hp==100.,"first parry")
	check(a.waves.emitted==1 and a.waves.landed==1,"unshielded contact")
	await tell(1,.113)
	tap(KEY_E)
	await go(.513)
	check(a.parries==2,"second parry")
	await tell(3,.051)
	for i in ceili(1.72/dt):
		if not a.waves.active.is_empty() and a.waves.active[0].p.distance_to(a.pos)<3.15:break
		await tick()
	tap(KEY_1)
	await go(1.16)
	check(a.waves.sent_back==1 and a.foe_move=="broken","return to caster")
	event(KEY_D,true)
	for i in ceili(1.46/dt):
		if a.pos.distance_to(a.enemy_pos)<1.89:break
		await tick()
	event(KEY_D,false)
	await go(.33)
	tap(KEY_F)
	await go(.986)
	check(a.execute_count==1,"finish")
	await tell(2,.112)
	tap(KEY_SHIFT)
	await go(.247)
	tap("L")
	await go(.842)
	check(a.dodge_count==1 and a.hp==100.,"evade")
	for j in 4:
		tap("L" if j%2==0 else KEY_R)
		await go([.36,.36,.36,.42][j])
	# Continue in the same bout if contact varied with the real frame rate.
	for i in 35:
		if not a.duel or a.ending():break
		if a.foe_move=="tell" and a._windup()-a.foe_time<.21:
			if a.foe_kind<2:tap(KEY_E)
			else:tap(KEY_SHIFT)
			await go(.325)
		else:
			var offset=(a.enemy_pos-a.pos).normalized()
			var dirx=KEY_D if offset.x>0 else KEY_A
			var diry=KEY_S if offset.y>0 else KEY_W
			if abs(offset.x)>.39:event(dirx,true)
			if abs(offset.y)>.39:event(diry,true)
			tap("L")
			await go(.269)
			stop_inputs()
	for i in ceili(3./dt):
		if not a.duel:break
		await tick()
	check(h.mode=="result" and h.won,"victory by input")
	measurements.append("".join(["RESULT ",describe()," ",h.progress]))
	await go(.61)

func save_metrics(filename):
	for line in measurements:print(line)
	var all=[]
	for key in samples:
		report(key,samples[key])
		all.append_array(samples[key])
	report("all",all)
	print("LIVE cues ",cues," nodes ",peak_nodes," failures ",failed)
	print("BRUSH ",g.sheets.brush.uses," slots ",g.sheets.brush.bank.size())
	print("POOL ",g.sheets.triggers," steals ",g.sheets.steals," peak ",g.sheets.high_water)
	var out=FileAccess.open(OS.get_environment("HDWORK").path_join(filename),FileAccess.WRITE)
	out.store_line("stage,ms,actor,opponent,x,z,flecks,ghosts,nodes,wait_ms,logic_ms,submit_ms,gpu_ms,render_cpu_ms,pipelines,shield,charge,waves")
	for row in trace:out.store_csv_line(PackedStringArray(row.map(func(v):return str(v))))
	out.close()
	g.playing=false
	g.leave(0 if failed.is_empty() else 1)
