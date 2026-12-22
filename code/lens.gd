extends Node3D
const Land=preload("res://code/land.gd")
const River=preload("res://shaders/river.gdshader")
const Finish=preload("res://shaders/finish.gdshader")
const VUP=Vector3.UP
const FROM=Vector3(0.,.55919290,.82903757)
var cam:Camera3D
var reflected_sun:DirectionalLight3D
var sun:DirectionalLight3D
var world_env:WorldEnvironment
var env:Environment
var attr:CameraAttributesPractical
var mat
var time=0.
var wind_velocity=Vector2(.72,.18)
var wind=preload("res://code/zephyr.gd").new()
var L
var mats
var day=0
var rain=false
var rain_f=0.
var dusk=0.
var dark=0.
var weights=Vector3(1,0,0)
var _sky_written=Vector4.INF
var _height_written=-1.
var _fog_written=-1.
var target=Vector3.ZERO
var aim=Vector3.ZERO
var zoom=1.
var finisher=0.
var duel_intro=0.
var photo_zoom=1.
var focus_bias=0.
var aperture=1.
var pan=Vector2.ZERO
var desired_pan=Vector2.ZERO
var photo=false
var chair=false
var threshold=0.
var shake=0.
var prefs
var shake_enabled=true
var closeup=false
var distance=20.3
var sub:SubViewport
var mirror:Camera3D
var water:ShaderMaterial
var mooring=preload("res://code/mooring.gd").new()
var stream_rings=[]
var wake_axes=PackedVector2Array()
var fish_points=[]
var all_lights=[]
var focus_plane=20.3
var rng=RandomNumberGenerator.new()
var reflected=false
var last_aim=Vector3.ZERO
var frames=0
var lite=false

func _scale_view():
	var view=get_viewport()
	var size=view.size
	var width=minf(size.x,size.y*64./27.)
	if width>0.:view.scaling_3d_scale=clampf(960./width,.25,1.)

func setup(library):
	lite=library.lite
	if lite:
		# Lower the cost of the 3D pass without downscaling text or menus.
		var view=get_viewport()
		view.msaa_3d=Viewport.MSAA_DISABLED
		view.size_changed.connect(_scale_view)
		_scale_view()
		Engine.max_fps=30
		print("HUAIDU lite | 3D target 960 x 405 | 30 FPS cap")
	mats=library
	rng.seed=28872
	cam=Camera3D.new()
	add_child(cam)
	cam.name="TiltShift"
	cam.current=true
	cam.fov=32.
	cam.near=.11
	cam.far=155.
	attr=CameraAttributesPractical.new()
	attr.dof_blur_far_enabled=not lite
	attr.dof_blur_near_enabled=not lite
	attr.dof_blur_amount=.17
	attr.dof_blur_far_transition=8.82
	attr.dof_blur_near_transition=7.91
	cam.attributes=attr
	world_env=WorldEnvironment.new()
	add_child(world_env)
	env=Environment.new()
	world_env.environment=env
	env.background_mode=Environment.BG_COLOR
	env.background_color=Color("627d80")
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	env.ambient_light_sky_contribution=0.
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=1.
	env.tonemap_white=5.47
	env.ssao_enabled=not lite
	env.ssao_radius=.723
	env.ssao_intensity=1.791
	env.ssao_power=1.327
	env.ssao_detail=.8
	env.ssao_horizon=.061
	env.ssao_light_affect=.347
	env.ssao_ao_channel_affect=.52
	env.glow_enabled=not lite
	env.glow_blend_mode=Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.glow_strength=.82
	env.glow_bloom=.023
	env.glow_intensity=.279
	env.glow_hdr_threshold=1.16
	env.fog_enabled=true
	env.fog_depth_begin=26.9
	env.fog_depth_end=71.1
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_density=.051
	env.fog_depth_curve=1.125
	env.fog_light_color=Color("b1cac1")
	env.fog_light_energy=.76
	sun=DirectionalLight3D.new()
	sun.name="WestLight"
	sun.shadow_enabled=not lite
	sun.shadow_blur=1.482
	sun.light_angular_distance=.543
	sun.directional_shadow_max_distance=49.
	sun.directional_shadow_blend_splits=true
	sun.shadow_bias=.038
	sun.shadow_normal_bias=.85
	# The reflection only contributes a small fraction of the river colour.
	# Its camera must not rebuild the entire four-cascade town shadow atlas.
	sun.layers=2
	cam.cull_mask &= ~4
	add_child(sun)
	reflected_sun=DirectionalLight3D.new()
	reflected_sun.name="ReflectedLight"
	reflected_sun.layers=4
	reflected_sun.shadow_enabled=false
	add_child(reflected_sun)
	var layer=CanvasLayer.new()
	layer.layer=1
	layer.name="Paper"
	add_child(layer)
	var fill=ColorRect.new()
	fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fill.mouse_filter=Control.MOUSE_FILTER_IGNORE
	mat=ShaderMaterial.new()
	mat.shader=Finish
	fill.material=mat
	layer.add_child(fill)
	sub=SubViewport.new()
	sub.name="Reflection"
	sub.size=Vector2i(1,1) if lite else Vector2i(960,405)
	sub.render_target_update_mode=SubViewport.UPDATE_DISABLED
	sub.own_world_3d=false
	sub.disable_3d=false
	sub.positional_shadow_atlas_size=0
	add_child(sub)
	mirror=Camera3D.new()
	mirror.cull_mask=1|4
	mirror.current=true
	mirror.near=.1
	sub.add_child(mirror)
	var me=Environment.new()
	me.background_mode=Environment.BG_COLOR
	me.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	me.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
	me.ambient_light_sky_contribution=0.
	mirror.environment=me
