extends "res://code/patina.gd"
const SOUTH=Land.SOUTH
const NORTH=Land.NORTH
const BANK=Land.BANK
const HIGH=Land.HIGH
const RIVER=Land.RIVER

func build(land):
	L=land
	rng.seed=24209
	terrain()
	stone_course()
	rng.state=1349686776822187961 # preserve the hand-selected market layout after re-cutting the steps
	finish(L.root,"Terraces")
	teahouse()
	finish(L.root,"TeaShop")
	grocer()
	well(V(-2.119,0,.147))
	finish(L.root,"WestOfWell")
	bridge()
	rng.state=-8163513275357534571
	waterwheel()
	finish(L.root,"MarketStreet")
	monastery()
	gateway()
	finish(L.root,"NorthCourt")
	old_tree()
	finish(L.root,"Cloister")
	quay()
	finish(L.root,"StoneQuay")
	streets()
	finish(L.root,"Lanes")
	greenery()
	finish(L.root,"Gardens")
	outskirts()
	finish(L.root,"DistantVillage")
	accents()
	finish(L.root,"Details")
	boat()
	lanterns()
	finish_age(L)
	L.prepare_surface()
	verge()
	finish(L.root,"GroundCover",false)
	# Each pair of shoulders is a clear strip beside the path. Keep both
	# edges free of the house footprints, posts, stairs and seated townsfolk.
	L.wanderers=[
		["local1",Vector2(-10.125,.973),Vector2(-3.573,1.072),8.074,Vector2(-.946,.85)],
		["local2",Vector2(1.861,.928),Vector2(6.298,1.011),6.994,Vector2(-1.113,1.247)],
		["local3",Vector2(-9.629,-6.724),Vector2(-5.07,-6.655),8.342,Vector2(-.29,.303)],
		["local4",Vector2(-7.037,-14.785),Vector2(4.12,-14.541),15.56,Vector2(-.462,.613)],
		["local5",Vector2(13.84,-5.512),Vector2(13.92,-2.053),5.74,Vector2(-.719,.624)],
		["local6",Vector2(.368,7.424),Vector2(.437,9.861),4.827,Vector2(-1.42,.924)]]
func pad(x0,x1,z0,z1,y0,id="grass",col=WHITE):
	# One common surface through every junction. Rectangles describe the route,
	# never its visible outline. The height field decides where the stone ends.
	if id in ["street","stair"]:
		L.paths.append(Rect2(x0,z0,x1-x0,z1-z0))
		return
	tile(V((x0+x1)*.5,y0,(z0+z1)*.5),x1-x0,z1-z0,"street",col)
func stone_course():
	var court=preload("res://assets/masonry/huaidu.glb").instantiate()
	court.name="Stonework"
	var surface=library.get_mat("dressed")
	for block in court.find_children("*","MeshInstance3D"):
		block.material_override=surface
		block.lod_bias=.45 if library.lite else 1.6
	L.root.add_child(court)
	# Broken scree, shadowed fern pockets and weeds growing out of the wet joints.
	var prev=rng.state
	rng.seed=423781
	for j in [-13.4,-10.1,-8.5,-6.5,-5.2,-3.18,-1.69,1.985,3.57,6.3,7.143,12.88,17.47]:
		for i in range(rng.randi_range(3,8)):
			var v=V(j+rnd(-.523,.478),RIVER+rnd(-.135,.076),11.445+rnd(-.026,.375))
			if absf(v.x-.25)<1.635:continue
			blob(v,V(rnd(.083,.341),rnd(.101,.259),rnd(.128,.313)),"dressed",choice(["b5bd8f","cad49b","b1bea4","a7aa81"]),7,4,.217)
		for i in 4:
			var x=j+rnd(-.431,.523)
			if absf(x-.25)<1.67:continue
			var y=BANK-rnd(.1,.776)
			var z=11.383+rnd(-.008,.041)
			blob(V(x,y,z),V(rnd(.047,.236),rnd(.043,.121),.072),"grass","b8c776",7,3,.29)
			if chance(.427):
				tuft(x,z,rnd(.107,.269),false,y)
	for j in [-3.31,-2.701,-1.952,-1.34,1.946,3.319,4.636,5.81]:
		vine(V(j,BANK+.006,11.493),rnd(.247,.548),true)
	rng.state=prev

func ledges(x0,x1,z0,z1,y0,y1,n,climb,railings):
	# The GLB contains every individual step. Floor ownership stays with Land.
	var cursor=x0
	for span in climb:
		var x=span[0]
		var w=span[1]
		var left=x-w*.5
		var right=x+w*.5
		if left<cursor:continue
		if left>cursor:pad(cursor,left,z0,z1,y0)
		cursor=right
		L.paths.append(Rect2(left,z0,w,z1-z0))
		for side0 in [-1,1]:
			var xx=x+w*side0*.5
			if z1>10.:continue
			var start=V(xx,y0+.09,z0)
			var end=V(xx,y1+.09,z1)
			# Independent sloping kerbstones, joints fall on the risers.
			for j in n:
				var a=start.lerp(end,float(j)/n)
				var b=start.lerp(end,float(j+1)/n)
				beam(a,b,.177,"granite","fdfce6",.129)
				if railings and j%3==0:
					var v=a.lerp(b,.371)
					box(v+Y*.131,V(.174,.558,.189),"granite")
					box(v+Y*.405,V(.212,.088,.224),"granite","dedccc")
					cyl(v+Y*.469,.077,.062,"granite","ebeed9",8,.049)
			if railings:beam(start+Y*.338,end+Y*.338,.108,"granite")
	if cursor<x1:pad(cursor,x1,z0,z1,y0)

