extends "res://code/folio.gd"

# Do not reuse the warning colours for a resource. A sliver of qi is
# still white. The short traces left by losses never cover the live edge.
const BLOOD=Color("bd3225")
const BREATH=Color("faf8ef")
const QI=Color("8fc9d6")
const POISE=Color("f1c77d")
const GLAZE=Color("b1e6d8")
const CAST=preload("res://code/cast.gd")
const FORMS=preload("res://assets/ui/sword_forms.svg")
const TECHNIQUES=["退亦有方","太极卸劲","踏浪惊鸿","万剑朝宗"]

func _warm_combat_type():
	_txt("青萍玄岳残红闻砚沈霜",128.,118.,30,IVORY,BRUSH)
	_txt("真气盾剩余一二三四刃连斩出畏之执讯连连破势剑心通明飞光掠影一剑开天"+"".join(TECHNIQUES),120.,137.,18,IVORY,SONG)
	_txt("0123456789.  秒",120.,153.,18,IVORY,SONG)
	_txt("卸势宽松助战闪避金招红招剑气太极",120.,177.,18,IVORY,SONG)
	_txt("退亦有方真气盾破护体",171.,269.,44,IVORY,BRUSH)
	for id in ["attack","attack_alt","interact","art","taiji","taiji_alt","parry","guard","dash","flight","ultimate"]:
		_txt(prefs.label(id),141.,253.,21,IVORY)

func _meter(x,y,w,h,level,previous,ink,k):
	var n=w*clampf(level,0.,1.)
	var old=w*clampf(previous,0.,1.)
	var box=Rect2(x,y,w,h)
	_wash(DRY,box.grow_individual(25.,4.,28.,5.),_alpha(Color("100e0e"),.96*k))
	draw_rect(box,_alpha(Color("241f1d"),.89*k))
	# A dry brush is sampled in the coordinates of the full bar. Grain
	# stays put when a blow knocks off part of the wash.
	if old>n+.01:
		draw_rect(Rect2(x+n,y,old-n,h),_alpha(ink.lerp(IVORY,.44),k*.55))
	if n<=0.:return
	n=maxf(1.,n)
	draw_rect(Rect2(x,y,n,h),_alpha(ink,k))
	draw_texture_rect_region(DRY,Rect2(x,y-h*.27,n,h*1.43),Rect2(0.,0.,DRY.get_width()*n/w,DRY.get_height()),_alpha(ink,k*.56))
	var l=minf(n,h*1.4)
	_leaf(Vector2(x-l*.86,y+h*.88),Vector2(x+l,y+h*.36),h*.34,_alpha(ink,k))
	if n>=w-1.:
		_leaf(Vector2(x+n-l,y+h*.6),Vector2(x+n+l*.98,y-h*.09),h*.29,_alpha(ink,k))
	if n<w-1.:
		_line(x+n+1.,y-1.,x+n-1.,y+h+1.,_alpha(BREATH,k*.83),1.25)
	if ink==BLOOD:
		draw_texture_rect_region(DRY,Rect2(x,y,n,h*.39),Rect2(0.,0.,DRY.get_width()*n/w,DRY.get_height()),_alpha(Color("f67b55"),.41*k))

# Each pair belongs to one sword. The separate row over the ultimate
# survives even when every returning sword has left the shoulder.
func _six(at,level,lit,k):
	var col=GLAZE if lit else PAPER
	for i in 6:
		var root=at+Vector2(i*10.+floorf(i*.5)*6.-34.,0.)
		var u=Vector2(6.,-11.)
		_line(root.x,root.y,root.x+u.x,root.y+u.y,_alpha(DARK,k*.88),5.)
		_leaf(root,root+u,2.45,_alpha(col,k*(1. if i<level else .28)))