# Sample the combat clock, including hit stop. Never write to a weather
# preset, the photo lens or a user volume. The normal follow rig keeps
# tracking below this shot, so a cancel or scene change has no stale zoom.
var wrist=0.
var vista=0.
var descending=false
var hush=0.
var overcast=0.
var stillness=0.
var in_air=0.
var look_at_point=Vector3.ZERO
var wrist_point=Vector3.ZERO
var keep_both=false
var frame_distance=0.

func _beat(t,a,b,c,d):
	return smoothstep(a,b,t)*(1.-smoothstep(c,d,t))

var lesson_focus=0.
var lesson_rate=1.

func action_shot(a,dt):
	var teaching=a.lesson and a.prefs.values.guidance==0 and not photo
	var cue=teaching and a.lesson.framing(a)
	lesson_focus=move_toward(lesson_focus,float(cue),dt/(.15 if cue else .2))
	lesson_rate=lerpf(1.,a.Lessons.SLOW,lesson_focus)
	env.adjustment_enabled=lesson_focus>0.
	env.adjustment_saturation=1.-lesson_focus*.68
	env.adjustment_brightness=1.-lesson_focus*.09
	var f=a.flight
	var t=a.elapsed
	wrist=0.
	vista=0.
	hush=0.
	overcast=0.
	stillness=0.
	keep_both=a.duel
	descending=false
	var flash=0.
	var landed=(f.move=="fall" and f.hit) or f.coda
	if not photo and not a.ending():
		match f.move:
			"gather":
				wrist=_beat(t,0.,.213,.354,.591)
				vista=_beat(t,.39,.614,.767,.88)
				hush=_beat(t,.03,.18,.439,.714)
				overcast=_beat(t,.11,.296,.537,.87)
				stillness=_beat(t,.088,.213,.362,.584)
			"fall":
				wrist=.47*_beat(t,0.,.129,.211,.433)
				descending=true
				vista=smoothstep(.21,.419,t)
				hush=_beat(t,.28,.457,.607,.753)
				overcast=smoothstep(.027,.304,t)
				stillness=_beat(t,.383,.517,.605,.73)
	if landed and not photo:
		descending=true
		var release=f.BEAT.fall[2]-f.BEAT.fall[0]
		vista=1.-smoothstep(.16,release,f.after)
		overcast=a.fx.fall_fade(f)
		flash=.39*_beat(f.after-a.fx.SHATTER,-.012,.006,.018,.06)
	if wrist>0. or vista>0.:
		look_at_point=a._eye(f.last_impact if landed else f.aim,1.39 if descending else 1.93)
		wrist_point=a.hero.steel_point(false,a.shadow_caster).lerp(a._eye(a.pos,1.07+a.arc_height),.68)
		if f.move=="gather":look_at_point=look_at_point.lerp(a._eye(f.start,1.77),.4)
	var lift=1. if not photo and (f.heart>0. or f.move=="pass") else 0.
	in_air=move_toward(in_air,lift,dt*(4.63 if lift else 3.95))
	mat.set_shader_parameter("still_air",Vector3(0.,overcast*.30,flash) if descending else Vector3(overcast,0.,0.))

