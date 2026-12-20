extends "res://code/folio.gd"

# Paper, mineral blue, unbleached gold. The bars share one tapered UV space,
# so a wounded bar keeps its grain and the trailing chip never changes scale.
const VITAL=Color("fff9e7")
const QI=Color("8fc9d6")
const POISE=Color("f1c77d")
const HOT=Color("ff8263")
const RING=Color("f6e7c5")
const GLAZE=Color("a6f4df")
const CAST=preload("res://code/cast.gd")

func _warm_combat_type():
	_txt("真气盾剩余一二三四刃已引剑连斩退亦有方无名剑法太极卸劲响护体",120.,137.,19,IVORY,SONG)
	_txt("0123456789.  秒",120.,153.,18,IVORY,SONG)
	_txt("卸势宽松助战闪避金招红招剑气太极",120.,177.,18,IVORY,SONG)
	_txt("退",171.,230.,39,IVORY,BRUSH)
	_txt("退亦有方真气盾破护体",171.,269.,44,IVORY,BRUSH)
	_txt("出畏之执讯连连　01234 / 刃",171.,301.,19,IVORY,SONG)
	for id in ["attack","attack_alt","interact","art","taiji","taiji_alt","parry","guard","dash"]:
		_keycap(prefs.label(id),141.,253.,1.,false,24.)

func _art_mark(data,at,k):
	var cd=data.get("art_cool",0.)
	var step=data.get("art_step",-1)
	var active=step>=0
	var tone=GLAZE if active else RING
	_mist(at.x,at.y+14.,237.,174.,_alpha(SOOT,k*.69))
	_gem(at.x,at.y,46.,_alpha(Color("101519"),k*.84))
	_gem(at.x,at.y,43.,_alpha(tone,k*(.34 if cd>0. else .9)),false,1.6)
	if cd>0.:
		var turns=[Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP]
		for i in 4:
			var portion=clampf((1.-cd/CAST.ART_COOLDOWN)*4.-i,0.,1.)
			if portion>.001:draw_line(at+turns[i]*43.,at+turns[i].lerp(turns[i+1],portion)*43.,_alpha(GLAZE,k),2.5,true)
	if cd>0. and not active:
		_txt("%.1f"%maxf(.1,cd),at.x,at.y-1.,25,_alpha(IVORY,k),PEN,true,.9)
	else:
		_txt("退",at.x,at.y-3.,39,_alpha(tone,k),BRUSH,true,.73)
	if active:
		for i in 3:
			var p=at+Vector2(-17.+17.*i,-52.)
			_leaf(p-Vector2(6.,-2.),p+Vector2(6.,2.),3.,_alpha(GLAZE,k*(1. if i<=step else .36)))
	_keycap(prefs.label("art"),at.x-46.,at.y+26.,k,active,24.)
	_tracked("退亦有方",at.x,at.y+59.,19,_alpha(IVORY,.96*k),2.,PEN,true,.8)

func _meter(x,y,w,h,level,previous,ink,k):
	var box=Rect2(x,y,w,h)
	var p=clampf(level,0.,1.)
	var tail_p=clampf(previous,0.,1.)
	_wash(DRY,box.grow_individual(13.,4.,14.,4.),_alpha(Color("0b0a0a"),.76*k))
	var skew=minf(6.,h*.4)
	var pts=PackedVector2Array([Vector2(x-skew,y),Vector2(x+w+skew,y),Vector2(x+w-skew,y+h),Vector2(x+skew,y+h)])
	draw_colored_polygon(pts,_alpha(Color("262628"),k*.88))
	if tail_p>p+.001:
		draw_rect(Rect2(x,y,w*tail_p,h),_alpha(Color("df7e50"),.87*k))
	if p<=.0001:return
	var right=x+w*p
	# Below a few hit points the beveled ends must still leave a
	# strictly positive bottom edge or the quadrilateral crosses itself.
	var tip=minf(skew*smoothstep(0.,9.,right-x),(right-x)*.44)
	pts[0].x=x-tip
	pts[1].x=right+tip
	pts[2].x=right-tip
	pts[3].x=x+tip
	var a=_alpha(ink,k)
	var b=_alpha(ink.darkened(.165),k)
	draw_polygon(pts,PackedColorArray([a,a,b,b]))
	var hi=minf(1.,w*p/12.)
	draw_texture_rect_region(DRY,Rect2(x,y-1.,w*p,h*.78),Rect2(0.,0.,DRY.get_width()*p,DRY.get_height()),_alpha(IVORY,.48*k*hi))
	if p<.997:_line(right+tip,y,right-tip,y+h,_alpha(IVORY,.86*k),1.2)