func terrain():
	pad(-25,7.84,-31,-11.55,HIGH)
	pad(-25,7.84,-8.,3.7,0.)
	pad(12.66,27,-31.,3.7,0.)
	pad(-25,-1.29,6.6,11.30,BANK)
	pad(-1.29,1.79,6.6,10.58,BANK)
	pad(1.79,7.84,6.6,11.30,BANK)
	pad(12.66,27,6.6,11.30,BANK)
	ledges(-25,7.84,-11.55,-8.,HIGH,0.,12,NORTH,true)
	ledges(-25,7.84,3.7,6.6,0.,BANK,6,[SOUTH[1],SOUTH[0],SOUTH[2]],false)
	ledges(12.66,28,3.7,6.6,0.,BANK,6,[SOUTH[3]],false)
	ledges(-1.32,1.82,10.58,13.22,BANK,RIVER-.044,7,[[.25,3.115]],false)
	# Different road widths through corners and small returns at each threshold.
	for v in [[-21.,7.832],[12.671,27.]]:
		pad(v[0],v[1],-1.525,1.235,.024,"street")
	for v in [[-9.14,-4.,-2.67,-1.5],[-.524,5.714,-2.81,-1.51],[-3.2,-.81,-7.907,-1.521],[5.733,7.243,-7.966,-1.52],[-15.,7.827,-7.997,-6.648],[-1.178,1.682,1.221,3.751],[-12.45,-10.391,1.214,3.702],[5.362,7.274,1.205,3.712],[13.317,15.786,-10.681,3.718]]:
		pad(v[0],v[1],v[2],v[3],.034,"street","e9e7db")
	pad(-3.211,-.738,-14.543,-11.532,HIGH+.019,"street")
	pad(-10.396,6.889,-16.651,-14.514,HIGH+.024,"street")
	pad(3.837,6.22,-23.,-11.533,HIGH+.032,"street","eeeadf")
	pad(-1.055,1.528,6.588,10.6,BANK+.017,"stair")
	pad(-12.59,-10.308,6.589,10.72,BANK+.014,"street")
	pad(5.393,7.279,6.591,10.69,BANK+.017,"street")
	pad(13.84,16.544,6.598,10.706,BANK+.015,"street")
	pad(-15.,7.69,9.94,10.589,BANK+.031,"street","efebdf")
	for x0 in [-1.201,1.71]:
		for i in 4:
			if i==0 or i==3:
				box(V(x0,BANK+.047,7.258+i*.797),V(.189,.182,.71),"granite")
func old_tree():
	var p=V(-10.768,HIGH,-13.637)
	tree(p,5.885,"green",true,-.153)
	# Leaning trunk, the front fork of exposed roots and three raised stones.
	for r in [Vector3(-11.144,-13.691,.473),Vector3(-10.545,-13.714,.636),
			Vector3(-10.905,-12.971,.409),Vector3(-11.227,-12.804,.292),
			Vector3(-10.312,-12.819,.16),Vector3(-11.4245,-14.3215,.184),
			Vector3(-10.0385,-14.7835,.144),Vector3(-10.111,-14.369,.143)]:
		L.disc(r.x,r.y,r.z)
	old_seats(V(-8.494,HIGH,-13.391))
	stone_lamp(V(-10.044,HIGH,-12.228),1.357)
	L.disc(-10.044,-12.228,.295)
	fence(V(-11.823,HIGH,-11.968),V(-7.04,HIGH,-11.953),.69,6)
	L.solid(-9.40,-11.95,4.8,.122)
	for i in 8:
		var a=rnd(0,TAU)
		var q=p+V(sin(a),0,cos(a))*rnd(.573,1.316)
		stone(q,V(rnd(.224,.528),rnd(.103,.314),rnd(.129,.419)),true)
		tuft(q.x+.21,q.z+.142,.428)
	L.garden.append([p+Y*3.618,"gold",2.937])
	fence(V(-6.91,HIGH,-11.906),V(-3.777,HIGH,-11.944),.735,4,false,"red")
	L.solid(-5.383,-11.929,3.119,.113)
	stone_lamp(V(-3.653,HIGH,-11.969),.943)
	L.disc(-3.653,-11.969,.192)
	L.flocks.append(V(-1.167,HIGH+.051,-11.732))
	L.flocks.append(V(-.994,1.851,-10.977))