func activate(land):
	wrist=0.
	vista=0.
	stillness=0.
	in_air=0.
	hush=0.
	overcast=0.
	descending=false
	mat.set_shader_parameter("still_air",Vector3.ZERO)
	L=land
	_sky_written=Vector4.INF
	wind.activate(land,mats)
	all_lights=L.night_lights
	stream_rings.clear()
	wake_axes.resize(8)
	wake_axes.fill(Vector2.ZERO)
	fish_points.clear()
	water=null
	for a in L.lamps if all_lights.is_empty() else []:
		var light=OmniLight3D.new()
		light.name="PaperLantern"
		light.light_color=Color("ff982e")
		light.shadow_enabled=false
		light.omni_range=a[2]
		light.omni_attenuation=1.33
		light.omni_range=maxf(2.14,light.omni_range)
		light.light_specular=.83
		light.light_size=.163
		light.position=a[0]
		L.root.add_child(light)
		all_lights.append(light)
	if L.map=="town":
		if not L.water:
			water=ShaderMaterial.new()
			water.shader=River
			water.set_shader_parameter("rustle",load("res://assets/tiles/variation.png"))
			var surf=MeshInstance3D.new()
			surf.layers=2
			surf.name="River"
			surf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			var shape=PlaneMesh.new()
			shape.size=Vector2(104.,104.)
			shape.material=water
			surf.mesh=shape
			surf.position=Vector3(0,Land.RIVER,4.)
			L.root.add_child(surf)
			L.water=water
		water=L.water
		if lite:
			water.set_shader_parameter("simple_sky",true)
		else:
			water.set_shader_parameter("mirror",sub.get_texture())
		for i in 8:stream_rings.append(Vector4(0.,0.,20.,0.))
		for i in 4:fish_points.append(Vector4.ZERO)
	sub.render_target_update_mode=SubViewport.UPDATE_DISABLED
	reflected=false
func set_photo(on):
	photo=on
	if not on:
		desired_pan=Vector2.ZERO
		photo_zoom=1.
		focus_bias=0.
		aperture=1.
		if lite:
			mat.set_shader_parameter("tilt",1.65)
			mat.set_shader_parameter("focus_y",.5)
func jolt(strength):
	if not shake_enabled:return
	shake=maxf(shake,minf(.189,strength))
func _sky_light(x,y,z,f,room):
	var temp=Color("ffe0b7").lerp(Color("ff9b54"),y).lerp(Color("99bafa"),z)
	sun.light_color=temp.lerp(Color("cfdeef"),f*.42)
	var power=(x*1.701+y*1.386+z*.445)*(1.-f*.659)
	sun.light_energy=power*(.977 if room else 1.)
	sun.light_angular_distance=.899+f*1.226
	var tilt=-45.6*x-24.3*y-43.*z
	var az= -49. + y*6.3+z*8.5
	if L.map=="ridge":
		tilt-=y*5.857
		az+=y*9.745
	if L.map=="trail":
		tilt-=9.*x+7.*y
		az+=24.
	if room:
		tilt= -36.*x-23.*y-36.*z
		az= -126.
	sun.rotation_degrees=Vector3(tilt,az,0)
	reflected_sun.rotation=sun.rotation
	reflected_sun.light_color=sun.light_color
	reflected_sun.light_energy=sun.light_energy*.84
	reflected_sun.visible=L.map=="town"
	env.ambient_light_color=Color("c3d6db").lerp(Color("c9ada3"),y).lerp(Color("6481b2"),z)
	var ridge=L.map=="ridge"
	env.background_color=Color("9dbab0").lerp(Color("d38965"),y).lerp(Color("1c324a"),z)
	env.fog_light_color=Color("d8d6b0").lerp(Color("eba275"),y).lerp(Color("335179"),z)
	env.fog_light_energy=.561-.291*z
	env.fog_density=(.327+.2*f if not room else .1)
	env.glow_intensity=.147+.106*y+.233*z
	env.glow_bloom=.022+.016*z
	env.glow_hdr_threshold=1.25-.31*z
	mat.set_shader_parameter("edge",(.414 if L.map=="town" else .351)+.026*z+.06*(1. if room else 0.))
	mat.set_shader_parameter("color_rich",(.942 if room else .948 if ridge else .886)+.063*z-.026*f)
	mat.set_shader_parameter("contrast",1.016-.022*f)
	mat.set_shader_parameter("afternoon",x*(1.-.795*f)*(.31 if room else 1.))
	mat.set_shader_parameter("lift",.008+.003*z)
	mat.set_shader_parameter("grain_amount",.017-.003*z)
	mirror.environment.ambient_light_color=env.ambient_light_color
	mirror.environment.background_color=env.background_color
	RenderingServer.global_shader_parameter_set("wetness",f)
	RenderingServer.global_shader_parameter_set("night",z)
	RenderingServer.global_shader_parameter_set("sunset",y)
	RenderingServer.global_shader_parameter_set("breeze",.786+.566*f)

