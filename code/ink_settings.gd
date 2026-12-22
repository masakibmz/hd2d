extends "res://code/duel_hud.gd"
## This is a page of the same painted canvas as the sword manual. All hit
## targets use its 1920 × 810 coordinates, including under window stretching.
const SETTINGS_TABS=["天时 · 景致","键位 · 掌法","声律 · 观感 · 助战"]
const SETTINGS_RESET=Rect2(1480,619,300,62)
const SETTINGS_HOME=Rect2(1373,710,212,65)
const SETTINGS_LOOK=Rect2(902,710,231,65)
const SETTINGS_MUTE=Rect2(895,179,157,39)
const KEY_GROUPS=[
	["up","left","down","right","dash","interact","task"],
	["attack","attack_alt","parry","guard","art","taiji","taiji_alt","flight","ultimate"],
	["bag","photo","snapshot","time","rain","mute","fullscreen"]
]
const LEVELS=[["master","总音量"],["music","音乐"],["sfx","刀剑音效"],["ambient","环境氛围"]]
const CHOICES=[
	["fullscreen","显示模式","窗口","无边框全屏"],
	["closeup","镜头距离","标准","近景特写"],
	["shake","屏幕震动","关","开"],
	["fps","帧率显示","关","开"],
	["assist","卸势判定辅助","标准","宽松（助战）"],
	["guidance","授剑提示","完整","简略","关闭"],
	["developer","开发者权限","关","开"],
	["dev_swords","三剑","关","开"]
]
const SEASONS=["日照青瓦水生光","一篙斜照入秋江","烟笼渡口雨敲篷","一轮江月万家灯"]
const SKY_INK=[Color("7caaa5"),Color("d5723e"),Color("758e9b"),Color("153651")]
const RIDGE_INK=[Color("215651"),Color("733d28"),Color("284659"),Color("11243c")]

var settings_ingame=false
var settings_page=0
var settings_capture=""
var _setting_focus=0
var _setting_pointer=false
var _setting_drag=-1
var _setting_note=""
var _setting_error=false
var _setting_until=0.
var _setting_peek=0
var _sky_paper:ArrayMesh
var _printed_fps=-1

# Keep the painted canvas when only the 3D world behind it is changing.
# Input, focus and preference changes invalidate it immediately. The one
# pulsing prompt only needs 30 Hz, independent of the game's frame rate.
func _page_animating(dt):
	if mode!="settings" or elapsed-dt<.165:return true
	if prefs.values.fps and _printed_fps!=Engine.get_frames_per_second():return true
	if not _setting_note.is_empty() and clock>=_setting_until:
		_setting_note=""
		return true
	return settings_capture!="" and floori(clock*30.)!=floori((clock-dt)*30.)

func settings_weather_rect(i):
	return Rect2(621.,109.+144.*i,372.,114.)

func settings_key_rect(id):
	for col in KEY_GROUPS.size():
		var row=KEY_GROUPS[col].find(id)
		if row>=0:return Rect2(621.+390.*col,151.+51.*row,346.,50.)
	return Rect2()

func settings_slider_rect(i):
	return Rect2(655.,227.+110.*i,380.,34.)

func _choice_values(i):
	return [0,1,2] if CHOICES[i][0]=="guidance" else [false,true]

func settings_choice_rect(i,enabled):
	if CHOICES[i][0]=="guidance":return Rect2(1385.+132.*int(enabled),184.+54.*i,130.,52.)
	return Rect2(1592. if enabled else 1385.,184.+54.*i,186.,52.)

func settings_open():
	settings_blur()
	settings_page=0
	_setting_focus=0

func settings_blur():
	queue_redraw()
	_setting_drag=-1
	_setting_peek=0
	_setting_pointer=false
	settings_capture=""
	_setting_note=""

func _settings_page(i):
	i=posmod(i,SETTINGS_TABS.size())
	if settings_page==i:return
	settings_page=i
	_setting_focus=0
	_setting_drag=-1
	_setting_note=""
	action.emit("paper")

func _settings_note(line,error=false):
	_setting_note=line
	_setting_error=error
	_setting_until=clock+3.1
	action.emit("tick")

func _settings_key(i):
	for group in KEY_GROUPS:
		if i<group.size():return group[i]
		i-=group.size()
	return ""

