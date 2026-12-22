extends "res://code/ink_settings.gd"

# A single 1920 x 810 canvas. The screen-space line of type remains
# sharp while the camera, scenery and character layer change focus.
var warm_type=false

func _warm_type():
	# Use a temporary page so the first B press needs neither font atlas
	# allocation nor upload of the ink. No page turn or input is fired.
	var previous=manuscript
	settings_warm()
	manuscript=assets_held()
	for leaf in 3:_folio({"age":1.,"leaf":leaf,"item":0},1.)
	manuscript=previous
	_hud(1.)
	for record in book.quests.values():
		_txt(record.step,81.,88.,18,IVORY,SONG)
		_tracked(record.title,109.,92.,22,IVORY,.88,SONG)
	for area in ["town","ridge","room"]:
		_tracked(map_record(area).banner,71.,64.,36,IVORY,5.,BRUSH)
	_txt("摸摸大橘细看交谈槐渡茶楼茶碗铜钱镇北山道回镇往试剑坪离开进门",90.,166.,21,SOOT,SONG)
	_keycap(prefs.label("interact"),100.,120.,1.,false,29.)
	_warm_combat_type()
	# First-use glyph rasterisation belongs under the opening veil too.
	# Use actual sizes and outlines, including the variable body face.
	for pair in [[64,"试剑承让胜负已分"],[46,"镇北竹林 · 试剑坪槐渡茶楼"],[34,"沈霜"],[42,"剑"],[31,"处决气竭"],[44,"闪反流云贯日气短"],[104,"卸"],[65,book.ui.duel_win_title+book.ui.duel_lose_title],[33,"沈霜"]]:
		_txt(pair[1],110.,220.,pair[0],IVORY,BRUSH)
	for pair in [[19,"太极卸劲无名剑法用时 0123456789:·次完美闪避势"],[18,"E 1 Shift 卸势红招金 闪避剑气太极"],[16,"1"],[17,"F1"],[25,"0123456789."],[24,"好眼力！收起客气，接我重斩！下盘晃了。"],[32,"剑心通明"+book.ui.duel_ranks.A+book.ui.duel_ranks.B],[28,book.dialogues.swordsman.on_player_win[0]+book.dialogues.swordsman.on_player_lose[0]]]:
		_txt(pair[1],110.,220.,pair[0],IVORY,SONG)

func _draw():
	if book.is_empty():return
	if warm_type:
		warm_type=false
		_warm_type()
	_draw_page()
	if prefs.values.fps:
		_mist(1844.,28.,152.,59.,_alpha(SOOT,.76))
		_txt("%d FPS"%Engine.get_frames_per_second(),1844.,27.,18,IVORY,SONG,true,.86)

func _draw_page():
	if mode=="settings":
		settings_draw(_ease(elapsed/.165))
		return
	if mode=="menu":
		_menu()
		return
	if state.duel and mode=="explore":
		_duel(state,_ease(duel_fade))
		return
	var modal=mode in ["talk","well","result","folio"]
	var k=_ease(elapsed/.165)
	if not modal:_hud((.65+.35*_ease(elapsed/.18))*(1.-duel_fade))
	if modal:
		var screen=slide()
		if mode=="folio":_folio(screen,k)
		else:
			if mode=="result":_result(screen,k)
			_dialogue(screen,k)
		return
	if duel_fade>.003 and not old_battle.is_empty():_duel(old_battle,_ease(duel_fade))
	if old_view and tail<1.:
		var out=1.-_ease(tail)
		if old_view.mode=="folio":_folio(old_view,out)
		else:
			if old_view.mode=="result":_result(old_view,out)
			_dialogue(old_view,out)
	if title_age<1.62:_area()
	if not chatter.is_empty() and not detail and memo_age>=memo_duration and tail>=1.:_small_talk()
	if memo_age<memo_duration:_notice()
	if prompt_last and prompt_tail<1. and not state.duel:
		_prompt(prompt_last.rect,prompt_last.label,prompt_last.gain*(1.-_ease(prompt_tail)),false)
	if prompt_visible():_prompt(prompt_rect(),hint(prompt_id),_ease(prompt_fade),true)
	if state.has("charge_limit") and not detail and duel_fade<.01:
		_practice(state,k)
	elif state.hp<99.9 and not detail:
		var health=clampf(state.hp/100.,0.,1.)
		_meter(54.,760.,229.,9.,health,health,BLOOD,1.)