func _sunlight():
	# Keep the light profile on the rendering server while the sky is
	# steady. Focus and elevation still track the camera. Lanterns move
	# with the wind and are evaluated independently even at midday.
	var x=weights.x
	var y=weights.y
	var z=weights.z
	var f=rain_f
	var room=L.map=="room"
	var sky=Vector4(x,y,z,f)
	var change=sky!=_sky_written
	if change:
		_sky_written=sky
		_sky_light(x,y,z,f,room)
	var height=smoothstep(-9.,-14.,target.z) if L.map=="town" else 0.
	if change or height!=_height_written:
		_height_written=height
		env.ambient_light_energy=((.461 if room else .485+height*.061)*x+(.371 if L.map=="ridge" else .385)*y+.367*z+f*.066)*(1. if not room else .74)
		env.tonemap_exposure=(.893 if room else .739+height*.044)*x+.822*y+.928*z
		mirror.environment.ambient_light_energy=env.ambient_light_energy
	var fog_begin=(22.9 if room else maxf(12.,focus_plane+.16))-1.411*f
	if change or absf(fog_begin-_fog_written)>.0001:
		_fog_written=fog_begin
		env.fog_depth_begin=fog_begin
		env.fog_depth_end=fog_begin+34.-f*6.71
	# Only the wet paving shader reads the array of nearby reflections.
	var wet=f>.01
	var choices=[]
	for i in range(all_lights.size()):
		var l=all_lights[i]
		var a=L.lamps[i]
		var energy=(a[3]*x+.607*y+.995*z+.052*f)*a[1]
		var p=a[0]
		var phase=p.x*1.731+p.z*.691+p.y*2.073
		var flame=.024*sin(time*2.847+phase)+.011*sin(time*6.32+phase*.671)
		l.light_energy=energy*(1.+flame*(y+z))
		l.visible=energy>.022
		l.position=p
		if wet and absf(p.x-target.x)<14. and absf(p.z-target.z)<12.:
			choices.append([p.distance_squared_to(target)+(.0 if a[1]>.71 else 51.),Vector4(p.x,p.y,p.z,a[1]*.589)])
	if wet:
		var packed=PackedVector4Array()
		packed.resize(14)
		choices.sort_custom(func(a,b):return a[0]<b[0])
		for j in mini(14,choices.size()):packed[j]=choices[j][1]
		mats.set_lamps(packed)

func ripple(p,amplitude=1.,axis=Vector2.ZERO):
	if stream_rings.is_empty():return
	var i=0
	for j in 8:
		if stream_rings[j].z>stream_rings[i].z:i=j
	stream_rings[i]=Vector4(p.x,p.y,.025,amplitude)
	wake_axes[i]=axis.limit_length(1.)
