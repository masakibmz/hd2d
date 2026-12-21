extends "res://code/brush.gd"

# The two walkable annexes share the street's mesh batches and collision model.
var land

# The windows contribute warm reflected light in daylight and cool sky at night.
# Follow the same crossfade as the shared lanterns, including scene re-entry.
class WindowBounce extends Node3D:
	var place
	var profiles=[]
	var last_phase=-1.
	func _process(_dt):
		if place.night_lights.is_empty():return
		var lamp=place.night_lights[0]
		if not is_instance_valid(lamp):return
		var key=place.lamps[0]
		var ratio=lamp.light_energy/maxf(.001,key[1])
		var phase=smoothstep(key[3],.995,ratio)
		if absf(phase-last_phase)<.00021:return
		last_phase=phase
		for i in profiles.size():
			var entry=profiles[i]
			var l=entry[0]
			var cold=i<2
			l.light_energy=entry[1]*(1.-phase*(.477 if cold else .282))
			l.light_color=entry[2].lerp(Color("85b7f5") if cold else Color("ffaf68"),phase*(1. if cold else .324))

func build(zone):
	land=zone
	if not library.all.has("annex_contact"):
		var contact=ShaderMaterial.new()
		contact.shader=preload("res://shaders/annex_contact.gdshader")
		contact.render_priority=-38
		library.all["annex_contact"]=contact
	if land.map=="room":
		_room()
	elif land.map=="ridge":
		_ridge()

const INK="302328"
const APRICOT="dfa352"
const BRASS="c49043"
const ENAMEL="3c655d"
const WINE="8d251e"

func _room():
	_room_floor()
	_room_walls()
	_room_furniture()
	finish(land.root,"Teahouse")
	_eaves()
	_lintel_border()
	finish(land.root,"MapleRafters",false)
	_ceiling()
	var occluder=finish(land.root,"CeilingOccluder")
	occluder.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	_room_finish()
	
func _ridge():
	_ridge_court()
	_moss_seams()
	_ridge_scenery()
	finish(land.root,"PracticeGround")
	_ridge_finish()

func _contact(p,w,d,opacity=.32):
	plane(p+Y*.004,w,d,"annex_contact",Color(1,1,1,opacity))

# Metal and ceramic wares. Coordinates are at support height.
func _loop(p,r,t,ink,steps=12,angle=0.):
	var u=X*cos(angle)+Z*sin(angle)
	for i in steps:
		var a=i*TAU/steps
		var b=(i+1)*TAU/steps
		cone(p+(u*cos(a)+Y*sin(a))*r,p+(u*cos(b)+Y*sin(b))*r,t,t,"flat",ink,5,false)
func _teapot(p,k=1.,angle=0.,pot="913f28"):
	push(p,angle)
	var body=shade(pot,.85)
	cyl(Y*.023*k,.105*k,.046*k,"room_glaze",body)
	cone(Y*.04*k,Y*.12*k,.105*k,.16*k,"room_glaze",pot,11,false)
	cone(Y*.12*k,Y*.195*k,.16*k,.111*k,"room_glaze",pot,11,false)
	cyl(Y*.195*k,.113*k,.019*k,"room_glaze",body)
	cyl(Y*.213*k,.103*k,.024*k,"room_glaze",pot,12,.067*k)
	blob(Y*.24*k,V(.039,.033,.039)*k,"room_glaze",body,7,4)
	_loop(V(-.153,.136,0)*k,.075*k,.017*k,body,9)
	cone(V(.105,.094,0)*k,V(.201,.144,0)*k,.069*k,.039*k,"room_glaze",pot)
	cone(V(.19,.137,0)*k,V(.25,.217,0)*k,.036*k,.026*k,"room_glaze",pot)
	cyl(V(.249,.219,0)*k,.018*k,.008*k,"room_glaze",INK)
	land.smoke.append([world(V(.249,.225,0)*k),.181*k,.571*k])
	pop()
func _cup(p,k=1.,glaze="d4e2cd",filled=true):
	cyl(p+Y*.017*k,.05*k,.032*k,"room_glaze",shade(glaze,.72),8)
	cone(p+Y*.03*k,p+Y*.09*k,.052*k,.079*k,"room_glaze",glaze,10,false)
	cyl(p+Y*.087*k,.08*k,.009*k,"room_glaze",shade(glaze,.8),10)
	cyl(p+Y*.093*k,.071*k,.005*k,"room_glaze","90491f" if filled else shade(glaze,.77),10)
	if filled:
		plane(p+V(.026,.096,.019)*k,.033*k,.01*k,"room_glaze","e4a860")
func _saucer(p,r,glaze="afb8a5"):
	_contact(p,r*3.048,r*2.841,.421)
	cyl(p+Y*.017,r*.71,.033,"room_glaze",shade(glaze,.81),12,r)
	cyl(p+Y*.037,r,.014,"room_glaze",glaze,12)
	cyl(p+Y*.046,r*.81,.01,"room_glaze",shade(glaze,.84),12)
func _tea_service(p,k,variant=0):
	push(p,rnd(-.23,.23))
	var clay=choice(["8c3726","983f23","5e3825","39756b"])
	box(V(-.12,.025,-.05)*k,V(.71,.05,.41)*k,"cedar","e1cdb1")
	box(V(-.12,.06,-.05)*k,V(.67,.021,.37)*k,"flat","562917")
	_teapot(V(-.113,.069,-.04)*k,k,rnd(-.5,.5),clay)
	for i in [-1,1]:
		var pos=V(i*.49,0,rnd(.16,.28))*k
		_saucer(pos,.13*k)
		_cup(pos+Y*.05,k)
	if variant!=2:
		var p2=V(.34,0,-.249)*k
		_saucer(p2,.195*k,"bfd1bb")
		for j in 4:
			var theta=TAU*j/4
			var fruit=p2+V(cos(theta)*.105,.107,sin(theta)*.105)*k
			blob(fruit,V(.074,.059,.074)*k,"flat","f0c179" if variant==0 else "e08a32",8,4)
			if variant==1:
				cyl(fruit+Y*.061*k,.016*k,.016*k,"flat","59693b",5)
			else:
				cyl(fruit+Y*.057*k,.026*k,.006*k,"flat","ac4429",5)
	if variant==1:
		for i in [0,1]:
			beam(V(.024+i*.037,.013,.25)*k,V(.132+i*.032,.01,.538)*k,.013,"flat","d29854")
	pop()

func _wine(p,k=1.,glaze="563124",seal=true):
	_contact(p,.831*k,.731*k,.481)
	var silhouette=[]
	for pair in [[.0,.142],[.024,.154],[.075,.161],[.231,.211],[.34,.232],[.411,.219],[.467,.166],[.49,.114],[.528,.114]]:
		silhouette.append([pair[0]*k,pair[1]*k])
	lathe(p,silhouette,"room_glaze",glaze,12)
	cyl(p+Y*.021*k,.157*k,.021*k,"flat","4a3427",12)
	cyl(p+Y*.342*k,.239*k,.013*k,"room_glaze",shade(glaze,1.13),12)
	cyl(p+Y*.489*k,.124*k,.021*k,"room_glaze",shade(glaze,.72),12)
	cyl(p+Y*.525*k,.137*k,.034*k,"room_glaze",shade(glaze,1.28),12)
	if seal:
		var cloth=choice(["ba4935","a93428","aa3528","c1472c"])
		var offset=p.x*1.81+p.z*.74+k
		if p.x>6. and p.z>1.2 and sin(offset*1.814)>.47:cloth="d2a16b"
		if p.x>6. and p.z>1.2 and cos(offset*1.174)<-.651:cloth="698482"
		# A cloth square draped over the bung and tied below a raised lip.
		cyl(p+Y*.557*k,.144*k,.043*k,"room_cover",cloth,12,.099*k)
		cyl(p+Y*.525*k,.151*k,.019*k,"flat","d5a158",12)
		cyl(p+Y*.513*k,.15*k,.01*k,"flat","86512d",12)
		var rim=[]
		for j in range(9):rim.append(rnd(.373,.457))
		for j in range(18):
			var band=[]
			for x in [j,(j+1)%18]:
				var a=TAU*x/18.+offset
				var dir=V(sin(a),0,cos(a))
				var crease=.017*cos(a*4.+offset)+.007*sin(a*3.)
				var y=.439+crease if x%2==0 else rim[x>>1]
				var r=.215+(.446-y)*.59
				band.append(p+(dir*(r+crease)+Y*y)*k)
				band.append(p+(dir*.148+Y*.518)*k)
			quad(band[0],band[2],band[3],band[1],"room_cover",shade(cloth,.93 if j%2==0 else 1.))
		for i in [-1,1]:
			beam(p+V(.036,.512,.153)*k,p+V(i*.061,.416,.219)*k,.011*k,"flat","bd8d49")
	else:
		cyl(p+Y*.541*k,.1*k,.006*k,"flat",INK,12)
	if k>.68 and seal and chance(.63):
		var t=p+V(0,.268,.225)*k
		var up=V(0,1.,.247)
		quad(t-up*.092*k,t+X*.087*k,t+up*.092*k,t-X*.087*k,"flat","a93628")
		quad(t-up*.069*k+Z*.002,t+X*.067*k+Z*.002,t+up*.069*k+Z*.002,t-X*.067*k+Z*.002,"flat","d76742")
func _brushholder(p):
	cyl(p+Y*.11,.095,.22,"flat","9a6532",10)
	for t in [.03,.19]:cyl(p+Y*t,.101,.026,"flat","583120",10)
	cyl(p+Y*.223,.085,.012,"flat","4c392c",10)
	for i in 6:
		var a=p+V(rnd(-.08,.08),.19,rnd(-.052,.052))
		var b=a+V(rnd(-.086,.086),rnd(.176,.336),rnd(-.07,.07))
		cone(a,b,.009,.01,"flat",choice([APRICOT,"5c3523","752a21"]),5,false)
		cone(b,b+(b-a)*.26,.016,.001,"flat",choice([INK,"ccb38a"]),5,false)
func _books(p,n):
	for j in n:
		push(p+Y*j*.062,rnd(-.07,.07))
		var c=choice([ENAMEL,"35465c","a5633e","5c5d3c"])
		box(V(0,.03,0),V(.393,.058,.297),"flat","ead5ad")
		box(V(0,.061,0),V(.409,.012,.311),"flat",c)
		box(V(-.178,.028,0),V(.063,.065,.311),"flat",c)
		plane(V(.122,.069,-.026),.059,.196,"flat","d8c7a3")
		for i in 4:box(V(-.18,.064,i*.07-.115),V(.053,.012,.012),"flat","dbaa76")
		pop()

func _censer(p,k=1.):
	var metal="735430"
	var verdigris="49655a"
	for i in 3:
		var a=TAU*i/3
		var u=V(sin(a),0,cos(a))
		cone(p+u*.145*k,p+Y*.17*k+u*.086*k,.021*k,.035*k,"flat",metal,7)
		cyl(p+u*.145*k+Y*.019*k,.036*k,.037*k,"flat",BRASS,6)
	cone(p+Y*.103*k,p+Y*.214*k,.103*k,.194*k,"flat",metal,12)
	cyl(p+Y*.219*k,.202*k,.053*k,"flat",verdigris,12)
	cyl(p+Y*.264*k,.212*k,.037*k,"flat",BRASS,12)
	cyl(p+Y*.286*k,.183*k,.017*k,"flat","a28d6b",12)
	for s in [-1,1]:
		_loop(p+V(s*.207,.258,0)*k,.064*k,.014*k,metal,8)
	for i in range(-1,2):
		var top=p+V(.047*i,.565-(i+1)*.04,0)*k
		cone(p+V(.024*i,.29,0)*k,top,.006*k,.006*k,"flat",WINE,5)
		cyl(top,.009*k,.016*k,"glow","ffac51",6)
	land.smoke.append([world(p+Y*.57*k),.27*k,1.34*k])

func _stool(p,angle,block=true):
	push(p,angle)
	_contact(O,.979,.853,.36)
	for i in [-1,1]:
		for j in [-1,1]:
			beam(V(i*.182,0,j*.165),V(i*.148,.33,j*.135),.061,"cedar","d6be9b")
		beam(V(i*.168,.125,-.149),V(i*.168,.125,.149),.035,"cedar")
	beam(V(-.162,.137,0),V(.162,.137,0),.035,"cedar")
	box(Y*.32,V(.443,.061,.394),"cedar","cc9779")
	box(Y*.365,V(.476,.05,.43),"cedar")
	plane(Y*.391,.39,.337,"room_cover","d6b37e",.71,.7)
	if block:
		var t=world(O)
		land.disc(t.x,t.z,.228)
	pop()
