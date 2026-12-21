extends RefCounted
## Eulerian bending field, scale in metres. Each active root stores a displacement
## and a velocity. Empty cells cost no integration time. The modulo-addressed
## square follows the actor without baking contact positions into the scenery.
const N=48
const CELL=.178
const STEP=1./75.
var positions=PackedVector2Array()
var velocities=PackedVector2Array()
var active={}
var flow:ImageTexture
var wind=Vector2(.736,.17)
var lag=wind
var lag_rate=Vector2.ZERO
var tail=wind
var tail_rate=Vector2.ZERO
var target_wind=wind
var noise=FastNoiseLite.new()
var total=0.
var rem=0.
var land
var prior=Vector2.ZERO
var center=Vector2.ZERO
var spikes=[]
var peak_bend=0.
var peak_swing=0.
var lite=false
var still_time=0.

func _init():
	noise.seed=23185
	noise.noise_type=FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency=1.
	noise.fractal_type=FastNoiseLite.FRACTAL_FBM
	noise.fractal_octaves=3
	noise.fractal_gain=.414
	positions.resize(N*N)
	velocities.resize(N*N)
	flow=ImageTexture.create_from_image(_snapshot())

func _snapshot()->Image:
	return Image.create_from_data(N,N,false,Image.FORMAT_RGF,positions.to_byte_array())

func activate(zone,library):
	land=zone
	lite=library.lite
	clear_wake()
	for m in library.all.values():
		if m is ShaderMaterial and m.shader==library.WORLD:
			m.set_shader_parameter("pressure",flow)
	for l in land.lantern_fx:
		l.angle=Vector2.ZERO
		l.rate=Vector2.ZERO
		l.pivot.rotation=Vector3.ZERO
		if l.index>=0:land.lamps[l.index][0]=l.origin
	rem=0.

func clear_wake():
	still_time=0.
	active.clear()
	spikes.clear()
	positions.fill(Vector2.ZERO)
	velocities.fill(Vector2.ZERO)
	flow.update(_snapshot())

func _index(cell:Vector2i)->int:
	return posmod(cell.x,N)+N*posmod(cell.y,N)

func disturbance(p:Vector2)->Vector2:
	var v=Vector2i((p/CELL).floor())
	if not active.has(v):return Vector2.ZERO
	return positions[_index(v)]

func _gust(wet:float):
	var t=total
	var slow=noise.get_noise_1d(t*.243+13.7)
	var rapid=noise.get_noise_1d(t*.772+31.92)
	var gust=smoothstep(-.183,.557,noise.get_noise_1d(t*.46-33.33))
	var angle=.186+1.086*noise.get_noise_1d(t*.146-2.937)+.275*rapid
	var speed=maxf(.163,.51+slow*.615+rapid*.201+gust*.916+.536*wet)
	target_wind=Vector2(cos(angle),sin(angle))*speed
	if land.map=="room":target_wind*=.17
	wind=wind.lerp(target_wind,1.-exp(-STEP*8.1))
	# Two inertial delays. The same gust reaches a pennant hem after its shoulder.
	lag_rate+=((wind-lag)*77.-lag_rate*8.13)*STEP
	lag+=lag_rate*STEP
	tail_rate+=((lag-tail)*48.-tail_rate*6.71)*STEP
	tail+=tail_rate*STEP

func pulse(p:Vector2,heading:Vector2,radius:float,force:float,fan=false):
	still_time=0.
	# Expanding air front. A sword has a directional envelope, a landing is radial.
	spikes.append({"at":p,"axis":heading.normalized(),"reach":radius,"strength":force,"front":-.05,"cone":fan})
	if spikes.size()>8:spikes.pop_front()
	if not land:return
	if land.dynamic.has("bow_pivot"):
		var socket=land.lamps[land.dynamic.bow_slot][0]
		var offset=Vector2(socket.x,socket.z)-p
		var flare=.23+.77*maxf(0.,offset.normalized().dot(heading)) if fan else 1.
		var atten=flare*(1.-smoothstep(.507,radius+.963,offset.length()))
		land.dynamic.bow_kick+=(offset.normalized()+heading*.244)*atten*force*.363
	for l in land.lantern_fx:
		var arm=l.origin
		var d=Vector2(arm.x,arm.z)-p
		var far=d.length()
		if far>radius+1.52:continue
		var spread=.421+.579*maxf(0.,d.normalized().dot(heading)) if fan else 1.
		var vertical=absf(arm.y-land.floor_at(p))
		var effect=exp(-.307*vertical)*(1.-smoothstep(.24,radius+1.52,far))
		l.rate+=(d.normalized()+heading*.283).limit_length(1.)*effect*force*.321*spread