func _picks(view,k):
	var menu=view.mode=="menu"
	if not menu and not view.options.is_empty():
		var plate=slot(view.mode,view.options,0).merge(slot(view.mode,view.options,view.options.size()-1))
		var p=plate.get_center()
		_mist(p.x-18.,p.y,plate.size.x*2.32,plate.size.y+236.,_alpha(Color("09090a"),k*.812*_ease(view.page_age/.20)))
	for i in view.options.size():
		var target=slot(view.mode,view.options,i)
		var hot=view.heats[i]
		var gain=_ease((view.page_age-.041*i)/.155)*k
		if gain<=.003:continue
		var offset=(1.-_pop((view.page_age-.041*i)/.271))*15.
		var move=hot*(10.+1.8*sin(minf(1.,turning/.248)*PI))
		target.position.x+=move-offset if menu else -move+offset
		var c=target.get_center()
		if hot>.002:
			_feather(RICE[i%3],target.grow_individual(8.,2.,14.,3.),_alpha(PEARL,gain*hot),
				[Vector2(0,.63),Vector2(.11,1),Vector2(.71,.986),Vector2(.93,.91),Vector2(1,.58)])
			_cursor(Vector2(target.position.x+25.,c.y),gain*hot,4.4 if menu else 4.)
		var col=IVORY.lerp(Color("1c1915"),smoothstep(.36,.88,hot))
		var px=34 if menu else 24
		var gap=7. if menu else 1.6
		var x=target.position.x+(49. if menu else 44.)+(0. if menu else 4.*hot)
		_tracked(view.options[i].label,x,c.y-1.,px,_alpha(col,gain),gap,BRUSH if menu else SONG,false,.93*(1.-smoothstep(.33,.69,hot)))
		if menu and view.pick==i and view.options[i].key=="new" and has_save:
			var rem="× 1" if confirm_new else "× 2"
			var p=target.end.x+39.
			_buttonkey(prefs.label("interact"),p,c.y,k,confirm_new)
			_txt(rem,p+17.+_cap_width(prefs.label("interact"),26.)*.5,c.y,19,_alpha(HONEY if confirm_new else PALE,gain),SONG)
			if confirm_new:
				var fraction=1.-clampf((clock-armed_at)/6.,0.,1.)
				_line(p-17.,c.y+20.,p-17.+82.*fraction,c.y+20.,_alpha(GOLD,k),1.66)

func _menu():
	var opening_factor=_pop(elapsed/.61)
	var k=.773+.227*_ease(elapsed/.258)
	_ramp(0.,0.,937.,810.,true,Color(.016,.031,.023,.99),false,.911)
	_wash(HALO,Rect2(-451.,-110.,1742.,1036.),Color(.019,.025,.023,.633))
	_ramp(0,653,1920,157,false,Color(.017,.012,.01,.83),true,1.43)
	_ramp(0,0,1920,85,false,Color(.016,.026,.022,.36),false,1.7)
	_sprig(184.,125.,-1.,k*.86)
	_tracked(book.meta.chapter,330.,123.,24,_alpha(GOLD,k),5.3,SONG,true)
	_sprig(474.,125.,1.,k*.86)
	var nameplate=book.ui.start_title
	for i in nameplate.length():
		var x=150.+i*123.-(1.-opening_factor)*(13.+4.*i)
		var y=233.+[-4.,7.,-11.,5.][i]
		var px=[137,128,134,139][i]
		_txt(nameplate[i],x+1.,y+3.,px,_alpha(DARK,k*.91),BRUSH,true,.9)
		_txt(nameplate[i],x,y+1.,px,_alpha(EDGE,k*.88),BRUSH,true,0.)
		_txt(nameplate[i],x,y-1.,px,_alpha(PAPER,k),BRUSH,true,0.)
	_seal(581.,166.,54.,k)
	var label=book.ui.start_subtitle
	var half=_length(label,PEN,27,3.)*.5+14.
	_tracked(label,333.,343.,27,_alpha(PAPER,k),3.,PEN,true,.69)
	for side in [-1.,1.]:
		_line(333.+side*half,343.,333.+side*(half+56.),343.,_alpha(GOLD,.71*k),1.21)
	_picks(slide(),k)
	var hints=prefs.text(book.ui.hint_controls)
	var px=21
	while px>14 and _width(hints,SONG,px)>1520.:px-=1
	_txt(hints,74.,759.,px,_alpha(PALE,k),SONG)
	_line(79.,727.,661.,727.,_alpha(EDGE,.53*k),.87)
	_tracked(prefs.label("bag")+"  "+heads.bag+" · "+heads.manual,1791.,759.,20,_alpha(PALE,k),.6,SONG,true)