func _table(p,a=0.,variant=0):
	push(p,a)
	_contact(O,2.981,2.724,.391)
	var varnish="ffdfc4"
	var top="d4a96d"
	for i in [-1,1]:
		for j in [-1,1]:
			var leg=V(i*.601,.292,j*.601)
			_contact(leg-Y*.292,.422,.326,.532)
			box(leg,V(.095,.584,.095),"cedar",varnish)
			box(leg-Y*.242,V(.101,.063,.101),"flat","703e24")
			box(leg+Y*.195,V(.121,.061,.121),"cedar")
			box(leg+V(.036*i,.05,.035*j),V(.03,.275,.03),"flat",top)
		box(V(i*.59,.559,0),V(.074,.16,1.2),"cedar")
		box(V(0,.559,i*.59),V(1.2,.16,.074),"cedar")
		box(V(0,.445,i*.586),V(1.013,.067,.062),"red","b47143")
		for j in [-1,1]:
			beam(V(j*.60,.34,i*.586),V(j*.339,.53,i*.586),.067,"cedar")
			beam(V(i*.586,.34,j*.6),V(i*.586,.53,j*.339),.067,"cedar")
	box(Y*.632,V(1.391,.11,1.391),"cedar",varnish)
	box(Y*.696,V(1.465,.067,1.465),"cedar",varnish)
	for i in [-1,1]:
		box(V(0,.671,i*.701),V(1.414,.012,.012),"flat",BRASS)
		box(V(i*.701,.671,0),V(.012,.012,1.414),"flat",BRASS)
		box(V(0,.731,i*.654),V(1.30,.005,.009),"flat",BRASS)
		box(V(i*.654,.731,0),V(.009,.005,1.3),"flat",BRASS)
	plane(Y*.732,1.261,1.261,"room_oak","f0d1a0",.446,.446)
	if variant!=2:
		plane(Y*.736,.47,1.47,"fixed_blue" if variant==0 else "fixed_orange","c7a87d",1.,2.25)
		front(V(0,.59,.737),.47,.29,"fixed_blue" if variant==0 else "fixed_orange","ceb289",1.,.47)
		for i in 13:
			beam(V(i*.034-.207,.46,.737),V(i*.034-.207,rnd(.36,.42),.74),.014,"flat","be9052")
	_tea_service(Y*.739,1.,variant)
	pop()
	land.solid(p.x,p.z,1.52,1.52)

func _lantern(p,k=1.,paper="e74624",register=true):
	var dark="54221b"
	var gold="dcad58"
	var arc=[]
	for j in range(-4,5):
		var y=j*.061
		arc.append([y*k,sqrt(1.-pow(y/.328,2.))*.244*k])
	lathe(p,arc,"room_paper",paper,12)
	for s in [-1,1]:
		cyl(p+Y*.252*k*s,.175*k,.052*k,"cord",dark,12)
		cyl(p+Y*.277*k*s,.172*k,.018*k,"glow",gold,12)
		cyl(p+Y*.218*k*s,.184*k,.009*k,"cord",gold,12)
	for i in range(-3,4):
		var h=i*.061
		var r=sqrt(1.-pow(h/.328,2.))*.244+.002
		cyl(p+Y*h*k,r*k,.008*k,"cord",shade(paper,.721),12)
	cone(p-Y*.283*k,p-Y*.36*k,.021*k,.047*k,"cord",BRASS,7)
	cone(p-Y*.36*k,p-Y*.493*k,.03*k,.061*k,"cord",WINE,8)
	if register:land.lamps.append([world(p),2.15*k,4.93*k,.47])
func _hang(p,from_y,k=1.,paper="ed5828",register=true):
	var hold=bins
	bins={}
	var pt=p+Y*.295*k
	cone(pt,V(p.x,from_y,p.z),.014,.014,"cord","4f2d17",5)
	_lantern(p,k,paper,register)
	suspend(land,hold,V(p.x,from_y,p.z),p,land.lamps.size()-1 if register else -1)


func _dry_wood():
	if not library.all.has("room_paper"):
		var paper=ShaderMaterial.new()
		paper.shader=preload("res://shaders/annex_paper.gdshader")
		paper.set_shader_parameter("grain",load("res://assets/tiles/variation.png"))
		library.all["room_paper"]=paper
	if not library.all.has("room_haze"):
		var panes=ShaderMaterial.new()
		panes.shader=preload("res://shaders/annex_panes.gdshader")
		panes.set_shader_parameter("vapour",load("res://assets/tiles/variation.png"))
		panes.render_priority=-23
		library.all["room_haze"]=panes
	if not library.all.has("room_glaze"):
		var glaze=ShaderMaterial.new()
		glaze.shader=preload("res://shaders/annex_glaze.gdshader")
		glaze.set_shader_parameter("salt",load("res://assets/tiles/variation.png"))
		library.all["room_glaze"]=glaze
	if not library.all.has("room_cover"):
		var cover=library.get_mat("linen").duplicate()
		cover.set_shader_parameter("wave",0.)
		library.all["room_cover"]=cover
	# Furniture cloth is tucked under hard edges. Keep the indigo and
	# saffron prints, but do not pull the table setting away from the wood.
	for base in ["blue","orange"]:
		var key="fixed_"+base
		if not library.all.has(key):
			var pinned=library.get_mat(base).duplicate()
			pinned.set_shader_parameter("wave",0.)
			library.all[key]=pinned
	if not library.all.has("room_tiles"):
		var roof=ShaderMaterial.new()
		roof.shader=preload("res://shaders/annex_roof.gdshader")
		roof.set_shader_parameter("tiles",load("res://assets/tiles/tiley.png"))
		library.all["room_tiles"]=roof
	if not library.all.has("room_oak"):
		var timber=library.get_mat("floor").duplicate()
		timber.set_shader_parameter("paving",false)
		library.all["room_oak"]=timber
	if not library.all.has("room_loom"):
		var rug=ShaderMaterial.new()
		rug.shader=preload("res://shaders/annex_loom.gdshader")
		rug.set_shader_parameter("cloth",load("res://assets/tiles/variation.png"))
		library.all["room_loom"]=rug
	if not library.all.has("room_scroll"):
		var scroll=ShaderMaterial.new()
		scroll.shader=preload("res://shaders/annex_scroll.gdshader")
		scroll.set_shader_parameter("brush",load("res://assets/tiles/variation.png"))
		library.all["room_scroll"]=scroll
	
func _carpet(p,w,h):
	plane(p,w,h,"room_loom")
	for s in [-1,1]:
		for j in 56:
			var u=(float(j)+.51)/56.-.5
			var a=p+X*u*w+Z*s*h*.5
			var b=a+X*rnd(-.018,.018)+Z*s*rnd(.036,.118)
			beam(a,b,.012,"flat",choice(["cca055","b48841","b57736"]))
func _room_floor():
	_dry_wood()
	# A cutaway theatre with darkened edges and a wooden threshold.
	plane(V(0,-2.25,0),90.,80.,"flat","100f12")
	box(V(0,-.305,0),V(16.66,.56,11.32),"cedar","a47b61")
	plane(V(0,-.007,0),16.45,11.21,"flat","2a140f")
	for i in range(53):
		var step=16.45/53.
		var x=-8.225+step*(i+.5)
		var offset=rnd(0,1)
		var end=-5.599
		var n=0
		while end<5.587:
			var begin=end
			end=minf(end+(rnd(.563,2.218) if n==0 else rnd(1.89,3.66)), 5.599)
			var height=end-begin
			var stain=shade(choice(["ffe9cf","ffecda","edd3b4","d9c7ab","ffe0bc"]),rnd(.93,1.079))
			if height>.011:
				plane(V(x,-.001,(begin+end)*.5),step-.007,height-.008,"room_oak",stain,.1111,height/2.804,float(i%9)/9.,offset)
			if n>0 and chance(.686):
				for j in [-1,1]:
					cyl(V(x+j*step*.296,.003,begin+.043),.011,.005,"flat","604429",5)
			n+=1
	for i in [-1,1]:
		box(V(i*7.856,.01,0),V(.12,.03,11.08),"cedar","ceaf7d")
		box(V(i*7.621,.012,0),V(.022,.028,11.08),"flat","a47543")
		box(V(0,.01,i*5.235),V(15.74,.027,.11),"cedar","ceaf7d")
		box(V(0,.013,i*5.06),V(15.25,.027,.022),"flat","a47543")
	for i in [-1,1]:
		_contact(V(i*8.081,0,0),1.861,19.71,.413)
		_contact(V(i*4.59,0,5.576),9.661,1.435,.398)
	_contact(V(0.,0,-2.845),8.73,1.821,.582)
	_contact(V(-4.877,0,-4.904),6.207,1.811,.521)
	_contact(V(5.936,.024,-1.989),3.291,1.732,.508)
	_carpet(V(.0,.021,1.638),2.48,6.58)
	_carpet(V(5.79,.016,-2.71),3.37,3.21)
	for t in [-1,1]:
		box(V(5.79,.038,-2.71+t*1.534),V(3.37,.033,.053),"cedar")
	land.mark("exit",0,4.97,1.52,1.065)
	
func _pillar(p,h,r,deco=true):
	cyl(p+Y*.114,r*1.47,.223,"granite","e1ca9d",8)
	cyl(p+Y*.246,r*1.29,.088,"granite","e6d4b9",8,r*1.2)
	cyl(p+Y*(.281+(h-.281)*.5),r,h-.281,"red","dbb699",12,r*.91)
	for i in [.326,.449,h-.31,h-.175]:
		cyl(p+Y*i,r*1.071,.055,"flat","403028",12)
		cyl(p+Y*(i+.024),r*1.082,.013,"flat",BRASS,12)
	if deco:
		for i in 3:
			var a=r*(2.9+i*1.03)
			box(p+Y*(h-.32+i*.112),V(a,.105,a*.68),"cedar")
			for s in [-1,1]:
				box(p+V(s*a*.465,h-.32+i*.112,0),V(.06,.093,a*.7),"red")
		for s in [-1,1]:
			beam(p+V(0,h-.78,0),p+V(s*.67,h-.1,0),.093,"cedar")
			beam(p+V(s*.25,h-.56,0),p+V(s*.53,h-.56,0),.076,"red")
			
# Windows consist of real intersecting slats, not painted light rectangles.
func _open_lattice(center,w,h,panes):
	push(center)
	var u=w/panes
	for s in [-1,1]:
		box(V(s*w*.5,0,0),V(.12,h+.22,.162),"cedar","c7ab8b")
		box(V(0,s*h*.5,.023),V(w+.13,.129,.181),"cedar","eac094")
		box(V(0,s*(h*.5-.195),0),V(w+.06,.052,.114),"red","dcab75")
	for i in panes:
		var x=-w*.5+i*u
		box(V(x,0,0),V(.079,h,.092),"cedar")
		for s in [-1,1]:
			for j in [-1,1]:
				var px=x+.5*u+j*.187*u
				box(V(px,s*(h*.5-.271),0),V(.025,.218,.057),"cedar")
			box(V(x+.5*u,s*(h*.5-.38),0),V(u-.055,.035,.057),"cedar")
		beam(V(x+.5*u,-h*.5+.38,0),V(x+.5*u,h*.5-.38,0),.027,"cedar")
		for s in [-1,1]:
			beam(V(x,0,0),V(x+u*.5,.32*s,0),.036,"cedar")
			beam(V(x+u*.5,.32*s,0),V(x+u,0,0),.036,"cedar")
	box(V(0,-h*.5-.147,.075),V(w+.42,.136,.414),"cedar")
	pop()
func _casing(p,w,h):
	box(p,V(w,h,.18),"lime","f7c496")
	for s in [-1,1]:
		box(p+V(0,s*(h*.5-.046),.104),V(w,.094,.09),"cedar")
		box(p+V(s*(w*.5-.064),0,.107),V(.11,h,.11),"cedar")

