extends SceneTree
## Rendered frames from the production maps and input handler. The close lens
## is for inspecting cels only; measurements run separately without readback.
const Game=preload("res://code/ferry.gd")
const DT=1./120.
var g
var a
var folder=""
var sequence=0
var args=[]
var keys={}
var notes=[]
var shots={}
var failures=0
var offline=OS.get_cmdline_user_args().has("offscreen")

func _initialize():
	call_deferred("run")

func _process(_delta):
	if offline:
		RenderingServer.force_draw(false,DT)
	return false

func event(k,on):
	var e
	if k in ["L","R"]:
		e=InputEventMouseButton.new()
		e.button_index=MOUSE_BUTTON_LEFT if k=="L" else MOUSE_BUTTON_RIGHT
		e.position=Vector2(945,385)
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

func release():
	for k in keys:
		if keys[k]:event(k,false)

func act(n=1):
	for i in n:
		a.tick(DT,true)
		g.air.tick(DT)
		sequence+=1

func art(capture=false):
	tap(KEY_5)
	expect(a.state=="art" and a.shield<=0.,"art begins without protection")
	var seen=[]
	for j in 180:
		act()
		if a.cut_frame and a.art_step not in seen:
			seen.append(a.art_step)
			if capture:await shot("退亦有方%d"%(a.art_step+1),a.pos+Vector2(.21,0),6.63)
		if a.shield>0.:break
	expect(seen==[0,1,2] and a.shield==24.,"art grants on third strike")
	act(13)

func lens(center,distance,y=.72):
	g.rig.cam.position=Vector3(center.x,g.land.floor_at(center)+y,center.y)+g.rig.FROM*distance
	g.rig.attr.dof_blur_far_distance=distance+1.9
	g.rig.attr.dof_blur_near_distance=distance-1.56

func shot(label,center=null,distance=6.2,y=.72):
	if shots.has(label):return
	shots[label]=1
	lens(a.pos if center==null else center,distance,y)
	# Finish queuing geometry and sample the completed Forward+ viewport.
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image=root.get_texture().get_image()
	if image.save_png(folder.path_join(label+".png"))!=OK:
		failures+=1
		push_error("Save "+label)
	var w=[]
	for entry in a.waves.active:w.append([entry.ordinal,snappedf(entry.age,.0001),entry.p,entry.hit_body])
	var line=[label,sequence,a.hero.animation,a.hero.frame,a.hero.flip_h,a.hero.grip,a.hero.tip,a.pos,a.charge,snappedf(a.elapsed,.0001),a.foe_move,a.waves.landed,w,a.shield,snappedf(a.shield_time,.001),a.charge_limit,a.waves.emitted]
	if a.enemy:line.append_array([a.enemy.animation,a.enemy.frame])
	notes.append(str(line))
	print("SHOT ",line)

func map(id,p):
	release()
	g.mount(id,p)
	a=g.cast
	g.ink.hide()
	g.ink.progress.quest="q3_duel"
	act(36)
	await RenderingServer.frame_post_draw

