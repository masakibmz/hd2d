extends "res://code/annex.gd"
## North of the bamboo court. All fixed geometry is batched at first crossing.
## Keep the veil, stone lamps, eave drops and lanterns on the original clock.
const Bough=preload("res://code/bough.gd")
const SKY=preload("res://shaders/cloud_sea.gdshader")
const MARK=preload("res://shaders/tide_mark.gdshader")
const FOAM=["b9c5c5","cbd1bd","8ea9a7","9bb4b1"]
const NEEDLES=["9eb5a0","bac5a1","779d96","9eb598"]
const BOULDERS=["809189","778985","8c9991","667779","95a095"]
var wood

func build(zone):
	super.build(zone)
	rng.seed=91751 if land.map=="trail" else 9487
	_ridge_materials()
	wood=Bough.new(library)
	for pair in [["cloud_sea",SKY],["tide_mark",MARK]]:
		if library.all.has(pair[0]):continue
		var mat=ShaderMaterial.new()
		mat.shader=pair[1]
		mat.set_shader_parameter("grain",preload("res://assets/tiles/variation.png"))
		library.all[pair[0]]=mat
	if land.map=="trail":
		_dry_wood()
		_trail_ground()
		_pavilion()
		_rest_stop()
		_trail_margins()
	else:
		_court()
		_cliffs()
	finish(land.root,"StepsAndPavilion" if land.map=="trail" else "ListeningCourt")
	wood.finish(land.root,"OldWood")
	_horizon()

func north_road(zone):
	land=zone
	# The central fence lifts only for travellers carrying the rubbing.
	for j in 32:
		var p=V(.005,-.093+.138*j,-6.54-.433*j)
		box(p,V(3.45,.205,.433),"stair",choice(FOAM))
		for s in [-1,1]:
			var q=p+X*s*1.71
			box(q+Y*.124,V(.21,.266,.44),"granite","86a294")
			if j%4==0:
				cyl(q+Y*.546,.076,1.016,"cedar")
				_talisman(q+Y*.98+Z*.08,.52,"a83c25",.049)
				beam(q+Y*.85,q+V(0,.85+.138*4,-.433*4),.075,"cedar")
			if j>=9 and j%3==0:
				_crag(q+X*s*1.19-Y*.51,1.37,1.35)
				leaf(q+X*s*1.57+Y*.973,2.81,2.039,"pine1","809c91")
	land.dynamic.road=finish(land.root,"NorthRoad")

func _horizon():
	# A large tilted backing extends beneath the cliff and the widest photo view.
	var up=V(0,.82903757,-.55919290)
	var center=V(0.,-.5591929,-.82903757)*34.
	var a=X*91.
	var b=up*58.
	quad(center-a-b,center+a-b,center+a+b,center-a+b,"cloud_sea")
	finish(land.root,"SeaOfClouds",false)
	for s in [-1,1]:
		for j in 9:
			var q=V(s*rnd(10.,31.),-12.,rnd(-21.,7.))
			var h=clampf(8.9+q.z*.26+rnd(-4.,3.),4.,13.)
			blob(q,V(rnd(1.8,4.),h,rnd(1.8,4.)),"ridge_crag","687e79",8,6,.24)
			for k in 4:
				var tip=q+V(rnd(-.83,1.1),h*rnd(.92,1.08),rnd(-1.2,1.2))
				leaf(tip,rnd(1.4,3.2),rnd(1.1,2.4),"pine0","719591")
	front(V(.0,-3.8,-14.6),71.,14.4,"ridge_mist",Color(1,1,1,.23))
	front(V(.0,-2.6,-9.4),37.,7.9,"ridge_mist",Color(1,1,1,.26))
	if land.map=="trail":
		front(V(-1.62,3.027,-6.26),19.3,3.36,"ridge_mist",Color(1,1,1,.22))
		front(V(3.163,.53,5.296),15.75,2.48,"ridge_mist",Color(1,1,1,.17))
	for s in [-1,1]:
		for z in [-6.,2.,10.]:
			var p=V(s*6.75,-5.7,z-5.)
			var q=V(s*29.,-6.,z+1.)
			quad(p,q,q+Y*10.,p+Y*10.,"ridge_mist",Color(1,1,1,.49))
	finish(land.root,"DriftingMist",false)