func _room_walls():
	# North wall. Window at left, celadon cabinet in the centre, storytelling screen at right.
	_casing(V(2.66,2.03,-5.65),11.29,4.18)
	box(V(-5.43,.431,-5.65),V(4.91,.861,.206),"lime","e9d6bd")
	box(V(-5.43,3.83,-5.65),V(4.91,.76,.206),"lime","e9d6bd")
	_open_lattice(V(-5.43,2.181,-5.55),4.86,2.59,7)
	for j in [-1,1]:
		push(V(j*8.19,0,0),-j*PI*.5)
		if j==-1:
			_casing(V(0,.483,0),11.26,1.01)
			_casing(V(0,3.82,0),11.26,.756)
			for side in [-1,1]:
				_open_lattice(V(.36+side*2.10,2.224,.03),3.87,2.41,6)
			_casing(V(-4.75,2.17,0),1.62,2.688)
			_casing(V(5.01,2.17,0),1.25,2.688)
		else:
			_casing(V(0,2.01,0),11.26,4.25)
			for i in 4:
				var z=i*2.44-3.61
				box(V(z,2.28,.121),V(2.04,2.14,.08),"window","ffe1b0")
				for d in [-1,1]:
					box(V(z+d*1.025,2.28,.192),V(.099,2.33,.117),"cedar")
					box(V(z,2.28+d*1.075,.192),V(2.15,.094,.117),"cedar")
		for col in [-5.42,-.234,4.0,5.32]:
			_pillar(V(col,0,.11),4.035,.147)
		box(V(0,3.96,.061),V(11.31,.293,.296),"cedar","d4aa89")
		box(V(0,.293,.125),V(11.29,.483,.08),"cedar","caa788")
		box(V(0,.571,.165),V(11.36,.077,.104),"red","d9b278")
		pop()
	for px in [-7.924,-2.915,2.94,7.91]:
		_pillar(V(px,0,-5.29),4.118,.162)
	box(V(0,4.1,-5.355),V(16.67,.305,.41),"cedar")
	box(V(0,3.913,-5.305),V(16.63,.086,.315),"red")
	box(V(0,3.82,-5.265),V(16.61,.047,.292),"flat","9d6730")
	for x in [-6.94,-4.09,3.51,7.21]:
		_hang(V(x,2.744,-4.68),4.02,1.12 if x<0 else .95,"eb4e24")
	for j in [-1,1]:
		var x=j*7.49
		_hang(V(x,2.83,-.21),3.88,1.12,"ec7231")
		_hang(V(x,2.79,3.72),3.86,1.03,"e25522")
		# Front cutaway edge is low enough to see the actor entering and exiting.
		_pillar(V(j*1.54,0,5.65),1.33,.105,false)
		_pillar(V(j*6.44,0,5.65),1.92,.136,false)
		box(V(j*4.88,.27,5.655),V(6.6,.551,.233),"cedar","ab8e79")
		box(V(j*4.88,.571,5.645),V(6.64,.083,.268),"red","ab8e79")
		for i in 28:
			box(V(j*(1.73+i*.229),.834,5.64),V(.048,.496,.047),"cedar")
		box(V(j*4.88,1.08,5.64),V(6.64,.12,.136),"cedar")
		_hang(V(j*6.46,1.39,5.98),1.97,.921,"ec5329")
		box(V(j*6.45,1.956,5.76),V(.16,.12,.77),"cedar")
		box(V(j*1.54,1.33,5.63),V(.39,.12,.39),"cedar")
		blob(V(j*1.54,1.53,5.63),V(.137,.15,.137),"flat","966332",8,4)
		if j<0:_hang(V(j*2.49,2.77,-4.76),4.08,.89,"f4a754")
	# Open central doorway, stone rise and warm ground line.
	for j in 3:
		box(V(0,-.095-.162*j,5.63+.361*j),V(3.11,.204,.381),"stair","c9b99d")
	box(V(0,.048,5.457),V(2.927,.079,.141),"cedar")
	tile(V(0,-.482,13.922),43.56,15.888,"brick","817667")
	for j in [-1,1]:
		beam(V(j*1.572,.042,5.618),V(j*1.572,-.433,6.706),.147,"granite","b39e72")
		box(V(j*4.842,-.238,6.078),V(6.672,.476,.798),"brick","ad9777")
	# Top trimmed beam boards and paired fretwork.
	for i in range(-4,5):
		var x=i*1.763
		box(V(x,3.687,-5.245),V(1.697,.197,.162),"flat","4a271b")
		for dir in [-1,1]:
			box(V(x+dir*.522,3.687,-5.14),V(.452,.051,.036),"flat","ae6c39")
			box(V(x+dir*.289,3.687,-5.14),V(.055,.146,.036),"flat","ae6c39")
		beam(V(x-.156,3.688,-5.135),V(x,3.799,-5.135),.028,"flat",BRASS)
		beam(V(x+.156,3.688,-5.135),V(x,3.799,-5.135),.028,"flat",BRASS)
		beam(V(x-.156,3.688,-5.135),V(x,3.578,-5.135),.028,"flat",BRASS)
		beam(V(x+.156,3.688,-5.135),V(x,3.578,-5.135),.028,"flat",BRASS)
	
func _cabinet():
	# Wall cabinet with misaligned jars, papers, bamboo tubes, and lidded teacups.
	box(V(0,1.587,-5.319),V(5.26,3.17,.178),"cedar","b89a7e")
	for k in range(5):
		var y=.564+k*.635
		box(V(0,y,-5.04),V(5.44,.091,.733),"cedar","ffdba2")
		box(V(0,y-.034,-4.675),V(5.42,.041,.027),"flat","c38b4c")
		for j in 10:
			if k==4 or (k==1 and j in [2,8]) or (k==3 and j in [5,7]) or (k==2 and j==6):continue
			var x=-2.264+j*.503
			var p=V(x+rnd(-.034,.035),y+.048,-4.988+rnd(-.072,.052))
			if k in [0,2] and chance(.56):
				_wine(p,rnd(.71,.94),choice(["583120","633724","40302c","3c5651"]),true)
			elif chance(.48):
				_books(p,rng.randi_range(3,7))
			elif chance(.53):
				_wine(p,rnd(.47,.82),choice(["a3805c","699889","3d6e67","ccceaf"]),false)
			else:
				var t=choice(["d4dcbe","3d7058","a7592d"])
				cyl(p+Y*.143,.125,.286,"flat",t,9)
				cyl(p+Y*.296,.134,.041,"flat","91552d",9)
				cyl(p+Y*.332,.035,.044,"flat",BRASS,8)
	for j in range(6):
		var x=-2.525+j*1.01
		box(V(x,1.58,-4.972),V(.076,3.128,.59),"cedar")
		box(V(x,1.58,-4.649),V(.103,3.208,.075),"red","a57049")
	box(V(0,3.224,-5.),V(5.61,.16,.893),"cedar")
	for s in [-1,1]:
		box(V(s*2.806,1.756,-4.103),V(.247,3.48,.209),"cedar")
		_hang(V(s*2.663,2.5,-3.856),3.53,.871,"ed602e")
	box(V(0,3.469,-4.059),V(5.926,.186,.263),"cedar")
	box(V(0,3.32,-3.943),V(3.218,.91,.144),"cedar")
	front(V(0,3.32,-3.863),3.127,.817,"house")
	# Main serving board.
	box(V(0,.417,-3.214),V(5.827,.83,.928),"cedar","d4aa80")
	for k in 5:
		var x=-2.295+k*1.146
		box(V(x,.412,-2.743),V(1.093,.67,.058),"cedar","ffa96f")
		box(V(x,.42,-2.709),V(.955,.506,.046),"red","975833")
		box(V(x,.423,-2.681),V(.864,.401,.021),"cedar","e8b782")
		for s in [-1,1]:
			cyl(V(x+s*.099,.422,-2.628),.029,.039,"flat",BRASS,6)
			_loop(V(x+s*.099,.382,-2.651),.036,.009,BRASS,7)
	box(V(0,.859,-3.214),V(6.083,.142,1.082),"cedar")
	box(V(0,.949,-3.214),V(5.992,.046,1.018),"cedar","f1cd9b")
	front(V(0,.541,-2.64),1.31,.622,"fixed_blue","c8d6cd",1.,1.3)
	# Reserve the leading edge for the leaning, camera-facing sprite.
	land.solid(0,-3.842,6.052,3.281)
	_books(V(-1.17,.976,-2.979),3)
	_brushholder(V(-1.531,.976,-3.302))
	_tea_service(V(.12,.974,-3.275),.89,0)
	_censer(V(1.822,.974,-3.09),1.113)
	for k in range(4):
		_wine(V(-2.55+(k%2)*.513,.972,-3.403+floori(float(k)/2)*.423),.721,"623a28",k!=2)
	for i in range(4):
		_cup(V(1.057+i*.187,.976,-3.184),.99,"dee4cc",false)
	box(V(2.487,1.003,-3.171),V(.527,.065,.715),"flat","9a6039")
	for k in range(5):
		beam(V(2.302+k*.094,1.047,-3.451),V(2.302+k*.094,1.047,-2.89),.014,"flat","45291d")
		for t in range(5):
			blob(V(2.302+k*.094,1.056,-3.44+t*.062+rnd(0,.014)),V(.04,.036,.029),"flat","71361d",6,3)


func _plant(p,k=1.,jade=true):
	_contact(p,.873*k,.825*k,.526)
	cyl(p+Y*.17*k,.204*k,.34*k,"room_glaze","477468" if jade else "9d452c",11,.27*k)
	cyl(p+Y*.354*k,.285*k,.078*k,"room_glaze","ae7553" if not jade else "6e9c88",11)
	cyl(p+Y*.401*k,.256*k,.021*k,"room_glaze","4d3628",11)
	for i in range(5):
		var a=p+V(rnd(-.146,.126),.396,rnd(-.126,.126))*k
		var b=a+V(rnd(-.258,.213),rnd(.324,.98),rnd(-.1,.22))*k
		cone(a,b,.013*k,.005*k,"room_glaze","37542a",6)
		for s in [0,1]:
			leaf(a.lerp(b,.694+s*.282),rnd(.621,.81)*k,rnd(.36,.517)*k,choice(["bamboo0","bamboo1"]),WHITE,rnd(-.35,.25),rnd(-.64,.64),-.23)
func _panel():
	# Folding silk screen; the painting is generated over three connected leaves.
	for i in range(3):
		var p=V(5.45+(i-1)*1.34,1.66,-4.46+abs(i-1)*.216)
		var a=[-.29,.0,.29][i]
		push(p,a)
		box(V(0,0,-.043),V(1.4,3.17,.068),"cedar")
		quad(V(-.619,-.78,0),V(.619,-.78,0),V(.619,1.39,0),V(-.619,1.39,0),"room_scroll",WHITE,float(i)/3.,float(i+1)/3.)
		for s in [-1,1]:
			box(V(s*.637,.0,.018),V(.044,3.13,.052),"flat",BRASS)
			box(V(s*.557,-1.334,.011),V(.126,.65,.109),"cedar")
			box(V(0,s*1.116+.307,.018),V(1.31,.036,.055),"flat",BRASS)
		box(V(0,-1.121,.011),V(1.017,.406,.033),"red","9a6951")
		for j in range(6):
			beam(V(-.465+j*.152,-1.319,.05),V(-.465+j*.152,-.896,.05),.042,"cedar")
		pop()
	land.solid(5.605,-4.698,4.29,1.477)
	# Storyboard, black tea cup, ivory fan and a block of hardwood.
	var lect=V(5.95,0,-1.953)
	box(lect+Y*.621,V(1.814,.103,.649),"cedar")
	box(lect+Y*.679,V(1.881,.027,.681),"cedar","ffc282")
	for s in [-1,1]:
		box(lect+X*.733*s+Y*.293,V(.147,.586,.484),"cedar")
		box(lect+X*.733*s+Y*.049,V(.237,.098,.576),"cedar")
		box(lect+X*.733*s+Y*.527,V(.271,.14,.534),"cedar")
	box(lect+Y*.403,V(1.426,.285,.366),"red")
	front(lect+V(0,.403,.325),1.036,.506,"fixed_orange","e3774e",.81,.824)
	box(lect+V(0,.151,.326),V(1.042,.037,.044),"flat",APRICOT)
	for i in range(15):
		beam(lect+V(-.49+i*.07,.151,.326),lect+V(-.49+i*.07,rnd(.071,.115),.337),.011,"flat",APRICOT)
	_cup(lect+V(.672,.696,.009),1.35,"93b2ad")
	_books(lect+V(-.585,.696,.007),1)
	box(lect+V(.19,.747,.077),V(.261,.106,.106),"cedar","a56c46",.30)
	for i in range(9):
		var theta=PI*.19+i*.086
		var from=lect+V(-.032,.699+i*.003,.209)
		var to=from+V(-cos(theta)*.371,0,-sin(theta)*.372)
		beam(from,to,.024,"flat","e3c18d",.008)
	land.solid(5.95,-1.841,1.892,.889)
	land.npc("storyteller",5.95,-2.45,.25,2.073)
	_plant(V(3.731,0,-3.917),1.35)
	_plant(V(7.548,0,-3.761),1.66,false)
	for x in [3.731,7.54]:land.disc(x,-3.86,.349)