func _move_key(dx,dy):
	var id=_settings_key(_setting_focus)
	for col in KEY_GROUPS.size():
		var row=KEY_GROUPS[col].find(id)
		if row<0:continue
		var target=posmod(col+dx,KEY_GROUPS.size())
		var rows=KEY_GROUPS[target].size()
		_setting_focus=posmod(row+dy,rows) if dy else mini(row,rows-1)
		for i in target:_setting_focus+=KEY_GROUPS[i].size()
		return

func _listen_for(i):
	_setting_focus=i
	settings_capture=_settings_key(i)
	_setting_note=""
	action.emit("tick")

func _reset_controls():
	prefs.reset_keys()
	_settings_note("已恢复默认键位")

func _select_weather(i):
	prefs.set_value("weather",posmod(i,4))
	action.emit("tick")

func _adjust_volume(i,value):
	prefs.set_value(LEVELS[i][0],clampi(roundi(value),0,100))

func _drag_level():
	var line=settings_slider_rect(_setting_drag)
	_adjust_volume(_setting_drag,100.*(mouse_pos.x-line.position.x)/line.size.x)

func _choose(i,v):
	if CHOICES[i][0]=="dev_swords" and not prefs.values.developer:return
	prefs.set_value(CHOICES[i][0],v)
	action.emit("tick")

func _toggle_mute():
	prefs.set_value("mute",not prefs.values.mute)
	action.emit("tick")

func _settings_click():
	if CLOSE_BOOK.has_point(mouse_pos):
		action.emit("settings_back")
		return
	if settings_ingame and SETTINGS_HOME.has_point(mouse_pos):
		action.emit("main_menu")
		return
	for i in 3:
		if tab_rect(i).has_point(mouse_pos):
			_settings_page(i)
			return
	match settings_page:
		0:
			if SETTINGS_LOOK.has_point(mouse_pos):_setting_peek=-MOUSE_BUTTON_LEFT
			for i in 4:
				if settings_weather_rect(i).has_point(mouse_pos):
					_select_weather(i)
					return
		1:
			if SETTINGS_RESET.has_point(mouse_pos):
				_reset_controls()
				return
			for i in prefs.BINDINGS.size():
				if settings_key_rect(_settings_key(i)).has_point(mouse_pos):
					_listen_for(i)
					return
		2:
			if SETTINGS_MUTE.has_point(mouse_pos):
				_toggle_mute()
				return
			for i in LEVELS.size():
				if settings_slider_rect(i).grow(9.).has_point(mouse_pos):
					_setting_focus=i
					_setting_drag=i
					_drag_level()
					return
			for i in CHOICES.size():
				for enabled in _choice_values(i):
					if settings_choice_rect(i,enabled).has_point(mouse_pos):
						_setting_focus=LEVELS.size()+i
						_choose(i,enabled)
						return

func _settings_shortcut(key):
	# Pointer buttons and the fixed settings gestures still work if the
	# traveller bound one of them to movement. Show the fallback in that case.
	return key>0 and key not in [KEY_TAB,KEY_SPACE,KEY_BACKSPACE]

func _settings_hint(first,second,fallback):
	if _settings_shortcut(prefs.keys[first]) and _settings_shortcut(prefs.keys[second]):
		var hint=prefs.label(first)+" / "+prefs.label(second)
		if _width(hint,SONG,20)<164.:return hint
	return fallback

func _settings_keyboard(key,shortcut):
	var dx=int(key==KEY_RIGHT or shortcut=="right")-int(key==KEY_LEFT or shortcut=="left")
	var dy=int(key==KEY_DOWN)-int(key==KEY_UP)
	var enter=key in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]
	match settings_page:
		0:
			if dx or dy:_select_weather(prefs.values.weather+dx+dy)
			elif key==KEY_SPACE:_setting_peek=key
		1:
			if key==KEY_BACKSPACE:_reset_controls()
			elif enter:_listen_for(_setting_focus)
			elif dx or dy:
				_move_key(dx,dy)
				action.emit("tick")
		2:
			if dy:
				_setting_focus=posmod(_setting_focus+dy,LEVELS.size()+CHOICES.size()-int(not prefs.values.developer))
				action.emit("tick")
			elif _setting_focus<LEVELS.size():
				if dx:
					var id=LEVELS[_setting_focus][0]
					_adjust_volume(_setting_focus,prefs.values[id]+5*dx)
					action.emit("tick")
				elif enter and _setting_focus==0:_toggle_mute()
			else:
				var i=_setting_focus-LEVELS.size()
				if CHOICES[i][0]=="guidance":
					if dx or enter:_choose(i,posmod(prefs.values.guidance+(dx if dx else 1),3))
				elif dx:_choose(i,dx>0)
				elif enter:_choose(i,not prefs.values[CHOICES[i][0]])