func run():
	folder=OS.get_environment("HDSHOTS")
	args=OS.get_cmdline_user_args()
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.savefile=OS.get_environment("HDWORK").path_join("shots.json")
	Input.use_accumulated_input=false
	for j in 32:await RenderingServer.frame_post_draw
	g.playing=true
	g.ink.explore()
	g.ink.title_age=20.
	g.ink.hide()
	g.rig.set_process(false)
	g.set_process(false)
	a=g.cast
	if args.has("test"):
		await map("town",Vector2(0,.4))
		await shot("idle")
		event(KEY_D,true)
		act(47)
		await shot("walk")
		release()
		act(3)
		await shot("stop")
		await map("ridge",Vector2(-2,1.88))
		await shot("wide",Vector2.ZERO,16.)
		await art()
		event(KEY_R,true)
		for j in 3:
			while a.charge<j+1 and a.elapsed<1.6:act()
			await shot("hold"+str(j+1),a.pos+Vector2(.34,0),5.3)
		release()
		act(13)
		await shot("first",a.pos+Vector2(.65,0),6.8)
		act(33)
		tap(KEY_E)
		act(15)
		await shot("block")
		act(45)
		event(KEY_A,true)
		tap(KEY_SHIFT)
		act(16)
		await shot("evade")
		release()
		a.start_duel()
		act(80)
		await shot("duel",(a.pos+a.enemy_pos)*.5,6.4)
	if args.has("sword"):
		await map("ridge",Vector2(-4.78,1.88))
		await shot("授盾之前",a.pos,6.63)
		await art(true)
		await shot("武学授盾",a.pos,6.63)
		event(KEY_R,true)
		for j in range(175):
			act()
			if j==22:await shot("起势",a.pos+Vector2(.28,0),5.89)
			if a.charge>0 and a.charge_flash>.99:await shot("内收%d"%a.charge,a.pos+Vector2(.28,0),5.89)
			if j==168:await shot("引满",a.pos+Vector2(.28,0),5.89)
		release()
		expect(a.charge_echo==3,"release all three")
		for j in range(115):
			act()
			if j in [0,13,20,29]:await shot("出剑%d"%j,a.pos+Vector2(.78,0),7.11)
			if j==45:await shot("掠过",a.pos+Vector2(2.74,0),8.31,1.02)
			if j==54:await shot("离手",a.pos+Vector2(3.28,0),7.86,1.09)
			if j==60:await shot("飞行",a.pos+Vector2(3.51,0),7.83,1.09)
			if j==66:await shot("行墨",a.pos+Vector2(3.95,0),7.91,1.09)
			if j==75:await shot("飞远",a.pos+Vector2(6.64,0),7.35,1.04)
			if a.fx.flower_time<.01:await shot("木桩",a.world.npcs.dummy-Vector2(.27,0),7.23)
		act(73)
		a.warp(Vector2(-6.16,2.72))
		for k in 4:
			event(KEY_D,true)
			tap("L")
			act(2)
			release()
			await shot("预备%d"%(k+1),a.pos+Vector2(.36,0),6.33)
			for j in 68:
				act()
				if a.cut_frame:await shot("连斩%d"%(k+1),a.pos+Vector2(.37,0),6.48)
				if j==55:await shot("收招%d"%(k+1),a.pos+Vector2(.37,0),6.48)
				if a.struck and a.elapsed-a.HIT[k]>.044:await shot("剑光%d"%(k+1),a.pos+Vector2(.37,0),6.48)
		expect(a.shield>0. and a.chain==3,"fourth sword ward")
		await shot("第四剑授盾",a.pos,6.63)
		event("L",true)
		act(158)
		expect(a.charge==3,"immediate hold after fourth")
		await shot("第四剑引满",a.pos,6.3)
		release()
		act(47)
		expect(a.waves.emitted==3,"three waves after fourth")
		await shot("第四剑三刃",a.pos+Vector2(2.17,0.),9.55,1.03)
		act(121)
		a.warp(Vector2(-4.78,1.88))
		event(KEY_R,true)
		act(438)
		expect(a.charge==1 and a.charge_limit==1,"long hold cap")
		await shot("无盾久按",a.pos,6.43)
		release()
		act(15)
		await shot("无盾一斩",a.pos+Vector2(.5,0),7.11)
		act(16)
		await shot("无盾收招",a.pos+Vector2(.5,0),7.11)
		act(23)
		await shot("无盾一刃",a.pos+Vector2(3.,0.),10.92,1.03)
		expect(a.waves.emitted==1,"one launch unshielded")
		act(121)
		for n in [1,2]:
			a.warp(Vector2(-4.78,1.88))
			await art()
			event("L",true)
			act(53 if n==1 else 103)
			release()
			act(33)
			expect(a.waves.emitted==n,"early release "+str(n))
			await shot("提早收势%d"%n,a.pos+Vector2(.66,0.),7.14)
			act(20)
			await shot("提前松开%d"%n,a.pos+Vector2(3.,0.),10.92,1.03)
			act(104)
	if args.has("walk"):await step_study()
	if args.has("duel"):await sword_study()
	if args.has("angles"):await views()
	if args.has("range"):await range_study()
	release()
	print("END ",shots.size()," shots ",failures," failures")
	var file=FileAccess.open(folder.path_join("frames.log"),FileAccess.WRITE)
	file.store_string("\n".join(notes))
	file.close()
	g.playing=false
	g.leave(failures)

func expect(ok,what):
	if not ok:
		failures+=1
		push_error(what)