func _crag(p,w,h):
	var hue=choice(BOULDERS)
	blob(p,V(w,h,w*.83),"ridge_crag",hue,7,5,.186)
	blob(p+V(.52*w,.18*h,.36*w),V(.64*w,.68*h,.63*w),"ridge_crag",shade(hue,1.09),7,4,.236)
	if chance(.69):_reed_clump(p+Y*h*.92,w*.54,6)

func _pine(p,k,side,honey=false):
	# Knuckled trunks with long lateral shelves, rather than upright bamboo.
	var spine=[p]
	for v in [V(.13,1.,0),V(.84,1.65,-.12),V(.45,2.5,-.21),V(.95,3.18,-.3),V(1.15,3.94,-.44)]:
		spine.append(p+v*V(side,1.,1.)*k)
	var hue="ac9981" if honey else "8d8074"
	wood.woodway(spine,[.36*k,.25*k,.191*k,.162*k,.119*k,.051*k],hue,9,3,.104)
	for j in 6:
		var v=X.rotated(Y,j*1.047)
		wood.woodway([p+Y*.74*k,p+v*.49*k+Y*.21*k,p+v*1.28*k-Y*.23*k],[.181*k,.099*k,.021*k],hue,6,2)
	for j in 8:
		var i=2+floori(j*.5)
		var foot=spine[i]
		var sign0=side*(1. if j%2==0 else -1.)
		var reach=k*([1.77,1.53,2.07,1.65,1.18,1.31,.84,.69][j])
		var knee=foot+V(sign0*.496,.093,rnd(-.19,.19))*reach
		var top=foot+V(sign0,.356+(j%2)*.17,rnd(-.57,.51))*reach
		wood.woodway([foot,knee,top,top+Y*.322*k],[.11*k,.071*k,.044*k,.013],hue,7,2)
		for f in 3:
			var tip=top+V((f-1)*.53,.25+rnd(-.08,.39),rnd(-.41,.43))*k
			cone(knee.lerp(top,.67),tip,.043*k,.012,"bark",hue,5,false)
			var size=rnd(1.35,2.34)*k
			var kind=choice(["gold0","green0","spring1"]) if honey else choice(["pine0","pine1"])
			leaf(tip,size,size*(.81 if honey else .49),kind,choice(NEEDLES) if not honey else "f7edcb",rnd(-.21,.23))
			if f==1:
				leaf(tip+Y*.36*k,size*.86,size*.46,kind,"dcdab2",rnd(-.19,.19))
	if honey:
		land.garden.append([spine[4],"green",2.16*k])
		for j in 8:
			var q=spine[3]+V(rnd(-1.86,1.89),rnd(.29,1.03),.34)*k
			for i in 6:
				blob(q+V(sin(i)*.058,-.078*i,.045*cos(i))*k,V(.062,.09,.052)*k,"flat",choice(["eae6c7","dfd6b2","c4c995"]),5,3,.12)

