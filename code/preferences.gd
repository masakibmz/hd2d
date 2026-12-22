extends RefCounted
## One physical binding per slot. Mouse buttons use negative codes, so a
## swapped mouse/key pair still has two independent press and release latches.
signal changed(id:String)
const PATH="user://settings.cfg"
const DEFAULTS={
	"weather":0,"day":0,"master":100,"music":100,"sfx":100,"ambient":100,
	"developer":false,"dev_swords":true,
	"fullscreen":false,"closeup":false,"shake":true,"fps":false,"guidance":0,"assist":false,"mute":false
}
const WEATHER=["晴昼","暮秋黄昏","烟雨","月夜"]
const BINDINGS={
	"up":KEY_W,"left":KEY_A,"down":KEY_S,"right":KEY_D,
	"attack":-MOUSE_BUTTON_LEFT,"attack_alt":KEY_R,"parry":KEY_E,"guard":-MOUSE_BUTTON_RIGHT,
	"dash":KEY_SHIFT,"art":KEY_5,"taiji":KEY_1,"taiji_alt":KEY_Q,"interact":KEY_F,
	"bag":KEY_B,"task":KEY_TAB,"photo":KEY_V,"snapshot":KEY_P,"time":KEY_T,"rain":KEY_Y,
	"mute":KEY_M,"fullscreen":KEY_F11,"flight":KEY_2,"ultimate":KEY_3
}
const names={
	"up":"向上","left":"向左","down":"向下","right":"向右",
	"attack":"出剑／蓄力","attack_alt":"出剑 · 副键","parry":"卸势","guard":"卸势／格挡",
	"dash":"疾跑／闪避","art":"退亦有方","taiji":"太极卸劲","taiji_alt":"太极 · 副键",
	"interact":"交互／处决","bag":"行囊／剑谱","task":"任务详情","photo":"取景","snapshot":"留影",
	"time":"换时辰","rain":"切晴雨","mute":"静音","fullscreen":"切全屏",
	"flight":"踏浪／追斩","ultimate":"开阵／终斩"
}
const DISPLAY={
	-MOUSE_BUTTON_LEFT:"左键",-MOUSE_BUTTON_RIGHT:"右键",-MOUSE_BUTTON_MIDDLE:"中键",
	-MOUSE_BUTTON_XBUTTON1:"侧键一",-MOUSE_BUTTON_XBUTTON2:"侧键二",
	KEY_SHIFT:"Shift",KEY_CTRL:"Ctrl",KEY_ALT:"Alt",KEY_SPACE:"空格",KEY_TAB:"Tab",
	KEY_BACKSPACE:"退格",KEY_DELETE:"Del",KEY_INSERT:"Ins",KEY_PAGEUP:"PgUp",KEY_PAGEDOWN:"PgDn",
	KEY_CAPSLOCK:"Caps",KEY_NUMLOCK:"Num",KEY_SCROLLLOCK:"ScrLk",KEY_PRINT:"PrtSc"
}
const RESERVED=[KEY_ESCAPE,KEY_UP,KEY_LEFT,KEY_DOWN,KEY_RIGHT,KEY_ENTER,KEY_KP_ENTER,
	KEY_HOME,KEY_BRACKETLEFT,KEY_BRACKETRIGHT,KEY_COMMA,KEY_PERIOD,KEY_EQUAL,KEY_MINUS,
	KEY_KP_SUBTRACT,KEY_KP_ADD,KEY_PLUS,KEY_META]
var keys:Dictionary=BINDINGS.duplicate()
var values:Dictionary=DEFAULTS.duplicate()
var path=""
var dirty=false
var delay=0.
var held={}
var _actions={}
var _labels={}

func _init():
	_index()

func _index():
	held.clear()
	_labels.clear()
	_actions.clear()
	for id in keys:
		var code=keys[id]
		_actions[code]=id
		_labels[id]=_name(code)
	_labels.ride="逗号" if _actions.has(KEY_SPACE) else "空格"

func _name(code:int)->String:
	if DISPLAY.has(code):return DISPLAY[code]
	if code<0:return ""
	return OS.get_keycode_string(code).replace("Kp ","小键").replace("Kp","小键")

func _new_slot(id,checked,cfg):
	# Old settings may already use 2/3. Only fill absent slots, and
	# do not take a later binding that has not yet been visited.
	var other=cfg.get_value("keys","ultimate",KEY_3) if id=="flight" else 0
	var used=checked.values()
	for code in [BINDINGS[id],KEY_4,KEY_6,KEY_7,KEY_8,KEY_9]+range(KEY_A,KEY_Z+1):
		if code!=other and not code in used:return code
	return 0

func label(id:String)->String:
	return _labels.get(id,"")

func text(line:String)->String:
	# Expand only key placeholders. Never edit the story dictionary in place.
	return line.format(_labels) if "{" in line else line