func quay():
	house(V(-5.12,BANK,8.047),3.448,2.692,"tiley",false,0,-.056)
	house(V(3.529,BANK,8.101),3.207,2.749,"tiley",false,0,.041)
	house(V(-13.736,BANK,8.657),3.096,2.518,"tileb",false,0,-.209)
	finish(L.root,"DyersHouses")
	market(V(18.182,BANK,8.967),3.886,2.08,"orange",-.112)
	# Indigo cloth is stretched between actual posts. Wind weight increases toward the hem.
	var pole=V(-2.541,BANK,9.568)
	for i in [-1,1]:
		cyl(pole+V(i*1.173,1.043,0),.042,2.116,"cedar",WHITE,7)
		L.disc(pole.x+i*1.173,pole.z,.054)
	beam(pole+V(-1.291,1.867,0),pole+V(1.283,1.867,0),.056,"cedar")
	for j in 4:
		var q=pole+V((j-1.5)*.557,1.858,0)
		var len0=[1.231,.895,1.22,1.465][j]
		var mat=["blue","linen","blue","orange"][j]
		drape(q,.486,len0,mat,WHITE,1. if j==1 else .514)
		for k in [-1,1]:
			cyl(q+V(.189*k,-.023,.041),.019,.111,"flat","b18552",5)
	L.mark("laundry",pole.x,9.795,1.371,2.102)
	L.marks.laundry.pin=pole+V(.28,1.57,0.)
	L.solid(pole.x,pole.z,2.333,.067)
	basket(V(-2.731,BANK,9.867),.43,3,.416)
	jar(V(-4.297,BANK,9.839),.627,2)
	goods(V(2.275,BANK,9.737),.495)
	L.solid(2.277,9.766,.531,.416)
	jar(V(4.86,BANK,9.713),.617,0)
	L.disc(-2.731,9.867,.191)
	L.disc(-4.297,9.839,.218)
	L.disc(4.86,9.713,.212)
	post(V(2.03,RIVER,11.764),1.624)
	post(V(2.48,RIVER,11.917),1.529)
	post(V(-4.604,RIVER,11.609),1.592)
	rope(V(2.104,BANK+.293,11.735),V(2.511,BANK+.284,11.944),.067,.023)
	L.npc("fisherman",-.693,12.41,.237,1.563)
	basket(V(-1.034,-1.724,12.486),.391,3,.39)
	jar(V(1.357,-1.735,12.354),.325,2)
	L.disc(1.357,12.354,.129)
	L.disc(-1.034,12.486,.119)
	tree(V(-7.653,BANK,10.071),3.261,"peach",false,.335)
	L.disc(-7.106,10.052,.182)
	tree(V(-9.618,BANK,8.952),4.421,"pine",false,-.19)
	tree(V(7.467,BANK,8.881),3.714,"peach",false,.396,true,2)
	lantern_pole(V(-1.385,BANK,10.421),1.92,.026)
	L.disc(-1.385,10.421,.147)
	fence(V(2.13,BANK,11.037),V(4.517,BANK,11.074),.533,3)
	L.solid(3.262,11.058,2.319,.141)
	for x0 in [-13.618,-9.844,-7.049,-4.989,-3.446,-2.876,6.427,7.003,12.64,14.087,18.672]:
		for i in range(4):
			var q=V(x0+rnd(-.674,.656),RIVER+rnd(-.199,.146),rnd(11.575,12.589))
			stone(q,V(rnd(.383,.883),rnd(.332,.759),rnd(.433,.833)),chance(.464))
			tuft(q.x+.34,q.z+.348,rnd(.803,1.566),true,RIVER-.144)
	finish(L.root,"Fishermen")
	# A timber landing on the opposite side of the mill race.
	for j in 12:
		box(V(14.964,BANK-.07,10.911+j*.262),V(4.237,.164,.246),"cedar",shade(WHITE,rnd(.739,1.01)))
	for j in [-1,1]:
		for k in [-1,1]:
			post(V(14.961+j*1.971,RIVER,12.278+k*1.279),1.577)
		lantern_pole(V(14.961+j*1.911,BANK,13.16),2.14,-j*.45)
	roof(V(14.967,BANK+2.783,11.88),4.925,3.267,1.048,"tileb",.28,.735)
	for i in [-1,1]:
		for j in [-1,1]:
			post_beam(V(14.962+i*1.874,BANK,11.84+j*1.013),2.736,"cedar")
			L.disc(14.962+i*1.874,11.84+j*1.013,.153)