func _trail_ground():
	# Step centres and edges use exactly the same worn-lip offset as floor_at.
	var height=0.
	for c in land.CLIMBS:
		var pitch=(c[0]-c[1])/c[3]
		var rise=c[2]/c[3]
		for i in c[3]:
			var z=c[0]-(i+1.)*pitch+.035
			var p=V(0.,height+rise*(i+1.),z)
			box(p-Y*.113,V(c[4]+.16,.226,pitch+.001),"stair",choice(FOAM))
			for s in [-1,1]:
				var q=p+X*s*(c[4]*.5+.106)
				box(q-Y*.016,V(.238,.289,pitch),"granite",choice(FOAM))
				if i%3==1:_reed_clump(q+Y*.097,.19,7)
				if i in [0,c[3]-1]:
					_weathered_rail(q+Y*.102,.68,s==1)
			if i%2==0:
				var q=p+X*rnd(-1.31,1.31)
				plane(q+Y*.006,.141,.047,"grass","94a06b")
		height+=c[2]
	tile(V(0,0.,9.84),5.5,6.9,"slate","bcc0ab")
	tile(V(0,2.848,-11.11),4.86,4.91,"slate","b4bec1")
	tile(V(0,1.569,-1.567),13.81,7.62,"grass","bdca93")
	tile(V(0,1.598,-1.57),3.89,7.86,"slate","c1c9c0")
	tile(V(-4.28,1.598,-1.57),4.73,7.63,"slate","b9bfac")
	for j in 7:
		var q=V(1.97+j*.577,1.539,-1.36+sin(j*.814)*.48)
		box(q,V(.61,.124,rnd(.7,1.17)),"stair","bbc3b2",rnd(-.15,.15))
	for i in 158:
		var q=V(rnd(-6.62,6.62),1.618,rnd(-5.16,2.08))
		if absf(q.x)<1.67 and chance(.82):continue
		var dx=X.rotated(Y,rnd(-PI,PI))*rnd(.047,.139)
		var side=dx.cross(Y)*.31
		quad(q-dx,q-side,q+dx,q+side+Y*.025,"leaf_litter",choice(["a18c4e","ad8b3e","837539","dbb461","808147"]))
	land.mark("downhill",0.,9.57,1.26,1.12)
	land.mark("summit",0.,-9.45,1.37,1.33)
	# Retaining rock below the treads closes the gaps at the stair cheeks.
	for c in land.CLIMBS:
		var north=land.floor_at(Vector2(0,c[1]))
		for j in c[3]:
			var pitch=(c[0]-c[1])/c[3]
			var p=V(0.,north-2.-(j+.5)*c[2]/c[3],c[1]+j*pitch)
			box(p,V(c[4]+1.44,3.31,pitch+.028),"ridge_crag","778c84",0.,false)
	box(V(0.,-.46,-1.56),V(13.72,3.948,7.65),"ridge_crag","839687")

func _roof_point(side,t,v):
	var corner=pow(absf(t),2.74)
	var e=1.-v
	var rise=2.77+1.34*e*e+.49*corner*v*v
	var across=(.19+2.81*v)*t
	var outward=.19+2.81*v
	return V(across,rise,outward).rotated(Y,side*PI*.5)*V(1.,1.,.746)