func settings_input(event):
	# A capture warning should paint even before the next simulation tick.
	queue_redraw()
	if event is InputEventMouseMotion:
		mouse_pos=event.position
		_setting_pointer=true
		if _setting_drag>=0:_drag_level()
		return true
	if not (event is InputEventMouseButton or event is InputEventKey):return true
	if event is InputEventKey and event.echo:return true
	_setting_pointer=event is InputEventMouseButton
	if _setting_pointer:mouse_pos=event.position
	var key=prefs.code_of(event)
	if not event.pressed:
		if key==_setting_peek:_setting_peek=0
		if key==-MOUSE_BUTTON_LEFT and _setting_drag>=0:
			_drag_level()
			_setting_drag=-1
			action.emit("tick")
		return true
	# Capture comes before page navigation and mouse shortcuts, so left,
	# right, Tab and even the old full-screen shortcut can all be rebound.
	if settings_capture!="":
		if key==KEY_ESCAPE or (key==-MOUSE_BUTTON_LEFT and CLOSE_BOOK.has_point(mouse_pos)):
			settings_capture=""
			_setting_note=""
			action.emit("tick")
		else:
			var err=prefs.rebind(settings_capture,event)
			if err!="":_settings_note(err,true)
			else:
				_settings_note(prefs.names[settings_capture]+"　已改为 "+prefs.label(settings_capture))
				settings_capture=""
		return true
	var shortcut=prefs.action_of(key) if _settings_shortcut(key) else ""
	if _setting_peek:
		if key in [KEY_ESCAPE,-MOUSE_BUTTON_RIGHT]:_setting_peek=0
		elif key in [KEY_LEFT,KEY_RIGHT,KEY_UP,KEY_DOWN] or shortcut in ["left","right"]:_settings_keyboard(key,shortcut)
		return true
	if key in [KEY_ESCAPE,-MOUSE_BUTTON_RIGHT]:
		action.emit("settings_back")
	elif _setting_drag>=0:return true
	elif key==KEY_HOME and settings_ingame:action.emit("main_menu")
	elif key==-MOUSE_BUTTON_LEFT:_settings_click()
	elif shortcut=="mute":_toggle_mute()
	elif shortcut=="fullscreen" or (key==KEY_ENTER and event.alt_pressed):
		_choose(0,not prefs.values.fullscreen)
	elif shortcut in ["up","down"] or key==KEY_TAB:
		_settings_page(settings_page+(-1 if shortcut=="up" or (key==KEY_TAB and event.shift_pressed) else 1))
	elif key in [-MOUSE_BUTTON_WHEEL_UP,-MOUSE_BUTTON_WHEEL_DOWN]:
		var step=1 if key==-MOUSE_BUTTON_WHEEL_DOWN else -1
		if settings_page==0:_select_weather(prefs.values.weather+step)
		elif settings_page==2:
			for i in LEVELS.size():
				if settings_slider_rect(i).grow(13.).has_point(mouse_pos):
					_setting_focus=i
					_adjust_volume(i,prefs.values[LEVELS[i][0]]-5*step)
					return true
			_settings_page(settings_page+step)
		else:_settings_page(settings_page+step)
	elif key>0:_settings_keyboard(key,shortcut)
	return true

# The same printed river sheet opens into the real running scene. Its ragged
# edge is vertex alpha baked once. No extra viewport or texture capture.
func _sky_sheet():
	var grain=FastNoiseLite.new()
	grain.seed=784
	grain.frequency=.0087
	var vertices=PackedVector2Array()
	var coords=PackedVector2Array()
	var pigment=PackedColorArray()
	var indices=PackedInt32Array()
	for row in 46:
		for col in 97:
			var p=Vector2(col*20.,row*18.)
			var relief=grain.get_noise_2dv(p)
			var r=(p-Vector2(1560.,379.))/Vector2(595.,345.)
			var dist=pow(absf(r.x),3.)+pow(absf(r.y),3.)+.35*relief
			var opening=(1.-smoothstep(.36,1.22,dist))*smoothstep(925.,1080.,p.x)
			opening*=1.-smoothstep(640.,714.,p.y)
			vertices.append(p)
			coords.append(p/Vector2(1920.,810.))
			pigment.append(Color(1.,1.,1.,1.-opening))
			if col and row:
				var j=vertices.size()-1
				indices.append_array(PackedInt32Array([j-98,j-97,j,j-98,j,j-1]))
	var arrays=[]
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX]=vertices
	arrays[Mesh.ARRAY_TEX_UV]=coords
	arrays[Mesh.ARRAY_COLOR]=pigment
	arrays[Mesh.ARRAY_INDEX]=indices
	_sky_paper=ArrayMesh.new()
	_sky_paper.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)

