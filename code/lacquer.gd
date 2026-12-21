extends "res://code/chronicle.gd"

# Authored at 1920×810. A single CanvasItem keeps the ink independent of 3D
# camera focus and allows the whole HUD to disappear with one visibility switch.
const PEN = preload("res://assets/fonts/Body.tres")
const BRUSH = preload("res://assets/fonts/MaShanZheng-Regular.ttf")
const SONG=PEN
const WASH = preload("res://assets/ui/ink_dialogue.png")
const STROKE = preload("res://assets/ui/ink_notice.png")
const SWIPE = preload("res://assets/ui/ink_heading.png")
const SEAL = preload("res://assets/ui/lacquer/chop.png")
const HALO = preload("res://assets/ui/halo.png")
const DRY = preload("res://assets/ui/stroke.png")
const RICE = [preload("res://assets/ui/ink_pick0.png"),preload("res://assets/ui/ink_pick1.png"),preload("res://assets/ui/ink_pick2.png")]
const IVORY=Color("fffbee")
const SOOT=Color("151416")
const PEARL=Color("f5eee2")

const PAPER=Color("fff1d3")
const GOLD=Color("e2bd82")
const EDGE=Color("b98d53")
const PALE=Color("e9dabc")
const LACQUER=Color("b9442d")
const CINNABAR=Color("992f21")
const HONEY=Color("ffe3a4")
const RUSSET=Color("6b4129")
const CHARCOAL=Color("14221f")
const DARK=Color("0e100f")
const BROWN=Color("38281f")
const NOTES=Color("583822")
const LEFT = HORIZONTAL_ALIGNMENT_LEFT
var portraits={}
var split_cache={}
var size_cache={}
var pool:GradientTexture2D

func _ready():
	super._ready()
	_make_pool()
	texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	texture_repeat=CanvasItem.TEXTURE_REPEAT_DISABLED

func setup(source:Dictionary,save_exists:bool):
	super.setup(source,save_exists)
	for id in book.dialogues:
		var record=book.dialogues[id]
		if record.portrait.is_empty():continue
		var filename=record.portrait if record.portrait.contains(".") else record.portrait+".png"
		portraits[id]=load("res://assets/faces/"+filename)

func _alpha(c:Color,k:float)->Color:
	return Color(c,clampf(k*c.a,0.,1.))

func _width(s:String,f:Font,px:int)->float:
	var mask=str(px)+("/" if f==BRUSH else "|" if f==PEN else "@")+s
	if not size_cache.has(mask):
		size_cache[mask]=f.get_string_size(s,LEFT,-1,px).x
	return size_cache[mask]

func _txt(s:String,x:float,y:float,px:int,c:Color,f:Font=PEN,centered=false,depth=.54):
	if s.is_empty() or c.a<=.001:return
	var pen=Vector2(x,y+(f.get_ascent(px)-f.get_descent(px))*.5)
	if centered:pen.x-=_width(s,f,px)*.5
	pen=pen.round()
	if depth>.01:
		draw_string(f,pen+Vector2(1,2),s,LEFT,-1,px,Color(.019,.012,.009,minf(.91,depth+.11)*c.a))
		draw_string_outline(f,pen,s,LEFT,-1,px,1,Color(.043,.025,.015,depth*c.a))
	draw_string(f,pen,s,LEFT,-1,px,c)

func _length(s:String,f,px,gap)->float:
	var w=-gap
	for ch in s:w+=_width(ch,f,px)+gap
	return maxf(0.,w)
func _tracked(s:String,x:float,y:float,px:int,c:Color,gap:float=4.0,f:Font=PEN,centered=false,depth=.56):
	if centered:x-=_length(s,f,px,gap)*.5
	for ch in s:
		_txt(ch,x,y,px,c,f,false,depth)
		x+=_width(ch,f,px)+gap