func _room_furniture():
	_cabinet()
	_panel()
	_table(V(-5.24,0,-1.844),.012,0)
	_table(V(3.784,0,1.859),-.051,1)
	_table(V(-3.445,0,2.58),.023,2)
	for a in [
		[V(-6.084,0,-2.32),-.071,"guest1"],
		[V(-4.363,0,-1.49),.016,"guest2"],
		[V(4.714,0,1.627),-.084,"guest3"]]:
		var p=a[0]
		_stool(p,a[1],false)
		land.npc(a[2],p.x,p.z,.216)
		land.marks.erase(a[2])
	for s in [V(-5.42,0,-.737),V(-5.35,0,-2.931),V(3.521,0,2.986),V(2.651,0,1.764),V(3.608,0,.783),V(-2.35,0,2.41),V(-4.56,0,2.676),V(-3.62,0,1.422)]:
		_stool(s,rnd(-.21,.17))
	_bench(V(-3.413,0,3.716))
	for s in [-1,1]:
		_pillar(V(s*6.536,0,.264),3.871,.111)
		land.disc(s*6.536,.264,.179)
		box(V(s*6.691,3.996,-.464),V(2.998,.212,.259),"cedar")
		box(V(s*6.661,4.108,-.464),V(3.101,.096,.287),"red","7d492a")
		box(V(s*6.661,3.895,-.464),V(3.087,.046,.308),"flat","91632d")
		box(V(s*6.536,3.924,-.085),V(.237,.204,1.164),"cedar")
		beam(V(s*6.536,3.225,.264),V(s*6.536,3.926,-.464),.087,"cedar")
		# The two splayed arms end at x ± .67, y 3.771, z .264.
		# Receive them on a transverse timber and key it to the lantern beam.
		var cap=V(s*6.536,3.806,.264)
		box(cap,V(1.543,.113,.162),"cedar","e8c397")
		for hand in [-1,1]:
			var shoe=cap+X*(.631*hand)
			box(shoe,V(.194,.144,.172),"red","d2a87e")
			beam(shoe+V(0,.014,.023),shoe+V(0,.117,-.768),.084,"cedar")
			box(shoe+Z*.089,V(.127,.063,.018),"flat","536c5c")
			box(shoe+Z*.102,V(.037,.037,.019),"flat",BRASS)
		for x in [5.397,7.738]:
			box(V(s*x,3.996,-.464),V(.078,.243,.285),"flat","4a2e1d")
			box(V(s*x,4.107,-.464),V(.094,.034,.316),"flat",BRASS)
		_hang(V(s*5.541,3.379,-.464),3.895,.849,"d44823")
		for j in range(2):
			_hang(V(s*(6.073+j*.613),3.487,-.464),3.895,.554,"e69c41" if j!=1 else "e76b32",false)
	# Potted orchids and two ranks of wine storage by the door.
	for n in [V(-7.324,0,-4.912),V(-7.51,0,4.43),V(7.627,0,.934),V(-7.41,0,-.33)]:
		_plant(n,rnd(1.192,1.541),chance(.84))
		land.disc(n.x,n.z,.423)
	box(V(-4.732,.509,-4.979),V(3.725,.18,.614),"cedar")
	for i in range(6):
		var ledge=V(-6.193+i*.612,.601,-4.968)
		if i==0:_steamer_stack(ledge,2,.705)
		elif i==4:_stove(ledge,.777)
		elif i==5:
			for count in 4:
				cyl(ledge+Y*(.061+.042*count),.087,.121,"room_glaze","96b3a2",11,.168)
				cyl(ledge+Y*(.127+.042*count),.168,.012,"room_glaze","d4d7bd",11)
		else:_wine(ledge,rnd(.619,.892),choice(["7e3c2c","41302b","493c2b"]))
		if i in [0,2,3,5]:
			box(V(-6.193+i*.612,.21,-4.971),V(.108,.42,.511),"cedar")
	land.solid(-4.732,-4.991,3.71,.683)
	for j in range(4):
		for i in range(2):
			var k=V(6.277+i*.763+sin(j*4.23+i)*.056,0,2.146+j*.798+cos(j*.93+i)*.046)
			if j==1 and i==0:_steamer_stack(k,3,1.122)
			elif j==2 and i==1:_steamer_stack(k,4,1.142)
			elif j==0 and i==1:_wine(k,1.568,"31564e",false)
			else:_wine(k,rnd(1.173,1.504),choice(["572f28","563122","3a4340","7a4b2c"]),true)
	land.solid(6.674,3.33,1.542,3.088)
	# Folding bamboo blind in the left foreground, hung from wood brackets.
	var blind=V(-7.312,0,3.29)
	beam(blind+V(-.906,2.68,0),blind+V(1.41,2.68,0),.096,"cedar")
	# A wooden stay and a thin cord suspend the blind from the wall plate.
	beam(blind+V(-.8,3.86,0),blind+V(-.8,2.65,0),.073,"cedar")
	beam(blind+V(-.8,3.346,0),blind+V(-.17,2.687,0),.061,"cedar")
	cone(blind+V(-.801,3.955,.025),blind+V(1.211,2.677,.025),.012,.012,"flat","8d603b",5)
	for i in 23:
		var p=blind+Y*(2.608-i*.046)
		beam(p-.56*X,p+1.216*X,.039,"flat",choice(["b67434","ce9244","ae7030","c3964d"]),.022)
	for j in [-.431,.095,.631,1.101]:
		beam(blind+V(j,2.661,.034),blind+V(j,1.526,.034),.019,"flat","593a22")
	for p in [V(-5.92,0,4.362),V(-6.846,0,1.316)]:
		_wine(p,1.71,"553627")
		land.disc(p.x,p.z,.39)
	_umbrella_stand(V(-6.213,0,3.461))
	
func _room_finish():
	# Exterior courtyard seen only through real window openings. Non-casting so
	# that the right amount of late sunlight reaches the timber.
	tile(V(-10.143,-.21,-3.429),4.183,9.287,"grass")
	tile(V(-3,-.21,-8.67),19.,6.1,"grass")
	for i in 16:
		var p=V(rnd(-11.14,-8.941),.11,rnd(-6.76,1.16))
		if i%2==0:p=V(rnd(-8.17,-2.278),0.,rnd(-8.658,-6.881))
		var h=rnd(.83,1.614)
		cone(p,p+Y*h,.138,.082,"bark")
		for j in range(3):
			leaf(p+V(rnd(-.671,.723),h+rnd(-.49,.481),rnd(-.47,.52)),rnd(1.419,2.311),rnd(1.148,1.721),choice(["peach1","spring0","gold1","spring1","green1"]),"fff3dd",rnd(-.213,.346))
	front(V(0,1.31,-9.77),20.,3.21,"lime","e6e3c1",5.,2.)
	side(V(-11.39,1.31,-2.11),8.2,3.21,"lime","effad1")
	front(V(-5.43,2.181,-5.756),4.963,2.726,"room_haze")
	side(V(-8.342,2.227,-.356),8.428,2.583,"room_haze")
	finish(land.root,"ThroughTheLattice",false)
	var mesh=QuadMesh.new()
	mesh.size=Vector2(2,2)
	var mat=ShaderMaterial.new()
	mat.shader=preload("res://shaders/annex_sun.gdshader")
	if library.lite:mat.set_shader_parameter("samples",12)
	mat.set_shader_parameter("flecks",load("res://assets/tiles/variation.png"))
	mat.render_priority=-15
	mesh.material=mat
	var ray=MeshInstance3D.new()
	ray.name="LightInTheTransom"
	ray.mesh=mesh
	ray.extra_cull_margin=256.
	ray.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	land.root.add_child(ray)
	# Warm bounced fill just inside the windows and under the rafters.
	var skyglass=WindowBounce.new()
	skyglass.name="BouncedSunlight"
	skyglass.place=land
	land.root.add_child(skyglass)
	for desc in [
		[V(-6.854,2.465,1.593),.95,5.57,"ffe4ad"],
		[V(-5.311,2.324,-4.012),.78,5.263,"ffe1a3"],
		[V(5.207,1.864,-3.449),.74,4.05,"ffb06e"],
		[V(-.381,3.25,1.229),2.66,8.21,"ffda9f"],
		[V(-3.846,1.984,2.259),1.047,4.119,"ffbc75"],
		[V(3.914,1.982,1.831),.945,3.984,"ffbb79"],
		[V(.072,1.817,-2.263),1.314,4.275,"ffd291"],
		[V(-.034,1.945,5.112),1.343,4.873,"ffb86d"]]:
		var lamp=OmniLight3D.new()
		lamp.position=desc[0]
		lamp.light_color=Color(desc[3])
		lamp.omni_attenuation=.75
		lamp.omni_range=desc[2]
		lamp.light_energy=desc[1]
		lamp.light_specular=.521
		skyglass.profiles.append([lamp,desc[1],Color(desc[3])])
		skyglass.add_child(lamp)
	
# A thin two-part stone edge lets the walkable court stand above the misty valley.


func _ridge_materials():
	if not library.all.has("ridge_runes"):
		var runes=ShaderMaterial.new()
		runes.shader=preload("res://shaders/annex_inscription.gdshader")
		runes.set_shader_parameter("variation",load("res://assets/tiles/variation.png"))
		runes.set_shader_parameter("characters",load("res://assets/ui/stele.png"))
		library.all["ridge_runes"]=runes
	if not library.all.has("ridge_mist"):
		var mist=ShaderMaterial.new()
		mist.shader=preload("res://shaders/annex_mist.gdshader")
		mist.set_shader_parameter("fogmap",load("res://assets/tiles/variation.png"))
		mist.render_priority=-25
		library.all["ridge_mist"]=mist
	if not library.all.has("ridge_crag"):
		var crag=ShaderMaterial.new()
		crag.shader=preload("res://shaders/annex_crag.gdshader")
		crag.set_shader_parameter("variation",load("res://assets/tiles/variation.png"))
		crag.set_shader_parameter("face",load("res://assets/tiles/granite.png"))
		crag.set_shader_parameter("moss",load("res://assets/tiles/grass.png"))
		library.all["ridge_crag"]=crag
	if not library.all.has("ridge_haze"):
		var valley=ShaderMaterial.new()
		valley.shader=preload("res://shaders/annex_valley.gdshader")
		valley.set_shader_parameter("variation",load("res://assets/tiles/variation.png"))
		library.all["ridge_haze"]=valley
	if not library.all.has("ridge_marks"):
		var pattern=ShaderMaterial.new()
		pattern.shader=preload("res://shaders/annex_emblem.gdshader")
		pattern.set_shader_parameter("grain",load("res://assets/tiles/variation.png"))
		pattern.set_shader_parameter("stone",load("res://assets/tiles/slate.png"))
		library.all["ridge_marks"]=pattern
func _paver_band(a,b,w,steps,mat):
	for i in steps:
		var p0=a.lerp(b,float(i)/steps)+Y*rnd(-.01,.009)
		var p1=a.lerp(b,float(i+1)/steps)+Y*rnd(-.01,.009)
		var perp=(b-a).normalized().cross(Y)*w*.5
		var span=(p1-p0)*.494
		if chance(.5):perp=-perp
		var angle=atan2(-(p1-p0).z,(p1-p0).x)
		box((p0+p1)*.5+Y*rnd(-.013,.003),V(span.length()*2,.13,w),mat,shade("d9d9bd",rnd(.82,1.09)),angle)
		if chance(.41):
			var p=p0.lerp(p1,.5)+perp*.741
			box(p+Y*.068,V(rnd(.059,.141),.011,rnd(.023,.059)),"flat","75804a",rnd(-.67,.61))
func _weathered_rail(p,h=.836,damaged=false):
	_contact(p,.792,.733,.393)
	box(p+Y*.086,V(.367,.172,.367),"stair","b9c1aa")
	box(p+Y*.203,V(.271,.082,.271),"granite","dadecd")
	box(p+Y*h*.553,V(.219,h*.768,.219),"granite","c0c5b9")
	box(p+Y*h*.937,V(.292,.105,.292),"granite","d7d9c3")
	if not damaged:
		box(p+Y*(h+.032),V(.224,.081,.224),"slate","b6c6b0")
		blob(p+Y*(h+.16),V(.113,.143,.113),"granite","dedfce",7,4,.098)
	else:
		blob(p+Y*(h+.042),V(.145,.053,.113),"granite","829364",7,4,.21)
	for i in range(4):
		blob(p+V(rnd(-.108,.113),.096,rnd(-.131,.108)),V(rnd(.036,.097),rnd(.014,.056),.059),"flat",choice(["647035","84984e","647543"]),6,3,.14)