func _setting_strip(box,i,k):
	_feather(RICE[i%3],box.grow_individual(8.,2.,14.,3.),_alpha(PEARL,k),
		[Vector2(0,.63),Vector2(.11,1),Vector2(.71,.986),Vector2(.93,.91),Vector2(1,.58)])
	_cursor(Vector2(box.position.x+25.,box.get_center().y),k,4.)

func _setting_hover(box):
	return _setting_pointer and settings_capture=="" and _setting_drag<0 and box.has_point(mouse_pos)

func _setting_link(box,caption,k,px=21):
	var active=_setting_hover(box)
	var c=box.get_center()
	if active:_wash_strip(RICE[1],box.grow(-6.),_alpha(IVORY,k*.75))
	_txt(caption,c.x,c.y-1.,px,_alpha(CINNABAR if active else PINE,k),SONG,true,0.)

func settings_warm():
	var prior=settings_page
	for i in 3:
		settings_page=i
		settings_draw(1.)
	settings_page=prior

func settings_draw(k):
	_printed_fps=Engine.get_frames_per_second()
	if k<.002:return
	if _setting_peek:
		_mist(1710.,62.,580.,134.,_alpha(SOOT,.69*k))
		_txt(prefs.WEATHER[prefs.values.weather]+"　·　松开返回",1710.,61.,23,_alpha(IVORY,k),SONG,true)
		return
	if settings_page==0:
		if not _sky_paper:_sky_sheet()
		draw_mesh(_sky_paper,RIVER,Transform2D.IDENTITY,_tone(k))
	else:_wash(RIVER,Rect2(0,0,1920,810),_tone(k))
	_tracked("设置",158.,151.,65,_alpha(IVORY,k),8.,BRUSH,false,0.)
	_seal(310.,125.,39.,k)
	for i in 3:
		var box=tab_rect(i)
		var active=i==settings_page
		var shade=SOOT if active else HONEY if _setting_hover(box) else PEARL
		if active:_setting_strip(box,i,k)
		var gap=2. if i==2 else 6.
		_tracked(SETTINGS_TABS[i],box.position.x+47.,box.get_center().y-1.,29,_alpha(shade,k),gap,SONG,false,0.)
	match settings_page:
		0:_weather_page(k)
		1:_controls_page(k)
		2:_sound_page(k)
	if settings_capture=="":
		_txt(_settings_hint("up","down","Tab")+"    换页",159.,742.,20,_alpha(PEARL,.79*k),SONG,false,0.)
		if settings_ingame:_setting_link(SETTINGS_HOME,"Home    主菜单",k)
		_setting_link(CLOSE_BOOK,"Esc    返回",k)
	else:_txt("Esc    取消改键",1732.,742.,21,_alpha(CINNABAR,k),SONG,true,0.)