func _hud(k):
	if k<.01:return
	var place=map_record(state.map)
	var task=quest()
	var hot=TASK_RECT.has_point(mouse_pos) and mode=="explore"
	var impulse=1.-_ease(pulse_time/1.35)
	_mist(126.,52.,892.,295.,_alpha(Color("0e0d0a"),.67*k))
	var place_gain=k*smoothstep(1.36,1.81,title_age)
	_tracked(place.banner,50.,44.,36,_alpha(IVORY,place_gain),5.,BRUSH)
	var endx=50.+_length(place.banner,BRUSH,36,5.)+9.
	_seal(endx,28.,27.,place_gain)
	var step=task.step
	var split=51.+_width(step,SONG,18)+12.
	_wash_strip(STROKE,Rect2(-53.,71.,552.,59.),_alpha(SOOT,k*(.52+.21*maxf(impulse,float(hot)))))
	_txt(step,51.,101.,18,_alpha(HONEY,k),SONG)
	_tracked(task.title,split,100.,22,_alpha(IVORY,k),.88,SONG)
	var task_width=_cap_width(prefs.label("task"),24.)
	_keycap(prefs.label("task"),278.+task_width*.5,101.,.90*k,detail or hot,24.)
	_txt("收起" if detail else "详情",286.+task_width,101.,17,_alpha(IVORY,k*.91),PEN,false,.74)
	var bag_hot=POUCH.has_point(mouse_pos) and mode=="explore"
	var bag_width=_cap_width(prefs.label("bag"),24.)
	_keycap(prefs.label("bag"),389.+bag_width*.5,101.,.90*k,bag_hot,24.)
	if bag_hot:
		_wash_strip(STROKE,Rect2(396.,80.,157.,44.),_alpha(SOOT,k*.72))
	_txt(heads.bag+(" · "+heads.manual if bag_hot else ""),397.+bag_width,101.,17,_alpha(IVORY,k*.91),PEN,false,.74)
	if details>.002 and mode=="explore":
		var t=_ease(details)*k
		var rows=_rows(task.detail,22,366.,.73)
		var h=42.+rows.size()*35.
		var a=128.-10.*(1.-_pop(details))
		detail_bounds=Rect2(28.,a,433.,h)
		_wash_strip(WASH,detail_bounds.grow_individual(46.,0.,40.,0.),_alpha(SOOT,.86*t))
		for j in rows.size():
			_tracked(rows[j],51.,a+37.+j*35.,22,_alpha(IVORY,t),.73,SONG)

const PROMPT_CAP=25.
const PROMPT_GAP=55.