func _rail(a,b,n,gate=false):
	var fixed=bins
	for j in range(n+1):
		var t=float(j)/n
		var p=a.lerp(b,t)
		var broken=j%5==2
		# Isolate the two centre spans, without changing the seed, posts
		# or collision line used by the original practice court.
		if gate and j==4:
			land.dynamic.rail=finish(land.root,"NorthRail")
			bins=fixed
		_weathered_rail(p,.613 if broken else .768,broken)
		if gate and j==2:bins={}
		if j<n:
			var q=a.lerp(b,float(j+1)/n)
			beam(p+Y*.214,q+Y*.214,.121,"granite","b3b9a4",.163)
			beam(p+Y*.523,q+Y*.523,.143,"granite","c8cdb4",.151)
			for u in [.27,.5,.73]:
				box(p.lerp(q,u)+Y*.37,V(.086,.243,.086),"granite","bfc2a7")
func _stone_lamp(p,k=1.,power=1.81):
	_contact(p,1.512*k,1.384*k,.471)
	land.disc(p.x,p.z,.327*k)
	var base="d3d8c3"
	box(p+Y*.085*k,V(.606,.168,.606)*k,"stair","acb09c")
	cyl(p+Y*.225*k,.282*k,.138*k,"granite",base,8,.184*k)
	cyl(p+Y*.469*k,.126*k,.422*k,"granite","b7b99d",8,.148*k)
	cyl(p+Y*.689*k,.178*k,.1*k,"granite",base,8,.261*k)
	box(p+Y*.783*k,V(.582,.126,.582)*k,"granite",base)
	box(p+Y*1.044*k,V(.307,.424,.307)*k,"glow","f09743")
	for i in [-1,1]:
		for j in [-1,1]:
			box(p+V(.181*i,1.052,.181*j)*k,V(.082,.462,.082)*k,"granite",base)
		box(p+V(.175*i,1.001,0)*k,V(.031,.031,.374)*k,"flat","704827")
		box(p+V(0,1.001,.175*i)*k,V(.374,.031,.031)*k,"flat","704827")
	box(p+Y*1.287*k,V(.542,.112,.542)*k,"stair",base)
	for i in 4:
		var t=Y*1.316*k
		var a=p+t+V(-.359,.04,.359).rotated(Y,i*PI*.5)*k
		var b=p+t+V(.359,.04,.359).rotated(Y,i*PI*.5)*k
		var c=p+t+V(.083,.22,.083).rotated(Y,i*PI*.5)*k
		var d=p+t+V(-.083,.22,.083).rotated(Y,i*PI*.5)*k
		quad(a,b,c,d,"granite",choice(["9aaa82","c4c6a2","828862"]))
		beam(a,b,.059*k,"granite","acb79d")
		beam(a,d,.038*k,"granite","bcc6ac")
	cyl(p+Y*1.548*k,.105*k,.086*k,"granite",base,8)
	blob(p+Y*1.649*k,V(.091,.125,.091)*k,"granite",base,8,5,.08)
	land.lamps.append([world(p+Y*1.036*k),power*k,4.32*k,.085])
	
func _ridge_court():
	_ridge_materials()
	# Two steps of heavy retaining stone, moss at the exposed edges.
	_hillside()
	for s in [1,-1]:
		for j in 19:
			var h=V(s*rnd(5.176,14.9),-2.443,rnd(-13.399,-8.166))
			blob(h,V(rnd(1.21,3.11),rnd(.67,2.48),rnd(.796,2.47)),"ridge_crag","849a8b",7,4,.173)
	for i in [-1,1]:
		for j in 28:
			var t=V(i*rnd(2.891,10.982),-1.39,rnd(7.262,11.473))
			leaf(t,rnd(1.836,3.563),rnd(1.538,2.76),choice(["pine1","green1","green0"]),"668667",rnd(-.31,.21))
	box(V(0,-1.139,.018),V(21.04,2.077,13.503),"brick","9daca2",0.,false)
	tile(V(0,-.054,.018),21.014,13.478,"grass","a5ba8c")
	box(V(0,-.114,0),V(15.64,.158,10.69),"brick","d2d4bc",0.,false)
	tile(V(0,.002,0),15.427,10.42,"slate","b9bfc0")
	for s in [-1,1]:
		var a=V(-7.69,-.049,s*5.213)
		var b=V(7.69,-.049,s*5.213)
		_paver_band(a,b,.408,18,"stair")
		_paver_band(V(s*7.663,-.048,-5.),V(s*7.663,-.048,5.),.397,12,"stair")
		_paver_band(V(-7.492,-.059,s*4.882),V(7.492,-.059,s*4.882),.151,16,"granite")
		_paver_band(V(s*7.327,-.059,-4.757),V(s*7.327,-.059,4.757),.151,10,"granite")
		# Interspersed stone apron outside the old courtyard.
		for i in range(7):
			var z=-4.121+i*1.292
			if chance(.83):
				box(V(rnd(8.04,8.547)*s,-.073,z+rnd(-.13,.13)),V(rnd(.463,.986),.083,rnd(.46,.91)),"stair","a8ae9e",rnd(-.28,.28))
	plane(V(0,.009,0),7.648,7.648,"ridge_marks")
	for i in 288:
		# Tiny chips and scattered raised leaves, intentionally quiet at centre.
		var x=rnd(-7.34,7.34)
		var z=rnd(-4.73,4.72)
		if x*x+z*z<16.8 and chance(.951):continue
		var a=V(x,.014,z)
		var len=rnd(.018,.114)
		var axis=V(len,0,0).rotated(Y,rnd(.1,PI))
		var cross=axis.cross(Y)*rnd(.142,.237)
		var tint=choice(["73775a","556343","8c9d61","8d855c","c0ac6a","595f38"])
		quad(a-axis,a-cross,a+axis,a+cross+Y*rnd(.007,.043),"flat",tint)
	# Low north rail and side balustrades. Walkable edging is kept clear.
	_rail(V(-5.295,.01,-6.33),V(5.31,.01,-6.33),6,true)
	land.solid(0.,-6.245,10.937,.98)
	for s in [-1,1]:
		_rail(V(s*9.487,0,-3.03),V(s*9.487,0,3.643),4)
		_rail(V(s*2.055,-.024,5.789),V(s*6.592,-.024,5.789),3)
		land.solid(s*4.323,5.789,4.73,.146)
		_stone_lamp(V(2.673*s,-.031,5.922),.82,2.15)
		_stone_lamp(V(5.449*s,-.021,-6.097),1.028,2.13)
		land.disc(5.449*s,-5.739,.446)
		_stone_lamp(V(9.537*s,-.029,-.44),.91,2.29)
		# Intentionally chipped front edges and low retaining brick.
		for j in 8:
			var t=V(s*(2.21+j*.954),-.513,rnd(6.24,6.59))
			blob(t,V(.84,rnd(.287,.514),rnd(.33,.68)),"granite","859480",7,4,.224)
	tile(V(0,.0,6.84),4.124,2.878,"stair","c1c9b3")
	for i in 12:
		var p=V(0,-.112-.172*i,8.488+i*.426)
		box(p,V(4.13,.21,.413),"stair",shade("cdd2b6",rnd(.8,1.02)))
		for j in [-1,1]:
			box(p+V(j*2.066,.132,0),V(.253,.239,.419),"granite","bcbfac")
	for s in [-1,1]:
		beam(V(s*2.103,.557,7.445),V(s*2.105,-1.608,13.374),.17,"granite","95a393")
	for i in range(3):
		for s in [-1,1]:
			_weathered_rail(V(2.095*s,-.711*i,7.419+1.91*i),.719,i==1)
	land.mark("return",0,6.5,1.52,1.153)
	land.npc("swordsman",0,-1.25,0,1.83)
	land.npc("dummy",5.78,1.88,.315,1.423)
	land.marks["dummy"].up=1.268
	land.mark("stele",-6.06,-3.68,1.863,1.828)
	land.solid(-6.06,-3.459,1.911,1.476)
	land.flocks.append(V(-1.76,.615,-6.32))
	land.flocks.append(V(1.17,.06,5.552))
	_stele(V(-6.06,.033,-3.68))
	_sword_rest(V(7.438,0,-3.362))
	land.solid(7.384,-3.184,2.34,1.036)
	# Straw and chips on the practice side around the wooden dummy.
	for k in 32:
		var a=rnd(.0,TAU)
		var p=V(5.78,.02,1.88)+V(sin(a),0,cos(a))*rnd(.21,.843)
		box(p,V(rnd(.014,.031),.014,rnd(.041,.151)),"cedar","efba6b",rnd(.0,PI))


func _talisman(p,length,base="b13923",gap=.069):
	var points=[]
	var widths=[]
	for i in range(7):
		var s=i/6.
		points.append(p+V(-s*.157+sin(s*5.)*.08,-s*length,.074*s))
		widths.append(X*(1.-.21*s)*gap+Z*.016*sin(s*3.))
	strip(points,widths,"ribbon",base)
	
func _stele(p):
	push(p,.087)
	_contact(-Y*.021,3.64,2.166,.553)
	box(V(0,.109,0),V(1.837,.217,1.011),"stair","a9baa1")
	box(V(0,.268,-.035),V(1.499,.136,.79),"slate","c8cbb5")
	box(V(0,.383,-.036),V(1.333,.123,.675),"granite","9ca797")
	# Fractured crown. The inscription is a crop of the original script field.
	var crown=[V(-.558,2.186,0),V(-.458,2.287,0),V(-.269,2.306,0),V(-.137,2.482,0),V(.006,2.411,0),V(.147,2.48,0),V(.193,2.342,0),V(.331,2.23,0),V(.368,2.064,0),V(.56,2.015,0)]
	var qz=Z*.247
	for j in crown.size()-1:
		var a=crown[j]
		var b=crown[j+1]
		var q=V(a.x,.42,0)
		var r=V(b.x,.42,0)
		quad(q+qz,r+qz,b+qz,a+qz,"granite","d0d2c0",a.x+.5,b.x+.5,0.,1.9)
		quad(r-qz,q-qz,a-qz,b-qz,"granite","bbc4b6")
		quad(a+qz,b+qz,b-qz,a-qz,"granite","869376")
	for i in [-1,1]:
		var pz=V(.56*i,1.213,0)
		box(pz,V(.114,1.684,.511),"granite","b0beaa")
		for y in [.697,1.969]:
			box(V(.471*i,y,.278),V(.156,.112,.057),"granite","abc4a8")
	front(V(0,1.322,.259),.582,1.311,"ridge_runes","d5d6cf")
	for j in range(37):
		var index=rng.randi_range(0,crown.size()-1)
		var q=crown[index]+V(rnd(-.097,.098),rnd(-.042,.008),rnd(-.253,.251))
		if j%3==0:
			q=V(choice([1,-1])*rnd(.31,.618),rnd(.422,.921),.261)
		blob(q,V(rnd(.048,.149),rnd(.032,.113),rnd(.048,.106)),"flat",choice(["4f6a35","89a041","72813d","6d793a"]),6,3,.22)
	for i in 9:
		var n=V(rnd(-.459,-.292),.713+i*.115,.261)
		beam(n,n+V(.092,.093,.004),.013,"flat","4b4d42")
	for i in [-1,1]:
		for j in range(4):
			leaf(V(i*rnd(.6,.934),rnd(.149,.369),rnd(-.21,.32)),rnd(.34,.581),rnd(.34,.567),"grass0","a7c47b",rnd(-.246,.27))
		blob(V(.63*i,.155,.458),V(.241,.142,.142),"granite","92a074",7,4,.141)
	_censer(V(0,.224,.476),.829)
	_votive(V(-.58,.241,.485),.82)
	_talisman(V(-.559,2.301,.286),.781,"8c3021",.046)
	pop()
func _votive(p,k):
	var saved=rng.state
	# Low shielded cup. Warm light catches the carved rim and the incense.
	var bronze="896132"
	cyl(p+Y*.046*k,.148*k,.091*k,"flat",bronze,8,.112*k)
	cyl(p+Y*.119*k,.132*k,.059*k,"flat",BRASS,8)
	cyl(p+Y*.277*k,.106*k,.264*k,"glow","f69c42",8)
	for i in range(4):
		var t=V(1,0,1).rotated(Y,i*PI*.5)*.089*k
		beam(p+t+Y*.145*k,p+t+Y*.433*k,.021*k,"flat",bronze)
	cyl(p+Y*.433*k,.187*k,.053*k,"flat","5e4938",8)
	cyl(p+Y*.501*k,.156*k,.099*k,"flat",bronze,8,.039*k)
	blob(p+Y*.571*k,V(.036,.06,.036)*k,"flat",BRASS,7,4)
	land.lamps.append([world(p+V(.07,.337,.127)*k),1.097,2.354,.218])
	rng.state=saved

