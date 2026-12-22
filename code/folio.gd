extends "res://code/lacquer.gd"

const RIVER=preload("res://assets/ui/river_wash.png")
const PINE=Color("203433")
const ARMORY=preload("res://assets/ui/armory.png")

func _sword_art(x,y,k,i):
	# The three single-item paintings retain their different lengths.
	var width=[681.,789.,584.][i]
	var bounds=Rect2(-width*.5,-width*.09375,width,width*.1875)
	var source=Rect2(0,384*i,2048,384)
	draw_set_transform(Vector2(x,y),[-.36,-.338,-.398][i],Vector2.ONE)
	draw_texture_rect_region(ARMORY,bounds,source,Color(1.,1.,1.,k))
	draw_set_transform(Vector2.ZERO)

func _armory(k,o):
	var current=blade_index()
	var blade=heads.blades[current]
	var tints=[Color("33665d"),Color("86552d"),Color("982e22")]
	var hue=tints[current]
	_tracked(blade.kind,1320.,133.+o,22,_alpha(hue,k),7.,SONG,true,0.)
	_sword_art(1320.,298.+o,k,current)
	for i in heads.blades.size():
		var c=blade_rect(i).get_center()+Vector2(0,o)
		var active=current==i
		if active:
			_wash_strip(DRY,Rect2(c.x-90.,c.y-25.,187.,54.),_alpha(tints[i],.96*k))
		var text=IVORY if active else tints[i] if blade_rect(i).has_point(mouse_pos) else PINE
		_tracked(heads.blades[i].name,c.x,c.y-1.,29,_alpha(text,k),5.,SONG,true,0.)
		if active:_cursor(c+Vector2(-53.,0.),k,3.)
	_tracked(blade.art,1320.,574.+o,26,_alpha(hue,k),5.,SONG,true,0.)
	_txt(blade.note,1320.,625.+o,22,_alpha(BROWN,k),SONG,true,0.)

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

func _rubbing_art(point,unit,k):
	draw_set_transform(point,-.135,Vector2.ONE*unit)
	_cut(Rect2(-55,-91,120,196),5.,_alpha(SOOT,.48*k))
	_cut(Rect2(-60,-96,120,192),5.,_alpha(Color("d8c699"),k))
	_wash_strip(DRY,Rect2(-54,-88,108,175),_alpha(PINE,.95*k))
	for i in 2:
		_txt("四岳"[i],6.,-52.+i*44.,43,_alpha(PAPER,k),BRUSH,true)
	for i in 3:
		var a=Vector2(-32.+i*17.,54.+i*4.)
		_leaf(a,a+Vector2(32.,-29.-i*5.),2.6,_alpha(IVORY,k*(1.-.18*i)))
	_line(-56.,16.,-8.,9.,_alpha(PAPER,.6*k),1.3)
	_line(-8.,9.,55.,14.,_alpha(PAPER,.6*k),1.3)
	_wash(SEAL,Rect2(-47.,-72.,18.,18.),_alpha(CINNABAR,k))
	draw_set_transform(Vector2.ZERO)

func _treasure(kind,point,unit,k):
	match kind:
		"rubbing":_rubbing_art(point,unit,k)
		"tea":_tea_art(point,unit,k)
		"coin":_coin_art(point.x,point.y,k,unit*.94)
		"bamboo":_token(point.x,point.y,unit*.92,k)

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
	if item.kind=="blade":_armory(k,o)
	else:
		_treasure(item.kind,Vector2(1320.,cy-47.),1.65,k)
		_tracked(item.name,1320.,530.+o,34,_alpha(PINE,k),5.,SONG,true,0.)
		var rows=_rows(item.note,23,730.,1.)
		for j in rows.size():
			_tracked(rows[j],1320.,598.+o+j*39.,23,_alpha(BROWN,k),1.,SONG,true,0.)
	for i in manuscript.size():
		var c=item_rect(i).get_center()
		if i==index:_cursor(Vector2(c.x-110.,c.y),k,4.)
		_tracked(manuscript[i].name,c.x-88.,c.y+o,25,_alpha(CINNABAR if i==index else PINE,k),2.,SONG,false,0.)
	if manuscript.size()>1:
		_txt(prefs.text("{left} / {right}    选物"),652.,742.,20,_alpha(PINE,.76*k),SONG,false,0.)
	_txt("1   名剑      [  /  ]   换剑",1265.,742.,20,_alpha(PINE,.85*k),SONG,true,0.)

const LESSON_CELS=preload("res://assets/ui/lesson_cels.png")
const LESSON_STEEL=preload("res://assets/sprites/r15/steel.png")
const LESSON_SPIRITS=preload("res://assets/sprites/tingming/lingjian.png")
var replay=JSON.parse_string(FileAccess.get_file_as_string("res://data/剑谱演示.json"))

