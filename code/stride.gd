extends RefCounted
# Whole drawings follow travelled distance. Collision can slow the clock,
# but no leg is pinned or displaced between exposures.
const SPAN=.084
const TURN_ARC=.18
const MID=SPAN*.5
const JOG_SPEED=3.40
const SPRINT_SPEED=6.20
const SOAR_SPEED=7.50
const RIDE_SPEED=8.60
const DUEL_SPEED=5.30
const GUARD_SPEED=2.50
const CHARGE_SPEED=1.80
const RUN=1.63
const JOG=1.06
const TURN_TIME=.18
var face=0
var toward=0
var turn=SPAN
var turn_sign=1.
var angle=0.
var squeeze=Vector3.ONE
var tilt=0.
var beat=.59
var wait=1.
var span=0.
var momentum=0.
var bend=0.
var stopped=false
var traveling=false
var side_step=1.
var drift=Vector2.ZERO
var contact=false
var foot=0
var target=Vector2.ZERO
var previous=Vector2.ZERO
var blend=1.
var duration=.106

var phase=""
var phase_time=0.
var before=0
var brake_dust=false
var running=false
var stride_id=0

func clear(dir=0):
	phase=""
	phase_time=0.
	brake_dust=false
	running=false

	face=dir
	toward=dir
	turn=SPAN
	angle=0.
	squeeze=Vector3.ONE
	tilt=0.
	beat=.59
	wait=1.
	span=0.
	momentum=0.
	bend=0.
	traveling=false
	stopped=false
	contact=false
	foot=0
	target=Vector2.ZERO
	previous=Vector2.ZERO
	drift=Vector2.ZERO
	blend=1.

func phase_cell():
	if phase=="":return -1
	return mini(1 if phase=="close" else 4,floori(phase_time*(12. if phase=="close" else 5./TURN_TIME)))

func begin_phase(name):
	phase=name
	phase_time=0.
	before=face
	brake_dust=name in ["reverse","brake"]

func face_dash(direction:int):
	# No turn-through or residual compression on the take-off frame.
	var frozen=beat
	clear(direction)
	beat=frozen

func propel(dt:float,velocity:Vector2,goal:Vector2,exploring=false)->Vector2:
	brake_dust=false
	if not exploring:phase=""
	if phase!="":
		phase_time+=dt
		if phase_time>=(2./12. if phase=="close" else TURN_TIME):phase=""
		if goal!=Vector2.ZERO and phase in ["close","brake"]:phase=""

	if not target.is_equal_approx(goal) or (blend==1. and not velocity.is_equal_approx(target)):
		if exploring and traveling:
			if goal==Vector2.ZERO and velocity.length()>.24:
				begin_phase("brake" if velocity.length()>4. else "close")
			elif goal.dot(velocity)<-.68*velocity.length()*goal.length() and velocity.length()>4.:
				begin_phase("reverse")
		target=goal
		previous=velocity
		blend=0.
		duration=.05 if goal==Vector2.ZERO else .065 if velocity.dot(goal)<-.37 else .078
		if phase=="brake":duration=.09
		elif phase=="reverse":duration=.13
		elif exploring and goal.length()>4.:duration=.09
	blend=minf(1.,blend+dt/duration)
	var f=smoothstep(0.,1.,blend)
	return target if blend>=1. else previous.lerp(target,f)

func request(v:Vector2):
	if v.length_squared()<.00001:return
	var next=toward
	if absf(v.x)>absf(v.y)*1.088:
		next=1 if v.x>0. else 3
	elif absf(v.y)>absf(v.x)*1.088:
		next=0 if v.y>0. else 2
	elif toward%2==1:next=1 if v.x>0. else 3
	else:next=0 if v.y>0. else 2
	if next==toward:return
	toward=next
	# A quick change of mind unwraps the existing pivot. It cannot freeze
	# in a pinched pose even when opposite keys alternate on adjacent ticks.
	if face==toward:
		if turn<MID:
			turn=SPAN-turn
		return
	if turn>=MID:
		turn=maxf(0.,SPAN-turn)
		turn_sign=signf(angle) if absf(angle)>.03 else (1. if next==1 or face==3 or (face==2 and next==0) else -1.)

func pivot(dt:float):
	turn=minf(SPAN,turn+dt)
	if turn>=MID:face=toward
	# A single lobe keeps the same sign across the face swap, including
	# when a quick reversal retraces the unfinished part of the turn.
	var w=sin(PI*turn/SPAN) if turn<SPAN else 0.
	var pulse=w*w
	angle=turn_sign*TURN_ARC*pulse
	var c=cos(beat*TAU)*span
	squeeze=Vector3(1.+.0072*c-.034*pulse,1.-.0105*c,1.)

func advance(dt:float,delta:Vector2,length_per_foot:float,enabled=true,run=3.88):
	stopped=false
	contact=false
	if dt<=0.:return
	var dist=delta.length()
	var speed=dist/dt
	var moving=enabled and (speed>.076 or (traveling and dist>.00001))
	var dir=delta.normalized()
	if moving:
		running=speed>3.36
		if not traveling and wait>.08:
			beat=floor(beat)+.5
			foot=int(beat)%2
		var old=int(beat)
		beat+=dist/maxf(.01,length_per_foot)
		if int(beat)>old:
			foot=int(beat)%2
			contact=true
			stride_id+=1
		drift=dir
		wait=0.
		momentum=maxf(speed,momentum*exp(-dt*3.8))
	else:
		if traveling:
			stopped=enabled and momentum>run*.435
			span=0.
			momentum=0.
		wait+=dt
		if not enabled:phase=""
	traveling=moving
	# NPCs keep their authored lean and turn.
	var aim=smoothstep(.01,.866,clampf(speed/run,0.,1.)) if moving else 0.
	span=move_toward(span,aim,dt*(23. if moving else 30.))
	var goal=-dir.x*span*.032
	var rise=1.-exp(-dt*27.)
	bend=lerpf(bend,goal,rise)
	tilt=bend+clampf((goal-bend)*.549,-.016,.016)
	
func basis()->Basis:
	return Basis(Vector3.UP,angle)*Basis.from_scale(squeeze)

func column(n:int)->int:
	if contact:return foot*(n>>1)
	var count=n>>1
	var sample=fposmod(beat,1.)*count
	var cell=floori(sample)
	return (int(beat)&1)*count+clampi(cell,0,count-1)
