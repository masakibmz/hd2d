extends "res://code/lacquer.gd"

const RIVER=preload("res://assets/ui/river_wash.png")
const TOMATO=Color("9a3825")
const PINE=Color("203433")
func _sword_art(x,y,s,k):
	draw_set_transform(Vector2(x,y),-.59,Vector2.ONE*s)
	var dark=_alpha(BROWN,k)
	var steel=_alpha(Color("aac3bc"),k)
	var brass=_alpha(Color("c98b45"),k)
	var ink=_alpha(Color("294140"),k)
	var light=_alpha(PAPER,k)
	var red=_alpha(CINNABAR,k)
	# A fitted rosewood scabbard and a double-bevelled blade.
	_line(-69,14,91,18,dark,17)
	_line(-69,13,91,17,ink,13)
	_line(-68,9,89,13,_alpha(Color("657f72"),k),1.7)
	for i in [-68,-62,-31,76,83,89]:
		var v=14.+(i+69)*.025
		_line(i,v-7.,i,v+6.,brass,2.9)
	var v=PackedVector2Array([Vector2(-57,-4),Vector2(87,-4),Vector2(112,-13),Vector2(87,-20),Vector2(-57,-20)])
	draw_colored_polygon(v,dark)
	v=PackedVector2Array([Vector2(-56,-6),Vector2(86,-6),Vector2(106,-13),Vector2(86,-18),Vector2(-56,-18)])
	draw_colored_polygon(v,steel)
	draw_colored_polygon(PackedVector2Array([Vector2(-56,-17),Vector2(86,-17),Vector2(106,-13),Vector2(-56,-12)]),light)
	_line(-53,-12,101,-13,ink,1.24)
	_line(-58,-12,-105,-12,dark,15.3)
	_line(-58,-12,-104,-12,red,11.)
	for i in range(6):
		_line(-63-6*i,-18,-68-6*i,-6,brass,2.)
		_line(-68-6*i,-18,-63-6*i,-6,dark,1.65)
	for j in [-55,-105]:
		var w=19. if j==-55 else 9.3
		_line(j,-12-w,j,-12+w,dark,9.)
		_line(j,-12-w+1,j,-12+w-1,brass,6.5)
		_line(j-2,-12-w+3,j-2,-12+w-3,light,1.)
		draw_circle(Vector2(j,-12),5.,dark)
		draw_circle(Vector2(j,-12),3.,brass)
	for j in 3:
		var pts=PackedVector2Array()
		for i in 15:
			var a=i/14.
			pts.append(Vector2(-106-14.*sin(a*5.+j*.29)+6.*a,-13.+a*(42.+j*6.)))
		draw_polyline(pts,red if j<2 else _alpha(TOMATO,k*.63),3.1,true)
	draw_set_transform(Vector2.ZERO)

func _token(x,y,s,k):
	draw_set_transform(Vector2(x,y),.142,Vector2.ONE*s)
	var back=Rect2(-36,-75,72,150)
	_cut(Rect2(-33,-70,74,152),7.,_alpha(Color("624224"),k*.71))
	_cut(back,8.,_alpha(BROWN,k))
	_cut(back.grow(-2.),6.,_alpha(Color("79855b"),k))
	_cut(back.grow(-5.),4.,_alpha(Color("b3b372"),k))
	_cut(back.grow(-8.),3.,_alpha(Color("6b733b"),k),true,1.4)
	for i in 11:
		var xx=-31.+i*6.
		var y0=-64.+sin(i*4.51)*6.
		_line(xx,y0,xx+cos(i)*.5,66.-fmod(i*6.439,19.),_alpha(Color("6b592e"),k*.27),.86)
	draw_circle(Vector2(0,-57),5.,_alpha(BROWN,k),true,-1.,true)
	var glyphs=map_record("town").banner
	for i in 2:
		_txt(glyphs[i],.5,-21.+i*42.+1.1,38,_alpha(HONEY,k),BRUSH,true,0.)
		_txt(glyphs[i],0.,-21.+i*42.,38,_alpha(Color("36391c"),k),BRUSH,true,0.)
	_cursor(Vector2(0,52),k,4.)
	var points=PackedVector2Array([Vector2(0,-55),Vector2(-17,-86),Vector2(-9,-94),Vector2(6,-86),Vector2(0,-55)])
	draw_polyline(points,_alpha(Color("77291a"),k),3.4,true)
	_line(0,-58,20,-77,_alpha(LACQUER,k),3.)
	for j in 7:
		draw_polyline(PackedVector2Array([Vector2(18,-76),Vector2(30+j,-76+j),Vector2(42+j*1.6,-56-j*.27)]),_alpha(CINNABAR,k),2.8,true)
	_line(34,-72,29,-66,_alpha(HONEY,k),2.)
	draw_set_transform(Vector2.ZERO)