func _river(dt):
	var packed=PackedVector4Array()
	mooring.tick(dt,time,L,water,wind_velocity,dark,rain_f,all_lights,packed)
	# Floating flames are always present first. Retain the nearest lamps
	# on the banks for the remaining virtual sources.
	var shore=[]
	for i in all_lights.size():
		if i==L.dynamic.bow_slot:continue
		var pos=all_lights[i].position
		if pos.z>9. or (pos.x>6. and pos.x<15. and pos.z> -9.):
			shore.append([pos.distance_squared_to(aim),pos])
	shore.sort_custom(func(a,b):return a[0]<b[0])
	for i in mini(16-packed.size(),shore.size()):
		var pos=shore[i][1]
		packed.append(Vector4(pos.x,pos.y,pos.z,.711))
	packed.resize(16)
	water.set_shader_parameter("lights",packed)
	for i in 4:
		# The fish change pace, coast and turn. Differentiate the actual
		# curve so even a slow turn keeps the nose ahead of the tail.
		var rate=.071+i*.0163
		var sweep=time*(.508+.044*i)+i*1.41
		var a=time*rate+i*1.724+.082*sin(sweep)
		var b=i*2.203+time*.387+.219*cos(sweep*.732)
		var da=rate+.082*(.508+.044*i)*cos(sweep)
		var db=.387-.219*.732*(.508+.044*i)*sin(sweep*.732)
		var q=Vector2(sin(a)*6.941-.174,15.511+cos(b)*.823)
		var dir=Vector2(cos(a)*6.941*da,-sin(b)*.823*db).normalized()
		fish_points[i]=Vector4(q.x,q.y,dir.x,dir.y)
		if rng.randf()<dt*.143:ripple(q+dir*.111,.644,dir*.381)
	for i in 8:
		var v=stream_rings[i]
		v.z+=dt*.47
		v.w*=exp(-dt*1.98)
		stream_rings[i]=v
	water.set_shader_parameter("fish",PackedVector4Array(fish_points))
	water.set_shader_parameter("rings",PackedVector4Array(stream_rings))
	water.set_shader_parameter("axes",wake_axes)
	var show_water=photo or ((target.z>1.4 or target.x> -5.4) and target.z> -20.4)
	if show_water and not lite:
		var src=cam.global_position
		src.y=2.*Land.RIVER-src.y
		mirror.position=src
		mirror.rotation=Vector3(-cam.rotation.x,cam.rotation.y,0.)
		mirror.fov=cam.fov
		if frames%3==0 or not reflected or photo or (aim-last_aim).length_squared()>.0004:
			sub.render_target_update_mode=SubViewport.UPDATE_ONCE
			last_aim=aim
		reflected=true
	else:
		reflected=false
		sub.render_target_update_mode=SubViewport.UPDATE_DISABLED
func adjust(delta):
	photo_zoom=clampf(photo_zoom+delta,.616,1.213)