# Four tiny river studies. Two broken mountain silhouettes with pale feet
# share the same horizon, then a skiff, swallows or rain close the foreground.
func _sky_study(i,p,k):
	draw_set_transform(p)
	var ink=RIDGE_INK[i]
	var sky=SKY_INK[i]
	_mist(2.,-5.,134.,104.,_alpha(sky,k*[.43,.42,.65,.95][i]))
	_wash_strip(DRY,Rect2(-63.,-31.,126.,43.),_alpha(sky,k*[.16,.22,.31,.36][i]))
	if i!=2:
		var sun=Vector2([9.,-14.,0.,13.][i],[-22.,-10.,0.,-18.][i])
		var light=IVORY if i==3 else Color("b84a30") if i==1 else Color("cd7437")
		_mist(sun.x,sun.y,49.,49.,_alpha(light,.42*k))
		draw_circle(sun,15. if i==1 else 11.,_alpha(light,k*.92),true,-1.,true)
		_wash_strip(DRY,Rect2(sun.x-29.,sun.y+3.,57.,4.),_alpha(IVORY,k*.42))
	for layer in 2:
		var ridge=PackedVector2Array()
		var paint=PackedColorArray()
		for n in 26:
			var h=sin(n*.39+i*1.7+layer*2.2)*9.+cos(n*.84+layer*4.)*4.+sin(n*2.7+i)*2.
			ridge.append(Vector2(-55.+n*4.4,(4.+.66*h) if layer else -5.+h))
			var fade=smoothstep(0.,5.,minf(n,25-n))
			paint.append(_alpha(ink,k*fade*(.82 if layer else .52)))
		ridge.append(Vector2(55.,18.))
		ridge.append(Vector2(-55.,18.))
		paint.append(_alpha(ink,0.))
		paint.append(_alpha(ink,0.))
		draw_polygon(ridge,paint)
	for n in 7:
		var x=sin(i+n*3.57)*26.
		var y=16.+3.3*n
		var w=17.+11.*cos(1.54*n)
		_leaf(Vector2(x-w,y),Vector2(x+w,y-.69),1.27,_alpha(sky if n%2 else ink,k*(.78-.08*n)))
	if i==2:
		for n in 23:
			var x=-38.+fposmod(n*53.77,87.)
			var y=-37.+fposmod(n*12.75+4.*sin(n),32.)
			var d=9.+6.*sin(1.34*n)
			_leaf(Vector2(x,y),Vector2(x-d*.43,y+d),.83,_alpha(ink,k*.74))
	if i==0 or i==1:
		for j in 3:
			var x=(-35.+j*8.) if i==0 else (9.+j*10.)
			var y=-30.+(j%2)*7.
			_leaf(Vector2(x-6.,y-3.),Vector2(x,y+1.),1.36,_alpha(ink,k))
			_leaf(Vector2(x,y+1.),Vector2(x+4.,y-3.),1.07,_alpha(ink,k))
	# Bent gunwale and a single pole.
	var x0=-9. if i%2 else 11.
	var boat=_alpha(ink,k)
	_leaf(Vector2(x0-17.,18.),Vector2(x0+16.,18.),2.8,boat)
	_line(x0-16.,18.,x0-20.,15.,boat,1.7)
	_line(x0+14.,18.,x0+18.,14.,boat,1.51)
	_line(x0+2.,16.,x0+17.,2.,boat,1.21)
	_leaf(Vector2(x0+4.,9.),Vector2(x0+6.,18.),2.19,boat)
	if i==3:
		_line(x0-11.,18.,x0-11.,8.,boat,1.4)
		_mist(x0-9.,10.,22.,22.,_alpha(GOLD,k*.94))
		draw_circle(Vector2(x0-9.,10.),2.46,_alpha(HONEY,k),true,-1.,true)
	draw_set_transform(Vector2.ZERO)

func _weather_page(k):
	for i in 4:
		var box=settings_weather_rect(i)
		var y=box.get_center().y
		var current=i==prefs.values.weather
		var hot=_setting_hover(box)
		if current:_setting_strip(box,i,k)
		elif hot:_wash_strip(RICE[i%3],box,_alpha(IVORY,.65*k))
		_sky_study(i,Vector2(713.,y),k)
		_tracked(prefs.WEATHER[i],791.,y-19.,29,_alpha(CINNABAR if current or hot else PINE,k),3.,SONG,false,0.)
		_tracked(SEASONS[i],792.,y+23.,19,_alpha(BROWN,.87*k),1.,SONG,false,0.)
	_txt(_settings_hint("left","right","左右")+"    切换天时",650.,742.,20,_alpha(PINE,.86*k),SONG,false,0.)
	_setting_link(SETTINGS_LOOK,"按住空格    观景",k,20)

func _settings_title(s,x,k):
	_tracked(s,x,109.,29,_alpha(PINE,k),4.,SONG,false,0.)
	_sprig(x+_length(s,SONG,29,4.)+16.,111.,1.,.62*k,PINE)

func _controls_page(k):
	for col in 3:_settings_title(["行止","剑术","游历"][col],652.+390.*col,k)
	for i in prefs.BINDINGS.size():
		var id=_settings_key(i)
		var box=settings_key_rect(id)
		var c=box.get_center()
		var listening=settings_capture==id
		var focused=listening or _setting_hover(box) or (not _setting_pointer and _setting_focus==i)
		if focused:
			_setting_strip(box,i,k)
		var shade=CINNABAR if focused else BROWN
		_tracked(prefs.names[id],box.position.x+43.,c.y-1.,23,_alpha(shade,k),1.,SONG,false,0.)
		if listening:
			_txt("请按键",c.x+91.,c.y-1.,21,_alpha(CINNABAR,(.77+.23*cos(clock*5.))*k),SONG,true,0.)
		else:
			var key=prefs.label(id)
			var height=clampf(31.*126./maxf(1.,_width(key,SONG,21)),20.,31.)
			_keycap(key,c.x+91.,c.y,k,focused,height)
	var waiting=settings_capture!=""
	var help="正在更改「"+prefs.names[settings_capture]+"」" if waiting else "选中一项，按回车或单击即可改键。"
	var note=not _setting_note.is_empty() and clock<_setting_until
	var tone=CINNABAR if waiting or (note and _setting_error) else PINE
	_txt(_setting_note if note else help,651.,650.,22,_alpha(tone,k),SONG,false,0.)
	if not waiting:
		_setting_link(SETTINGS_RESET,"退格    恢复默认",k,22)
		_txt("方向键    选择键位",650.,742.,20,_alpha(PINE,.81*k),SONG,false,0.)
	else:
		_txt("请按下新键，或单击鼠标按键。",650.,742.,20,_alpha(PINE,.81*k),SONG,false,0.)