func prompt_rect()->Rect2:
	var label=hint(prompt_id)
	if label=="":return Rect2()
	var pin:Vector2=state.anchor
	var player:Vector2=state.get("player_at",pin)
	var width=ceilf(_length(label,SONG,19,.8)+25.+_cap_width(prefs.label("interact"),PROMPT_CAP))
	var right=pin.x>=player.x
	if pin.x+width+PROMPT_GAP>1894.:right=false
	if pin.x-width-PROMPT_GAP<26.:right=true
	var x=pin.x+PROMPT_GAP if right else pin.x-PROMPT_GAP-width
	var y=pin.y+43. if pin.y<87. else pin.y-43.
	if x-48.<player.x and player.x<x+width+48. and absf(y-player.y)<85.:
		y=player.y-96.
	return Rect2(roundf(clampf(x,26.,1894.-width)),roundf(clampf(y-16.,24.,746.)),width,32.)

func _prompt(rect,label,k,live):
	if k<=.002:return
	var pin:Vector2=state.anchor if live else prompt_last.anchor
	var mid=rect.get_center()
	var side=1. if mid.x>pin.x else -1.
	var edge=Vector2(mid.x-side*rect.size.x*.5,mid.y)
	var elbow=Vector2(edge.x-side*15.,edge.y)
	var heat=hover_heat if live else 0.
	var gold=HONEY.lerp(IVORY,heat)
	var line=PackedVector2Array([pin,elbow,edge])
	draw_polyline(line,_alpha(SOOT,.82*k),3.8,true)
	draw_polyline(line,_alpha(gold,k),1.6,true)
	draw_circle(pin,7.,_alpha(SOOT,.85*k))
	draw_arc(pin,5.5,0.,TAU,32,_alpha(gold,k),1.5,true)
	draw_circle(pin,3.1+heat,_alpha(Color("f46539"),k))
	_cut(rect.grow(1.),4.,_alpha(gold,.76*k))
	_cut(rect,4.,_alpha(Color("182322"),.93*k))
	var cap=_cap_width(prefs.label("interact"),PROMPT_CAP)
	_keycap(prefs.label("interact"),rect.position.x+5.+cap*.5,mid.y,k,heat>.55,PROMPT_CAP)
	_tracked(label,rect.position.x+cap+13.,mid.y-1.,19,_alpha(IVORY,k),.8,SONG,false,0.)

# A small, asymmetric bamboo silhouette at the trailing end of the wash.
# Pressure tapers toward the narrow tips. Leave the centre clear for type.
func _paper_tail(y,k):
	var tint=Color("100f0b")
	var o=Vector2(1523.,y+162.)
	var p=o+Vector2(33.,-72.)
	var q=p+Vector2(54.,-48.)
	draw_polyline(PackedVector2Array([o,p,q,q+Vector2(47.,-17.)]),_alpha(tint,.32*k),3.1,true)
	draw_polyline(PackedVector2Array([p,p+Vector2(-5.,-33.),p+Vector2(-19.,-58.)]),_alpha(tint,.29*k),2.,true)
	for b in [[26,-60,8,-140,5.1],[30,-84,61,-133,6.2],[34,-76,87,-89,10.4],
			  [76,-108,91,-149,4.7],[85,-118,141,-109,8.1],[91,-119,124,-75,7.9],
			  [81,-107,90,-58,6.3],[44,-83,42,-19,6.6],[42,-81,76,-41,6.8],
			  [29,-92,-12,-120,5.3],[105,-129,142,-151,5.4],[107,-127,160,-122,4.9]]:
		var tip=o+Vector2(b[2],b[3])
		_leaf(o+Vector2(b[0],b[1]),tip,b[4],_alpha(tint,k*(.26+.013*b[4])))
	for j in 15:
		var x=596.+fposmod(j*217.16,642.)
		var t=10.+sin(j*2.6)*9.
		var offset=y+(t if j%2 else 207.-t)
		_leaf(Vector2(x,offset),Vector2(x+118.+cos(j*3.72)*175.,offset+sin(j*5.17)*2.91),
			.73+fposmod(j*19.75,2.31),_alpha(tint,k*.39))