func _rows(s:String,px:int,limit:float,gap=1.)->Array:
	var cache_key="s"+str(px)+"|"+str(limit)+"|"+str(gap)+s
	if split_cache.has(cache_key):return split_cache[cache_key]
	var result=[]
	for sentence in s.split("\n"):
		var tail=sentence
		while _length(tail,SONG,px,gap)>limit:
			var half=tail.length()*.562
			var cut=0
			var quality=INF
			var running=0.
			for j in range(1,tail.length()):
				var a=tail[j-1]
				var b=tail[j]
				running+=_width(a,SONG,px)+gap
				if running-gap>limit:break
				if "，。：？！、…」”）".contains(b) or "「“（—".contains(a):continue
				var penalty=absf(half-j)
				if "，。？！、".contains(a):penalty-=7.74
				if _length(tail.substr(j),SONG,px,gap)>limit:penalty+=289.
				if penalty<quality:
					quality=penalty
					cut=j
			if cut==0:break
			result.append(tail.left(cut))
			tail=tail.substr(cut)
		result.append(tail)
	split_cache[cache_key]=result
	return result

func _lines(s:String,px:int,limit:float)->Array:
	var cache_key=str(px)+"/"+str(limit)+s
	if split_cache.has(cache_key):return split_cache[cache_key]
	var result=[]
	for sentence in s.split("\n"):
		var tail=sentence
		while _width(tail,PEN,px)>limit:
			# Let the first row run slightly longer when there is no natural stop.
			var mid=roundi(float(tail.length())*.58)
			var n=0
			var penalty=99999.
			for ix in range(1,tail.length()):
				var prior=tail[ix-1]
				var after=tail[ix]
				if "，。：？！、…」”）".contains(after) or "「“（—".contains(prior):continue
				var left=_width(tail.left(ix),PEN,px)
				if left>limit:break
				var cost=absf(mid-ix)
				if "，。？！、".contains(prior):cost-=8.
				if _width(tail.substr(ix),PEN,px)>limit:cost+=300.
				if cost<penalty:
					n=ix
					penalty=cost
			if n==0:break
			result.append(tail.left(n))
			tail=tail.substr(n)
		result.append(tail)
	split_cache[cache_key]=result
	return result

func _line(x1,y1,x2,y2,c:Color,width=1.0):
	draw_line(Vector2(x1,y1),Vector2(x2,y2),c,width,true)

func _gem(x:float,y:float,r:float,c:Color,solid=true,w=1.2):
	var points=PackedVector2Array([Vector2(x-r,y),Vector2(x,y-r),Vector2(x+r,y),Vector2(x,y+r)])
	if solid:draw_colored_polygon(points,c)
	else:
		points.append(points[0])
		draw_polyline(points,c,w,true)

func _cut(rect:Rect2,notch:float,color:Color,outline=false,weight=1.0):
	if rect.size.x<=.01 or rect.size.y<=.01:return
	notch=clampf(notch,.001,.469*minf(rect.size.x,rect.size.y))
	var a=rect.position
	var b=rect.end
	var pts=PackedVector2Array([
		a+Vector2(notch,0),Vector2(b.x-notch,a.y),Vector2(b.x,a.y+notch),b-Vector2(0,notch),
		b-Vector2(notch,0),Vector2(a.x+notch,b.y),Vector2(a.x,b.y-notch),a+Vector2(0,notch)])
	if outline:
		pts.append(pts[0])
		draw_polyline(pts,color,weight,true)
	else:draw_colored_polygon(pts,color)

func _buttonkey(s:String,x:float,y:float,k=1.,bright=false):
	_keycap(s,x,y,k,bright,26.)

func _cap_width(s,h):
	return maxf(h*.96,_width(s,SONG,roundi(h*.68))+9.)

func _keycap(s,x,y,k,bright=false,h=30.):
	var w=_cap_width(s,h)
	var rect=Rect2(round(x-w*.5),round(y-h*.5),round(w),h)
	var under=rect
	under.position.y+=1.8
	_cut(under,1.3,_alpha(SOOT,.46*k))
	_cut(rect,1.5,_alpha(IVORY,k*(1. if bright else .90)))
	_txt(s,rect.get_center().x,rect.get_center().y-1.,roundi(h*.68),_alpha(CINNABAR if bright else SOOT,k),SONG,true,0.)

# A soft pool is shared by the whole list. The only moving paper is the
# selected brush mark. No row behind the cursor needs a Control or a StyleBox.
func _make_pool():
	pool=GradientTexture2D.new()
	pool.width=256
	pool.height=128
	pool.fill=GradientTexture2D.FILL_RADIAL
	pool.fill_from=Vector2(.5,.5)
	pool.fill_to=Vector2(1.,.5)
	var g=Gradient.new()
	g.offsets=PackedFloat32Array([0.,.32,.55,.72,.86,1.])
	g.colors=PackedColorArray([Color.WHITE,Color(1,1,1,.95),Color(1,1,1,.72),Color(1,1,1,.36),Color(1,1,1,.088),Color(1,1,1,0)])
	pool.gradient=g

