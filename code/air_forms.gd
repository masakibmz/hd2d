extends RefCounted
## Only break, dodge, guard, rush and array may displace the real sword.
## The lead spirit's flight still times the input buffer after a release.
const CUT=["pierce","quarry","petal"]
const CONTACT=[.237,.332,.216]
const CATCH=[.474,.487,.458]
const END=[.668,.68,.653]
const UP=Vector3(0.,.82903757,-.55919290)
const VIEW=Vector3(0.,.55919290,.82903757)
const X=Vector3.RIGHT
const Y=Vector3.UP
var mode=""
var lead_wave
var shielded_draw=false
var caught=false
var school=0
var pending_style=-1
var origin=Vector2.ZERO
var mark=Vector2.ZERO
var axis=Vector2.RIGHT
var height=0.
var drive=0.
var strikes=0
var checked=0
var recall=0.
var restore=false
var start_at=Vector3.ZERO
var start_axis=X
var start_size=1.
var center=Vector3.ZERO
var leading=X
var size=1.
var active=false

const RAIN=[.463,.562,.665]
var escorts=[]
var pupils=[]
var pursuit=[]
var return_lock=0.
var chord=0
var falling=0.
var transition=0.
var lead_out=false
var queued_space=false
var release_early=false


func reset():
	mode=""
	lead_wave=null
	falling=0.
	transition=0.
	lead_out=false
	queued_space=false
	caught=false
	recall=0.
	active=false
	restore=false
	escorts.clear()
	pupils.clear()
	pursuit.clear()
	return_lock=0.

func scabbard(a):
	var side=1. if a.hero.look!=3 else -1.
	return a._eye(a.pos,.43+a.arc_height)-X*side*.22-VIEW*.11

func snapshot():
	start_at=center
	start_axis=leading
	start_size=size

func cancel(a,land=true):
	if active:
		snapshot()
		recall=.21
		transition=0.
	mode=""
	restore=false
	if land:
		falling=a.arc_height
		a._land()

func relax(a):
	cancel(a,false)
	restore=true

func update(a,dt):
	return_lock=maxf(0.,return_lock-dt)
	if queued_space and mode=="" and not lead_wave and return_lock<=0. and a.state=="idle":
		queued_space=false
		a.toggle_ride()
	if mode=="" and recall>0. and falling>0. and not a.riding():
		a.arc_height=falling*smoothstep(0.,.21,recall)
		if recall<=dt:a.arc_height=0.
	if pending_style>=0 and mode=="" and recall<=0. and not lead_wave:
		var style=pending_style
		pending_style=-1
		a.equip(style)
	if mode in ["rush","array"] and a.state!="flight":mode=""
	if mode=="slip" and a.state!="dash":mode=""
	if mode=="mantle" and a.state!="art":mode=""
	if mode=="ward" and a.state!="guard":
		relax(a)
	if mode=="edict" and a.state!="wave":
		mode=""
		a.follow_through=-1.
	if mode=="summon" and a.state not in ["prime","charge"]:
		relax(a)

func gate(a):
	if mode=="slip":return a.elapsed<.286
	if mode=="ward":return a.elapsed<.116 or a.catch_time<.133
	if lead_wave!=null or return_lock>.065:return true
	return false