func _technique(at,slot,key,cd,active,ready,title,k):
	var p=at+Vector2(0.,-3. if active else 0.)
	var src=Rect2(288.*slot,0.,288.,288.)
	var span=[67.,59.,63.,71.][slot]
	var box=Rect2(p-Vector2.ONE*span*.5,Vector2.ONE*span)
	var shade=GLAZE if active else PAPER
	if slot==3 and ready:
		draw_set_transform(p,-.32)
		_wash_strip(DRY,Rect2(-54.,-22.,106.,45.),_alpha(CINNABAR,.96*k))
		_leaf(Vector2(-29.,29.),Vector2(49.,2.),5.8,_alpha(CINNABAR,.81*k))
		draw_set_transform(Vector2.ZERO)
	draw_texture_rect_region(FORMS,Rect2(box.position+Vector2(1.,2.),box.size),src,_alpha(DARK,k))
	draw_texture_rect_region(FORMS,box,src,_alpha(shade,k*(1. if ready or active else .34)))
	if cd>0. and not active:
		var max_cd=[CAST.ART_COOLDOWN,CAST.VORTEX_COOLDOWN,CAST.Flight.PASS_CD][slot]
		var part=clampf(cd/max_cd,0.,1.)
		var crop=Rect2(box.position+Vector2(0.,span*part),Vector2(span,span*(1.-part)))
		var uv=Rect2(src.position+Vector2(0.,288.*part),Vector2(288.,288.*(1.-part)))
		if part<.999:draw_texture_rect_region(FORMS,crop,uv,_alpha(shade,.63*k))
		_wash_strip(DRY,Rect2(at.x-42.,at.y-13.,84.,30.),_alpha(SOOT,k*.83))
		_txt("%.1f"%maxf(.1,cd),at.x,at.y,21,_alpha(IVORY,k),SONG,true,.96)
	var px=21
	while px>12 and _width(key,SONG,px)>105.:px-=1
	_txt(key,at.x,at.y+39.,px,_alpha(shade,k),SONG,true,.9)
	_tracked(title,at.x,at.y+65.,18,_alpha(IVORY,k*(.96 if ready or active else .72)),1.,SONG,true,.93)

func _skills(data,y,k):
	var flight=data.get("flight",false)
	var start=1810.-116.*(1+2*int(flight))
	var span=1810.-start+264.
	_mist((1810.+start)*.5,y+26.,span*1.23,203.,_alpha(DARK,k*.78))
	var at=Vector2(start,y)
	_technique(at,0,prefs.label("art"),data.art_cool,data.art_step>=0,data.art_cool<=0.,TECHNIQUES[0],k)
	at.x+=116.
	_technique(at,1,prefs.text("{taiji} / {taiji_alt}"),data.cool,data.vortex>0.,data.cool<=0.,TECHNIQUES[1],k)
	if not flight:return
	var lit=data.get("heart",0.)>0.
	var level=data.get("force",0)
	var move=data.get("flight_move","")
	var cd=data.get("flight_cd",0.)
	at.x+=116.
	_technique(at,2,prefs.label("flight"),cd,move in ["pass","dive","cross","lift"],cd<=0. and (not lit or level>0),"飞光掠影" if lit else TECHNIQUES[2],k)
	at.x+=116.
	_technique(at,3,prefs.label("ultimate"),0.,move in ["gather","fall"],lit or level==6,"一剑开天" if lit else TECHNIQUES[3],k)
	_six(at-Vector2(0.,38.),level,lit,k)
	if lit and move!="fall":
		_txt("剑心通明  %.1f"%data.heart,at.x-118.,at.y-46.,18,_alpha(GLAZE,k),SONG,true,.96)