func _dialogue(view,k):
	if k<=.002:return
	var well=view.mode=="well"
	var shift=14.*(1.-_pop(view.age/.257))+(tail*7. if mode=="explore" else 0.)
	var base=BODY_RECT
	base.position.y+=shift
	_ramp(0.,404.,1920.,406.,false,Color(.024,.014,.008,.43*k),true,1.86)
	# Broad, warm diluted ink. The dry outer strokes deliberately end at
	# different places, letting paving and leaves show through the fibres.
	_wash_strip(WASH,base.grow_individual(29.,7.,43.,2.),_alpha(Color("211d18"),.73*k))
	_wash_strip(DRY,base.grow_individual(-75.,-8.,11.,-5.),_alpha(Color("171511"),.39*k))
	_wash_strip(STROKE,Rect2(356.,base.position.y+4.,743.,15.),_alpha(SOOT,.37*k))
	_wash_strip(DRY,Rect2(887.,base.end.y-18.,692.,13.),_alpha(SOOT,.51*k))
	_paper_tail(base.position.y,k)
	var center=406.-13.*(1.-_pop(view.age/.257))
	if well:
		_coin_art(center,639.+shift,k,1.18)
	elif view.speaker=="rubbing":
		_rubbing_art(Vector2(center,620.+shift),1.13,k)
	else:
		var art=portraits[view.speaker]
		var cat=view.speaker=="temple_cat"
		var factor=minf((276. if cat else 288.)/art.get_height(),(228. if cat else 286.)/art.get_width())
		var px=(art.get_size()*factor).round()
		var box=Rect2(round(center-px.x*.5),round(757.+shift-px.y),px.x,px.y)
		_mist(center,box.get_center().y+22.,px.x*1.69,px.y*1.51,_alpha(SOOT,.39*k))
		var hem=[Vector2(0,1),Vector2(.82,1),Vector2(.93,.90),Vector2(1.,0.)]
		_feather(art,Rect2(box.position+Vector2(4,5),px),Color(.028,.018,.013,.447*k),hem,true)
		_feather(art,box,_tone(k),hem,true)
	var caption=book.dialogues[view.speaker].name if not well else book.dialogues.temple_cat.choices[0].reward_item
	var width=maxf(211.,_length(caption,BRUSH,33,3.)+82.)
	var plate=Rect2(center-width*.5,728.+shift,width,60.)
	draw_set_transform(plate.get_center(),-.037)
	_wash_strip(RICE[2],Rect2(-width*.60,-26.,width*1.23,53.),_alpha(Color("070606"),k))
	_wash_strip(DRY,Rect2(-width*.46,-22.,width*1.15,32.),_alpha(Color("070606"),k*.91))
	_wash_strip(STROKE,Rect2(-width*.52,12.,width*1.05,15.),_alpha(Color("100e0c"),k*.87))
	for j in 7:
		var l=width*(.16+.062*j)
		var b=Vector2(-l-5.,22.-float(j)*7.)
		_leaf(b,Vector2(width*(.61-.026*j),b.y+sin(j*3.43)*6.),2.2,_alpha(Color("0b0806"),k*.72))
	draw_set_transform(Vector2.ZERO)
	_tracked(caption,center,756.+shift,33,_alpha(IVORY,k),3.,BRUSH,true,.557)
	var shade=(.65+.35*_ease(view.page_age/.13))*k
	var limit=933.
	var rows=_rows(view.text,28,limit,1.1)
	var hint_rule=view.speaker in ["swordsman","wenyan"] and view.mode=="talk" and view.text==book.dialogues[view.speaker].choices[0].reply[-1]
	var y=666.-float(rows.size()-1)*19.-(12. if hint_rule else 0.)
	_ink_text(view.text,582.,y+shift,28,1.1,shade,view.shown,limit)
	if hint_rule:
		_tracked(prefs.text("切磋要诀　白光、红光临身按 {parry} 卸势，金光按 {dash} 闪避，剑气按 {taiji} 弹回。"),584.,716.+shift,21,_alpha(Color("f6d396"),shade),1.,PEN)
	if not view.options.is_empty():
		_picks(view,k)
		if has_back_link(view.options):
			var label=_alpha(HONEY if FAREWELL_RECT.has_point(mouse_pos) else PEARL,.84*k)
			_txt("Esc",1430.,733.+shift,16,label,SONG)
			_tracked("返回",1473.,733.+shift,19,label,1.,PEN)
	elif view.shown>=view.text.length():
		var a=Vector2(1502.,731.+shift+2.2*sin(clock*3.9))
		var hue=_alpha(IVORY,k*(.81+.17*sin(clock*3.9)))
		draw_polyline(PackedVector2Array([a+Vector2(-9,-4),a+Vector2(0,4),a+Vector2(9,-4)]),hue,2.8,true)