func _tea_art(p,s,k):
	draw_set_transform(p,-.09,Vector2.ONE*s)
	var outline=_alpha(BROWN,k)
	var jade=_alpha(Color("6b8c7c"),k)
	var glaze=_alpha(Color("d1d5ae"),k)
	for layer in [[0,outline],[3,jade],[8,glaze]]:
		var inset=layer[0]
		draw_colored_polygon(PackedVector2Array([Vector2(-65+inset,-14),Vector2(65-inset,-14),Vector2(51-inset,24),Vector2(25-inset,43-inset),Vector2(-25+inset,43-inset),Vector2(-51+inset,24)]),layer[1])
	_line(-25,44,25,44,outline,7.)
	_line(-20,43,20,43,jade,4.)
	draw_set_transform(p+Vector2(-1,-14)*s,-.09,Vector2(s,.32*s))
	for ring in [[66,outline],[63,glaze],[56,jade],[51,_alpha(Color("956124"),k)],[45,_alpha(Color("c5933c"),k)]]:
		draw_circle(Vector2.ZERO,ring[0],ring[1],true,-1.,true)
	_leaf(Vector2(-30,-8),Vector2(14,4),9.,_alpha(Color("444c31"),k))
	_leaf(Vector2(-8,3),Vector2(26,22),6.,_alpha(Color("676429"),k))
	for j in 5:draw_circle(Vector2(22,-13)+Vector2.from_angle(j*TAU/5.)*6.,5.,_alpha(PAPER,k))
	draw_set_transform(Vector2.ZERO)

func _treasure(kind,point,unit,k):
	match kind:
		"tea":_tea_art(point,unit,k)
		"coin":_coin_art(point.x,point.y,k,unit*.94)
		"bamboo":_token(point.x,point.y,unit*.92,k)
		"blade":_sword_art(point.x,point.y,unit*.851,k)

func _folio(view,k):
	if k<.002:return
	_wash(RIVER,Rect2(0,0,1920,810),Color(1,1,1,k))
	var leaf=view.leaf
	var tabs=[heads.bag,heads.manual,heads.journal]
	_tracked("槐渡",158.,151.,65,_alpha(IVORY,k),8.,BRUSH,false,0.)
	_seal(310.,125.,39.,k)
	for i in 3:
		var box=tab_rect(i)
		var active=i==leaf
		var c=box.get_center()
		if active:
			_feather(RICE[i],box.grow_individual(8.,2.,14.,3.),_alpha(PEARL,k),
				[Vector2(0,.63),Vector2(.11,1),Vector2(.71,.986),Vector2(.93,.91),Vector2(1,.58)])
			_cursor(Vector2(box.position.x+25.,c.y),k,4.)
		_tracked(tabs[i],box.position.x+47.,c.y-1.,29,_alpha(SOOT if active else PEARL,k),6.,SONG,false,0.)
	var a=k*_ease(leaf_lift/.129) if mode=="folio" else k
	var offset=8.*(1.-a)
	match leaf:
		0:_belongings(view.item,a,offset)
		1:_techniques(a,offset)
		2:_journal(a,offset)
	_txt(prefs.text("{up} / {down}    换页"),159.,742.,20,_alpha(PEARL,.79*k),SONG,false,0.)
	_txt("Esc    返回",CLOSE_BOOK.get_center().x,742.,21,_alpha(CINNABAR if CLOSE_BOOK.has_point(mouse_pos) else PINE,k),SONG,true,0.)