func code_of(event:InputEvent)->int:
	if event is InputEventKey:
		return event.keycode if event.keycode!=KEY_NONE else event.physical_keycode
	if event is InputEventMouseButton:return -int(event.button_index)
	return 0

func action_of(code:int)->String:
	return _actions.get(code,"")

func _valid(code:int)->bool:
	if code<0:return DISPLAY.has(code)
	return code!=0 and code!=KEY_UNKNOWN and code<=KEY_CODE_MASK and code not in RESERVED and not _name(code).is_empty()

func rebind(id:String,event:InputEvent)->String:
	if not keys.has(id):return "此项不可更改"
	var code=code_of(event)
	if code in RESERVED:return "此键用于返回、导航或取景，请另选"
	if not _valid(code):return "请按键盘单键或鼠标按键"
	if code==keys[id]:return ""
	if _actions.has(code):return "「"+_name(code)+"」已用于「"+names[_actions[code]]+"」，请另选"
	keys[id]=code
	_index()
	_changed("keys")
	return ""

func reset_keys():
	keys=BINDINGS.duplicate()
	_index()
	_changed("keys")

func down(id:String)->bool:
	return held.has(keys[id])

func direction()->Vector2:
	return Vector2(
		float(down("right") or held.has(KEY_RIGHT))-float(down("left") or held.has(KEY_LEFT)),
		float(down("down") or held.has(KEY_DOWN))-float(down("up") or held.has(KEY_UP)))

func _changed(id:String):
	dirty=true
	delay=.29
	changed.emit(id)

func sky(day:int,raining:bool):
	# T and Y remain composable (rain over dusk or moonlight). Selecting a
	# painting in Settings always restores its exact authored light and rain.
	values.day=clampi(day,0,2)
	values.weather=2 if raining else [0,1,3][values.day]
	_changed("weather")

func set_value(id:String,v):
	if not DEFAULTS.has(id):return
	if id=="weather":
		var i=clampi(int(v),0,3)
		sky([0,1,0,2][i],i==2)
		return
	if id=="day":return
	v=bool(v) if DEFAULTS[id] is bool else clampi(roundi(v),0,2 if id=="guidance" else 100)
	var wake=id=="master" and values.mute
	if wake:values.mute=false
	if not wake and values[id]==v:return
	values[id]=v
	_changed(id)

func restore(filename:String,legacy:Dictionary={}):
	path=filename
	keys=BINDINGS.duplicate()
	values=DEFAULTS.duplicate()
	values.day=clampi(int(legacy.get("day",0)),0,2)
	values.weather=2 if legacy.get("rain",false) else [0,1,3][values.day]
	values.mute=legacy.get("mute",false)
	dirty=false
	if not path.is_empty():
		for file in [path,path+".last"]:
			if not FileAccess.file_exists(file):continue
			var cfg=ConfigFile.new()
			if cfg.load(file)!=OK or cfg.get_value("game","version",0)!=1:continue
			for id in DEFAULTS:
				# R15 wrote developer=true even when only the volume changed.
				var field="developer_opt_in" if id=="developer" else id
				var v=cfg.get_value("game",field,values[id])
				if typeof(v)!=typeof(DEFAULTS[id]):continue
				if v is int:v=clampi(v,0,3 if id=="weather" else 2 if id in ["day","guidance"] else 100)
				values[id]=v
			if values.weather!=2:values.day=[0,1,0,2][values.weather]
			# Bindings are a set. A bad file must never silently shadow another
			# action or make an essential interaction impossible.
			var checked={}
			for id in BINDINGS:
				var v=cfg.get_value("keys",id,BINDINGS[id])
				# Pre-flight saves could already use 2 or 3. Keep every
				# authored binding and fill only the two missing slots.
				if id in ["flight","ultimate"] and not cfg.has_section_key("keys",id):
					v=_new_slot(id,checked,cfg)
				if not v is int or not _valid(v) or checked.values().has(v):break
				checked[id]=v
			if checked.size()==BINDINGS.size():keys=checked
			break
	_index()

func advance(dt:float):
	if not dirty:return
	delay-=dt
	if delay<=0.:flush()

func flush()->bool:
	if not dirty:return true
	if path.is_empty():
		dirty=false
		return true
	var cfg=ConfigFile.new()
	cfg.set_value("game","version",1)
	for id in values:cfg.set_value("game","developer_opt_in" if id=="developer" else id,values[id])
	for id in keys:cfg.set_value("keys",id,keys[id])
	# Write on release / after the last motion, never once per slider pixel.
	var temp=path+".part"
	var err=cfg.save(temp)
	if err==OK and FileAccess.file_exists(path):
		var old=ConfigFile.new()
		if old.load(path)==OK and old.get_value("game","version",0)==1:
			err=DirAccess.rename_absolute(path,path+".last")
	if err==OK:err=DirAccess.rename_absolute(temp,path)
	dirty=err!=OK
	if dirty:
		delay=5.
		push_warning("设置未写入 "+path+"  "+error_string(err))
	return not dirty