func _small_talk():
	var p=chatter.at
	var t=chatter.t
	var k=.83*smoothstep(0.,.28,t)*(1.-smoothstep(1.58,2.18,t))
	var w=_length(chatter.line,SONG,19,.61)
	var x=clampf(p.x,42.+w*.5,1878.-w*.5)
	var y=clampf(p.y-21.-t*6.,157.,694.)
	if prompt_visible() and prompt_rect().grow(33.).intersects(Rect2(x-w*.5,y-16.,w,32.)):y-=49.
	_mist(x,y,w*1.61+67.,67.,_alpha(SOOT,k*.81))
	_tracked(chatter.line,x,y,19,_alpha(IVORY,k),.61,SONG,true,.82)
	for i in 2:draw_circle(Vector2(x-w*.5-9.-6.*i,y+4.+6.*i),2.-i*.6,_alpha(PAPER,k*.73))

func _area():
	var place=map_record(title_id)
	var label=place.name if title_id in ["ridge","trail","cliff"] else place.banner
	var k=minf(_ease(title_age/.23),_ease((1.62-title_age)/.49))
	var y=98.+12.*(1.-_pop(title_age/.37))
	var gap=4.+(1.-k)*6.
	var x=1812.-_length(label,BRUSH,46,gap)
	_wash(SWIPE,Rect2(x-110.,y-74.,2045.-x,144.),_alpha(DARK,k*.71))
	_tracked(label,x,y-3.,46,_alpha(PAPER,k),gap,BRUSH,false,.61)
	_seal(1828.,y-26.,37.,k)
	_sprig(x-17.,y+9.,-1.,k*.75)

func _notice():
	var k=minf(_ease(memo_age/.144),_ease((memo_duration-memo_age)/.354))
	var rows=_rows(memo,24,954.,1.35)
	var w=0.
	for row in rows:w=maxf(w,_length(row,SONG,24,1.35))
	var width=maxf(281.,w+176.)
	var height=38.+rows.size()*39.
	var y=696.+11.*(1.-_pop(memo_age/.215))
	var rect=Rect2(960.-width*.5,y-height*.5,width,height)
	_wash_strip(STROKE if rows.size()==1 else WASH,rect.grow(7.),_alpha(SOOT,k*.84))
	for j in rows.size():
		_tracked(rows[j],960.,y-1.+(j-(rows.size()-1)*.5)*37.,24,_alpha(PAPER,k),1.35,SONG,true,.8)

func _result(view,k):
	var title=book.ui.duel_win_title if view.success else book.ui.duel_lose_title
	var y=(1.-_pop(view.age/.382))*-21.
	_ramp(0.,0.,1920.,488.,false,Color(.011,.014,.015,.419*k),false,1.36)
	_wash(SWIPE,Rect2(611.,68.+y,698.,220.),_alpha(Color("0e1816"),.91*k))
	_tracked(title,960.,149.+y,65,_alpha(PAPER,k),9.,BRUSH,true)
	var endx=960.+_length(title,BRUSH,65,9.)*.5+14.
	_seal(endx,112.+y,39.,k)
	if view.success:
		_tracked(book.ui.duel_ranks[view.grade],960.,220.+y,32,_alpha(HONEY,k),7.,SONG,true,.875)
		for side in [-1.,1.]:_sprig(960.+side*95.,225.+y,side,k*.93)
	else:
		_wash_strip(DRY,Rect2(915.,216.+y,90.,8.),_alpha(GOLD,k*.74))