func take(a,key):
	if not a.ride_requested or not a.swords:return false
	if key not in ["attack","guard","parry","dash","flight","ultimate","art"]:return false
	if a.flight.heart>0.:return false
	if not active:
		center=scabbard(a)
		leading=UP.rotated(VIEW,-1.12 if a.hero.look!=3 else 1.12)
		size=1.12
	if mode!="" or recall>0. or a.ride_height<1.:
		snapshot()
		transition=.109
	axis=a.ride_dir
	height=a.arc_height
	origin=a.pos
	caught=false
	lead_out=false
	falling=0.
	school=a.fx.style
	a.follow_window=0.
	a.follow_through=-1.
	a.art_step=-1
	a.holding=false
	a.hold=0.
	a.calm=0.
	a.sprint_time=0.
	a.charge=0
	a.charge_flash=0.
	a.busy=true
	a.elapsed=0.
	a.ride_height=1.
	recall=0.
	restore=false
	if key!="attack":a.intent.primary=0
	if key not in ["flight","ultimate"]:a.intent.flight=false
	match key:
		"art":
			# Use the same three contacts, ward grant and cancels as on foot.
			mode="mantle"
			escorts.clear()
			for i in 3:
				if escorts.size()>=a.swords.count:break
				if not a.swords.blades[i].flight:escorts.append(i)
			a._start_art()
		"attack":
			a._aim(5.7,true)
			a.state="prime"
			a.notes=0
			shielded_draw=a.shield>0.
			var available=mini(a.swords.count,a.swords.docked())
			a._draw_limit=mini(3 if shielded_draw else 1,available)
			a.swords.prepare(a._draw_limit)
			mode="summon"
			if not a.intent.primary:release(a)
		"guard","parry":
			mode="ward"
			a._block(true)
			a.arc_height=height
		"dash":
			mode="slip"
			a._dash()
		"flight","ultimate":
			mode="rush" if key=="flight" else "array"
			a.ride_requested=false
			a.ride_height=0.
			a.flight.request(a,key)
			pupils.clear()
			for n in 3:
				if pupils.size()>=a.swords.count:break
				var i=(school+n)%3
				if not a.swords.blades[i].flight:pupils.append(i)
			chord=0
			if mode=="rush":pursuit=pupils.duplicate()

	return true

# A single six-point opening is shared between the arriving blades.
# Keep the final accent, camera and invulnerability on the old 665 ms beat.
func rain(a):
	var f=a.flight
	var count=maxi(1,pupils.size())
	while chord<count and a.elapsed+.000001>=RAIN[3-count+chord]:
		var i=chord
		chord+=1
		a.fx.sword_accent(a._point(f.aim),f.axis,i)
		f._damage(a,f.aim,3.8,6./count,11./count,i)
		if a.ending():return

func release(a):
	if a.charge_limit==0 and a.elapsed>=a.Intent.TAP:
		mode=""
		a.state="idle"
		a.busy=false
		a.elapsed=0.
		a.intent.primary=0
		return
	if a.charge>0:
		mode="edict"
		var altitude=a.arc_height
		a._discharge()
		a.arc_height=altitude
		return
	transition=0.
	mode="cut"
	origin=a.pos
	height=a.arc_height
	snapshot()
	a._land()
	a.arc_height=height
	a.state="break"
	release_early=a.elapsed>.19
	a.elapsed=minf(a.elapsed,.11)
	a.busy=true
	a.intent.primary=0
	a._aim(5.7,true)
	axis=a.facing
	a.speed=Vector2.ZERO
	a.momentum=Vector2.ZERO
	var target=a.enemy_pos if a.duel else a.world.npcs.get("dummy",origin+axis*4.8)
	var reach=clampf((target-origin).dot(axis),1.1,5.7)
	if axis.dot(a._toward(origin,target))<.62:reach=4.8
	mark=origin+axis*reach
	drive=minf(reach-.93,[2.86,2.28,2.65][school])
	a.chain=-1
	checked=0
	strikes=0
	a.sound.emit("swing%d"%school,a._eye(origin),-6.)

func _point(t):
	var hit=CONTACT[school]
	var u=smoothstep(.119,hit,t)
	var v=smoothstep(hit,CATCH[school],t)
	var p=origin.lerp(mark,u)
	if school==2:p+=axis.orthogonal()*sin(PI*u)*.85
	if v>0.:
		var finish=origin+axis*drive
		var side=axis.orthogonal()*(.31 if school==2 else .85)
		if school==2 and t<.371:
			var sweep=(t-hit)/(.371-hit)
			return mark+axis*.81*sin(PI*sweep)+side*sin(TAU*sweep)
		if school==2:v=smoothstep(.371,CATCH[school],t)
		p=mark.bezier_interpolate(mark+axis*.85+side,finish+side,finish,v)
	return p