func _sword_rest(p):
	push(p,-.075)
	_contact(Y*.016,3.81,1.269,.415)
	for i in [-1,1]:
		box(V(i*1.01,.036,0),V(.289,.138,.76),"cedar")
		box(V(i*1.01,.69,0),V(.112,1.38,.118),"cedar")
		cyl(V(i*1.01,1.381,0),.09,.127,"flat",BRASS,8,.067)
		for h in [.246,1.109]:
			box(V(i*1.01,h,0),V(.144,.18,.139),"red")
			for j in [-1,1]:
				box(V(i*1.01,h+j*.067,0),V(.159,.027,.147),"flat",BRASS)
	for h in [.246,1.111]:box(V(0,h,0),V(2.306,.136,.136),"cedar")
	for j in range(5):
		var x=-.731+j*.356
		if j==2:continue
		var a=V(x-.124,.048,.23)
		var b=V(x+.086,rnd(1.219,1.361),.095)
		var bow=(b-a).normalized()
		var c=choice(["4e3023","693823","85402d","603f26"])
		cone(a,b,.031,.052,"flat",c,6)
		for e in [.025,.237,.79,.966]:
			cone(a.lerp(b,e),a.lerp(b,e+.024),.054,.057,"flat",BRASS,8)
		beam(b+X*.16,b-X*.16,.053,"flat",BRASS)
		cone(b,b+bow*.312,.036,.034,"flat","4b201d",6)
		for m in range(4):
			cone(b+bow*(m*.059+.045),b+bow*(m*.059+.067),.043,.043,"flat","976034",6)
		cyl(b+bow*.337,.049,.067,"flat",BRASS,7)
		if j==3:_talisman(b+bow*.34+Z*.039,.609,"ad2d15",.042)
	_votive(V(-1.022,.105,.261),.953)
	for i in range(3):
		leaf(V(1.021+i*.232,.141,.217),.48,.37,choice(["grass0","grass1"]),"a6bb76")
	pop()

func _rockery(p,r,h,count=4):
	for j in range(count):
		var q=p+V(rnd(-.63,.63)*r,rnd(-.144,.248)*h,rnd(-.548,.548)*r)
		var scale=V(rnd(.45,.81)*r,rnd(.49,.907)*h,rnd(.47,.776)*r)
		# Keep the climbing path and lantern housings clear of rock faces.
		var reach=maxf(scale.x,scale.z)
		if absf(p.x)>9.55 and q.z>-5.8 and q.z<5.6:
			var edge=9.688 if absf(q.z+.44)<reach+.51 else 8.12
			q.x=signf(q.x)*maxf(absf(q.x),edge+reach)
		if q.y+scale.y>.187 and absf(q.x)-reach<9.485 and q.z+reach> -6.409 and q.z-reach<5.953:
			land.disc(q.x,q.z,reach*.906)
		var rock=choice(["7e8b84","889789","9eac9b","8ea798","617a71","879484"])
		blob(q,scale,"ridge_crag",rock,7,4,.179)
		var chip=Vector3(signf(q.x)*-.427,.081,.579)*scale
		blob(q+chip,scale*V(.637,.508,.571),"ridge_crag",shade(rock,1.147),7,3,.157)
		if j%2==0:
			leaf(q+Y*scale.y*.98,r*.851,h*.571,"grass0","adc581",rnd(-.43,.61))

func _bamboo(p,h,r,lean,shade_col,canopy=1.,closeup=false):
	var v=V(lean.x,h,lean.y)
	var index0=batch("culm").verts.size()
	var flex=V(rnd(-.218,.218),0,rnd(-.196,.192))
	var n=rng.randi_range(6,10) if closeup else 5
	for i in n:
		var u=float(i)/n
		var t=float(i+1)/n
		var a=p+v*u+flex*sin(PI*u)
		var b=p+v*t+flex*sin(PI*t)
		var r0=r*(1.-.447*u)
		var r1=r*(1.-.447*t)
		var col=shade(shade_col,rnd(.937,1.139))
		cone(a,b,r0,r1,"culm",col,7,false)
		cone(b-Y*r*.385,b,r1*1.15,r1*1.072,"culm",shade(shade_col,.69),7,false)
		cone(b-Y*r*.245,b,r1*1.25,r1*1.11,"culm",shade(shade_col,1.46),7,false)
		if closeup:
			var shine=V(-.72,0,.71)
			beam(a+shine*r0,b+shine*r1,.013,"culm",shade(shade_col,1.34))
		if (t>.32 and chance(.32)) or (i==n-1 or i==n-2):
			var side=choice([1.,-1.])
			var d=V(side*rnd(.15,.492),rnd(.203,.591),rnd(-.12,.32))
			cone(b,b+d,.014,.004,"culm",shade_col,5,false)
			var w=rnd(.792,1.916)*canopy
			var leaf_ink=choice(["7faea4","b3c6b4","609690","7aa897","a6c6bc","d5d7c3"])
			leaf(b+d,w,w*rnd(.496,.702),choice(["bamboo0","bamboo1"]),leaf_ink,rnd(-.53,.491),rnd(-.69,.76),rnd(-.354,.122))
			if closeup and chance(.53):
				leaf(b+d*.78+Y*.103,w*.88,w*.587,choice(["bamboo0","bamboo1"]),"a1c6ae",rnd(-.623,.718),rnd(-.391,.412),-.39)
	stem_mask(index0,p,h)
func _reed_clump(p,r,quantity):
	for j in range(quantity):
		var q=p+V(rnd(-r,r),0,rnd(-r,r))
		var scale=rnd(.17,.541)
		leaf(q+Y*(scale*.361),scale*rnd(.96,1.42),scale,"grass1" if chance(.218) else "grass0",choice(["aaca87","86b377","cfcb8a","adc198"]),rnd(-.36,.32),rnd(-.78,.73),-.251)
func _side_grove(side):
	var darks=["304638","39573d","466648","2e543f","25423a","3e553e"]
	var middles=["64794e","567a47","487549","6a9155","69986c","486846"]
	# Height gradient keeps the view into the distant gorge open.
	for j in range(63):
		var x=side*rnd(10.28,17.71)
		var z=rnd(-10.412,7.191)
		var h=rnd(3.7,10.65)
		_bamboo(V(x,-1.2,z),h,rnd(.065,.148),Vector2(rnd(-.915,1.161),rnd(-.281,.588)),choice(darks),1.261)
	for j in range(46):
		var x=side*rnd(5.824,14.89)
		var z=rnd(-17.11,-7.373)
		var h=rnd(5.953,11.71)
		_bamboo(V(x,-4.737,z),h,rnd(.054,.131),Vector2(rnd(-1.19,1.11),rnd(-.35,.915)),choice(darks),1.275)
	for j in range(22):
		var x=side*rnd(9.72,11.814)
		var z=rnd(-6.83,5.841)
		_bamboo(V(x,-.157,z),rnd(3.71,7.11),rnd(.046,.097),Vector2(rnd(-.53,.45),rnd(-.432,.32)),choice(middles),1.152,true)
	for j in range(14):
		var x=side*rnd(5.47,9.875)
		var z=rnd(-7.554,-6.723)
		_bamboo(V(x,-.163,z),rnd(3.168,7.291),rnd(.046,.111),Vector2(rnd(-.667,.875),rnd(-.415,.238)),choice(middles),1.163,true)
	for j in range(13):
		var z=rnd(7.335,11.528)
		var x=side*rnd(3.498,11.567)
		var h=clampf((abs(x)-4.59)*.741+1.841,1.649,5.71)
		_bamboo(V(x,-1.681,z),h+rnd(-.474,.74),rnd(.068,.146),Vector2(rnd(-1.477,1.126),rnd(-.593,.831)),choice(middles),1.387,true)
	for j in range(11):
		_rockery(V(side*rnd(9.61,11.762),-.113,rnd(-9.415,6.77)),rnd(.645,1.891),rnd(.637,1.767),3)
	for j in range(9):
		_rockery(V(side*rnd(5.852,9.091),-.193,rnd(-7.117,-6.326)),rnd(.678,1.261),rnd(.508,1.424),3)
	# Slipping over the cliff beyond the foreground railing.
	for j in range(6):
		_rockery(V(side*rnd(3.097,10.626),-.537,rnd(6.702,8.519)),rnd(.762,1.923),rnd(.67,1.741),3)
	for i in 17:
		_reed_clump(V(side*rnd(7.924,9.564),-.017,rnd(-5.17,5.11)),.409,6)
	for i in 11:
		_reed_clump(V(side*rnd(2.615,7.813),-.011,choice([-5.71,5.51])),.45,4)
	for k in range(18):
		var p=V(side*rnd(4.916,9.011),-.01,rnd(6.41,9.707))
		var t=rnd(.798,1.739)
		leaf(p+Y*t*.658,t*1.741,t,choice(["bamboo0","bamboo1"]),"b8cf8a",rnd(-.384,.377))
		
func _ridge_scenery():
	_outer_stands()
	for i in [-1,1]:
		_side_grove(i)
		# Small, warmer accent beneath the inscription and on the other side by
		# the weapon stand, without competing with the combat telegraph.
		var p=V(i*7.482,0,-5.221)
		if i<0:
			_rockery(p+V(-.51,-.137,.72),.973,.796,5)
		_reed_clump(p,.65,8)
		for n in range(3):
			leaf(p+V(rnd(-.682,.524),rnd(.51,1.247),rnd(-.571,.428)),rnd(1.04,1.621),rnd(.713,1.261),choice(["green0","spring0"]),"b7bf6c",rnd(-.351,.461))
	# One kneeling bamboo above the monument with weathered red cords.
	for i in range(3):
		var p=V(-7.489-i*.31,0,-5.477+i*.173)
		land.disc(p.x,p.z,.094)
		_bamboo(p,rnd(3.661,5.419),.079,Vector2(1.791+i*.324,.017),choice(["527244","658b45","437042"]),1.082,true)
	_talisman(V(-6.58,2.67,-5.359),.88,"bb4934",.053)
	_talisman(V(-6.734,2.523,-5.188),.531,"a43b28",.045)
	# Keep the near ledge detailed without covering the fighters.
	for j in 19:
		var x=rnd(-4.999,5.069)
		_reed_clump(V(x,-.047,rnd(-6.55,-5.716)),.19,rng.randi_range(2,5))
	for j in 15:
		var x=rnd(-4.117,4.267)
		var z=rnd(-9.61,-7.761)
		var t=rnd(1.011,2.641)
		leaf(V(x,-.689,z),t*1.29,t,choice(["pine0","green1","spring1"]),"759785",rnd(-.312,.348),rnd(-.67,.614))
func _ridge_finish():
	front(V(0,-10.,-38.),131.,48.,"ridge_haze")
	finish(land.root,"DistantScroll",false)
	# Soft bands of silver fog sit between the bamboo stands and in the gorge.
	front(V(0,-.31,-11.614),48.,7.294,"ridge_mist",Color(1,1,1,.518))
	front(V(-2.633,-.59,-8.82),24.1,3.988,"ridge_mist",Color(1,1,1,.311))
	for side in [-1,1]:
		for z in [-6.627,.294,5.391]:
			var a=V(7.711*side,-2.314,z-3.146)
			var b=V(20.221*side,-2.917,z+.611)
			var top=Y*(10.135 if z<.3 else 8.7)
			quad(a,b,b+top,a+top,"ridge_mist",Color(1,1,1,.245 if z<.31 else .191))
	for side in [-1,1]:
		front(V(side*22.33,.413,-8.551),27.,15.41,"ridge_mist",Color(1,1,1,.429))
		front(V(side*22.01,1.019,.633),24.,15.314,"ridge_mist",Color(1,1,1,.362))
		front(V(side*18.76,.131,8.543),19.,10.341,"ridge_mist",Color(1,1,1,.304))
	front(V(0.,-1.088,15.431),51.,7.226,"ridge_mist",Color(1,1,1,.349))
	finish(land.root,"MistInTheReeds",false)
	var sky=OmniLight3D.new()
	sky.name="SkyOverTheCourt"
	sky.light_color=Color("b6dbf9")
	sky.position=V(-.14,4.59,.337)
	sky.omni_attenuation=.731
	sky.omni_range=9.14
	sky.light_energy=.61
	sky.light_specular=.12
	land.root.add_child(sky)


