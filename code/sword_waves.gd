extends RefCounted
# Simulation offsets from the release cut. The last accent hangs back.
const BEATS=[0.,.064,.143]
const SPEED=[14.8,14.05,13.45]
# Distance from the moving collision sample to each honed edge at chest
# level. Advancing only the mesh keeps reach, sweep tests and hit timing.
const EDGE_LEAD=[.642,.347,.731]
## A swept segment is tested once per target, even after a slow frame.
## The parried wave keeps its exact launch line, speed and remaining travel.
class Wave:
	var fired=false
	var first_dt=-1.
	var p:Vector2
	var axis:Vector2
	var origin:Vector2
	var age=0.
	var rate:float
	var hostile:bool
	var deflected=false
	var hit_dummy=false
	var hit_body=false
	var ordinal:int
	var span:float
	var trail=0.
	var size=1.

var active:Array[Wave]=[]
var reserve:Array[Wave]=[]
func _init():
	for i in 12:reserve.append(Wave.new())

var emitted=0
var sent_back=0
var landed=0

func reset():
	reserve.append_array(active)
	active.clear()
	emitted=0
	sent_back=0
	landed=0

func awaiting_cut()->bool:
	for w in active:
		if not w.fired and not w.hostile:return true
	return false

func cast(point:Vector2,heading:Vector2,count:int,foe=false,overrun=-1.):
	for j in count:
		var w:Wave=reserve.pop_back() if not reserve.is_empty() else active.pop_front()
		w.fired=false
		w.first_dt=overrun
		w.deflected=false
		w.hit_dummy=false
		w.hit_body=false
		w.trail=0.
		w.axis=heading.normalized()
		w.p=point+w.axis*(.26 if foe else .51)
		w.origin=w.p
		w.age=-BEATS[j]
		w.rate=7.16 if foe else SPEED[j]
		w.hostile=foe
		w.ordinal=j
		w.span=15.1 if foe else 11.92
		w.size=1.19 if foe else .94+.069*j
		active.append(w)

func _touch(a:Vector2,b:Vector2,c:Vector2,r:float)->bool:
	return Geometry2D.get_closest_point_to_segment(c,a,b).distance_squared_to(c)<=r*r

func _advance(owner,w:Wave,dt:float)->bool:
	# An interruption drops only the cuts the hand has yet to make.
	# Never erase an already flying blade, even on a hit in this tick.
	if not w.fired and not w.hostile and owner.state!="wave":return false
	if w.first_dt>=0.:
		dt=minf(dt,w.first_dt)
		w.first_dt=-1.
	w.age+=dt
	if w.age<-.000001:return true
	w.age=maxf(0.,w.age)
	if not w.fired:
		w.fired=true
		if not w.hostile:
			emitted+=1
			owner._launch_wave(w)
	var distance=w.rate*minf(w.age,dt)
	var next=w.p+w.axis*distance
	if w.hostile:
		if owner.vortex>0. and _touch(w.p,next,owner.pos,1.76):
			w.hostile=false
			w.deflected=true
			w.axis= -w.axis
			w.span=15.1
			w.hit_body=false
			w.size=1.27
			sent_back+=1
			owner._reflect(w.p,w.axis)
			next=w.p+w.axis*distance
		elif not w.hit_body:
			var touched=_touch(w.p,next,owner.pos,.51)
			var graze=owner.can_slip() and _touch(w.p,next,owner.dash_origin,.62)
			if touched or graze:
				w.hit_body=true
				owner._incoming(3,w.axis,touched,graze)
				if touched and owner.state!="dash":return false
	else:
		if owner.duel and not w.hit_body and _touch(w.p,next,owner.enemy_pos,.83):
			w.hit_body=true
			landed+=1
			owner._wave_contact(w.axis,w.deflected,w.ordinal)
		if not w.hit_dummy and owner.world.npcs.has("dummy"):
			var post=owner.world.npcs.dummy
			if _touch(w.p,next,post,.57):
				w.hit_dummy=true
				owner._splinter(w.axis,2)
				if w.ordinal==2:owner.fx.blossom(owner._eye(post),w.axis)
	w.p=next
	w.span-=distance
	if w.span<=0.:return false
	if owner.world.map!="ridge" and not owner.world.permitted(w.p,.05,false):return false
	if owner.world.map=="ridge" and not owner.world.bounds.grow(.16).has_point(w.p):return false
	return true

func tick(owner,dt:float):
	var pool=owner.fx.sheets
	var slots=0
	var i=0
	while i<active.size():
		if owner.duel and owner.ending():
			reserve.append_array(active)
			active.clear()
			slots=0
			break
		var w=active[i]
		if dt>0. and not _advance(owner,w,dt):
			reserve.append(active.pop_at(i))
			continue
		i+=1
		if not w.fired:continue
		var foot=owner._point(w.p,.055)
		var strength=clampf(w.span/1.39,0.,1.)*(.52+.48*smoothstep(0.,.056,w.age))
		if pool and not w.hostile:
			var lead=EDGE_LEAD[2 if w.deflected else w.ordinal]
			foot+=Vector3(w.axis.x,0.,w.axis.y)*lead
			pool.brush.wave(slots,foot,w,strength)
			slots+=1
			owner.fx.flourish(foot,w.axis,2 if w.deflected else w.ordinal,w.age,strength)
		else:
			var spot=foot+Vector3.UP*(.455+sin(w.age*4.3+w.ordinal*1.9)*.054)
			owner.fx.crescent(spot,w.axis,w.size,w.hostile,strength,w.ordinal)
		w.trail-=dt
		if w.trail<=0. and dt>0.:
			w.trail+=.092
			if w.hostile:
				owner.fx.burst(foot,"dust",2,-w.axis,.65)
				owner.fx.burst(foot+Vector3.UP*.47,"spark",2,-w.axis,.58)
			else:owner.fx.wake_ink(foot,w.axis,2 if w.deflected else w.ordinal)
			if owner.fx.sky and w.ordinal==0:
				owner.fx.sky.wind.pulse(w.p,w.axis,2.88,3.4,true)
	if pool:pool.brush.end_flight(slots)