func tick_cut(a,dt):
	var t=a.elapsed
	var catch_at=CATCH[school]
	var u=smoothstep(.143,catch_at,t)
	var previous=smoothstep(.143,catch_at,t-dt)
	a._travel(axis*drive*(u-previous))
	a.arc_height=height*(1.-smoothstep(.248,catch_at,t))+[.56,.72,.45][school]*sin(PI*u)
	for j in (2 if school==2 else 1):
		var stamp=CONTACT[school] if j==0 else .371
		if checked>j or t+.000001<stamp:continue
		checked+=1
		if school==1:
			a._impulse(a._point(mark),axis,"landing",1.28)
			a.fx.quarry(a._point(mark),axis,.8)
		a.fx.sword_accent(a._point(mark),axis,school)
		if not a.duel and not a.world.npcs.has("dummy"):continue
		var damage=[4.2,4.55,2.15][school]
		var chip=[4.,6.,1.95][school]
		if a.flight._damage(a,_point(stamp),.96,damage,chip,school):
			strikes+=1
			if a.ending():return
			if strikes==1 and a.can_use_flight():a.flight.gain(a)
	if t>=catch_at and not caught:
		caught=true
		lead_out=a.intent.pending=="attack"
		a.chain=0
		a.combo_age=0.
		a.armed=true
		a._foot(true)
		a.sound.emit("sheathe",a._eye(a.pos),-12.)
	if t>=catch_at+(.105 if lead_out else .04) and (a.intent.pending!="" or t>=END[school]):
		mode=""
		a.state="idle"
		a.elapsed=0.
		a.busy=false
		a.arc_height=0.
		a._consume()

func pose(a,h):
	var t=a.elapsed
	var face=a._dir_index(a.facing)
	if restore and recall>0. and mode=="" and a.riding():
		h.exposure("unfold",.21-recall,face)
		return true
	match mode:
		"cut":
			if lead_out and caught:h.exposure("receive",t-CATCH[school],face)
			elif release_early and t<.179:h.exposure("recut",t-.11,face)
			else:h.exposure(CUT[school],t,face)
		"mantle":h.mounted_gesture(a,"mantle%d"%a.art_step,t)
		"summon":
			if a.charge_limit==0:return false
			if a.charge==0:h.mounted_gesture(a,"summon",t)
			elif a.charge<a.charge_limit:
				h.mounted_gesture(a,"open_pair" if a.charge==1 else "open_three",t-a.EDGES[a.charge-1])
			else:
				var held=fposmod(t-a.EDGES[a.charge_limit-1],.864)
				h.mounted_gesture(a,"hold%d"%a.charge_limit,held)
		"edict":h.mounted_gesture(a,"send%d"%a.charge_echo,t)
		"ward":
			if a.catch_time<.2:h.exposure("riposte",a.catch_time,face)
			else:h.exposure("ward",t if t<.255 else .215+fposmod(t,.11),face)
		"slip","rush","array":h.exposure(mode,t,face)
		_:return false
	return true

func controls(a):
	return a.riding() or mode!="" or recall>0. or a.flight.hover

func visible(a):
	return controls(a) and a.swords!=null

func _bend(to:Vector3,dir:Vector3,k:float,length0:float):
	center=center.lerp(to,k)
	size=lerpf(size,length0,k)
	var angle=atan2(-leading.x,leading.dot(UP))
	leading=UP.rotated(VIEW,lerp_angle(angle,atan2(-dir.x,dir.dot(UP)),k))