func step_study():
	await map("town",Vector2(0,.4))
	await shot("街口")
	event(KEY_D,true)
	for j in 127:
		act()
		if a.hero.clip==&"walk" and j>18:await shot("小步%d"%(a.hero.frame+1))
	release()
	for j in 32:
		act()
		if a.hero.clip==&"close":await shot("收步%d"%(a.hero.frame+1))
	await shot("站定")
	for index in 2:
		a.warp(Vector2(0,.4) if index==0 else Vector2(0,2.55))
		event([KEY_S,KEY_W][index],true)
		for j in 122:
			act()
			if a.hero.clip==&"walk" and j>19:await shot(("正步" if index==0 else "背步")+str(a.hero.frame+1))
		release()
		act(40)
	a.warp(Vector2(0,.4))
	event(KEY_SHIFT,true)
	event(KEY_D,true)
	for j in 120:
		act()
		if a.hero.clip==&"run":await shot("疾跑%d"%(a.hero.frame+1))
	event(KEY_D,false)
	event(KEY_A,true)
	for j in 101:
		act()
		if a.hero.clip==&"reverse":await shot("折返%d"%(a.hero.frame+1))
	release()
	for j in 69:
		act()
		if a.hero.clip==&"brake":await shot("急停%d"%(a.hero.frame+1))
	await map("ridge",Vector2(-4.04,1.63))
	for index in 4:
		a.warp(Vector2(-6.34 if index==1 else -4.62,1.63))
		event([KEY_S,KEY_D,KEY_W,KEY_A][index],true)
		tap(KEY_SHIFT)
		for j in 35:
			act()
			if a.state=="dash" and j%8==4:await shot(["前闪","右闪","后闪","左闪"][index]+str(a.hero.frame+1),null,6.57,.8)
		release()
		if index==1:
			tap("L")
			for j in 47:
				act()
				if a.hero.clip==&"thrust":await shot("贯日%d"%(a.hero.frame+1),a.pos+Vector2(.49,0),6.82)
		act(59)
	a.warp(Vector2(-4.92,1.7))
	event(KEY_D,true)
	act(13)
	release()
	act(25)
	tap(KEY_E)
	for j in 39:
		act()
		if a.hero.clip==&"parry":await shot("架剑%d"%(a.hero.frame+1))
	event("R",true)
	act(53)
	await shot("格挡")
	release()

func tell(kind,margin):
	for i in 1050:
		if a.foe_move=="tell" and a.foe_kind==kind and a._windup()-a.foe_time<=margin:return
		act()
	expect(false,"tell not reached "+str(kind))

func center():
	return (a.pos+a.enemy_pos)*.5

func sword_study():
	await map("ridge",Vector2(-2.12,1.88))
	a.start_duel()
	await art()
	event("L",true)
	for j in 200:
		act()
		if a.shield==11.:await shot("护体接剑",center(),7.86,.88)
		if a.charge==3:break
	event("L",false)
	expect(a.charge_echo==3 and a.shield==11. and a.hp==100.,"duel ward catches first blow")
	for j in 84:
		act()
		if a.waves.emitted==3:await shot("三刃出鞘",center(),8.81,.96)
		if a.waves.landed>=2:await shot("对阵",center(),9.22,.91)
		if a.waves.landed>0:
			await shot("命中%d"%a.waves.landed,a.enemy_pos-Vector2(.59,0),6.87,.95)
			if a.waves.landed==3:
				await shot("墨花全景",center(),9.46,.94)
				break
	expect(a.waves.landed==3,"missing wave contact")
	act(12)
	await shot("墨花",a.enemy_pos-Vector2(.37,0),7.19)
	act(6)
	await shot("花开",a.enemy_pos-Vector2(.31,0),7.25,.98)
	act(5)
	await shot("花落",a.enemy_pos+Vector2(.08,0),7.53,.98)
	# A fresh bout lets the first white and red attacks reach the guard.
	await map("ridge",Vector2(-2.12,1.88))
	a.start_duel()
	event(KEY_A,true)
	event("L",true)
	act(155)
	event(KEY_A,false)
	act()
	event("L",false)
	await tell(0,.12)
	tap("R")
	for j in 55:
		act()
		if a.parries==1:
			await shot("卸势交锋",center(),6.84)
			if a.hero.clip==&"bind":await shot("卸剑%d"%(a.hero.frame+1),center(),7.95)
	expect(a.parries==1,"first parry")
	await tell(1,.113)
	await shot("沈霜起势",center(),7.88)
	tap(KEY_E)
	for j in 61:
		act()
		if a.parries==2:
			await shot("卸势金光",center(),7.88)
			if a.glyph_age>.26:await shot("卸势余烬",center(),7.88)
	expect(a.parries==2,"second parry")
	await tell(3,.051)
	for j in 202:
		if not a.waves.active.is_empty() and a.waves.active[0].p.distance_to(a.pos)<3.15:break
		act()
	tap(KEY_1)
	for j in 140:
		act()
		if a.hero.clip==&"taiji":await shot("太极%d"%(a.hero.frame+1),a.pos+Vector2(.66,0),8.13)
		if a.waves.sent_back==1:await shot("回锋",center(),9.31)
		if a.enemy.clip==&"kneel":await shot("气竭%d"%(a.enemy.frame+1),a.enemy_pos,6.06)
	expect(a.waves.sent_back==1 and a.foe_move=="broken","reflection")
	event(KEY_D,true)
	for j in 173:
		if a.pos.distance_to(a.enemy_pos)<1.89:break
		act()
	event(KEY_D,false)
	act(40)
	await shot("气竭",center(),6.94)
	tap(KEY_F)
	for j in 124:
		act()
		if a.hero.clip==&"execute":await shot("处决%d"%(a.hero.frame+1),center(),8.24)
	expect(a.execute_count==1,"execution")
	await tell(2,.112)
	for j in 154:
		act()
		if a.hero.clip==&"hurt":await shot("受击%d"%(a.hero.frame+1),center(),7.73)