func _ceiling():
	# Invisible to the cutaway camera; closed to the sun except for two slits.
	push(V(-5.518,4.112,-1.104),-.41)
	for slat in [[-18.5,-.784,-17.,17.],[.799,18.5,-17.,17.],[-.801,.803,-17.,-2.614],[-.801,.803,2.351,17.]]:
		var l=slat[0]
		var r=slat[1]
		var z0=slat[2]
		var z1=slat[3]
		box(V((l+r)*.5,0.,(z0+z1)*.5),V(r-l,.071,z1-z0),"flat",INK)
	for j in [-1,0,1]:
		box(V(j*.501,0.,-.18),V(.063,.111,4.964),"flat",INK)
	for j in range(7):
		box(V(0,0,j*.684-2.17),V(1.608,.112,.071),"flat",INK)
	pop()
func _eaves():
	for j in [-1,1]:
		# Timber crossbeam wrapped in satin. Camera always looks through the opening.
		var t=V(j*6.616,2.544,9.145)
		box(t,V(8.64,.321,.346),"cedar","9e7b5f")
		box(t+Y*.231,V(8.617,.138,.512),"red","774a37")
		box(t-Y*.195,V(8.621,.119,.397),"cedar","ce9973")
		for k in range(3):
			var x=(2.711+k*1.72)*j
			var p=V(x,1.527,9.261)
			_hang(p,2.411,.916 if k!=1 else 1.15,"db5221",false)
			box(V(x,2.544,9.145),V(.16,.351,.39),"flat","603529")
			box(V(x-.048,2.55,9.15),V(.04,.357,.402),"flat",BRASS)
		for k in range(3):
			var p=V((2.451+k*2.332)*j,.982,9.257)
			box(p,V(.204,2.414,.217),"cedar")
			for s in [-1,1]:
				beam(p+Y*.411,p+V(s*.698,1.18,0),.143,"red","6e4334")
		_hang(V(j*2.448,1.943,7.135),2.541,1.189,"d34724",false)
		beam(V(j*2.448,2.541,7.072),V(j*2.845,2.541,7.072),.109,"cedar")
		beam(V(j*2.845,2.541,7.072),V(j*2.845,2.541,9.311),.103,"cedar")
		# Low edge of the tiled roof, hand-cut in a dark framing layer.
		for side in range(2):
			var a=V(j*8.337,4.113,-5.675)
			var b=V(j*12.117,3.118,-5.675)
			if side==1:
				a=b
				b=V(j*14.314,2.751,-5.675)
			var dz=Z*11.682
			quad(a+dz,b+dz,b,a,"room_tiles",WHITE,0.,5.,0.,5.,Y)
		box(V(j*8.335,4.13,.023),V(.296,.153,11.719),"cedar","682b20")
		for k in range(11):
			var q=V(j*8.365,4.154,-5.41+k*1.091)
			beam(q,q+V(j*3.746,-.991,0),.109,"tiley","323434")
	beam(V(-8.471,4.163,-5.493),V(8.437,4.163,-5.493),.188,"cedar","62382c")
	quad(V(-14.314,4.041,-5.676),V(14.314,4.041,-5.676),V(14.314,3.174,-12.9),V(-14.314,3.174,-12.9),"room_tiles",WHITE,0.,12.7,0.,3.7,Y)
	for s in [-1,1]:
		var a=V(s*8.337,4.113,-5.675)
		quad(a,V(s*14.314,4.041,-5.676),V(s*14.314,2.751,-5.675),a,"room_tiles")
		var inner=V(s*8.337,4.113,6.007)
		var outer=V(s*14.314,2.751,6.007)
		quad(inner,outer,outer-Y*6.,inner-Y*7.,"room_tiles")
		box(V(s*8.282,1.847,5.743),V(.238,4.575,.732),"cedar","804733")
		box(V(s*8.277,3.989,5.831),V(.312,.114,.697),"red","81412d")
		quad(outer,V(s*48.,2.751,6.007),V(s*48.,2.751,-44.),V(s*14.314,2.751,-44.),"room_tiles")
		front(V(s*28.16,-.112,6.003),28.13,6.12,"room_tiles")
	quad(V(-14.314,3.174,-12.9),V(14.314,3.174,-12.9),V(14.314,2.751,-44.),V(-14.314,2.751,-44.),"room_tiles")


# Along the cutaway, a curved rake and the nearest hanging boughs stay in
# silhouette. They are built outside the collision hull and never shadow actors.
func _rake(side,t):
	var y=4.219-1.253*t+.785*pow(t,4.1)
	var z=5.784+1.137*t+.614*t*t
	return V(side*(8.271+4.615*t),y,z)
func _rake_edge(side):
	var inlay="aa7037"
	for j in 16:
		var a=float(j)/16.
		var b=float(j+1)/16.
		var p=_rake(side,a)
		var q=_rake(side,b)
		var rear=V(0,-.067,-1.655)
		quad(p+rear,q+rear,q,p,"tiley","735441",0.,1.,0.,1.8,Y)
		beam(p-Y*.157,q-Y*.157,.219,"cedar","713629")
		beam(p-Y*.224+Z*.12,q-Y*.224+Z*.12,.031,"flat",inlay)
		beam(p+Z*.111,q+Z*.111,.116,"tileb","627279")
		beam(p+Y*.093,q+Y*.093,.083,"tileb","455562")
		if j%2==0:
			var e=p-Y*.352
			box(e,V(.243,.131,.333),"red","815139")
			box(e-Y*.093,V(.291,.038,.377),"cedar","c78742")
		var v=-Z*.341
		cone(p+v,p+Z*.171,.062,.086,"granite","626c65",8)
		cone(p+Z*.165,p+Z*.187,.081,.077,"flat","65543d",8)
		cone(p+Z*.188,p+Z*.201,.04,.035,"flat","876138",8)
	var tip=_rake(side,1.)
	cone(tip-Y*.157,tip+Y*.26,.124,.092,"tileb","57666a",8)
	blob(tip+Y*.282,V(.121,.144,.12),"granite","415254",8,4)
	beam(tip+Y*.206,tip+V(.304*side,.538,.159),.084,"tileb","727864")
	# Suspended bronze bell with a short weathered red tail.
	var b=_rake(side,.691)
	cone(b-Y*.233,b-Y*.771,.013,.012,"cord","573722",5)
	cyl(b-Y*.904,.171,.272,"flat","86704a",10,.087)
	cyl(b-Y*1.042,.18,.039,"flat","987441",10)
	cone(b-Y*1.03,b-Y*1.211,.011,.018,"flat",inlay,6)
	_talisman(b-Y*1.197,.76,"933a2b",.059)

func _side_blossom(side):
	# A branch arches over a tiled wing, picked out in silver beyond the eave.
	var base=V(14.98*side,2.641,5.121)
	var stages=[base, V(13.26*side,3.558,5.731), V(12.611*side,4.173,4.67), V(10.604*side,4.373,4.02), V(9.481*side,4.976,3.617)]
	for i in range(4):
		var p=stages[i]
		var q=stages[i+1]
		cone(p,q,.271-.053*i,.207-.051*i,"bark","583e36",8)
		for j in range(3):
			var u=p.lerp(q,.16+.347*j)
			var v=u+V(side*rnd(-1.004,.37),rnd(.376,1.337),rnd(-1.114,1.176))
			cone(u,v,.059,.011,"bark","654539",6)
			for k in range(3):
				var tip=v+V(rnd(-.624,.47),rnd(-.271,.461),rnd(-.466,.538))
				var col=choice(["96755d","66514d","80504c","70574c"])
				var leaf_scale=rnd(.872,1.814)
				leaf(tip,leaf_scale*1.283,leaf_scale,choice(["peach0","peach1"]),col,rnd(-.451,.52),rnd(-.491,.547),-.49)
				if k==1:
					cone(v,tip,.018,.009,"bark",col,5)
					leaf(tip-Y*.446,leaf_scale*.952,leaf_scale*.677,"spring0","674b42",rnd(-.748,.514),rnd(-.491,.364))
	for j in range(8):
		var a=stages[3].lerp(stages[4],j/7.)
		var b=a+V(rnd(-.39,.31),rnd(-.357,.818),rnd(-.286,.151))
		cone(a,b,.029,.012,"bark","5c3428",6)
		for i in range(4):
			var site=a.lerp(b,.28+.234*i)
			blob(site,V(.041,.053,.047),"flat",choice(["b06658","9e4742","814147"]),6,3,.108)
func _shade_bamboo():
	for i in range(8):
		var p=V(rnd(-15.297,-12.309),2.763,rnd(1.447,6.75))
		var lean=Vector2(rnd(1.46,3.664),rnd(-1.713,.843))
		_bamboo(p,rnd(3.418,5.266),rnd(.047,.123),lean,choice(["263d31","364332","3b4831"]),1.32)
	for j in range(3):
		var p=V(-12.664,4.341+j*.397,2.95+j*1.172)
		var q=V(-8.933+j*.186,4.86+j*.307,2.62+j*1.089)
		for k in 8:
			var a=p.lerp(q,k/8.)
			var b=p.lerp(q,(k+1)/8.)
			cone(a,b,.051-k*.005,.045-k*.005,"flat","3d472b",6)
			var w=rnd(.82,1.744)
			leaf(b+Y*rnd(-.393,.273),w*1.69,w,choice(["bamboo0","bamboo1"]),choice(["748068","828664","586459"]),rnd(-.726,.198),rnd(-.454,.366),-.421)
func _lintel_border():
	var saved=rng.state
	rng.seed=46439
	for side in [-1,1]:
		_rake_edge(side)
		var pos=V(side*9.147,2.624,6.333)
		_hang(pos,3.738,1.415,"b4401e",false)
		# Warm glints under the roof, away from the interior.
		var ray=OmniLight3D.new()
		ray.light_color=Color("f0a363")
		ray.light_specular=.249
		ray.omni_range=4.55
		ray.omni_attenuation=.784
		ray.light_energy=.847
		ray.position=pos+V(side*.671,1.74,.145)
		land.root.add_child(ray)
	_side_blossom(1)
	_shade_bamboo()
	rng.state=saved


# A rolling tree line instead of vertical scenery cards at the edge of the
# playable apron. The sleeve of terrain covers the wide-angle photo camera.
func _hillside_y(x,z):
	var r=absf(x)
	var edge=smoothstep(8.84,17.61,r)
	var front=smoothstep(5.51,9.423,z)
	var back=smoothstep(5.47,9.86,-z)
	var height=-.213
	height-=(1.567+maxf(0,z-9.344)*.304)*front*(1.-.471*edge)
	height-=(2.688+maxf(0,-z-11.673)*1.212)*back*(1.-.537*edge)
	height-=back*4.977*(1.-smoothstep(3.884,7.814,r))
	height+=edge*.893+maxf(0,r-13.)*.147
	var wave=.517*sin(x*.718-z*.317)+.273*cos(z*.745+x*.296)+.237*sin(z*1.115+x)
	height+=wave*maxf(.793*front,maxf(edge,.408*back))
	if z>5.48 and r<4.71:
		var path=-.405-maxf(0,z-7.874)*.407+smoothstep(13.37,14.98,z)*.476
		height=lerpf(path,height,smoothstep(2.32,4.71,r))
	return height
func _ground_point(x,z,lift=0.):return V(x,_hillside_y(x,z)+lift,z)
func _hillside():
	var row=[]
	var delta=1.421
	var repeat_size=5.42
	for j in range(-17,21):
		var next=[]
		var z=j*delta
		for i in range(-29,30):
			var x=i*delta
			next.append(_ground_point(x,z))
			if row.is_empty() or i<=-29:continue
			if absf(x-.71)<7.99 and absf(z-.71)<4.789:continue
			var s=i+29
			var a=next[s-1]
			var b=next[s]
			var c=row[s]
			var d=row[s-1]
			var cool=smoothstep(10.1,22.94,absf(x))
			var wash=.87+.131*cos(x*.277+z*.411)+.057*sin(z*1.633-x)
			var dye=Color("789370").lerp(Color("516c68"),cool)
			quad(a,b,c,d,"grass",shade(dye,wash),a.x/repeat_size,b.x/repeat_size,d.z/repeat_size,a.z/repeat_size)
		row=next

func _remote_cane(x,z):
	var p=_ground_point(x,z,-.573)
	var w=rnd(.064,.142)
	var tip=p+V(rnd(-1.481,1.11),rnd(6.654,12.935),rnd(-.83,.777))
	var bark=choice(["294939","3a5148","455c39","295744","384631"])
	cone(p,tip,w,w*.39,"flat",bark,5,false)
	for k in range(3):
		var start=p.lerp(tip,.303+.219*k)
		cone(start-Y*.037,start+Y*.019,w*(1.05-.161*k),w*(.999-.161*k),"flat",shade(bark,1.23),5,false)
		var reach=start+V(rnd(-.534,.432),rnd(.651,1.655),rnd(-.691,.682))
		var leafsize=rnd(1.341,2.151)
		leaf(reach,1.516*leafsize,leafsize,choice(["bamboo1","bamboo0"]),choice(["689783","81a791","819e89","678660"]),rnd(-.553,.412),rnd(-.531,.622))