func _pavilion():
	var p=V(-4.08,1.604,-2.68)
	push(p)
	_contact(O,7.3,4.83,.48)
	# The west and rear tenons still carry the roof. The southeast bay has fallen.
	for x in [-2.02,2.02]:
		for z in [-1.42,1.42]:
			var q=V(x,0.,z)
			var broken=x>0. and z>0.
			_pillar(q,.79 if broken else 2.79,.156,not broken)
			land.disc(p.x+x,p.z+z,.247)
			if broken:
				for j in 7:
					var a=q+V(rnd(-.11,.11),.654,rnd(-.12,.12))
					cone(a,a+V(.064,rnd(.08,.39),.022),.04,.002,"cedar","c3986f",5)
			else:
				beam(q+V(0,2.1,0),q+V(0.,2.74,-.51*signf(z)),.124,"cedar")
				for j in 3:
					box(q+V(0.,2.59+j*.114,.166*j*signf(z)),V(.34+j*.137,.11,.217),"cedar","c6b497")
	beam(V(-2.61,2.752,-1.42),V(2.52,2.752,-1.42),.245,"cedar")
	beam(V(-2.62,2.748,1.42),V(.79,2.609,1.42),.215,"cedar")
	beam(V(-2.02,2.74,1.91),V(-2.02,2.74,-1.91),.216,"cedar")
	beam(V(2.02,2.74,-1.83),V(2.022,2.71,.27),.191,"cedar")
	for k in [0,1,2,3]:
		for j in 24:
			var u=j/12.-1.
			var v=(j+1.)/12.-1.
			var lost=(k==0 and j>=14) or (k==1 and j<=11)
			var extent=rng.randi_range(1,4) if lost else 6
			for m in extent:
				var a=_roof_point(k,u,m/6.)
				var b=_roof_point(k,v,m/6.)
				var c=_roof_point(k,v,(m+1.)/6.)
				var d=_roof_point(k,u,(m+1.)/6.)
				quad(d,c,b,a,"tileb","93a29a",j*.18,(j+1)*.18,m*.25,(m+1)*.25,Y)
				cone(a,d,.046,.051,"tileb","849486",6,false)
				if m==extent-1:
					beam(d-Y*.076,c-Y*.076,.142,"cedar","ab896e")
					if lost:continue
					cone(d,d+d.normalized()*.083,.069,.071,"tileb","727e71",7)
					if k==0 and j%4==0:land.drips.append(world(d+Z*.031))
					if chance(.37):_reed_clump(d+Y*.027,.147,4)
			if j%3==0:
				var tail=_roof_point(k,u,1. if not lost else rnd(.58,.94))
				beam(Y*3.97,tail-Y*(.108 if not lost else .32),.089,"cedar","8f8273")
		if k==1:continue
		for j in 7:
			var a=_roof_point(k,-1.,j/6.)
			var b=_roof_point(k,-1.,(j+1.)/6.)
			beam(a+Y*.051,b+Y*(.25 if j==6 else .051),.141,"granite","83928c")
			cone(a+Y*.144,b+Y*(.354 if j==6 else .144),.062,.071,"tileb","6c7977",8)
	lathe(O,[[4.05,.31],[4.21,.251],[4.39,.116],[4.56,.171],[4.88,.024]],"tileb","93a19d",8)
	_hang(V(-1.7,1.933,1.437),2.73,.93,"bd4c2d")
	_hang(V(1.55,1.911,-1.312),2.75,.71,"d5873e")
	for j in 5:
		_talisman(V(-1.39+.22*j,2.681,1.541),rnd(.313,.914),choice(["a24531","b36439","903928"]),.046)
	# Back benches, fallen rafters, fragments of grey tile.
	for j in 3:
		box(V(-1.58+j*1.5,.235,-1.47),V(1.44,.456,.416),"stair","99a59d")
		_reed_clump(V(-1.58+j*1.5,.441,-1.47),.24,5)
	beam(V(-1.68,.119,1.556),V(-.41,.27,1.231),.19,"cedar","c4b29a")
	for j in 22:
		var q=V(rnd(-1.56,-.37),rnd(.041,.127),rnd(.91,1.67))
		box(q,V(.186,.063,.243),"tileb","96a393",rnd(-1.82,1.6))
	pop()
	land.solid(-4.22,-3.74,4.82,3.36)
	land.solid(-5.21,-1.38,1.67,.924)
	_stone_root(V(-3.,1.604,-2.))
	land.mark("rubbing",-3.,-2.,1.99,1.64)
	land.solid(-3.,-1.876,1.85,1.221)
	land.flocks.append(V(-2.074,2.649,-1.259))
	var bounce=OmniLight3D.new()
	bounce.position=V(-3.29,4.41,-.32)
	bounce.light_color=Color("ffddab")
	bounce.omni_range=5.31
	bounce.omni_attenuation=.89
	bounce.light_energy=.89
	land.root.add_child(bounce)

func _stone_root(p):
	push(p,-.075)
	_contact(O,3.13,2.17,.54)
	box(Y*.12,V(1.911,.24,1.098),"stair","9bab9e")
	box(Y*.302,V(1.591,.133,.899),"granite","b4beaf")
	var lip=[1.76,1.931,1.94,1.861,2.086,2.019,2.086,1.738,1.762]
	for i in 8:
		var a=V((i-4.)*.16,.347,.243)
		var b=a+X*.16
		var c=V(b.x,lip[i+1],.243)
		var d=V(a.x,lip[i],.243)
		var depth=Z*.486
		quad(a,b,c,d,"granite","adbbad",i*.134,(i+1.)*.134,0.,1.)
		quad(b-depth,a-depth,d-depth,c-depth,"granite","96a9a7")
		quad(d,c,c-depth,d-depth,"granite","879061")
		if i==0:quad(a-depth,a,d,d-depth,"granite","9bb0a3")
		if i==7:quad(b,b-depth,c-depth,c,"granite","9bb0a3")
	front(V(-.07,1.217,.25),.432,.971,"ridge_runes")
	for i in 3:
		var q=V(-.387+.231*i,.437,.252)
		beam(q,q+V(.295,.22,.0),.026,"flat","35494a")
		beam(q+Y*.022,q+V(.294,.246,0),.012,"flat","cccaac")
	for j in 23:
		var n=rng.randi_range(0,8)
		blob(V((n-4.)*.16,lip[n],rnd(-.21,.214)),V(.126,.061,.118),"flat",choice(["6c763c","87914d","575f38"]),6,4,.21)
	var base=V(-.073,.241,.518)
	box(base+Y*.042,V(.67,.097,.347),"granite","bac2af")
	for i in [-1,0,1]:cyl(base+V(i*.216,.092,.037),.053,.005,"flat","394345",9)
	_votive(V(-.693,.244,.41),.84)
	_talisman(V(.391,1.918,.278),.886,"9a3828",.072)
	pop()