func streets():
	house(V(-11.731,0,-4.317),3.697,3.975,"tiley",true,1,.105)
	house(V(-15.69,0,-2.791),3.54,4.311,"tileb",false,0,.11)
	house(V(-9.579,0,-9.166),5.561,3.136,"tileb",false,0,-.087)
	house(V(-15.49,0,-10.351),3.597,4.113,"tiley",true,1,.17)
	finish(L.root,"WestHouses")
	house(V(16.941,0,-4.212),3.918,3.698,"tileb",false,0,.016)
	house(V(19.399,0,-10.631),4.598,4.344,"tiley",true,0,.214)
	house(V(14.31,0,-13.275),5.017,3.903,"tiley",true,1,-.107)
	house(V(20.844,0,.684),4.052,3.787,"tiley",false,0,-.111)
	finish(L.root,"EastHouses")
	# South edge, near the camera in the starting vista.
	house(V(-9.356,-.015,4.472),3.354,3.051,"tiley",false,0,-.087)
	market(V(-5.329,.011,4.672),4.359,2.073,"blue",-.075)
	market(V(3.808,-.131,5.161),2.785,1.682,"linen",.093,false)
	roof(V(3.808,1.941,5.161),3.531,2.166,.731,"tiley",.21,.847,"cedar")
	market(V(-13.92,.021,3.146),2.861,1.446,"orange",-.237)
	finish(L.root,"FrontShop")
	# Small square just outside the temple gate.
	house(V(1.284,HIGH,-20.82),3.873,3.778,"tileb",true,1,-.047)
	house(V(-12.252,HIGH,-19.27),3.515,3.466,"tileg",false,1,.152)
	finish(L.root,"UpperVillage")
	var stage=V(1.57,HIGH,-12.694)
	for i in [-1,1]:
		for j in [-1,1]:
			post_beam(stage+V(1.676*i,0,.812*j),1.974,"cedar")
		lantern(stage+V(1.574*i,1.38,.889),.763)
	roof(stage+Y*2.067,4.373,2.392,.815,"tiley",.331,.779,"red")
	box(stage+Y*.129,V(3.708,.254,1.857),"slate")
	goods(stage+V(-.735,.267,.168),.903)
	table(stage+V(.619,.261,.19),1.781,.704,.614)
	for j in range(3):jar(stage+V(.362+.335*j,.878,.327),.38+rnd(0,.14),j%2)
	L.solid(1.57,-12.694,3.727,1.856)
	plaque(stage+V(-.174,1.535,1.246),1.377,.39,"arena")
	box(stage+V(-.173,1.546,1.183),V(2.01,.382,.089),"cedar")
	var arrow=stage+V(.586,1.525,1.263)
	beam(arrow,arrow+V(.173,.117,0),.032,"flat","ffdf87")
	beam(arrow+V(.012,.119,0),arrow+V(.166,.126,0),.033,"flat","ffdf87")
	beam(arrow+V(.164,.003,0),arrow+V(.166,.125,0),.037,"flat","ffdf87")
	for k in [V(-8.949,0,-1.034),V(-12.498,0,-1.35),V(15.119,0,-1.311),V(17.674,0,-1.273),V(-10.185,0,2.739),V(3.069,HIGH,-16.853)]:
		goods(k,rnd(.69,1.142))
		L.disc(k.x,k.z,.397)
	L.disc(-9.359,-1.763,.108)
	L.disc(-3.608,-6.041,.119)
	L.disc(6.671,-3.625,.214)
	L.solid(7.541,2.673,.127,1.582)
	L.solid(7.55,-4.07,.137,4.093)
	L.solid(12.77,-3.945,.113,4.441)
	for j in [-1,1]:L.disc(5.03+j*1.403,-20.745,.115)
	# Raised round bamboo trays of medicinal leaves and millet.
	for j in 3:
		var q=V(-9.471-.834*j,.031,-.977)
		stool(q,.436)
		basket(q+Y*.395,.711,3+j%2,.141)
		L.disc(q.x,q.z,.32)
	crooked(V(-4.054,.022,-6.794),.929)
	crooked(V(16.152,.015,-7.833),1.111)
	lantern_pole(V(-9.359,.01,-1.763),2.034,.39)
	lantern_pole(V(-3.608,.027,-6.041),2.068,-.328)
	for j in [-1,1]:
		var x=5.03+1.537*j
		stone_lamp(V(x,0,-7.814),1.191)
		L.disc(x,-7.814,.187)
		x=-1.98+1.566*j
		stone_lamp(V(x,0,-7.81),1.141)
		L.disc(x,-7.81,.197)
		lantern_pole(V(5.03+j*1.403,HIGH,-20.745),2.314,-j*.305)
	stone_lamp(V(6.671,.02,-3.625),1.217)
	fence(V(7.526,0,1.914),V(7.551,0,3.43),.637,3)
	fence(V(7.561,0,-2.054),V(7.548,0,-6.081),.608,5)
	fence(V(12.775,0,-6.151),V(12.762,0,-1.761),.57,5)
	for i in range(4):
		var p=V(-11.551+i*.288,0,1.813)
		post(p,.847+rnd(-.074,.108))
		L.disc(p.x,p.z,.101)