func _trail():
	# A continuation of the north road descends into the next bank of mist.
	tile(V(0,-2.068,14.111),4.421,1.517,"stair","a6b6a9")
	for step in range(14):
		var p=V(0,-2.318-step*.17,15.057+step*.424)
		box(p,V(4.123,.201,.422),"stair",shade("aab9ab",rnd(.68,.913)))
		for s in [-1,1]:
			box(p+V(s*2.036,.125,0),V(.214,.277,.428),"granite","92a499")
	for s in [-1,1]:
		var p=V(s*2.091,-2.069,13.448)
		_weathered_rail(p,.781,false)
		_weathered_rail(p+Z*1.341,.723,s>0)
		beam(p+Y*.483,p+Y*.483+Z*1.341,.14,"granite","809486")
		beam(p+Y*.483+Z*1.341,p+V(.009,-2.19,7.557),.161,"granite","778a77")
		for i in range(2):
			_weathered_rail(p+V(.0,-.94-.829*i,3.671+i*2.146),.751,i==1)
		for k in 17:
			var z=rnd(10.489,19.831)
			var x=s*rnd(2.253,4.463)
			var q=_ground_point(x,z,-.092)
			var r=rnd(.363,.898)
			blob(q,V(r,r*rnd(.56,1.06),r*.743),"ridge_crag",choice(["7c9190","67796e","93a695"]),7,4,.193)
			if k%2==1:_reed_clump(q+Y*.216,r*.636,5)

func _outer_stands():
	var state=rng.state
	rng.seed=198014
	_trail()
	for side in [-1,1]:
		for k in range(103):
			var x=rnd(16.898,32.734)
			var z=rnd(-18.663,16.771)
			_remote_cane(x*side,z)
		for k in range(33):
			var x=rnd(10.337,19.155)
			var z=rnd(6.355,17.791)
			_remote_cane(x*side,z)
		for k in range(62):
			var x=rnd(9.64,25.461)
			var z=rnd(-12.677,17.223)
			if z>-7.217 and z<6.18:x=maxf(x,11.981)
			var p=_ground_point(x*side,z,-.263)
			var wide=rnd(1.49,3.459)
			var tint=choice(["6b917d","577d6c","65896c","5f7f61"])
			leaf(p+Y*wide*.42,wide*1.417,wide,choice(["pine1","green0","green1"]),tint,rnd(-.29,.348),rnd(-.574,.66),-.401)
			if k%3==0:
				var size=V(rnd(.548,1.885),rnd(.71,2.189),rnd(.737,2.11))
				blob(p,size,"ridge_crag",choice(["7e9c98","6e8379","79928c"]),7,4,.24)
		for k in range(31):
			var x=rnd(3.31,10.801)
			var z=rnd(9.117,18.26)
			var p=_ground_point(x*side,z,-.19)
			var w=rnd(1.291,2.566)
			var v=rnd(.89,1.819)
			var ink=choice(["749875","587764","839873","698960"])
			leaf(p+Y*.522*v,w,v,choice(["pine1","green1","bamboo0"]),ink,rnd(-.31,.292),rnd(-.42,.573))
			if k%2==0:
				blob(p,V(w*.374,v*.625,w*.421),"ridge_crag","748d88",7,4,.182)
			if k%4==0:
				_bamboo(p,rnd(3.245,5.041),rnd(.059,.115),Vector2(rnd(-.83,.987),rnd(-.55,.412)),"4b6639",1.12)
	rng.state=state


# House specialties: stacked steam baskets, a small water stove, and a bench.
func _steamer_stack(p,n,k):
	_contact(p,1.057*k,.98*k,.441)
	var cane="bd884a"
	var edge="8d4d2e"
	for i in n:
		var a=p+Y*.181*i*k
		cyl(a+Y*.093*k,.269*k,.173*k,"room_cover",shade(cane,.89+.089*cos(i*3.3)),13)
		for h in [.025,.157]:
			cyl(a+Y*h*k,.28*k,.026*k,"flat",edge,13)
			cyl(a+Y*(h+.012)*k,.281*k,.009*k,"flat","c99a5a",13)
		for j in 5:
			var theta=TAU*j/5.+i*.486
			var t=a+V(.269*sin(theta),.091,.269*cos(theta))*k
			box(t,V(.014,.151,.014)*k,"flat","704327")
	var lid=p+Y*(n*.181+.021)*k
	cyl(lid,.278*k,.052*k,"room_cover","d2a564",13)
	cyl(lid+Y*.033*k,.271*k,.034*k,"flat",edge,13,.229*k)
	cyl(lid+Y*.056*k,.221*k,.019*k,"room_cover","c89c5c",13)
	for j in range(-5,6):
		var w=sqrt(.203*.203-pow(j*.035,2.))
		beam(lid+V(-w,.069,j*.035)*k,lid+V(w,.069,j*.035)*k,.01*k,"flat","906032")
	for s in [-1,1]:
		box(lid+V(.071*s,.092,0)*k,V(.023,.071,.049)*k,"cedar")
	box(lid+Y*.133*k,V(.152,.024,.049)*k,"cedar","efc99b")

func _stove(p,k):
	var clay="754133"
	var iron="46372e"
	var brass="8e602d"
	lathe(p,[[.011*k,.233*k],[.061*k,.201*k],[.253*k,.231*k],[.296*k,.254*k]],"room_glaze",clay,12)
	cyl(p+Y*.275*k,.261*k,.063*k,"flat",iron,12)
	cyl(p+Y*.312*k,.222*k,.014*k,"glow","b34e24",12)
	box(p+V(0,.146,.213)*k,V(.184,.113,.035)*k,"flat","331e18")
	for i in range(5):
		box(p+V((i-2)*.028,.159,.235)*k,V(.011,.068,.011)*k,"glow","ce5825")
	for i in range(4):
		var d=V(.117,.344,.117).rotated(Y,i*PI*.5)
		cyl(p+d*k,.033*k,.107*k,"flat",iron,7)
	var base=p+Y*.39*k
	lathe(base,[[.001*k,.171*k],[.077*k,.239*k],[.213*k,.245*k],[.269*k,.183*k],[.288*k,.123*k]],"room_glaze","4d4c3c",13)
	cyl(base+Y*.291*k,.134*k,.026*k,"flat",brass,12)
	cyl(base+Y*.317*k,.115*k,.039*k,"flat",iron,12,.079*k)
	blob(base+Y*.354*k,V(.038,.041,.032)*k,"flat",BRASS,7,3)
	for i in range(11):
		var angle=i*PI/11.
		var v=Vector3(cos(angle)*.177,.236+.281*sin(angle),0)
		var v2=Vector3(cos(angle+PI/11.)*.177,.236+.281*sin(angle+PI/11.),0)
		cone(base+v*k,base+v2*k,.018*k,.018*k,"flat",brass if i>2 and i<8 else iron,6)
	var spout=base+V(.323,.362,.139)*k
	cone(base+V(.141,.14,.129)*k,base+V(.288,.232,.144)*k,.088*k,.039*k,"flat",iron,8)
	cone(base+V(.288,.231,.144)*k,spout,.039*k,.045*k,"flat",iron,8)
	cyl(spout,.05*k,.024*k,"flat",brass,8)
	land.smoke.append([world(spout+Y*.021),.237*k,.836*k])
	land.lamps.append([world(p+V(0,.308,.194)*k),.569,1.91,.628])

func _bench(p):
	push(p,-.031)
	_contact(O,2.481,1.111,.363)
	for i in [-1,1]:
		for j in [-1,1]:
			beam(V(i*.587,0,j*.159),V(i*.531,.334,j*.119),.073,"cedar")
		beam(V(i*.554,.154,-.142),V(i*.554,.154,.141),.053,"cedar","bb8d62")
		box(V(0,.283,i*.119),V(1.024,.089,.054),"cedar")
		box(V(i*.537,.373,0),V(.091,.078,.384),"flat","553922")
	beam(V(-.565,.147,0),V(.565,.147,0),.044,"cedar")
	box(V(0,.367,0),V(1.389,.081,.363),"cedar","d1a171")
	for j in [-1,1]:
		for i in [-1,1]:
			cyl(V(i*.537,.413,j*.111),.014,.01,"flat",BRASS,6)
	pop()
	land.solid(p.x,p.z,1.382,.388)


func _umbrella_stand(p):
	# Rolled waxed-paper shades can be left to dry beneath the reed blind.
	cyl(p+Y*.021,.256,.042,"cedar","89572e",12)
	for i in 13:
		var theta=i*TAU/13.
		var a=V(sin(theta),0,cos(theta))
		beam(p+a*.219+Y*.047,p+a*.257+Y*.509,.046,"cedar","c19968")
	for h in [.088,.378,.488]:
		for j in 13:
			var a=j*TAU/13.
			var b=(j+1)*TAU/13.
			var r=.231+.114*h
			beam(p+Y*h+V(sin(a),0,cos(a))*r,p+Y*h+V(sin(b),0,cos(b))*r,.023,"flat","90632d")
	for i in 3:
		var foot=p+V((i-1)*.081,.073,(i%2)*.132-.078)
		var axis=V((i-1)*.218,[1.053,1.289,1.117][i],.019)
		var high=foot+axis
		var color=["904234","c78d52","427378"][i]
		cone(foot,high+Y*.162,.014,.014,"cedar","f9d082",6)
		for j in 16:
			var corners=[]
			for k in [j,j+1]:
				var t=TAU*k/16.
				var dir=V(cos(t),0,sin(t))
				var radius=.116 if k%2==0 else .067
				corners.append(foot+axis*.384+dir*.022)
				corners.append(high+dir*radius-Y*(.072 if k%2 else 0.))
			quad(corners[0],corners[2],corners[3],corners[1],"room_cover",shade(color,1. if j%2==0 else 1.29))
			if j%2==0:beam(corners[0],corners[1],.008,"flat","b78a58")
		cyl(foot+axis*.687,.073,.036,"flat","c27b39",9)
		cyl(high+Y*.149,.026,.061,"flat","56271f",8)
	land.disc(p.x,p.z,.269)


# Grass collects chiefly in the joints beneath the rails. Keep the combat
# circle clean: cracks and fallen fragments never cross a telegraph.
func _moss_seams():
	var saved=rng.state
	rng.seed=992044
	for side in [-1,1]:
		for i in range(33):
			var a=V(side*7.238,.012,rnd(-4.671,4.612))
			var tangent=Z
			var inward=-side*X
			if i>=14:
				a=V(rnd(-7.21,7.21),.012,side*4.778)
				tangent=X
				inward=-side*Z
			if absf(a.x)<1.978 and a.z>0:continue
			if tangent.cross(inward).y<0.:tangent=-tangent
			a+=inward*(.035+.077*sin(i*1.497+side))
			if chance(.694):
				var length=rnd(.059,.391)
				var width=rnd(.033,.122)
				var dye=choice(["a1b584","a4b385","97a977","98aa82"])
				for bit in 4:
					var t=a+tangent*rnd(-length,length)+inward*rnd(.0,.073)+Y*rnd(.001,.006)
					var dir=tangent*rnd(.048,.162)
					var cross=inward*rnd(.021,width)
					quad(t-dir,t-cross,t+dir,t+cross,"grass",dye,.121,.272,.147,.284,Y)
				if chance(.56):
					var h=rnd(.102,.236)
					leaf(a+Y*h*.32,h*1.65,h,choice(["grass0","grass1"]),"9ba977",rnd(-.273,.411),rnd(-.61,.422),-.383)
			if chance(.269):
				var q=a+inward*.111-Y*.004
				var step=inward+tangent*rnd(-.763,.721)
				for k in rng.randi_range(4,10):
					var next=q+step*rnd(.063,.177)+tangent*rnd(-.077,.056)
					var w=step.cross(Y).normalized()*rnd(.006,.011)
					quad(q-w,q+w,next+w*.631,next-w*.661,"flat","63665c",.0,1.,.0,1.,Y)
					q=next
	# A few swept chips lie in the joints by the sword rack and old stele.
	for i in range(57):
		var x=choice([-1.,1.])*rnd(4.49,7.13)
		var t=V(x,.016,rnd(-4.762,-3.014))
		var size=rnd(.013,.049)
		blob(t,V(size*1.6,size*.609,size),"granite",choice(["b4c0a1","98a691","a5b4a8"]),5,3,.217)
	rng.state=saved