func _rest_stop():
	# A roadside tea fire and a porter's shoulder pole.
	var p=V(3.74,1.59,-2.02)
	_bench(p)
	_stove(p+V(-1.19,.014,.11),1.07)
	land.disc(2.55,-1.91,.305)
	_cup(p+V(-.29,.414,.027),1.21)
	_cup(p+V(.13,.414,.05),1.04,"bbc3a4",false)
	_steamer_stack(p+X*1.17,2,1.28)
	land.disc(4.91,-2.02,.394)
	land.mark("kettle",2.66,-1.91,1.37,.96)
	var q=V(4.853,1.59,.78)
	for i in [-1,1]:
		cyl(q+V(i*.617,.229,0),.29,.452,"rush","f4d198",11,.344)
		for h in [.061,.39,.448]:cyl(q+V(i*.617,h,0),.35,.026,"cedar","9d7646")
		for z in [-1,1]:cone(q+V(i*.617,.432,z*.297),q+V(i*.617,.831,0),.012,.012,"cord","af874e")
		for j in 5:
			blob(q+V(i*.617+rnd(-.18,.18),.468,rnd(-.17,.17)),V(.116,.133,.109),"flat","dca052",6,4)
	beam(q+V(-1.09,.839,0),q+V(1.09,.839,0),.068,"cedar","cea76c")
	for i in [-1,1]:
		var heel=q+V(.119*i,.042,.33)
		blob(heel,V(.099,.046,.244),"rush","ffe4a5",7,4)
		for s in [-1,1]:beam(heel+X*.074*s,heel+V(0,.065,-.12),.023,"flat","9c4c25")
	land.solid(q.x,q.z,1.984,.768)
	land.mark("sandals",q.x,q.z,1.58,1.)
	land.flocks.append(p+V(.59,.421,0))

func _trail_margins():
	# Construct the mountainside from the same tread heights, stopping the
	# rocks at the step cheeks and leaving the central landing level.
	for s in [-1.,1.]:
		for i in range(17):
			var z=11.74-i*1.57
			var edge=7.81 if -6.14<z and z<3.09 else 3.73
			var q=land.spot(s*edge,z,-.37)
			_crag(q,1.38,rnd(.884,1.97))
			_reed_clump(q-X*s*1.15+Y*.207,.42,9)
			var w=q+V(2.91*s,-2.5,0)
			_crag(w,3.19,rnd(2.9,5.02))
			if i%3==2:
				var trunk=w+Y*2.614
				if z>0.:trunk.x=s*maxf(9.52,absf(w.x))
				_pine(trunk,rnd(.93,1.24),s if z>0. else -s,i%2==0)
			for j in 4:
				var b=V(s*rnd(9.61,16.23),rnd(-1.,1.75),z+rnd(-.48,.45))
				leaf(b,rnd(3.1,6.22),rnd(2.16,4.2),choice(["green0","pine1","pine0"]),"72938a",rnd(-.22,.22))
		for j in 12:
			var x=s*(2.74+j*.774)
			var z=-6.02-rnd(.25,1.43)
			_crag(V(x,1.14,z),.99,rnd(.92,1.88))
			_reed_clump(V(x,1.53,-4.97),.241,11)
		for i in 13:
			var z=2.89+rnd(.21,.98)
			_crag(V(s*(2.91+i*.674),.424,z),.88,rnd(.88,1.74))
		for j in 42:
			var z=choice([rnd(-10.18,-5.65),rnd(2.36,9.93)])
			var x=s*rnd(2.031,2.74)
			var q=land.spot(x,z,-.098)
			_reed_clump(q,.19,4)
		_stone_lamp(V(s*2.284,.001,7.326),.766)
		_stone_lamp(V(s*2.11,1.601,1.67),.81,2.24)
		_stone_lamp(V(s*1.932,2.856,-9.276),.726)
	for i in 38:
		var q=V(rnd(2.141,6.7),1.564,rnd(-4.85,2.019))
		if absf(q.z+1.45)<.9:continue
		_reed_clump(q,.256,5)
	_pine(V(5.88,1.61,-3.87),.966,-1.,true)
	land.disc(5.88,-3.87,.449)
	_pine(V(-6.71,1.69,-5.47),1.26,1.)
	_pine(V(7.92,.23,4.66),.83,1.)
	_pine(V(-8.41,.057,6.43),.84,-1.,true)
	_pine(V(2.97,2.81,-9.95),1.12,1.)
	for i in range(21):
		box(V(0.,2.826+.149*i,-13.561-.429*i),V(4.19,.273,.434),"stair",choice(FOAM))
		box(V(0.,-.114-.172*i,13.45+.416*i),V(4.47,.21,.42),"stair",choice(FOAM))
		if i%3==0:
			for s in [-1,1]:
				var q=V(s*3.11,2.624+.149*i,-13.084-.429*i)
				_crag(q,1.21,rnd(1.3,2.1))
				leaf(q+Y*1.489,2.946,1.96,"pine1","b2c7ad")
	front(V(0,4.762,-15.549),24.1,7.87,"ridge_mist",Color(1,1,1,.618))