func _blade_meter(data,y,k):
	var x=56.
	var charge=clampf(data.charge_value,0.,3.)
	var mask=data.get("docked",0)
	var count=mini(data.charge_limit,floori(charge+.000001))
	var suspended=data.suspended>=0
	var engraving=Vector2(x+83.,y-17.)
	_mist(x+122.,y+4.,526.,127.,_alpha(SOOT,.69*k))
	_tracked(progress.sword,x,y-28.,30,_alpha(IVORY,k),3.,BRUSH,false,.94)
	if suspended or charge>0.:
		for i in (3 if suspended else data.charge_limit):
			var low=engraving+Vector2(19.*i,0.)
			var axis=Vector2(15.,-25.)
			var solid=not suspended or mask & (1<<i)
			var tone=GLAZE if i<count else PEARL
			var a=k*(1. if solid else .21)
			_leaf(low,low+axis,2.3,_alpha(tone,a*.82))
			_line(low.x-.5,low.y,low.x+15.,low.y-25.,_alpha(tone,a*.72),.96)
			_leaf(low+Vector2(-3.,-7.),low+Vector2(10.,-1.),1.27,_alpha(tone,a))
			var pct=clampf(charge-i,0.,1.)
			if pct>0. and solid:
				_leaf(low,low+axis*pct,3.6,_alpha(GLAZE,k))
				if pct>=.999:_line(low.x,low.y,low.x+15.,low.y-25.,_alpha(Color.WHITE,k),1.85)
	var hint=""
	if charge>.01:hint=["引剑","一刃","二刃","三刃"][count]
	if data.chain>=0:hint="连斩  "+["一","二","三","四"][data.chain]
	if data.art_step>=0:hint="出畏之" if data.art_step==0 else "执讯连连"
	_txt(hint,x+164.,y-26.,18,_alpha(PEARL,k),SONG,false,.94)
	_meter(x,y,301.,12.,data.hp*.01,_old_hp*.01,BLOOD,k)
	_meter(x,y+21.,259.,5.,data.qi*.01,_old_qi*.01,BREATH,k)
	if data.shield>0.:
		var top=y-65.
		_mist(x+127.,top,396.,56.,_alpha(SOOT,k*.63))
		_txt("真气盾  %d"%ceili(data.shield),x,top,18,_alpha(GLAZE,k),SONG,false,.92)
		_meter(x+105.,top-2.,93.,4.,data.shield/CAST.SHIELD_MAX,0.,GLAZE,k)
		_txt("%.1f 秒"%maxf(.1,data.shield_time),x+218.,top,18,_alpha(IVORY,k),SONG,false,.92)

func _practice(data,k):
	if data.map not in ["ridge","cliff"] and data.shield_time<=0. and data.charge_value<=0. and data.art_step<0 and data.chain<0 and data.cool<=0. and data.heart<=0. and data.flight_cd<=0. and data.flight_move=="":
		if data.hp<99.9:_meter(54.,760.,229.,9.,data.hp*.01,data.hp*.01,BLOOD,k)
		return
	_blade_meter(data,733.,k)
	_skills(data,699.,k)
	_special(data,k)