func _flourish(origin:Vector2,side,k):
	# A small rolled cloud, drawn in one descending and two lighter strokes.
	draw_set_transform(origin,0.,Vector2(side,1.))
	for n in 3:
		var strand=PackedVector2Array()
		for i in 19:
			var t=float(i)/18.
			var start=Vector2(-13.+n*7.,6.+n*3.)
			var bend=Vector2(7.+n*3.,8.+n*2.)
			var rise=Vector2(9.+n*5.,-24.+n*8.)
			var end=Vector2(36.+n*5.,-9.+n*3.)
			strand.append(start.bezier_interpolate(bend,rise,end,t))
		draw_polyline(strand,_alpha(RING,k*[.75,.54,.36][n]),[2.1,1.42,1.][n],true)
	draw_arc(Vector2(11.,-8.),5.3,-1.08,3.91,16,_alpha(RING,k*.73),1.5,true)
	_leaf(Vector2(12.,3.),Vector2(33.,-4.),2.37,_alpha(RING,k*.7))
	draw_set_transform(Vector2.ZERO)

func _taiji(center:Vector2,r:float,rotation_angle:float,k:float):
	var light=_alpha(IVORY,k)
	var black=_alpha(Color("242224"),k)
	draw_set_transform(center,rotation_angle)
	draw_circle(Vector2.ZERO,r,black,true,-1.,true)
	draw_arc(Vector2.ZERO,r*.5,-PI*.5,PI*.5,24,light,r,true)
	draw_circle(Vector2(0.,-r*.5),r*.51,light,true,-1.,true)
	draw_circle(Vector2(0.,r*.5),r*.51,black,true,-1.,true)
	draw_circle(Vector2(0.,-r*.5),r*.15,black,true,-1.,true)
	draw_circle(Vector2(0.,r*.5),r*.15,light,true,-1.,true)
	draw_set_transform(Vector2.ZERO)

func _skill_mark(data,at,k):
	var cd=data.get("cool",0.)
	var fill=data.get("cool_fraction",0.)
	var active=data.get("vortex",0.)>0.
	_mist(at.x-20.,at.y+15.,300.,174.,_alpha(SOOT,k*.681))
	_gem(at.x,at.y,46.,_alpha(Color("100f11"),k*.83))
	_gem(at.x,at.y,43.,_alpha(POISE if active else IVORY,(.30 if cd>0. else .86)*k),false,1.6)
	_taiji(at,21.,-.43+clock*(3.7 if active else .17),k*(.084 if cd>0. and not active else 1.))
	if cd>0.:
		var marks=PackedVector2Array([Vector2.UP,Vector2.RIGHT,Vector2.DOWN,Vector2.LEFT,Vector2.UP])
		for i in 4:
			var portion=clampf((1.-fill)*4.-i,0.,1.)
			if portion>.001:draw_line(at+marks[i]*43.,at+marks[i].lerp(marks[i+1],portion)*43.,_alpha(POISE,k),2.6,true)
		if not active:_txt("%.1f"%maxf(.1,cd),at.x,at.y-1.,25,_alpha(IVORY,k),PEN,true,.9)
	_keycap(prefs.label("taiji"),at.x-45.,at.y+26.,k,active,24.)
	_keycap(prefs.label("taiji_alt"),at.x+45.,at.y+26.,k,active,24.)
	_tracked("太极卸劲",at.x,at.y+59.,19,_alpha(IVORY,.96*k),2.,PEN,true,.8)