func tick(dt,p,snap=false,fighting=false,opponent=Vector2.ZERO):
	var wind_dt=dt*(1.-stillness)
	time+=wind_dt
	frames+=1
	RenderingServer.global_shader_parameter_set("wind_clock",time)
	var f=1.-exp(-dt*2.36)
	if snap:f=1.
	var sky=[Vector3.RIGHT,Vector3.UP,Vector3.BACK][day]
	weights=weights.lerp(sky,f)
	if weights.distance_squared_to(sky)<.000000001:weights=sky
	dark=weights.z
	dusk=weights.y
	rain_f=lerpf(rain_f,float(rain),f)
	if absf(rain_f-float(rain))<.00003:rain_f=float(rain)
	var dest=L.spot(p.x,p.y,.957)
	var key_zoom=photo_zoom if photo else (.812 if chair else 1.-.128*threshold)
	if closeup and not photo:
		# Keep both combatants in view when a wave drives them far apart.
		var widen=smoothstep(5.8,11.5,p.distance_to(opponent)) if fighting else 0.
		key_zoom*=lerpf(.805 if L.map=="room" else .755,1.,widen)
	if threshold>.001 and L.map=="town":
		dest=dest.lerp(Vector3(2.59,1.47,-2.23),threshold*.522)
	var dist=21.34
	if L.map=="town" and not chair:
		var street=(1.-smoothstep(2.71,7.05,absf(p.x-.28)))*(1.-smoothstep(1.011,4.219,absf(p.y-.39)))
		street*=1.-threshold
		if photo:street*=1.-smoothstep(.113,.346,1.-photo_zoom)
		dest.y+=street*1.075
		dist+=street*1.121
	if L.map=="room":
		dist=15.53-1.31*smoothstep(2.,7.1,absf(p.x))
		dest=Vector3(clampf(p.x*.28,-1.91,1.91),.91,clampf(p.y*.48,-1.94,2.28))
	elif L.map=="trail":
		dist=17.75
		dest.x=clampf(p.x*.73,-4.1,4.1)
		dest.z=clampf(p.y-.78,-8.4,8.)
		dest.y+=.46
	elif L.arena:
		dist=19.63
		if L.map=="cliff":
			dist=18.8
			dest.z-=.66
		if fighting:
			var middle=p.lerp(opponent,.393+.107*finisher)
			dest.x=middle.x
			dest.z=middle.y
			dist=clampf(15.65+p.distance_to(opponent)*.63,16.47,23.28)
			if not photo:dist*=(1.+.069*duel_intro)*(1.-.262*smoothstep(0.,1.,finisher))
		dest.x=clampf(dest.x,-6.4,6.4)
		dest.z=clampf(dest.z,-4.71,5.49)
	if photo:
		desired_pan=(desired_pan+prefs.direction()*dt*2.65).limit_length(4.2)
		focus_bias=clampf(focus_bias+(float(Input.is_key_pressed(KEY_BRACKETRIGHT))-float(Input.is_key_pressed(KEY_BRACKETLEFT)))*dt*3.49,-8.,8.)
		var pull=Input.is_key_pressed(KEY_MINUS) or Input.is_key_pressed(KEY_KP_SUBTRACT)
		var push_in=Input.is_key_pressed(KEY_EQUAL) or Input.is_key_pressed(KEY_PLUS) or Input.is_key_pressed(KEY_KP_ADD)
		adjust((float(pull)-float(push_in))*dt*.39)
		aperture=clampf(aperture+(float(Input.is_key_pressed(KEY_PERIOD))-float(Input.is_key_pressed(KEY_COMMA)))*dt*.65,.0,1.949)
	var follow=dt*lesson_rate
	if fighting and not photo:
		dist*=1.-.23*lesson_focus
	var blend=1. if snap else 1.-exp(-follow*8.14)
	pan=pan.lerp(desired_pan,blend)
	zoom=lerpf(zoom,key_zoom,blend)
	distance=lerpf(distance,dist*zoom,blend)
	target=target.lerp(dest,blend if snap or photo or chair else 1.-exp(-follow*11.5))
	aim=target+Vector3(pan.x,0,pan.y)
	if L.map=="room":
		var margin=maxf(1.181,10.82-distance*.61)
		aim.x=clampf(aim.x,-margin,margin)
		aim.z=clampf(aim.z,-3.59,3.36)
	if L.map=="town":
		var margin=clampf((distance-14.)*.38,0.,4.6)
		aim.x=clampf(aim.x,-17.+margin,23.-margin)
		aim.z=clampf(aim.z,-22.6,14.29)
	var jolt0=Vector3(rng.randf_range(-1.,1.),rng.randf_range(-.6,.6),0.)*shake
	shake*=exp(-dt*22.)
	frame_distance=distance
	if not photo and L.map=="cliff":
		var other=opponent if fighting else L.npcs.dummy
		var gap=p.distance_to(other)
		var room=1.-smoothstep(2.,8.,gap)
		var pair=p.lerp(other,.39)
		aim=aim.lerp(L.spot(pair.x,pair.y,1.62),room*in_air*.84)
		frame_distance=lerpf(distance,minf(12.4,distance),room*in_air)
		if wrist>0.:
			var center=wrist_point
			var near=5.36
			if keep_both:
				center=center.lerp(L.spot(other.x,other.y,1.27),.41)
				near=maxf(6.11,gap*1.68+2.)
			aim=aim.lerp(center,wrist)
			frame_distance=lerpf(frame_distance,minf(distance,near),wrist)
		if vista>0.:
			aim=aim.lerp(look_at_point,vista)
			var reach=clampf(10.67+.48*gap,11.38,23.) if descending else clampf(13.45+.58*gap,14.5,23.)
			frame_distance=lerpf(frame_distance,reach,vista)
	cam.position=aim+FROM*frame_distance+jolt0
	cam.rotation=Vector3(deg_to_rad(-34.),0,0)
	var model=L.spot(p.x,p.y,.673)
	var fd=(cam.position-model).dot(FROM)+focus_bias
	fd=lerpf(fd,frame_distance,maxf(wrist,vista))
	focus_plane=lerpf(focus_plane,fd,1. if snap or wrist>0. or vista>0. else 1.-exp(-dt*15.))
	if lite:
		if photo or snap:
			mat.set_shader_parameter("tilt",1.65*aperture)
			mat.set_shader_parameter("focus_y",.5-focus_bias*.04)
	else:
		attr.dof_blur_far_distance=focus_plane+1.7
		attr.dof_blur_near_distance=focus_plane-1.28
		attr.dof_blur_amount=(.094 if L.map in ["trail","cliff"] else .142 if L.map=="room" else .162)*aperture*(1.-.87*vista)
	wind_velocity=wind.advance(wind_dt,p,rain_f)
	_sunlight()
	if L.map=="town":_river(dt)