func views():
	await map("ridge",Vector2(-3.,.7))
	for f in 4:
		release()
		var d=[Vector2.DOWN,Vector2.RIGHT,Vector2.UP,Vector2.LEFT][f]
		var label=["正","右","背","左"][f]
		var origin=[Vector2(-3.,-3.),Vector2(-3.,1.),Vector2(-3.,3.1),Vector2(2.8,1.)][f]
		a.warp(origin)
		await art()
		event([KEY_S,KEY_D,KEY_W,KEY_A][f],true)
		event(KEY_R,true)
		act(150)
		await shot(label+"蓄力",a.pos+Vector2(.18*d.x,0.),6.52)
		event(KEY_R,false)
		act(6)
		release()
		for j in 41:
			act()
			if a.hero.clip==&"release" and a.hero.frame>0:
				expect(a.hero.look==f,label+" release direction")
				await shot(label+"换剑"+str(a.hero.frame),a.pos+Vector2(.23*d.x,0.),6.5,.78)
		expect(a.waves.emitted==3 and shots.has(label+"换剑3"),label+" three cuts")
		await shot(label+"飞行",a.pos+2.75*d,8.61,.98)
		act(14)
		await shot(label+"远锋",a.pos+4.58*d,8.67,.99)
		act(96)
		a.warp(origin)
		for k in 4:
			event([KEY_S,KEY_D,KEY_W,KEY_A][f],true)
			tap("L")
			act(9)
			release()
			act(8 if k!=3 else 17)
			await shot(label+"轻击"+str(k+1),a.pos+.41*d,6.54,.77)
			act(38)

func range_study():
	await map("ridge",Vector2(-2.12,1.88))
	a.start_duel()
	event(KEY_A,true)
	tap(KEY_SHIFT)
	act(96)
	await art()
	event(KEY_R,true)
	act(134)
	event(KEY_A,false)
	act(20)
	await shot("远距蓄力",center(),12.2,1.12)
	event(KEY_R,false)
	for j in 158:
		act()
		if j==45:await shot("远距离剑",center(),11.98,1.11)
		if j==59:await shot("远距三剑",center(),12.45,1.11)
		if a.waves.landed>0:
			await shot("远距命中%d"%a.waves.landed,a.enemy_pos-Vector2(.51,0),7.9,.95)
			if a.waves.landed==3:
				act(14)
				await shot("远距墨花",a.enemy_pos-Vector2(.32,0),7.65,1.)
				act(6)
				await shot("远距花开",a.enemy_pos+Vector2(.18,0),6.87,.94)
				break
	print("RANGE hp=",a.hp," wave=",a.waves.emitted," hits=",a.waves.landed," pos=",a.pos," vs=",a.enemy_pos)
	expect(a.waves.emitted==3 and a.waves.landed==3,"range contacts")