func _blade_meter(data,y,k):
	var charge=clampf(data.get("charge_value",0.),0.,3.)
	var x=133.
	_mist(x+82.,y-2.,705.,230.,_alpha(SOOT,k*.72))
	_mist(x-45.,y+6.,104.,104.,_alpha(SOOT,.84*k))
	# Broken brush circle around the blade rather than a frame round the bars.
	var center=Vector2(x-45.,y+6.)
	for j in 3:
		var start=[-2.74,-1.53,.30][j]
		draw_arc(center,29.+j*1.91,start,start+[3.44,1.28,3.77][j],36,_alpha(RING,k*[.72,.38,.70][j]),[2.51,1.11,1.55][j],true)
	_txt("剑",center.x,center.y-2.,42,_alpha(POISE if charge>=1. else IVORY,k),BRUSH,true,.77)
	_meter(x,y-8.,265.,13.,data.hp*.01,_old_hp*.01,VITAL if data.hp>28. else HOT,k)
	var energy=data.get("qi",100.)*.01
	_meter(x+2.,y+13.,223.,7.,energy,energy,QI if energy>.19 else HOT,k)
	var cap=data.get("charge_limit",1)
	for j in cap:
		var base=Vector2(x+j*27.+6.,y-23.)
		var gain=clampf(charge-j,0.,1.)
		var col=RING.lerp(Color("ffe396"),gain)
		_leaf(base-Vector2(2.,-1.),base+Vector2(22.,-7.),5.,_alpha(SOOT,.86*k))
		_leaf(base,base+Vector2(20.,-6.),3.,_alpha(col,k*(.49+.51*gain)))
		if gain>.01:
			_mist(base.x+10.,base.y-3.,51.,27.,_alpha(POISE,.47*gain*k))
			_line(base.x,base.y,base.x+19.*gain,base.y-6.*gain,_alpha(IVORY,k),1.75)
	var chain=data.get("chain",-1)
	var count=mini(cap,floori(charge+.000001))
	var caption="无名剑法　%d / %d 刃"%[count,cap]
	if chain>=0:caption="连斩　%d / 4"%[chain+1]
	var sequence=data.get("art_step",-1)
	if sequence>=0:caption=("出畏之" if sequence==0 else "执讯连连")+"　%d / 3"%(sequence+1)
	_txt(caption,x+91.,y-32.,19,_alpha(IVORY,k),PEN,false,.9)
	var shield=data.get("shield",0.)
	if shield>0.:
		_mist(x+131.,y-65.,456.,82.,_alpha(SOOT,.59*k))
		_txt("真气盾",x,y-66.,19,_alpha(GLAZE,k),PEN,false,.9)
		_meter(x+73.,y-68.,107.,6.,shield/CAST.SHIELD_MAX,0.,GLAZE,k)
		_txt("%.1f 秒"%maxf(.1,data.shield_time),x+196.,y-66.,18,_alpha(IVORY,k),SONG,false,.85)
	var labels=[prefs.label("attack"),prefs.label("attack_alt")]
	var p=x
	for s in labels:
		var width=_cap_width(s,24.)
		_keycap(s,p+width*.5,y+44.,k,charge>0.,24.)
		p+=width+7.
	_txt("长按蓄力",p+3.,y+43.,17,_alpha(IVORY,k),SONG,false,.86)

func _practice(data,k):
	if data.map!="ridge" and data.shield_time<=0. and data.charge_value<=0. and data.art_step<0 and data.chain<0:
		if data.hp<99.9:_meter(54.,760.,229.,9.,data.hp*.01,data.hp*.01,IVORY,1.)
		return
	_blade_meter(data,730.,k)
	_art_mark(data,Vector2(1804.,694.),k)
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
	elif data.get("warning",-1)>=0:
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

func _duel(data,k):
	if k<=.003:return
	var rise=(1.-_pop(_duel_age/.316))*-23.
	_ramp(0,0,1920,121,false,Color(.009,.009,.006,.32*k),false,1.56)
	_mist(960.,50.+rise,1190.,178.,_alpha(SOOT,k*.57))
	_tracked(book.dialogues.swordsman.name,960.,31.+rise,34,_alpha(IVORY,k),6.,BRUSH,true,.81)
	_meter(666.,57.+rise,588.,10.,data.enemy_hp*.01,_old_enemy_hp*.01,VITAL,k)
	_meter(683.,74.+rise,554.,5.,data.posture*.01,_old_posture*.01,POISE,k)
	_flourish(Vector2(666.,64.+rise),-1.,k)
	_flourish(Vector2(1254.,64.+rise),1.,k)
	_blade_meter(data,730.-rise,k)
	_art_mark(data,Vector2(1647.,694.-rise),k)
	_skill_mark(data,Vector2(1804.,694.-rise),k)
	_inscription(data,k)
	if data.finish_age>=0.:return
	_special(data,k)
	if bark_age<1.83 and not bark_text.is_empty():
		var a=k*minf(_ease(bark_age/.087),_ease((1.83-bark_age)/.35))
		var w=maxf(263.,_width(bark_text,SONG,25)+145.)
		_mist(960.,688.,w*1.48,101.,_alpha(SOOT,.77*a))
		_tracked(bark_text,960.,686.,24,_alpha(IVORY,a),1.64,SONG,true,.84)