func _special(data,k):
	var pos:Vector2=data.get("foe_at",Vector2(960.,390.))
	pos.x=clampf(pos.x,123.,1797.)
	pos.y=clampf(pos.y-43.,132.,667.)
	if data.get("broken",false):
		var close=data.get("can_finish",false)
		var a=(.88+.12*sin(clock*6.6))*k
		_mist(pos.x,pos.y,183.,76.,_alpha(Color("160f07"),a*.86))
		if close:_keycap(prefs.label("interact"),pos.x-33.-_cap_width(prefs.label("interact"),25.)*.5,pos.y,k,true,25.)
		_tracked("处决" if close else "气竭",pos.x+(9. if close else 0.),pos.y-2.,31,_alpha(Color("ffe48c"),a),2.,BRUSH,true,.92)
		var tip=pos+Vector2(0.,26.)
		_leaf(tip,tip+Vector2(0.,-12.),4.2,_alpha(POISE,a))
	elif data.get("warning",-1)>=0 and not data.has("lesson"):
		var id=data.warning
		var tone=[IVORY,Color("ff7552"),Color("ffd052"),QI][id]
		var caption=prefs.text(["{parry} / {guard}  卸势","红招  {parry} / {guard}  卸势","金招  {dash}  闪避","剑气  {taiji} / {taiji_alt}  太极"][id])
		var a=k*smoothstep(0.,.17,data.get("windup",1.))
		_mist(pos.x,pos.y,_width(caption,SONG,18)+95.,53.,_alpha(SOOT,a*.72))
		_tracked(caption,pos.x,pos.y-1.,18,_alpha(tone,a*.87),1.,PEN,true,.69)
	var age=data.get("glyph_age",20.)
	if age>=.71:return
	var word=data.get("glyph","")
	var strong=word=="卸"
	var fade=.88*k*(1.-smoothstep(.24,.68,age))
	var t=1.-_pop(age/.213)
	var anchor:Vector2=data.get("event_at",Vector2(960.,400.))
	var side=1. if anchor.x>pos.x else -1.
	anchor.x=clampf(anchor.x+side*(113. if strong else 93.),158.,1762.)
	anchor.y=clampf(anchor.y-88.-age*32.,176.,622.)
	if data.get("suspended",-1)>=0 and not strong:anchor.y-=57.
	draw_set_transform(anchor,-.095 if strong else -.044,Vector2.ONE*(.76+t*.166))
	# A soft ink pool with a scattering of dry tips. Keep the full glyph
	# silhouette readable throughout hit stop, even on bright paving.
	var width=211. if strong else word.length()*48.+124.
	_mist(0.,0.,width,159. if strong else 100.,_alpha(Color("170f0c"),.84*fade))
	if strong:
		_leaf(Vector2(-82.,38.),Vector2(68.,-39.),24.,_alpha(SOOT,.49*fade))
		_leaf(Vector2(-64.,39.),Vector2(35.,-44.),23.,_alpha(SOOT,.48*fade))
		_leaf(Vector2(-51.,34.),Vector2(68.,23.),8.,_alpha(CINNABAR,.97*fade))
		_leaf(Vector2(-53.,35.),Vector2(39.,38.),2.,_alpha(CINNABAR,.84*fade))
		_leaf(Vector2(-13.,29.),Vector2(84.,18.),1.3,_alpha(CINNABAR,.94*fade))
		for i in 23:
			var m=fposmod(i*8.234,1.)
			var v=Vector2(cos(i*2.43)*(.58+m*.72)*85.,sin(i*2.43)*(44.+m*16.))
			draw_circle(v,.8+3.47*m*m,_alpha(CINNABAR if i%6==1 else SOOT,.81*fade),true,-1.,true)
	_tracked(word,0.,-3.,104 if strong else 44,_alpha(Color("ffe8ae") if strong else IVORY,fade),2.,BRUSH,true,.9)
	draw_set_transform(Vector2.ZERO)

func _record_line(data):
	var sec=floori(data.seconds)
	return "用时 %02d:%02d　·　卸势 %d 次　·　完美闪避 %d 次"%[floori(sec/60.),sec%60,data.parries,data.dodges]

func _inscription(data,k):
	var age=data.finish_age
	var stamp=age>=0.
	var a=k
	if stamp:a*=smoothstep(.16,.41,age)*(1.-smoothstep(1.54,1.79,age))
	else:a*=smoothstep(0.,.09,data.seconds)*(1.-smoothstep(.56,.80,data.seconds))
	if a<.002:return
	var title=("承让" if data.victory else "胜负已分") if stamp else "试剑"
	var y=197.+(1.-a)*9.
	_wash(SWIPE,Rect2(622.,y-99.,676.,198.),_alpha(Color("14191a"),a*.76))
	if stamp:_wash_strip(STROKE,Rect2(748.,y-52.,424.,104.),_alpha(CINNABAR,.88*a))
	_tracked(title,960.,y-6.,64,_alpha(PAPER,a),9.,BRUSH,true,.71)
	_seal(969.+_length(title,BRUSH,64,9.)*.5,y-34.,35.,a)
	if stamp:
		_mist(960.,y+55.,697.,63.,_alpha(SOOT,.67*a))
		_tracked(_record_line(data),960.,y+53.,19,_alpha(IVORY,a),1.,SONG,true,.79)

const LESSON_SEALS=preload("res://assets/ui/lesson_seals.png")