func _impulses():
	for j in range(spikes.size()-1,-1,-1):
		var s=spikes[j]
		var next=minf(s.reach,s.front+STEP*10.44)
		var mincell=Vector2i(((s.at-Vector2.ONE*next)/CELL).floor())
		var maxcell=Vector2i(((s.at+Vector2.ONE*next)/CELL).ceil())
		for y in range(mincell.y,maxcell.y+1):
			for x in range(mincell.x,maxcell.x+1):
				var cell=Vector2i(x,y)
				var d=(Vector2(cell)+Vector2(.5,.5))*CELL-s.at
				var far=d.length()
				if far<=s.front or far>next:continue
				var dir=d.normalized()
				var fade=1.-smoothstep(.22,s.reach+.19,far)
				if s.cone:
					fade*=.163+.837*smoothstep(-.418,.733,dir.dot(s.axis))
					dir=(dir+s.axis*.226+dir.orthogonal()*.241).normalized()
				var i=_index(cell)
				active[cell]=i
				velocities[i]=(velocities[i]+dir*s.strength*fade).limit_length(8.)
		s.front=next
		if next>=s.reach:spikes.remove_at(j)

func _bend(p:Vector2):
	var here=Vector2i((p/CELL).floor())
	for y in range(here.y-5,here.y+6):
		for x in range(here.x-5,here.x+6):
			var cell=Vector2i(x,y)
			if not active.has(cell):active[cell]=_index(cell)
	_impulses()
	for cell:Vector2i in active.keys():
		var i:int=active[cell]
		var delta=(Vector2(cell)+Vector2(.5,.5))*CELL-p
		if delta.length_squared()>15.41:
			active.erase(cell)
			positions[i]=Vector2.ZERO
			velocities[i]=Vector2.ZERO
			continue
		var mag=clampf(1.-smoothstep(.064,.97,delta.length()),0.,1.)
		var demand=delta.normalized()*.398*mag
		var distance0=positions[i]
		var vel=velocities[i]
		var force=lerpf(182.,354.,mag)
		var resistance=lerpf(8.17,24.71,mag)
		vel+=((demand-distance0)*force-vel*resistance)*STEP
		distance0=(distance0+vel*STEP).limit_length(.539)
		if distance0.length_squared()<.000003 and vel.length_squared()<.00081 and mag<=0.:
			active.erase(cell)
			positions[i]=Vector2.ZERO
			velocities[i]=Vector2.ZERO
		else:
			positions[i]=distance0
			velocities[i]=vel
			peak_bend=maxf(peak_bend,distance0.length())

func _pendulums(publish:bool):
	var phase=wind*.667+lag*.213+tail*.12
	var speed=phase.length()
	var ground=land.floor_at(center)
	for l in land.lantern_fx:
		var base:Vector3=l.origin
		var wave=sin(total*1.741+base.x*.37+base.y*.521+base.z*.411)
		var breeze=phase*.049+Vector2(wave,cos(wave*2.13))*.012*speed
		var wake=disturbance(Vector2(base.x,base.z))
		var reach=1.-smoothstep(1.141,2.4,base.y-ground)
		var desired=(breeze+wake*.556*reach).limit_length(.256)
		var gravity=9.81/maxf(.232,l.arm)
		l.rate+=((desired-l.angle)*gravity-l.rate*2.043)*STEP
		l.angle=(l.angle+l.rate*STEP).limit_length(.301)
		peak_swing=maxf(peak_swing,l.angle.length())
		# Simulate each fixed step, but only send the final pose to the scene.
		if not publish:continue
		l.pivot.rotation=Vector3(-l.angle.y,.109*l.angle.x,l.angle.x)
		if l.index>=0:land.lamps[l.index][0]=l.pivot.position+l.pivot.basis*(l.origin-l.pivot.position)

func advance(dt,p,wet)->Vector2:
	if not land:return wind
	if prior.distance_squared_to(p)>9.:
		clear_wake()
		prior=p
	rem+=minf(dt,.10)
	var iterations=floori(rem/STEP)
	if iterations>0:
		# The local grass deformation has no ambient wind input. Once the
		# player and impulses stop, keep its settled texture until motion resumes.
		if prior!=p or not spikes.is_empty():still_time=0.
		var update_field=not lite or still_time<2.5
		for k in iterations:
			total+=STEP
			center=prior.lerp(p,float(k+1)/iterations)
			_gust(wet)
			if update_field:_bend(center)
			_pendulums(k==iterations-1)
		still_time+=STEP*iterations
		rem-=STEP*iterations
		prior=p
		if update_field:flow.update(_snapshot())
	RenderingServer.global_shader_parameter_set("wind_velocity",wind)
	RenderingServer.global_shader_parameter_set("wind_lag",lag)
	RenderingServer.global_shader_parameter_set("wind_tail",tail)
	RenderingServer.global_shader_parameter_set("wind_root",Vector3(p.x,land.floor_at(p),p.y))
	return wind