func _court():
	# One continuous octagonal stone surface, rim entirely outside the
	# playable footprint. No height samples are needed for cracks or grooves.
	var rim=[V(-6.83,0,-6.63),V(6.83,0,-6.63),V(9.73,0,-3.73),V(9.73,0,3.73),
		V(6.49,0,6.97),V(-6.49,0,6.97),V(-9.73,0,3.73),V(-9.73,0,-3.73)]
	for i in 8:
		var a=rim[i]
		var b=rim[(i+1)%8]
		var radial=(a+b).normalized()
		# Tile the face by clipping the corners in world space.
		var across=(b-a).normalized()
		var count=ceili(a.distance_to(b)/1.274)
		for j in count:
			var l=a.lerp(b,float(j)/count)
			var r=a.lerp(b,float(j+1)/count)
			var q=(l+r)*.5
			var angle=atan2(-across.z,across.x)
			var width=l.distance_to(r)
			var col=choice(FOAM)
			box(q-Y*.104,V(width-.013,.214,.51),"stair",col,angle)
			box(q-Y*.391,V(width-.008,.361,.43),"granite",shade(col,.7),angle)
			box(q-Y*.637,V(width-.053,.14,.56),"granite","8c999a",angle)
			if q.z>6. and absf(q.x)<2.22:continue
			var stone=q+radial*.16-Y*1.54
			_crag(stone,rnd(.581,1.12),1.41)
			if chance(.6):_reed_clump(q+radial*.18,.214,5)
	# Assign independent world UVs to the eight vertices, including the
	# diagonal ends. A rectangular UV on a trapezoid shears the seams.
	var floor_mesh=batch("slate")
	for i in 8:
		var a=rim[(i+1)%8]
		var b=rim[i]
		var first=floor_mesh.verts.size()
		floor_mesh.face(O,a,b,b,Y,Y,Y,Y,X,Vector2.ZERO,Vector2.ZERO,Color("789cba"))
		for j in 3:
			var point=floor_mesh.verts[first+j]
			floor_mesh.uv[first+j]=Vector2(point.x,point.z)/5.32
	plane(Y*.009,9.19,9.19,"tide_mark")
	for i in 276:
		var q=V(rnd(-9.37,9.37),.015,rnd(-6.54,6.64))
		if absf(q.x)+absf(q.z)>13.1 or (q.length()<5.33 and chance(.97)):continue
		var dir=V(.96,0.,.37).rotated(Y,rnd(-.65,.61))*rnd(.034,.124)
		var perp=dir.cross(Y)*.22
		quad(q-dir,q-perp,q+dir,q+perp+Y*.012,"leaf_litter",choice(["694e33","a16132","887948","985d42"]))
	# An abandoned suspension stair, with split-chestnut handrails.
	for j in 18:
		var q=V(0.,-.104-.187*j,7.397+j*.448)
		box(q,V(3.51,.214,.451),"stair",choice(FOAM))
		for s in [-1,1]:
			var edge=q+X*s*1.826
			box(edge+Y*.137,V(.236,.232,.452),"granite","819293")
			if j%4==0:
				_weathered_rail(edge+Y*.199,.773,j==8)
				beam(edge+Y*.786,edge+V(0,.786-.187*4,1.792),.094,"cedar")
	for s in [-1.,1.]:
		_stone_lamp(V(s*3.761,0,-6.78),.941,2.39)
		_stone_lamp(V(s*9.876,0,.311),.976,2.31)
		_stone_lamp(V(s*2.271,0,7.061),.842,2.09)
	land.mark("foothill",0.,6.019,1.48,1.216)
	land.npc("swordsman",.12,-1.43,0,1.91)
	land.npc("dummy",7.28,2.35,.315,1.62)
	land.marks.dummy.up=1.32
	for j in 39:
		var p=V(7.28,.022,2.35)+X.rotated(Y,rnd(-PI,PI))*rnd(.242,.791)
		box(p,V(.031,.018,.134),"cedar","e1c181",rnd(-PI,PI))