func _mist(x,y,w,h,tint):
	_wash(pool,Rect2(x-w*.5,y-h*.5,w,h),tint)

# Vertex opacity runs across an existing dry-brush texture, preserving the
# individual bristle gaps even at the feathered ends. Also used for portrait hems.
func _feather(tex,box:Rect2,col:Color,stops:Array,vertical=false):
	var p=box.position
	var d=box.size
	for i in range(1,stops.size()):
		var t0=stops[i-1]
		var t1=stops[i]
		var u=Vector2(0.,t0.x) if vertical else Vector2(t0.x,0.)
		var v=Vector2(1.,t1.x) if vertical else Vector2(t1.x,1.)
		var uv=PackedVector2Array([u,Vector2(v.x,u.y),v,Vector2(u.x,v.y)])
		var a=_alpha(col,t0.y)
		var b=_alpha(col,t1.y)
		draw_primitive(PackedVector2Array([p+d*uv[0],p+d*uv[1],p+d*uv[2],p+d*uv[3]]),
			PackedColorArray([a,a if vertical else b,b,b if vertical else a]),uv,tex)

func _wash_strip(tex,box,col):
	_feather(tex,box,col,[Vector2(0,0),Vector2(.058,.53),Vector2(.15,1),Vector2(.77,.98),Vector2(.91,.70),Vector2(1,0)])

func _seal(x,y,w,k):
	draw_texture_rect(SEAL,Rect2(x,y,w,w),false,Color(1.,.96,.92,k))

func _wash(tex,rect:Rect2,c:Color):
	draw_texture_rect(tex,rect,false,c)

func _ramp(x,y,w,h,horizontal=true,base=Color(.015,.022,.019,.8),reverse=false,steep=1.0):
	# Feathered ink wash with no visible stroke boundaries.
	var count=22
	for j in count:
		var a=float(j)/count
		var b=float(j+1)/count
		var u=x+a*w if horizontal else x
		var v=y if horizontal else y+a*h
		var u2=x+b*w if horizontal else x+w
		var v2=y+h if horizontal else y+b*h
		var l=_alpha(base,pow(a if reverse else 1.-a,steep))
		var r=_alpha(base,pow(b if reverse else 1.-b,steep))
		draw_polygon(PackedVector2Array([Vector2(u,v),Vector2(u2,v),Vector2(u2,v2),Vector2(u,v2)]),PackedColorArray([l,r if horizontal else l,r,l if horizontal else r]))