func _belongings(index,k,o):
	if manuscript.is_empty():return
	var item=manuscript[clampi(index,0,manuscript.size()-1)]
	var cy=360.+o
	_mist(1320.,cy,811.,478.,_alpha(Color("fffff6"),.34*k))
	_treasure(item.kind,Vector2(1320.,cy-47.),2.05 if item.kind=="blade" else 1.65,k)
	_tracked(item.name,1320.,530.+o,34,_alpha(PINE,k),5.,SONG,true,0.)
	var rows=_rows(item.note,23,730.,1.)
	for j in rows.size():
		_tracked(rows[j],1320.,598.+o+j*39.,23,_alpha(BROWN,k),1.,SONG,true,0.)
	if manuscript.size()>1:
		for i in manuscript.size():
			var c=item_rect(i).get_center()
			if i==index:_cursor(Vector2(c.x-110.,c.y),k,4.)
			_tracked(manuscript[i].name,c.x-88.,c.y+o,25,_alpha(CINNABAR if i==index else PINE,k),2.,SONG,false,0.)
		_txt(prefs.text("{left} / {right}    选物"),652.,742.,20,_alpha(PINE,.76*k),SONG,false,0.)
	else:
		_tracked("随身兵器",673.,307.+o,22,_alpha(CINNABAR,k),4.,SONG,false,0.)
		_tracked("初入槐渡，只携一剑。",673.,363.+o,25,_alpha(PINE,k),1.,SONG,false,0.)

func _techniques(k,o):
	for i in heads.moves.size():
		var row=heads.moves[i]
		var y=122.+i*73.+o
		_tracked(row[0],650.,y,28,_alpha(PINE,k),3.,SONG,false,0.)
		var pair=row[1].size()==2
		var left=prefs.label(row[1][0])
		var right=prefs.label(row[1][1]) if pair else ""
		var h=32.
		while h>21. and _cap_width(left,h)+(_cap_width(right,h)+44. if pair else 0.)>215.:h-=1.
		var middle=920.+(_cap_width(left,h)-_cap_width(right,h))*.5
		_keycap(left,middle-22.-_cap_width(left,h)*.5 if pair else 920.,y,k,false,h)
		if pair:
			_txt("或",middle,y,17,_alpha(BROWN,k*.73),SONG,true,0.)
			_keycap(right,middle+22.+_cap_width(right,h)*.5,y,k,false,h)
		var note=prefs.text(row[2])
		var px=23
		while px>18 and _length(note,SONG,px,.6)>770.:px-=1
		_tracked(note,1052.,y,px,_alpha(BROWN,k),.6,SONG,false,0.)
	_tracked("真气盾",652.,701.+o,22,_alpha(CINNABAR,k),3.,SONG,false,0.)
	_txt("护身三秒，可抵二十四点伤害。盾内起手，盾散后仍能蓄完这一剑。",773.,701.+o,20,_alpha(PINE,k*.86),SONG,false,0.)

func _journal(k,o):
	var at=IDS.find(progress.quest)
	_tracked(book.meta.chapter,660.,148.+o,26,_alpha(CINNABAR,k),3.,SONG,false,0.)
	for i in range(at+1):
		var rec=book.quests[IDS[i]]
		var y=246.+i*110.+o
		if at==i:_cursor(Vector2(636.,y),k,4.5)
		_tracked(rec.title,660.,y,29,_alpha(PINE,k),2.,SONG,false,0.)
		var detail_text=rec.detail if at==i else ["沿街问过，真形观就在镇北。","守拙道人指了条上山的路。","与沈霜试剑，得槐渡竹牌。"][i]
		_tracked(detail_text,660.,y+46.,22,_alpha(BROWN,k*.85),1.,SONG,false,0.)
	if progress.bamboo and book.ui.duel_ranks.has(progress.rank):
		_tracked(book.ui.duel_ranks[progress.rank],1410.,462.+o,26,_alpha(CINNABAR,k),4.,SONG,false,0.)