func _cliffs():
	# Slanting pine, ruined votive columns and a suspended bronze bell.
	for s in [-1.,1.]:
		for j in 15:
			var p=V(s*rnd(10.61,14.39),-2.44,rnd(-8.59,7.11))
			_crag(p,rnd(1.189,2.47),rnd(.891,3.21))
		for j in 6:
			_crag(V(s*(5.81+j*.83),-2.05,-7.63),1.096,rnd(1.81,2.74))
		for j in 6:
			_crag(V(s*(3.92+j*1.18),-1.91,7.97),1.48,rnd(.91,1.92))
		for j in 7:
			var q=V(s*(4.31+.76*j),-1.81,8.73)
			leaf(q,rnd(2.1,3.83),rnd(1.56,2.71),choice(["pine1","pine0","redleaf0"]),"72918b")
	_pine(V(-7.22,-.25,-6.96),1.48,1.)
	_pine(V(-10.47,-.896,.51),1.31,-1.)
	_pine(V(10.31,-.56,-1.64),1.08,1.)
	# Leave the eastern post and its far landing visible on a short lens.
	_pine(V(11.66,-1.85,6.16),.79,1.)
	var gate=V(6.49,0,-6.84)
	for s in [-1,1]:
		var foot=gate+X*s*.871
		_crag(foot-Y*.694,.76,.71)
		box(foot+Y*.19,V(.687,.391,.647),"granite","91a29c")
		cyl(foot+Y*1.58,.168,2.44,"cedar","b9af99",9)
		for h in [.56,2.36,2.59]:cyl(foot+Y*h,.2,.084,"flat","785132",8)
		beam(foot+Y*2.,foot+V(-s*.49,2.53,0),.133,"cedar")
		_talisman(foot+Y*2.35+Z*.197,1.28,"ab402b",.071)
	box(gate+Y*2.665,V(2.76,.242,.371),"cedar","ceb391")
	for j in 12:
		var a=V(-1.63+j*.272,2.789+pow((j-6.)/6.,2.)*.19,0.)
		var b=V(a.x+.272,2.789+pow((j-5.)/6.,2.)*.19,0.)
		beam(gate+a,gate+b,.174,"tileb","96a79c",.771)
	cone(gate+Y*2.63,gate+Y*2.31,.044,.054,"cord","794727")
	lathe(gate,[[1.27,.481],[1.39,.447],[1.58,.371],[2.06,.342],[2.23,.243],[2.32,.069]],"flat","58675b",14)
	for h in [1.284,1.41,1.91,2.021]:
		cyl(gate+Y*h,.485 if h<1.4 else .452 if h<1.56 else .36,.044,"flat","bc9456",14)
	cone(gate+Y*1.36,gate+Y*.94,.034,.069,"flat","ae7c44",8)
	_talisman(gate+Y*.955,.631,"a33922",.059)
	land.flocks.append(gate+Y*2.953)