func _sound_page(k):
	_settings_title("声律",652.,k)
	_settings_title("观感 · 助战",1212.,k)
	for i in LEVELS.size():
		var box=settings_slider_rect(i)
		var y=box.get_center().y
		var x=box.position.x
		var gain=prefs.values[LEVELS[i][0]]
		var end=x+box.size.x*gain*.01
		var chosen=_setting_drag==i or _setting_hover(box.grow(9.)) or (not _setting_pointer and _setting_focus==i)
		_tracked(LEVELS[i][1],x,y-41.,25,_alpha(CINNABAR if chosen else BROWN,k),2.,SONG,false,0.)
		_wash_strip(DRY,Rect2(x-10.,y-1.6,box.size.x+23.,3.3),_alpha(PINE,k*.57))
		_line(x,y,box.end.x,y,_alpha(PINE,k*.28),1.)
		if end>x:
			_leaf(Vector2(x-3.,y),Vector2(end,y-.3),1.58,_alpha(PINE,k*.91))
			_line(x,y,end,y,_alpha(PINE,k*.76),1.)
		draw_circle(Vector2(end,y),10. if chosen else 8.,_alpha(IVORY,k),true,-1.,true)
		_cursor(Vector2(end,y),k,7.5 if chosen else 6.)
		_txt("%d%%"%gain,1095.,y-1.,21,_alpha(CINNABAR if chosen else PINE,k),SONG,true,0.)
	var mute=prefs.values.mute
	var hot=_setting_hover(SETTINGS_MUTE)
	_txt("取消静音" if mute else "静音",SETTINGS_MUTE.get_center().x,202.,20,_alpha(CINNABAR if mute or hot else PINE,k*(1. if mute or hot else .73)),SONG,true,0.)
	if mute:_txt("当前已静音，调节总音量即可恢复。",655.,638.,20,_alpha(CINNABAR,k),SONG,false,0.)
	for i in CHOICES.size():
		var row=CHOICES[i]
		var y=settings_choice_rect(i,false).get_center().y
		if row[0]=="dev_swords" and not prefs.values.developer:
			_txt("三剑　　　随剧情解锁",1212.,y,23,_alpha(PINE,.72*k),SONG,false,0.)
			continue
		var focused=not _setting_pointer and _setting_focus==i+LEVELS.size()
		if focused:_cursor(Vector2(1193.,y),k,4.)
		_tracked(row[1],1212.,y-1.,24,_alpha(CINNABAR if focused else BROWN,k),1.,SONG,false,0.)
		for enabled in _choice_values(i):
			var box=settings_choice_rect(i,enabled)
			var c=box.get_center()
			var hot_row=_setting_hover(box)
			var active=prefs.values[row[0]]==enabled
			var label=row[2+int(enabled)]
			if active:
				_wash_strip(RICE[i%3],box.grow(-5.),_alpha(IVORY,k*.78))
				_cursor(c-Vector2(_length(label,SONG,23,1.)*.5+15.,0.),k,3.8)
			_tracked(label,c.x,y-1.,23,_alpha(CINNABAR if active or hot_row else PINE,k*(1. if active or hot_row else .70)),1.,SONG,true,0.)
	var window=284 if prefs.values.assist else 184
	_txt("卸势判定窗口　%d 毫秒"%window,1212.,630.,20,_alpha(PINE,.8*k),SONG,false,0.)
	if prefs.values.developer:
		_txt("三剑开关只影响实战与御剑，不改任务进度。",1212.,664.,20,_alpha(PINE,.86*k),SONG,false,0.)
	_txt("上下    选择　　左右    调整",650.,742.,20,_alpha(PINE,.81*k),SONG,false,0.)