func _manual_replay(at,k):
	var track=replay.tracks[replay.moves[chosen_skill]]
	var ms=fmod((clock-skill_start)*1000.,track[-1][0]+360.)
	var frame=track[0]
	for sample in track:
		if sample[0]>ms:break
		frame=sample
	var cel=int(frame[1])
	var feet=at-Vector2(0.,frame[3]*.065)
	_mist(at.x,at.y,97.,17.,_alpha(SOOT,.4*k))
	for layer in 2:
		if layer==1:
			draw_set_transform(feet,0.,Vector2(-1. if frame[2] else 1.,1.))
			draw_texture_rect_region(LESSON_CELS,Rect2(-64,-93,128,128),Rect2(cel%16*128,(cel>>4)*128,128,128),_alpha(Color.WHITE,k))
		for i in frame[5].size():
			var blade=frame[5][i]
			if blade.is_empty() or (int(blade[4])&1)!=layer:continue
			var edge=Vector2(blade[2],blade[3])*.1
			var width=edge.length()
			draw_set_transform(feet+Vector2(blade[0],blade[1])*.1,edge.angle())
			if i==0:
				draw_texture_rect_region(LESSON_STEEL,Rect2(-width/2.,-width*.133,width,width*.266),Rect2(0,48*frame[4],192,48),_alpha(Color.WHITE,k))
			else:
				var cell=LESSON_SPIRITS.get_size()/Vector2(8,9)
				var tile=Vector2(int(ms/128.)%4+(4 if blade[4]>1 else 0),frame[4]*3+i-1)
				draw_texture_rect_region(LESSON_SPIRITS,Rect2(-width*2./3.,-width*.25,width*4./3.,width*.5),Rect2(tile*cell,cell),_alpha(Color.WHITE,k))
	draw_set_transform(Vector2.ZERO)

func _techniques(k,o):
	var learned=progress.three_swords
	var moves=heads.moves.duplicate()
	if learned:
		moves.append(heads.returning)
		moves.append_array(heads.flight)
	for i in moves.size():
		var row=moves[i]
		var y=(94.+i*45.5 if learned else 122.+i*73.)+o
		var brush=CINNABAR if i>heads.moves.size() else PINE
		if i==chosen_skill and prefs.values.guidance==0:
			_wash_strip(STROKE,Rect2(613.,y-20.,1020.,40.),_alpha(CINNABAR,.12*k))
			_cursor(Vector2(628.,y),k,4.)
			_manual_replay(Vector2(1750.,clampf(y+37.,194.,635.)),k)
		_tracked(row[0],650.,y,25 if learned else 28,_alpha(brush,k),3.,SONG,false,0.)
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
		var px=21 if learned else 23
		while px>18 and _length(note,SONG,px,.6)>590.:px-=1
		var lines=_rows(note,px,590.,.6)
		for n in lines.size():
			_tracked(lines[n],1052.,y+(n-(lines.size()-1)*.5)*21.,px,_alpha(BROWN,k),.6,SONG,false,0.)
	_tracked("真气盾",652.,701.+o,22,_alpha(CINNABAR,k),3.,SONG,false,0.)
	_txt("护身三秒，可抵二十四点伤害。盾内起手，盾散后仍能蓄完这一剑。",773.,701.+o,20,_alpha(PINE,k*.86),SONG,false,0.)

func _journal(k,o):
	if road_open():
		_tracked(book.meta.chapter,660.,132.+o,26,_alpha(CINNABAR,k),3.,SONG,false,0.)
		_tracked("沈霜授御剑与三剑，赠竹牌。守拙道人赠四岳残拓。",660.,193.+o,22,_alpha(BROWN,k),1.,SONG,false,0.)
		_txt(book.ui.duel_ranks.get(progress.rank,""),1440.,193.+o,23,_alpha(CINNABAR,k),SONG)
		_tracked(book.mountain.chapter,660.,266.+o,26,_alpha(CINNABAR,k),3.,SONG,false,0.)
		var stage=mountain_step()
		for i in stage+1:
			var y=340.+i*95.+o
			var rec=book.mountain.steps[i]
			if stage==i:_cursor(Vector2(636.,y),k,4.5)
			_tracked(rec.title,660.,y,27,_alpha(PINE,k),2.,SONG,false,0.)
			var line=rec.detail if i==stage else ["出试剑坪，松间有亭。","覆纸验剑，辨出断碑上的回字。","听潮坪上，回锋问过闻砚。"][i]
			_txt(line,660.,y+41.,22,_alpha(BROWN,k*.86),SONG)
		_txt(book.ui.duel_ranks.get(progress.cliff_rank,""),1440.,530.+o,23,_alpha(CINNABAR,k),SONG)
		return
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