func greenery():
	tree(V(5.847,.005,-1.511),3.296,"gold",false,.184,true,1)
	tree(V(-3.149,0,-4.747),3.547,"spring",false,.173)
	tree(V(-9.977,.003,-5.639),4.531,"peach",false,-.11)
	tree(V(-12.753,0,.984),4.755,"green",false,-.31)
	tree(V(.349,.017,-7.791),3.114,"peach",false,.157)
	tree(V(7.152,0,-6.271),4.372,"gold",false,-.187)
	finish(L.root,"MarketLeaves")
	tree(V(15.347,.019,-.644),3.731,"green",false,.311)
	tree(V(13.326,.014,2.688),4.324,"willow",false,-.274)
	tree(V(7.523,BANK,7.423),3.293,"willow",false,.23)
	finish(L.root,"CanalLeaves")
	tree(V(-.184,HIGH,-18.174),4.732,"gold",false,-.243)
	tree(V(7.358,HIGH,-15.313),3.483,"peach",false,.177)
	tree(V(-9.74,HIGH,-17.137),4.243,"pine",false,-.105)
	tree(V(-1.083,HIGH,-20.172),4.968,"spring",false,.318)
	tree(V(-13.899,HIGH,-13.238),6.354,"gold",false,-.174,true,3)
	finish(L.root,"CloisterLeaves")
	tree(V(-7.369,BANK,6.466),3.823,"redleaf",false,-.105)
	tree(V(-1.963,BANK,7.797),2.952,"peach",false,-.328)
	tree(V(17.991,0,2.722),4.212,"redleaf",false,.272)
	tree(V(-14.414,BANK,7.448),5.373,"green",false,-.11)
	finish(L.root,"FerryLeaves")
	for v in [V(7.371,HIGH,-18.887),V(2.834,HIGH,-18.336),V(7.595,HIGH,-20.146),V(3.247,HIGH,-21.331),V(6.961,HIGH,-21.824),V(-9.126,HIGH,-19.626),V(-13.711,HIGH,-17.373),V(-14.391,0,-7.732),V(15.957,0,-7.827),V(-12.559,BANK,9.437),V(3.821,0,-7.487)]:
		bamboo(v,rnd(3.53,5.752),rng.randi_range(3,7))
	# Leave the road readable, cluster weeds around feet of walls and embankments.
	for j in 316:
		var x=rnd(-15.,20.4)
		var z=rnd(-21.,11.04)
		if x>7.74 and x<12.71:continue
		var v=Vector2(x,z)
		if not L.permitted(v,.002,false) or L.ground(v)!="grass":continue
		if x> -3. and x<4. and z> -2.2 and z<1.76:continue
		var s=rnd(.179,.596)
		tuft(x,z,s)
		if chance(.61):
			tuft(x+rnd(-.24,.24),z+rnd(-.13,.13),s*.81)
		if chance(.149):stone(L.spot(x,z),V(.181,.081,.123))
	for pp in [V(6.842,0,-1.372),V(5.592,0,-1.79),V(-3.797,0,-1.858),V(-4.182,0,-.994),V(-2.867,.03,.134),V(.655,0,2.521),V(-8.217,0,-.253),V(6.483,HIGH,-16.758),V(-3.693,HIGH,-17.034),V(-1.682,BANK,10.829)]:
		for j in 8:tuft(pp.x+rnd(-.461,.461),pp.z+rnd(-.253,.252),rnd(.16,.51))
	for j in range(38):
		var a=V(choice([7.994,12.494]),RIVER,rnd(-14.244,9.331))
		if absf(a.z)<1.419:continue
		stone(a,V(rnd(.327,.7),rnd(.414,.852),.615),chance(.6))
		if j%2==0:tuft(a.x+.273,a.z+.024,rnd(.75,1.54),true,RIVER-.093)

func outskirts():
	rng.seed=76291
	# Backdrop winding lane, mist coloured hills with layered crags.
	for i in range(12):
		var x=-24.+i*4.373
		var h=HIGH if x<9. else 0.
		var z=-24.65-rnd(.92,4.)
		if i%3==2 and (x<6. or x>13.):house(V(x,h,z),3.85,3.47,choice(["tileg","tileb","tiley"]),chance(.53),0,rnd(-.237,.258),false)
		if x<7.31 or x>12.774:tree(V(x,h,z+1.82),rnd(4.481,8.047),choice(["green","pine","spring","peach","gold"]),false,rnd(-.281,.282),false)
	finish(L.root,"RearVillage")
	for i in range(30):
		var x=choice([-17.57,23.176])+rnd(-.944,.932)
		var z=rnd(-23,10.16)
		var p=L.spot(x,z)
		var h=rnd(1.71,4.77)
		stone(p,V(1.783,h,1.929),true)
		if i%2==0:tree(p+Y*h*.69,rnd(2.912,6.527),choice(["pine","green","spring"]),false,rnd(-.28,.213),false)
	finish(L.root,"EastHills")
	for j in range(15):
		var x=-24.+j*3.686
		var z=rnd(-36.4,-27.8)
		var h=rnd(5.3,10.47)
		blob(V(x,1.,z),V(3.939,h,3.869),"granite",choice(["acb8aa","90a999","93a7a1"]),8,6,.25)
		tree(V(x,h*.954,z),rnd(3.647,7.03),"pine",false,rnd(-.262,.261),false)
	finish(L.root,"DistantRidge",false)
	rng.seed=1607
	for i in range(31):
		var x=rnd(-26.,28.)
		var p=V(x,RIVER-.293,rnd(19.11,21.875))
		stone(p,V(rnd(.932,2.147),rnd(.737,1.578),rnd(1.37,2.02)),true)
		if i%2==0 and absf(x)>10.31:tree(p,rnd(2.347,4.113),choice(["pine","willow","spring","green"]),false,rnd(-.214,.227),false)
	for v in [V(-9.28,0,19.21),V(-8.11,0,20.53),V(10.61,0,19.63)]:
		tree(v+Y*(RIVER-.23),3.476,"willow" if v.x<0. else "green",false,.223 if v.x<0. else -.278,false)