func _coin_art(x,y,k,factor=1.):
	# A cast bronze rim, a square punch and four raised cloud scrolls.
	# Keep the ornament unlettered, as the chapter specifies no inscription.
	var ink=_alpha(Color("251517"),k)
	var earth=_alpha(Color("623620"),k)
	var brass=_alpha(Color("bc7d3a"),k)
	var honey=_alpha(Color("e5ae60"),k)
	var gleam=_alpha(Color("ffe29a"),k)
	var hub=Vector2(x,y)
	var tilt=-.226
	draw_set_transform(hub,tilt,Vector2(.946,1.)*factor)
	draw_circle(Vector2(4,9),68.,_alpha(DARK,k*.54),true,-1.,true)
	draw_circle(Vector2(1,4),67.,ink,true,-1.,true)
	draw_circle(Vector2(1,4),63.,earth,true,-1.,true)
	draw_circle(Vector2.ZERO,66.,ink,true,-1.,true)
	draw_circle(Vector2.ZERO,62.,brass,true,-1.,true)
	draw_arc(Vector2.ZERO,59.,-3.29,-.23,55,honey,6.,true)
	draw_arc(Vector2.ZERO,61.,-2.88,-1.56,34,gleam,2.65,true)
	draw_arc(Vector2.ZERO,61.,-.97,-.42,14,gleam,2.,true)
	draw_arc(Vector2.ZERO,59.,.35,2.52,44,_alpha(Color("92512b"),k),5.,true)
	draw_circle(Vector2.ZERO,54.,earth,true,-1.,true)
	draw_circle(Vector2(0,1),50.5,_alpha(Color("8f562b"),k),true,-1.,true)
	draw_arc(Vector2.ZERO,52.,.47,2.77,38,honey,2.,true)
	draw_arc(Vector2.ZERO,50.,-2.69,-1.48,27,_alpha(Color("46543a"),k),4.,true)
	draw_arc(Vector2.ZERO,50.,.24,.61,12,_alpha(Color("46543a"),k),4.,true)
	var slot=Rect2(-17.,-17.,34.,34.)
	_cut(slot.grow(4.),2.,earth,true,4.5)
	_cut(slot.grow(3.),2.,honey,true,3.1)
	_cut(slot,1.4,brass)
	_cut(Rect2(-16.,-13.,32.,30.),1.4,ink)
	_cut(Rect2(-14.,-10.,28.,25.),1.,_alpha(DARK,k))
	for i in 4:
		draw_set_transform(hub,tilt+i*PI*.5,Vector2.ONE*factor)
		var p=PackedVector2Array([Vector2(-17,-32),Vector2(-11,-32),Vector2(-8,-36),Vector2(-9,-39),Vector2(-5,-42),Vector2(0,-43),Vector2(5,-42),Vector2(8,-38),Vector2(7,-35),Vector2(4,-32),Vector2(1,-32),Vector2(-1,-35)])
		draw_polyline(p,earth,6.,true)
		draw_polyline(p,honey if i in [0,3] else brass,3.,true)
		_line(-11,-28,8,-28,earth,4.)
		_line(-12,-29,7,-29,honey if i in [0,3] else brass,2.)
		_gem(26,-26,4.45,earth)
		_gem(25.,-27.,3.,honey)
	draw_set_transform(Vector2.ZERO)



func _ease(t:float)->float:
	return smoothstep(0.,1.,clampf(t,0.,1.))
func _pop(t:float)->float:
	var u=clampf(t,0.,1.)-1.
	return 1.+u*u*(2.12*u+1.12)
func _tone(x:float)->Color:
	return Color(1.,1.,1.,clampf(x,0.,1.))
func _leaf(base:Vector2,tip:Vector2,thick,hue):
	var v=tip-base
	var w=v.normalized().orthogonal()*thick
	var spine=base+v*.48
	var points=PackedVector2Array([base,base+v*.29+w,base+v*.65+w*.65,tip,spine-w*.68])
	draw_colored_polygon(points,hue)

func _sprig(x,y,d,k,c=GOLD):
	var o=Vector2(x,y)
	var u=Vector2(d,0.)
	var v=Vector2(0.,1.)
	var b=o+u*27.-v*4.
	var end=o+u*51.-v*2.
	draw_polyline(PackedVector2Array([o,b,end]),_alpha(c,k),1.,true)
	for props in [[7.,21.,-13.,2.9],[12.,31.,5.,2.6],[27.,42.,-14.,2.85],[36.,56.,5.,2.7],[42.,59.,-7.,1.6]]:
		_leaf(o+props[0]*u-v*minf(3.,props[0]*.16),o+props[1]*u+props[2]*v,props[3],_alpha(c,k))
func _cursor(p,k,r=5.):
	draw_circle(p,r,_alpha(CINNABAR,k),true,-1.,true)
	draw_circle(p+Vector2(.6,-.4)*r,r*.46,_alpha(LACQUER,k*.86),true,-1.,true)

const EMPHASIS=["四岳真形","真形观","试剑坪","镇北竹林","槐渡竹牌","旧铜钱","沈霜"]
func _ink_text(s,x,y,px,gap,k,progression,limit):
	var n=0
	var rows=_rows(s,px,limit,gap)
	var gild_to=0
	for j in rows.size():
		var xx=x
		for ch in rows[j]:
			var t=_ease(progression-float(n))
			if t<=.001:return
			if n>=gild_to:
				for term in EMPHASIS:
					if term[0]==ch and s.find(term,n)==n:
						gild_to=n+term.length()
						break
			var pigment=Color("f4cc79") if n<gild_to else IVORY
			_txt(ch,xx,y+float(j)*43.+(1.-t)*3.,px,_alpha(pigment,k*t),SONG,false,.70)
			xx+=_width(ch,SONG,px)+gap
			n+=1
