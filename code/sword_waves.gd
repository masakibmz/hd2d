extends RefCounted
# Simulation offsets from the release cut. The last accent hangs back.
const BEATS=[0.,.064,.143]
# The shoulder blades follow three complete arm movements. The ordinary
# first-chapter release retains its original short interrupt window.
const MOUNTAIN_BEATS=[0.,.167,.59]
const SPEED=[14.8,14.05,13.45]
const RUSH=[.77,.91,1.18]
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
	var style:int
	var span:float
	var trail=0.
	var size=1.
	var slot=-1
	var returning=false
	var turn=Vector2.ZERO
	var bend=Vector2.ZERO
	var back=0.
	var duration=0.
	var touched_back=false

var active:Array[Wave]=[]
var reserve:Array[Wave]=[]
func _init():
	for i in 12:reserve.append(Wave.new())

var emitted=0
var sent_back=0
var landed=0
var recalled=0
var back_hits=0

func reset():
	reserve.append_array(active)
	active.clear()
	emitted=0
	sent_back=0
	landed=0
	recalled=0
	back_hits=0

func awaiting_cut()->bool:
	for w in active:
		if not w.fired and not w.hostile:return true
	return false

func cast(point:Vector2,heading:Vector2,count:int,foe=false,overrun=-1.,beats=BEATS):
	for j in count:
		var w:Wave=reserve.pop_back() if not reserve.is_empty() else active.pop_front()
		w.fired=false
		w.slot=-1
		w.returning=false
		w.touched_back=false
		w.back=0.
		w.first_dt=overrun
		w.deflected=false
		w.hit_dummy=false
		w.hit_body=false
		w.trail=0.
		w.axis=heading.normalized()
		w.p=point+w.axis*(.26 if foe else .51)
		w.origin=w.p
		w.age=-beats[j]
		w.rate=7.16 if foe else SPEED[j]
		w.hostile=foe
		w.ordinal=j
		w.span=15.1 if foe else 11.92
		w.size=1.19 if foe else .94+.069*j
		active.append(w)

func _touch(a:Vector2,b:Vector2,c:Vector2,r:float)->bool:
	return Geometry2D.get_closest_point_to_segment(c,a,b).distance_squared_to(c)<=r*r

# Integrate the same accelerating stroke at every display rate. There is
# a short bite at the wrist, then a clean run. The last arc runs fastest.
func travel(w:Wave,t:float)->float:
	var push=maxf(0.,t-.053)
	return w.rate*(t+RUSH[w.ordinal]*push*push/(t+.038))

func _turn(owner,w:Wave):
	w.returning=true
	owner._blade_sound(w.style,"back",w.ordinal,owner._eye(w.p))
	w.turn=w.p
	var length=w.p.distance_to(owner.pos)
	w.bend=w.axis.orthogonal()*minf(.89,.126*length)*[.47,-1.,1.][w.ordinal]
	w.duration=clampf(.257+.032*length,.32,.64)+.024*w.ordinal

func _home(owner,w:Wave,dt:float,due:float)->bool:
	# Follow the moving hand, so a sidestep can pull the return through a
	# different line. Test the swept arc once, independent of the outbound hit.
	var remaining=minf(w.duration*(1.-w.back),due)
	w.back=minf(1.,w.back+dt*(1.-w.back)/maxf(.0001,remaining))
	var u=w.back
	var next=w.turn.lerp(owner.pos,u)+w.bend*sin(PI*u)
	if not w.touched_back and not owner.ending():
		var post=not owner.duel and owner.world.npcs.has("dummy")
		if post or owner.duel:
			var target=owner.world.npcs.dummy if post else owner.enemy_pos
			if _touch(w.p,next,target,.59 if post else .79):
				w.touched_back=true
				back_hits+=1
				owner._return_contact((next-w.p).normalized(),post,w)
	w.p=next
	if u<.99999:return true
	owner.swords.dock(w.slot)
	if owner.air.lead_wave==w:
		owner.air.lead_wave=null
		owner.air.return_lock=.16 if owner.riding() else 0.
	if owner.swords.docked()==3 and not awaiting_cut():
		owner.sound.emit("sheathe",owner._eye(owner.pos),-16.)
	recalled+=1
	return false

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
	if w.slot>=0:
		var due=owner.swords.due(owner,w.slot)
		if not w.returning and due<.25:_turn(owner,w)
		if w.returning:return _home(owner,w,dt,due)
	var distance=w.rate*minf(w.age,dt)
	if not w.hostile and not w.deflected:
		distance=travel(w,w.age)-travel(w,maxf(0.,w.age-dt))
	if w.slot>=0:distance=minf(distance,w.span)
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
			owner._wave_contact(w)
			if w.slot>=0:w.span=minf(w.span,.95+(owner.enemy_pos-w.p).dot(w.axis))
		if not w.hit_dummy and owner.world.npcs.has("dummy") and (w.slot<0 or not owner.duel):
			var post=owner.world.npcs.dummy
			if _touch(w.p,next,post,.57):
				w.hit_dummy=true
				if owner.can_use_flight():owner.flight.gain(owner)
				owner._splinter(w.axis,2,true,w)
				if w.slot>=0:w.span=minf(w.span,.95+(post-w.p).dot(w.axis))
				if w.ordinal==2:owner.fx.blossom(owner._eye(post),w.axis)
	w.p=next
	w.span-=distance
	if w.slot>=0:
		if w.span<=.0001 or not owner.world.permitted(w.p,.05,false):_turn(owner,w)
		return true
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
			if owner.swords:owner.swords.dock_all()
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
		# A slotted sword already draws a continuous strip at the live tip.
		if w.returning:
			w.trail-=dt
			if w.ordinal==0 and w.trail<=0. and dt>0. and owner.fx.sky:
				w.trail+=.097
				owner.fx.sky.wind.pulse(w.p,-w.axis,1.68,2.4,true)
			continue
		var foot=owner._point(w.p,.055)
		var strength=clampf(w.span/1.39,0.,1.)*(.52+.48*smoothstep(0.,.056,w.age))
		if w.slot>=0:
			foot+=Vector3(w.axis.x,0.,w.axis.y)*EDGE_LEAD[w.ordinal]
		elif pool:
			# The opponent keeps an independent blue-grey cut up to the
			# instant of reflection, when the player's pigment takes over.
			var lead=.193 if w.hostile else EDGE_LEAD[2 if w.deflected else w.ordinal]
			foot+=Vector3(w.axis.x,0.,w.axis.y)*lead
			pool.brush.wave(slots,foot,w,strength,owner.fx)
			slots+=1
		else:
			var spot=foot+Vector3.UP*(.455+sin(w.age*4.3+w.ordinal*1.9)*.054)
			owner.fx.crescent(spot,w.axis,w.size,w.hostile,strength,w.ordinal)
		w.trail-=dt
		if w.trail<=0. and dt>0.:
			w.trail+=.092
			if not w.hostile:owner.fx.wake_ink(foot,w.axis,2 if w.deflected else w.ordinal)
			if owner.fx.sky and w.ordinal==0:
				owner.fx.sky.wind.pulse(w.p,w.axis,2.88,3.4,true)
	if pool:pool.brush.end_flight(slots)