func accents():
	rng.seed=82178
	# Loose leaves, lost seeds and little sprigs. A different random sequence per brush.
	for j in 976:
		var p=Vector2(rnd(-14.8,19.7),rnd(-20.,11.11))
		if not L.permitted(p,.025,false):continue
		var y0=L.floor_at(p)
		var col=choice(["9c753d","858244","826140","ba8b43","d3b456","8e894d","e6b154","d7be91"])
		var s=rnd(.019,.075)
		var q=V(p.x,y0+.017,p.y)
		if j%2==0:
			box(q,V(s,.006,s*.472),"leaf_litter",col,rnd(-3.14,3.14),false)
		elif L.ground(p)=="grass":
			blob(q-Y*.034,V(s*1.178,s*.429,s*.883),"granite","d9d3ba",5,3,.32)
	for g in L.garden:
		for j in range(22):
			var p=g[0]+V(rnd(-1.7,1.7),0,rnd(-1.295,1.515))
			var v=Vector2(p.x,p.z)
			if L.permitted(v,.004,false):
				p.y=L.floor_at(v)+.019
				box(p,V(.063,.005,.026),"leaf_litter",choice(["dca036","bd7731","f3c254"]) if g[1]=="gold" else choice(["e88576","f09982","f4baa1"]),rnd(-3.,3.),false)

func boat():
	var m=preload("res://code/props.gd").new(library)
	var ends=[]
	const SPANS=32
	for i in range(SPANS+1):
		var x0=i*2./SPANS-1.
		var q=V(x0*2.387,.162+.394*pow(absf(x0),3.713),0)
		var r=.729*(1.-.834*pow(absf(x0),2.433))
		ends.append([q,r])
		if i==0:continue
		var a=ends[i-1]
		var o=a[0]
		for k in [-1,1]:
			var b=o+Z*a[1]*k
			var c=q+Z*r*k
			var slope1=-.619*pow(absf(o.x/2.387),1.433)*sign(o.x)
			var slope2=-.619*pow(absf(x0),1.433)*sign(x0)
			var fn0=V(-slope1,-.321,k).normalized()
			var fn1=V(-slope2,-.321,k).normalized()
			var hood=m.batch("cedar")
			var u=Vector2(o.x,q.x)*.589
			for j in range(3):
				var h=.155*j
				var p=b-Y*h-Z*k*minf(a[1]*.71,h*.345)
				var s=q+Z*r*k-Y*h-Z*k*minf(r*.71,h*.345)
				var d=Y*.157+Z*k*.054
				var wood=m.shade("ecd6bd",(.91-j*.098)+.017*cos(i*.67))
				hood.face(p-d,s-d,s,p,fn0,fn1,fn1,fn0,(s-p).normalized(),u,Vector2(.249,.362)+Vector2.ONE*j*.184,wood)
			m.beam(b,c,.083,"cedar","eccb97")
			m.beam(b-Y*.067,c-Y*.067,.035,"flat","553023")
			m.beam(b-Y*.153-Z*k*.046,c-Y*.153-Z*k*.046,.022,"flat","c48146")
			if i%4==1:
				m.cone(c+Z*.036*k,c+Z*.05*k,.014,.012,"flat",BRASS,6)
		m.quad(o+Z*a[1]-Y*.077,q+Z*r-Y*.077,q-Z*r-Y*.077,o-Z*a[1]-Y*.077,"floor",WHITE,0.,.12,0.,.577)
		if i%2==1:m.beam(o-Y*.089+Z*a[1],o-Y*.089-Z*a[1],.027,"cedar")
	for k in [-1.,1.]:
		var point=V(k*2.366,.538,0)
		m.beam(point-Y*.481,point,.158,"cedar","bd926e",.229)
		m.beam(point-X*.064*k,point+V(.116*k,.131,0),.099,"cedar","edc191",.14)
		for j in 3:
			m.beam(point+V(.044*k,.013+.023*j,-.079),point+V(.044*k,.013+.023*j,.079),.021,"flat","b18754")
	# Thin split-bamboo bows under two overlapping tar-darkened woven mats.
	for division in [[-.943,.246,.742,.884],[.226,1.339,.704,.807]]:
		var a0=division[0]
		var a1=division[1]
		var r0=division[2]
		var h0=division[3]
		for section in 18:
			var t=PI*section/18.
			var u=PI*(section+1)/18.
			var a=V(0,.233+h0*sin(t),r0*cos(t))
			var b=V(0,.233+h0*sin(u),r0*cos(u))
			var tone=shade("d6d8d3",rnd(.942,1.))
			var n0=V(0,sin(t),cos(t))
			var n1=V(0,sin(u),cos(u))
			m.batch("rush").face(a+X*a0,a+X*a1,b+X*a1,b+X*a0,n0,n0,n1,n1,X,Vector2(0.,1.033),Vector2(u,t)*.57,tone)
			for s in [a0,a0+.089,lerpf(a0,a1,.51),a1-.082,a1]:
				var tip=s==a0 or s==a1
				var w0=.035 if tip else .016
				m.cone(a+n0*.017+X*s,b+n1*.017+X*s,w0,w0,"flat","6f4428" if tip else "aa8152",6,false)
			m.beam(a+n0*.006+X*a0,a+n0*.006+X*a1,.012,"flat","272426")
		for j in [-1.,1.]:
			m.beam(V(a0,.24,r0*j),V(a1,.24,r0*j),.061,"cedar","ecd397")
	for side0 in [-1.,1.]:
		var v=V(side0*2.309,.478,0)
		m.beam(v-Z*.194,v+Z*.194,.068,"cedar")
		m.cyl(v+Y*.073,.042,.208,"cedar","965933",7)
		for n in 3:m.cyl(v+Y*(.039+n*.032),.051,.022,"flat","ddbd86",7)
	m.basket(V(1.69,.213,-.054),.401,3,.381)
	m.jar(V(1.522,.171,.287),.293,2)
	m.jar(V(-1.197,.13,-.305),.279,0)
	for j in range(3):
		var radius=.132-.026*j
		for l in 12:
			var a=TAU*l/12
			var b=a+TAU/12
			var u=V(-1.343,.176,.193)
			m.cone(u+V(cos(a),0,sin(a))*radius,u+V(cos(b),0,sin(b))*radius,.012,.012,"flat","c49e65",4,false)
	# The shaft and paddle are a solid pair, both ends are tied to the gunwale.
	m.beam(V(-.169,.436,.018),V(-1.14,.285,.601),.056,"cedar","fff1cb")
	m.beam(V(-.883,.311,.501),V(-2.615,.146,1.173),.062,"cedar")
	m.beam(V(-2.37,.167,1.046),V(-2.907,.119,1.366),.14,"cedar",WHITE,.037)
	m.cyl(V(-1.509,.613,0),.031,.879,"cedar",WHITE,6)
	m.beam(V(-1.8,1.074,0),V(-1.4,1.074,0),.046,"cedar")
	var ship=m.finish(L.root,"CoveredSkiff")
	var pivot=Node3D.new()
	pivot.name="BowLantern"
	pivot.position=V(-1.763,1.066,0.)
	ship.add_child(pivot)
	m.cone(pivot.position,V(-1.763,.976,0),.014,.016,"cord","583421",6)
	m.lathe(V(-1.763,.841,0),[[-.143,.079],[-.117,.115],[-.045,.131],[.077,.13],[.127,.103],[.141,.057]],"lamp","ff8932",10)
	for h in [-.065,0.,.065]:m.cyl(V(-1.763,.841+h,0),.132,.008,"flat","873c1d",10)
	m.cyl(V(-1.763,.634,0),.021,.142,"lamp","a53213",6)
	m.cyl(V(-1.763,.971,0),.083,.043,"flat",BRASS,9)
	m.cyl(V(-1.763,.711,0),.083,.043,"flat",BRASS,9)
	var lamp=m.finish(pivot,"Lamp")
	lamp.position=-pivot.position
	L.dynamic.bow_pivot=pivot
	L.dynamic.bow_kick=Vector2.ZERO
	ship.position=V(4.652,RIVER+.061,13.788)
	ship.rotation.y=-.197
	L.dynamic.boat_eye=V(-2.309,.562,.042)
	L.dynamic.bank_eye=V(2.46,BANK+.265,11.886)
	L.dynamic["skiff"]=ship
	L.dynamic.bow_lamp=V(-1.763,.841,0.)
	L.dynamic.bow_slot=L.lamps.size()
	L.lamps.append([ship.transform*L.dynamic.bow_lamp,1.881,2.391,.02])
	# The post knot is fixed. Mooring lays the live run from here to the bow.
	for j in 3:
		var c=V(2.48,BANK+.231+.032*j,11.917)
		cyl(c,.103,.027,"flat","af8861" if j!=1 else "98744c",11)
	finish(L.root,"MooringKnot")