func place(a,seat,dir,length0):
	var t=a.elapsed
	var h=a.hero
	var front=a.fx.ride_axis(a.facing)
	var body=a._point(a.pos)+Y*a.arc_height
	center=seat
	leading=dir
	size=length0
	active=true
	if mode in ["summon","edict","mantle"]:return
	if recall>0.:
		var u=smoothstep(0.,.21,recall)
		if not restore:
			center=scabbard(a)
			leading=UP.rotated(VIEW,-1.12 if a.hero.look!=3 else 1.12)
			size=1.12
		_bend(start_at,start_axis,u,start_size)
		center+=X*.41*sin(u*PI)
		return
	match mode:
		"cut":
			var hit=CONTACT[school]
			var u=smoothstep(.119,hit,t)
			var v=smoothstep(hit,CATCH[school],t)
			center=start_at
			leading=start_axis
			size=start_size
			var p=_point(t)
			var at=a._eye(p,.86)
			var pitch=0.
			if school==0:
				at+=UP*(.22*sin(PI*u)+.79*sin(PI*v))
				pitch=.18*sin(PI*u)
			elif school==1:
				at+=UP*(1.43*sin(PI*u)-.41*u+.88*sin(PI*v))
				pitch=1.65*sin(PI*u)-1.16*u
			else:
				at+=UP*(-.49*sin(TAU*u)+.63*sin(TAU*v))
				pitch=-.86*cos(TAU*u)+.5
			_bend(at,front.rotated(VIEW,pitch),smoothstep(.11,.198,t),length0*.82)
			var palm=h.steel_point(false)
			var tip=h.steel_point(true)
			var grip_dir=(tip-palm).normalized()
			var grip_size=palm.distance_to(tip)*1.43
			# Unwrap once around the attack axis. Choosing a new shortest
			# path per sample used to reverse the spin just before contact.
			var blend=smoothstep(.46,1.,v)
			var take_angle=front.signed_angle_to(grip_dir,VIEW)
			_bend(palm+grip_dir*grip_size*.31,grip_dir,blend,grip_size)
			if t>=hit:
				var initial=[0.,-1.16,-.36][school]
				var arc=TAU if take_angle<initial else -TAU
				var progress=clampf((t-hit)/(CATCH[school]-hit),0.,1.)
				var spin=lerpf(initial,arc+take_angle,lerpf(progress,v,.57))
				leading=front.rotated(VIEW,spin)
		"slip":
			var u=smoothstep(0.,.286,t)
			center+=VIEW.cross(front)*sin(PI*u)*.92-UP*sin(PI*u)*.74-front*.57*sin(TAU*u)
			leading=dir.rotated(VIEW,TAU*u)
		"ward":
			var rip=sin(PI*clampf(a.catch_time/.2,0.,1.))
			var aim=UP.rotated(VIEW,-.26*signf(a.facing.x)-rip*1.26)
			var at=body+UP*.8+front*(.77+rip*.72)+VIEW*.42
			if absf(a.facing.y)>.77:at=body+UP*.81+X*.32+front*.18+VIEW*(.44 if a.facing.y>0 else -.14)
			_bend(at,aim,smoothstep(0.,.13,t),1.62)
		"rush":
			var u=smoothstep(.015,.36,t)
			center-=front*sin(TAU*u)*.67+UP*sin(PI*u)*.43
			leading=dir.rotated(VIEW,.61*sin(TAU*u))
		"array":
			var u=smoothstep(.12,.872,t)
			var crest=sin(PI*u)
			var crossdir=VIEW.cross(front)
			center+=crossdir*1.12*sin(TAU*u)+UP*crest*1.51
			leading=dir.rotated(VIEW,TAU*u)
			size*=1.-.41*crest
	if mode in ["","rush"] and a.flight.sky_pass and pursuit.is_empty():
		var time=a.flight.pass_age
		var u=smoothstep(.18,.345,time)*(1.-smoothstep(.662,.902,time))
		var target=a._eye(a.flight.pass_target,.82)
		_bend(target,front,u,1.41)
		center+=VIEW.cross(front)*.42*sin(PI*u)
		leading=leading.rotated(VIEW,TAU*clampf((time-.18)/.722,0.,1.))
	if transition>0.:_bend(start_at,start_axis,smoothstep(0.,.109,transition),start_size)

func trace(a,dt):
	transition=maxf(0.,transition-dt)
	recall=maxf(0.,recall-dt)
	var b=a.swords.trail
	if active and (mode in ["cut","rush","array","slip"] or recall>0.):
		if dt>0.:a.swords._trace(b,center+leading*size*.31,.118)
		a.swords._wake(a,b,0.,.86,0)
	else:
		b.strip.hide()
		b.path.clear()
		b.ages.clear()