func _lesson(data,k):
	var cue=data.lesson
	if not cue.has("hand"):return
	for point in cue.lights:
		if cue.thread:draw_line(point,cue.hand,_alpha(HONEY,.83*k),1.6,true)
		_mist(point.x,point.y,73.,46.,_alpha(HONEY,.7*k))
		draw_circle(point,4.,_alpha(IVORY,k))
	if cue["keys"].is_empty() and cue.mark=="":return
	var body=data.player_at
	var side=-1. if data.foe_at.x>=body.x else 1.
	var anchor=body.clamp(Vector2(130.,145.),Vector2(1790.,631.))
	var best=-INF
	for offset in [Vector2(side*140.,-24.),Vector2(side*139.,86.),Vector2(-side*140.,-24.),Vector2(0.,-195.)]:
		var p=body+offset
		if not Rect2(130.,145.,1660.,486.).has_point(p):continue
		var edge=Geometry2D.get_closest_point_to_segment(p,cue.hand,cue.tip)
		var score=minf(123.,minf(p.distance_to(edge),p.distance_to(data.foe_at)))-offset.length()*.3
		if score>best:
			best=score
			anchor=p
	if cue.mark!="":
		_seal(anchor.x-24.,anchor.y-24.,48.,k)
		_txt(cue.mark,anchor.x,anchor.y,28,_alpha(IVORY,k),BRUSH,true)
		return
	var pulse=pow(maxf(0.,cos(cue.time*TAU)),6.)
	for i in cue["keys"].size():
		var p=anchor+Vector2((i-(cue["keys"].size()-1)*.5)*84.,0.)
		var label=cue["keys"][i]
		var strength=k if cue.now else .48*k
		var radius=35.+(0. if cue.hold else pulse*4.)
		var stamp=0 if label=="R" else 1 if label=="E" else 2
		if cue.hold and cue.fill>0. and cue.fill<1.:p.y+=6.
		var extent=Vector2(radius*1.88,radius*1.88)
		if label.length()>1:extent.x*=minf(1.55,1.+label.length()*.1)
		draw_texture_rect_region(LESSON_SEALS,Rect2(p-extent,extent*2.),Rect2(stamp*256,0,256,256),_alpha(Color.WHITE,strength))
		if cue.hold and cue.fill>0.:
			draw_arc(p,radius+10.,-PI*.5,TAU*cue.fill-PI*.5,72,_alpha(HONEY,strength),4.,true)
		if stamp<2:continue
		var size=42
		while size>12 and _length(label,SONG,size,0.)>60.:size-=1
		_txt(label,p.x,p.y,size,_alpha(IVORY,strength),SONG,true)

func _duel(data,k):
	if k<=.003:return
	var rise=(1.-_pop(_duel_age/.316))*-23.
	_wash_strip(STROKE,Rect2(855.,5.+rise,210.,51.),_alpha(SOOT,.66*k))
	_tracked(book.dialogues[opponent(data.map)].name,960.,29.+rise,30,_alpha(IVORY,k),6.,BRUSH,true,.92)
	_meter(716.,53.+rise,488.,10.,data.enemy_hp*.01,_old_enemy_hp*.01,BLOOD,k)
	_meter(730.,70.+rise,460.,4.,data.posture*.01,_old_posture*.01,BREATH,k)
	if data.broken:
		_wash_strip(DRY,Rect2(908.,77.+rise,104.,28.),_alpha(CINNABAR,k))
		_tracked("破势",960.,90.+rise,18,_alpha(BREATH,k),3.,SONG,true,.91)
	_blade_meter(data,733.-rise,k)
	if data.has("lesson"):
		if data.lesson.skills:_skills(data,699.-rise,k)
		_lesson(data,k)
		return
	_skills(data,699.-rise,k)
	_inscription(data,k)
	if data.finish_age>=0.:return
	_special(data,k)
	if bark_age<1.83 and not bark_text.is_empty():
		var a=k*minf(_ease(bark_age/.087),_ease((1.83-bark_age)/.35))
		var w=maxf(263.,_width(bark_text,SONG,25)+145.)
		_mist(960.,688.,w*1.48,101.,_alpha(SOOT,.77*a))
		_tracked(bark_text,960.,686.,24,_alpha(IVORY,a),1.64,SONG,true,.84)