func lanterns():
	rng.seed=39161
	var flowers=[]
	for i in 8:
		var m=preload("res://code/brush.gd").new(library)
		m.cyl(Y*.004,.184,.041,"flat","80411e",14,.172)
		m.cyl(Y*.032,.145,.027,"glow","9c471e",14)
		# Two offset rings of folded paper, high around the wick and broad at
		# the foot. Each petal has a central crease and a translucent gold rim.
		for layer in 2:
			var count=9 if layer==0 else 7
			for j in count:
				var a=(j+.428*layer)*TAU/count
				var dir=V(cos(a),0,sin(a))
				var side=V(-sin(a),0,cos(a))
				var tint=choice(["dc6230","ed8235","d95628"]) if layer==0 else ("ffac42" if j%2==0 else "ffc354")
				var scale0=1.-.319*layer
				var start=dir*(.094*scale0)+Y*.036
				var knee=dir*(.182*scale0)+Y*(.067+.04*layer)
				var tip=dir*(.225*scale0)+Y*(.154+.064*layer+.018*sin(i+j*2.47))
				var ridge=knee+Y*.037-dir*.028
				for sense in [-1.,1.]:
					var rib=side*sense
					m.quad(start,start+rib*.049*scale0,knee+rib*.078*scale0,ridge,"glow",shade(tint,.647+.042*sense),0.,1.,0.,1.,Y)
					m.quad(ridge,knee+rib*.078*scale0,tip,tip,"glow",shade(tint,.909+.061*sense),0.,1.,0.,1.,Y)
		m.cyl(Y*.115,.057,.146,"glow","ffdb87",8)
		m.cyl(Y*.186,.007,.037,"flat","712b12",5)
		m.blob(Y*.223,V(.039,.059,.041),"glow","ffec92",7,4)
		m.cone(Y*.235,Y*.302+V(.017,.0,.003),.032,.004,"glow","ffe39c",7)
		var f=m.finish(L.root,"FloatingLotus",false)
		f.position=V(-13.+3.63*i,RIVER+.021,rnd(14.03,17.214))
		var l=OmniLight3D.new()
		l.light_color=Color("ffa342")
		l.omni_range=1.721
		l.light_energy=.88
		l.position=Y*.267
		f.add_child(l)
		var veil=Sprite3D.new()
		veil.billboard=BaseMaterial3D.BILLBOARD_ENABLED
		veil.pixel_size=.0097
		veil.texture=preload("res://assets/ui/halo.png")
		veil.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		veil.layers=2
		veil.position=V(0.,.227,.135)
		veil.shaded=false
		veil.render_priority=-3
		f.add_child(veil)
		flowers.append([f,f.position])
	L.dynamic.flowers=flowers


func sedge(p,height,autumn=false):
	var g=batch("tuft")
	# Four short strokes low on the ground. Their bases are pinned to the soil.
	var ochre=choice(["c4ad59","c9b272","afaa67"]) if autumn else choice(["93ad63","879445","a4ac56","96914a"])
	var c0=shade(ochre,.729)
	var c1=shade(ochre,1.21)
	for k in range(rng.randi_range(4,8)):
		var a=2.4*k+p.x*.134+rnd(-.46,.427)
		var axis=V(sin(a),0.,cos(a))
		var start=p+axis*rnd(.007,.097)
		var length0=height*rnd(.517,1.24)
		# The alpha channel carries stem length in metres, independent of the print.
		c0.a=length0
		c1.a=length0
		var mid=start+Y*length0*.63+axis*length0*.224
		var tip=start+Y*length0+axis*length0*rnd(.399,.875)
		var t=V(cos(a),0,-sin(a))
		var width0=t*rnd(.009,.024)
		var normal=(axis+Y*1.16).normalized()
		g.face(start-width0*.61,start+width0*.61,mid+width0,mid-width0,normal,normal,normal,normal,t,Vector2(0,1),Vector2(.42,1.),c0)
		g.face(mid-width0,mid+width0,tip,tip,normal,normal,Y,Y,t,Vector2(0,1),Vector2(0.,.42),c1)
	if chance(.209):
		var tip=p+V(-.034,height*1.223,.03)
		var c=color(choice(["f5e5af","fff2ca","d6ae58","cfa244"]))
		c.a=height*1.223
		c0.a=c.a
		g.face(p-X*.005,p+X*.005,tip+X*.004,tip-X*.004,Y,Y,Y,Y,X,Vector2(0,1),Vector2(0.,1.),c0)
		for j in 4:
			var t=.419*p.x+PI*.5*j
			var d=V(cos(t),sin(t)*.796,-sin(t)*.575)
			var ortho=d.cross(V(0.,.56,.829)).normalized()
			g.face(tip-ortho*.004,tip+ortho*.004,tip+d*.027+ortho*.011,tip+d*.027-ortho*.011,Y,Y,Y,Y,ortho,Vector2(0,1),Vector2(0,.06),c)

func verge():
	var state=rng.state
	rng.seed=581601
	# Sample the same signed-distance field as the paving. Broken tufts collect
	# just outside the chipped edge, with clear strips of foot traffic between.
	for i in 4500:
		var v=Vector2(rnd(-15.,19.),rnd(-21.,10.941))
		if not L.permitted(v,.026,false):continue
		if absf(v.y-5.13)<1.47 or absf(v.y+9.8)<1.83:continue
		if v.y>10.521 and absf(v.x-.25)<1.629:continue
		if absf(v.y)<1.62 and absf(v.x-10.25)<3.08:continue
		var sample=(v+Vector2(21.,27.))*(512./48.)
		var d=L.ground_sample.get_pixel(int(sample.x),int(sample.y)).r
		if d>.489 or (d<.247 and not chance(.009)):continue
		var p=L.spot(v.x,v.y,.003)
		var autumn=chance(.287)
		for j in range(rng.randi_range(1,3)):
			sedge(p+V(rnd(-.072,.079),0,rnd(-.077,.061)),rnd(.083,.254),autumn)
		for j in range(rng.randi_range(0,2)):
			var q=p+V(rnd(-.214,.171),.009,rnd(-.114,.137))
			var k=rnd(.024,.066)
			blob(q,V(k,.349*k,.816*k),"granite",choice(["eda954","e3d2ae","c2b9a1"]),5,3,.187)
	# Leaves reach the water steps from either flank. The middle remains clear.
	for side in [-1,1]:
		for i in 11:
			var v=V(.25+side*rnd(1.552,1.841),RIVER-.037,rnd(11.712,12.836))
			tuft(v.x,v.z,rnd(.333,.733),true,v.y)
	# Supple willow whips by the bridge and the open landing.
	for i in 17:
		var v=V(13.303+rnd(-.791,.463),1.632+rnd(-.321,.58),rnd(1.626,2.753))
		leaf(v,rnd(.322,.744),rnd(1.643,2.272),"willow"+str(i%2),shade(WHITE,rnd(.789,1.01)),rnd(-.164,.114),rnd(-.544,.51),0.)
	rng.state=state
