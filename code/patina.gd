extends "res://code/architect.gd"
# Small vignettes and weathering. Seeded separately from the town's layout.
func finish_age(land):
	L=land
	rng.seed=507133
	devotion(V(-10.768,Land.HIGH,-13.637))
	finish(L.root,"BoughOfWishes")
	gate_garden()
	finish(L.root,"GateGarden")
	bordering_hills()
	old_quay()
	daily_scenes()
	rim_groves()
	mill_race()

func knot(at,k,tail,wind_dir=1.,tag=false):
	# Double loop and loose ends draped on the front of the branch.
	var dye=choice(["a0402a","9f3024","b4462d","a73221","a4482e"])
	var w=.052*k
	blob(at,V(.114,.102,.112)*k,"knot",dye,8,5,.093)
	for side0 in [-1.,1.]:
		var a=at+V(side0*.04,0,.076)*k
		var b=a+V(side0*.106,.074,.027)*k
		cone(a,b,.047*k,.057*k,"knot",dye,6)
		cone(b,a+V(-.017,-.041,.027),.045*k,.035*k,"knot",shade(dye,.81),6)
		var t=tail*(1. if side0>0 else rnd(.43,.82))
		var curve=rnd(.35,1.17)*wind_dir
		var pts=[]
		var widths=[]
		for i in 10:
			var f=i/9.
			var dx=curve*(sin(f*5.18+.2)*.087+.287*f*f)+side0*f*.113
			var q=a+V(dx,-t*f,sin(f*5.65)*.062+f*.098)
			pts.append(q)
			widths.append(V(w*(1.-.244*sin(f*TAU*1.2)),.019*sin(f*5.35),.038*cos(f*5.82)))
		strip(pts,widths,"ribbon",dye if side0>0. else shade(dye,.81))
		# An embroidered stitch woven along one edge uses the same UV-driven gust.
		var border=[]
		for j in pts.size():border.append(pts[j]+widths[j]*.796+Z*.008)
		strip(border,[X*.005,X*.005,X*.005,X*.005,X*.005,X*.005,X*.005,X*.005,X*.005,X*.005],"ribbon","e89c58")
	if tag:
		var hold=bins
		bins={}
		var b=at+V(-.082,-.781,.19)
		cone(at+Z*.078,b,.015,.011,"knot",dye,5)
		blob(b,V(.038,.039,.05),"flat",BRASS,6,4)
		box(b-Y*.139,V(.171,.303,.049),"cedar","f8dc9a",.13)
		front(b-Y*.134+Z*.041,.126,.24,"flat","c89253")
		for i in range(4):
			front(b+V(.001,-.078-.037*i,.049),.048 if i%2==1 else .031,.019,"flat","69311c")
		suspend(L,hold,at+Z*.078,b-Y*.139,-1)

func devotion(p):
	# Cross the front of the fork so the lower streamers read from the road.
	var way=[V(-.42,2.044,-.061),V(-.21,2.401,.251),V(.094,2.778,.683),V(.55,2.912,.867),V(1.254,3.119,.926),V(1.724,3.051,.982),V(2.183,3.323,1.06),V(2.633,3.566,1.151),V(2.983,4.072,.946)]
	var widths=[.246,.227,.209,.151,.127,.107,.093,.068,.017]
	var limbs=[]
	for offset in way:limbs.append(p+offset)
	woodway(limbs,widths,"ffdfb7",14,4,.104)
	for i in range(way.size()-1):
		for j in 21:rng.randf()
		if i in [2,4,5,7]:
			var t=way[i]+(V(-.116,.416,-.17) if i==7 else V(.24,.363,-.12))
			cone(p+way[i],p+t,.069,.05,"bark","edd8af",6)
			cone(p+t,p+t+V(-.078,.318,.092),.059,.021,"bark",WHITE,6)
			cone(p+t,p+t+V(.28,.24,-.12),.035,.014,"bark",WHITE,6)
			leaf(p+t+Y*.329,.71,.283,"green1","b5cbb2",.337)
			leaf(p+t+V(.28,.196,-.12),.846,.33,"spring0","bbc9b6",-.18)
	for j in [[2,.29,.86,1.617,true],[3,.307,1.03,1.747,false],[3,.65,.83,.86,false],[4,.647,.875,1.464,true],[5,.676,.80,1.013,false],[6,.53,.933,1.322,false]]:
		var a=way[j[0]].lerp(way[j[0]+1],j[1])
		knot(p+a+V(0,.024,.091),j[2],j[3],1.,j[4])
	var old=p+V(-.413,2.24,.106)
	var bend=old+V(-.846,.374,.617)
	var tip=bend+V(-1.126,.221,.446)
	woodway([old,bend,tip,tip+V(-.69,.559,-.257)],[.201,.156,.076,.014],"f5dbbc",12,4,.099)
	for j in [0.,.288,.889]:
		knot(tip.lerp(bend,j)+Z*.08,.88,rnd(.783,1.46),1.,j==0.)
	var fore=p+V(0,.465,.412)
	for j in 8:
		var width=rnd(.041,.127)
		var re=p+V(rnd(-1.01,1.2),.102,rnd(.69,1.54))
		cone(fore,re,width,width*.51,"bark","dda767",7)
		cone(re,re+V(.226,-.119,.28),width*.61,.027,"bark","dda767",6)
	for i in 29:
		var q=p+V(rnd(-1.843,.49),.01,rnd(-1.319,1.159))
		tuft(q.x,q.z,rnd(.18,.467))
	for i in range(157):
		var a=rnd(-PI,PI)
		var d=rnd(.516,2.22)
		var q=p+V(sin(a)*d+.765,.048,-.332+cos(a)*d*.83)
		if q.z< -14.5 or q.z> -11.66:continue
		var s=rnd(.026,.113)
		box(q,V(s,.009,s*.54),"flat",choice(["e4ad39","c36925","b49842","efe4b1","f5df8f"]),rnd(-3.,3.),false)
	# The corner altar is outside the route between the cat and the stone table.
	crooked(p+V(-1.724,.033,-.774),1.125)
	for x in [-2.38,-1.1]:jar(p+V(x,.024,-.45),.482,2)
	stone_lamp(p+V(-2.811,.016,.363),1.243)
	L.disc(p.x-2.81,p.z+.363,.273)

func gate_garden():
	# Tile-capped wall, herb drawers, remnants of a split bamboo railing.
	var y0=Land.HIGH
	var p=V(1.419,y0+.032,-16.973)
	table(p,1.979,.546,.541)
	for j in range(4):
		basket(p+V(-.72+j*.467,.549,.013),.433,j+1,.278)
	jar(p+V(-1.022,0,.143),.548,2)
	jar(p+V(1.085,0,.131),.427)
	L.solid(1.418,-16.973,2.451,.597)
	for xx in [.36,2.523,3.67,6.473,7.292]:
		for j in range(8):
			tuft(xx+rnd(-.227,.194),-16.638+rnd(-.273,.058),rnd(.143,.455))
	for side0 in [-1.,1.]:
		var x=5.03+side0*1.856
		for j in range(4):
			var q=V(x+rnd(-.193,.212),y0+.023,-16.459+rnd(-.323,.136))
			stone(q,V(.186,.157,.167),true)
	# Layer of bamboo, reeds and rocks behind the hall and across the mill-race.
	for j in range(17):
		var x=12.886+rnd(0.,6.27)
		var z=-16.812-rnd(.24,7.853)
		var q=V(x,0.,z)
		var dim=rnd(.371,1.312)
		stone(q,V(dim*.81,dim,dim*.89),true)
		if j%2==0:bamboo(q,rnd(3.96,7.83),rng.randi_range(3,6),false)
	for j in range(10):
		var q=V(12.812+rnd(-.113,.447),0,-16.122-j*.898)
		tuft(q.x,q.z,rnd(.394,.769))
		tuft(q.x-.372,q.z+.121,rnd(1.12,1.68),true,Land.RIVER-.084)
	for q in [V(7.551,y0,-17.737),V(6.996,y0,-19.331),V(2.968,y0,-17.965),V(-.383,y0,-16.838)]:
		var h=rnd(3.477,5.397)
		# Keep the small clump below the eaves. Its former tall tips
		# protruded from the yellow canopy between the gate and the hall.
		bamboo(q,1.536 if q.x<0. else h,3,false)
	var d=V(7.521,y0,-18.44)
	for j in range(8):
		stone(d+V(-.047,.118,-.534*j),V(.417,rnd(.219,.667),.392),true)
		tuft(d.x-.163,d.z-.56*j,.672)


# The rear banks are actual folded topography in the reflection camera too.
func outcrop_y(z):
	var north=Land.HIGH*smoothstep(7.67,11.49,-z)
	var low=Land.BANK*smoothstep(3.8,6.64,z)
	return north+low-smoothstep(10.72,15.7,z)*1.22
func far_edge(side0,z):
	var rim=-15.59 if side0<0. else 21.51
	return rim+side0*(.31*cos(.514*z)+.32*sin(.174*z+1.)+.611)
func bordering_hills():
	rng.seed=54900
	for side0 in [-1.,1.]:
		var last=[]
		var prev=0.
		for j in 53:
			var z=-49.3+j*1.374
			var x0=far_edge(side0,z)
			var s=outcrop_y(z)
			var e=sin(z*.468+.87*side0)*.78+.53*cos(z*.163)+.22*sin(z*2.12)
			var high=2.193+e+rnd(-.27,.382)
			var shelf=1.-smoothstep(9.,14.746,z)
			var z0=z+rnd(-.227,.216)
			var v0=s+high*shelf
			var v1=s+1.187+maxf(3.669,(4.587+2.497*sin(z*.327+side0*1.663)+rnd(-.61,.78)))*shelf
			var v2=s+2.766+(6.774+1.657*sin(z*.487)+2.474*cos(z*.167+side0*1.314)+rnd(-.861,.577))*minf(shelf,1.-smoothstep(5.9,11.4,z))
			var now=[V(x0-.161*side0,s-.814,z),V(x0+.156*side0,s-.061,z0),V(x0+side0*.522,v0-.189,z0),V(x0+side0*1.07,v0,z0),V(x0+side0*3.952,v0+.326,z0),V(x0+side0*rnd(4.134,4.786),v1-.236,z0),V(x0+side0*5.263,v1,z0),V(x0+side0*7.78,v1+.27,z0),V(x0+side0*rnd(8.11,11.77),v2,z0),V(x0+side0*13.,v2+1.013,z),V(x0+side0*32.,v2+4.271,z)]
			if j:
				for i in range(now.size()-1):
					var g=i in [2,3,5,6,8,9]
					var a=last[i]
					var b=now[i]
					var c=now[i+1]
					var d=last[i+1]
					var n=(b-a).cross(d-a).normalized()*side0
					var tint="f2edda" if i<3 else ("b4c8ae" if i<6 else "91b2b3")
					var ratio=maxf((c-b).length(),.161)*.39
					if side0>0:
						quad(a,b,c,d,"grass" if g else "granite",shade(tint,rnd(.84,1.)),prev*.298,z*.298,.187,.187+ratio,n)
					else:
						quad(b,a,d,c,"grass" if g else "granite",shade(tint,rnd(.84,1.)),prev*.298,z*.298,.187,.187+ratio,n)
			if z> -33.7 and z<15.1:
				if j%2==1:
					var q=now[3]+X*side0*rnd(.27,2.06)
					var k=rnd(2.158,4.617)
					tree(q-Y*.143,k,choice(["pine","spring","green","pine","gold"]),false,side0*rnd(-.04,.336),false)
				if chance(.68):
					leaf(now[2]+Y*.156,2.18,.811,choice(["spring1","green1","pine0"]),shade(WHITE,rnd(.71,.92)),rnd(-.121,.086))
				if j%3==0:
					stone(now[1]+V(.318*side0,.063,.376),V(.71,.64,.65),true)
				if j%2==0:
					var q=now[5]+Y*.164
					for k in 6:
						var v=q+V(rnd(-1.472,1.451),rnd(.04,1.923),rnd(-.937,.936))
						leaf(v,rnd(2.61,3.79),rnd(1.06,2.06),choice(["pine0","pine1","green0"]),"adbab5",rnd(-.296,.296),rnd(-.649,.649))
			if z> -28. and z<18.:
				var seed_before=rng.state
				for edge_index in [4,7]:
					var upper=now[edge_index+1]
					var lower=now[edge_index]
					var rise=upper.y-lower.y
					for k in range(ceili(maxf(rise,0.)*.982)+1):
						var q=lower.lerp(upper,clampf((k+.233)*1.014/maxf(rise,.21),0.,1.))
						q+=V(-side0*rnd(.397,1.032),rnd(-.301,.219),rnd(.31,1.384))
						leaf(q,rnd(2.221,4.077),rnd(1.627,2.933),choice(["green0","pine0","pine1","green1"]),shade("8ea496",rnd(.733,1.159)),rnd(-.329,.248),-side0*rnd(.21,.68),-.468)
				rng.state=seed_before
			last=now
			prev=z
		finish(L.root,"FlankingHills",false)
	# A far shoulder behind the ridge path. Muted geometry meets the fog gradually.
	for x0 in range(33):
		var x=-41.+x0*2.714
		var q=V(x,-2.,-32.5+1.87*sin(x*.26))
		var s=3.692+2.028*sin(x*.287)+.674*cos(x*.94)
		blob(q,V(3.099,6.287+.43*s,5.369),"granite","96a598",7,4,.11)
		for j in 4:
			var p=q+V(rnd(-1.317,1.303),4.373+s*.733,rnd(-.864,1.474))
			leaf(p,rnd(2.234,5.697),rnd(1.534,2.311),choice(["green0","pine1","spring0","pine0"]),"9bb6af",rnd(-.117,.13))
		blob(q+V(0,1.,-7.),V(4.771,5.633+s*1.428,5.273),"granite","81a4ac",6,5,.157)
	finish(L.root,"DistantCliffs",false)
	# An ochre scarp behind the last row of trees on the opposite bank.
	for i in 37:
		var x=-37.+i*2.01
		var q=V(x,Land.RIVER-.091,21.124+sin(x*.36)*.521)
		var shape=V(2.,rnd(.642,1.161),2.977)
		blob(q,shape,"granite","a8b2a0",7,4,.181)
		blob(q+Y*.174,shape*V(.976,.98,.96),"grass","c6cda3",7,4,.103)
		if i%2==1:
			for j in 5:
				tuft(x+rnd(-1.,1.),q.z-2.11,rnd(.512,1.154),true,q.y+.162)
	finish(L.root,"WillowBank",false)


func rim_groves():
	# The wide end of the photo lens also sees behind the last row of houses.
	# Screen the river bend with distinct layers of willow and darker pine.
	rng.seed=630079
	for edge in [-1.,1.]:
		var x0=-16.41 if edge<0. else 21.82
		for j in range(10):
			var z=1.67+j*1.748
			var base=outcrop_y(z)
			for r in 4:
				var x=x0+edge*(2.99+r*2.831+rnd(-.49,.517))
				var a=V(x,base+maxf(0.,2.387+2.698*smoothstep(13.41,5.1,z))+r*.43,z+rnd(-.817,.83))
				if r==0:a.y-=1.32
				var tone=choice(["pine","pine","green","green","spring"])
				for k in 5:
					var q=a+V(rnd(-1.234,1.258),rnd(-1.541,1.138),rnd(-.833,.938))
					var hue=shade("b8c3a1" if r<2 else "9aafac",rnd(.837,1.234))
					leaf(q,rnd(2.731,4.651),rnd(1.485,2.311),tone+str(k%2),hue,rnd(-.33,.352),rnd(-.621,.631))
				if r==0 and j%3!=0:
					var p=V(x,base-.163,z)
					tree(p,rnd(3.031,5.388),choice(["willow","pine","green"]),false,-edge*.196,false)
		finish(L.root,"HillsideThicket",false)

func bank_sprays():
	# A few broken clumps of wild lotus tucked into coves.
	for c in [Vector2(-12.661,12.727),Vector2(-7.446,12.209),Vector2(-6.98,12.965),Vector2(-3.482,12.948),Vector2(6.924,12.438),Vector2(7.15,13.247),Vector2(13.16,13.69),Vector2(18.246,12.108)]:
		for j in range(rng.randi_range(5,10)):
			var x=c.x+rnd(-.872,1.015)
			var z=c.y+rnd(-.453,.375)
			var p=V(x,Land.RIVER+rnd(.017,.035),z)
			var a=rnd(0,TAU)
			var r=rnd(.058,.161)
			var color0=choice(["8b993c","738d44","89983f","6f7e3b","759346"])
			var center=p+Y*.006
			for i in range(1,10):
				var u=a+TAU*i/10.
				var v=a+TAU*(i+1)/10.
				var b0=p+V(cos(u),.02*cos(3.*u),.811*sin(u))*r
				var b1=p+V(cos(v),.02*cos(3.*v),.811*sin(v))*r
				quad(b1,b0,center,center,"flat",shade(color0,.88+.15*sin(u)),0.,1.,0.,1.,Y)
			if j==2 and c.x<8.:
				var q=p+V(-.014,.064,.017)
				for i in 7:
					var dir=V(cos(TAU*i/7.),0,sin(TAU*i/7.))
					var perp=V(dir.z,0,-dir.x)
					var tip=q+dir*.106+Y*.082
					quad(q+dir*.007-perp*.043,q+dir*.007+perp*.043,tip+perp*.011,tip-perp*.011,"flat",choice(["e59f86","e09c86","ffd5b4"]),0.,1.,0.,1.,Y)
				blob(q+Y*.065,V(.045,.044,.048),"flat","f1b95f",6,4)
func sedges():
	for v in [[-16.419,10.371],[-14.162,11.893],[-9.46,11.862],[-4.26,12.16],[6.23,11.878],[13.011,9.74],[7.486,4.682]]:
		var p=V(v[0],Land.RIVER,v[1])
		for i in 13:
			var q=p+V(rnd(-1.114,1.482),rnd(-.146,.066),rnd(-.451,.546))
			var w=rnd(.053,.219)
			stone(q,V(w*1.4,w*.98,w),chance(.517))
			if chance(.41):tuft(q.x+.118,q.z,rnd(.26,.751),true,q.y)
	# Shorelines break up the larger ledges behind the walkable part.
	for side0 in [-1.,1.]:
		var x=-16.2 if side0<0. else 22.467
		for i in 23:
			var z=rnd(4.917,14.946)
			var c=V(x+rnd(.297,3.13)*side0,outcrop_y(z),z)
			var w=rnd(.523,1.495)
			var h=rnd(.161,1.692)
			stone(c,V(w,h,w*.942),true)
			leaf(c+V(-side0*.241,h*.783,.15),1.824,.827,choice(["green0","pine0","spring1"]),"d5d1bb",rnd(-.095,.149))
		for i in 12:
			var z=rnd(-18.,8.)
			var p=V(x+rnd(3.62,6.059)*side0,outcrop_y(z),z)
			var s=rnd(1.22,2.041)
			stone(p+Y*.936,V(s,rnd(1.74,3.568),s*1.14),true)
			leaf(p+Y*3.591,3.271,1.56,choice(["green1","pine1"]),"b2bfac",rnd(-.126,.167))
func old_quay():
	rng.seed=662042
	for x in [-11.38,-9.91,-5.968,-3.481,-1.91,1.95,4.21,6.415,7.36]:
		for i in 7:
			var q=V(x+rnd(-.343,.551),Land.BANK-.033,11.16+rnd(-.274,.115))
			var h=rnd(.043,.097)
			blob(q,V(rnd(.045,.143),h,rnd(.046,.132)),"grass","b1bc78",7,3,.283)
			if chance(.44):tuft(q.x+.045,q.z-.093,rnd(.213,.459),false,Land.BANK+.007)
	for j in 7:
		var h=Land.BANK-.155*(j+.016)
		for k in [-1,1]:
			var q=V(.25+k*rnd(1.173,1.458),h-.016,10.562+j*.374)
			blob(q,V(.143,.048,.137),"grass","bac683",6,3,.232)
			if j in [0,1,4,5]:
				tuft(q.x,q.z,rnd(.16,.348),false,h)
	# Thin hemp lashings on the quay, caught between nailheads and bamboo pegs.
	rope(V(-4.61,Land.BANK+.351,11.594),V(-2.441,Land.BANK+.18,11.447),.31,.021)
	post(V(-2.39,Land.RIVER,11.53),1.424)
	for i in 2:
		post(V(-10.012+i*.483,Land.RIVER,11.876+i*.153),1.672-i*.338)
	rope(V(-9.966,Land.BANK+.254,11.895),V(-9.549,Land.BANK+.071,11.992),.135,.018)
	# Tubs under the indigo line, a stack of spare poles and the basket maker's plank.
	var y0=Land.BANK
	# Both rims clear the jar, the linen pole and the stone risers.
	for j in range(2):
		var at=V(-3.707+.534*j,y0+.003,10.021+.079*j)
		var size=.872 if j==0 else .716
		cyl(at+Y*(.196*size),.225*size,.394*size,"cedar",WHITE,11,.311*size)
		cyl(at+Y*(.392*size),.264*size,.012*size,"flat","292320",11)
		for h in [.11,.322]:cyl(at+Y*(h*size),(.235+.275*h)*size,.037*size,"flat","9b825f",11)
		if j==0:cyl(at+Y*(.399*size),.258*size,.014*size,"flat","485861",11)
		L.disc(at.x,at.z,.305*size)
	L.shell(-5.502,9.81,1.656,.629,.056)
	for k in range(5):
		var h=rnd(.037,.171)
		cone(V(-7.314,y0+h,9.158+k*.073),V(-6.156,y0+h,9.254+k*.076),.038,.039,"cedar","fde3b1",6)
	L.shell(-6.734,9.348,1.188,.367,.083)
	for k in range(4):
		var x=-6.169+k*.207
		tuft(x,9.329+rnd(-.17,.096),rnd(.274,.518),false,y0)
	# A three-tier drying stand fits in the 47 cm gap between the
	# top step and the red jar, leaving the covered lane clear.
	var stand=V(4.387,y0,9.831)
	for side in [-1.,1.]:
		for end0 in [-1.,1.]:
			box(stand+V(.184*side,.343,.19*end0),V(.027,.696,.027),"cedar")
	for j in 3:
		var q=stand+Y*(.082+.225*j)
		box(q,V(.4,.033,.409),"cedar","e5c390")
		basket(q+Y*.019,.342,(j+2)%5,.237)
	L.solid(stand.x,stand.z,.403,.411)
	L.shell(3.34,9.926,1.564,.63,-.041)
	for v in [[-7.476,10.461],[7.41,10.869],[-9.831,9.142],[7.219,7.866]]:
		for j in 15:tuft(v[0]+rnd(-.677,.612),v[1]+rnd(-.433,.487),rnd(.162,.486),false,y0+.016)
	finish(L.root,"DyersAndQuay")
	wharf_canopy()
	sedges()
	finish(L.root,"ShelfGardens",false)
	bank_sprays()
	finish(L.root,"LotusLeaves",false)


func wharf_canopy():
	# A small canvas shelter over the dry baskets. Keep the stone steps passable.
	var restored=rng.state
	var p=V(6.385,Land.BANK,8.38)
	var w=2.412
	push(p,-.039)
	var d=1.692
	for k in [-1,1]:
		var top=V(k*(w*.5-.058),2.183,0.)
		beam(V(top.x,0,0),top+Y*.037,.067,"cedar")
		for z in [0.,d]:
			var a=world(V(top.x,0,z))
			L.disc(a.x,a.z,.048)
	cloth(V(0,2.213,0),w,d,"blue",.273,.434,true)
	beam(V(-1.46,2.239,0),V(1.466,2.239,0),.068,"cedar")
	for k in range(4):
		var at=V(-.958+.126*k,1.641,d+.041)
		cone(at,at-Y*(.391+.103*cos(k*4.133)),.023,.019,"flat","d8934c",5)
	var base=V(-.971,0,1.246)
	table(base,.725,.752,.553)
	basket(base+Y*.557,.658,0,.272)
	jar(base+V(-.099,0,.557),.443,0)
	var pt=world(base)
	L.solid(pt.x,pt.z,.764,.816)
	pop()
	finish(L.root,"DriedTangerines")
	rng.state=restored

func woody_lobe(p,width,tip,c):
	var q=p+tip*.55
	var n=Vector3(tip.y,-tip.x,0).normalized()*width*.5
	quad(p,q-n,p+tip,q+n,"flat",c,0.,1.,0.,1.,(Z+Y*.77).normalized())
func vine(p,k=1.,sparse=false):
	# Ivy, thin runners and a few leaves turning bronze in late autumn.
	for i in (3 if sparse else 6):
		var a=p+V(rnd(-.45,.45),0,rnd(.001,.027))*k
		var h=rnd(.23,.94)*k
		var l=rng.randi_range(4,8)
		var b=a
		var wave0=rnd(0,TAU)
		for j in l:
			var f=(j+1.)/l
			var c=a+V(sin(f*6.24+wave0)*.061*k,-f*h,.041*k*f)
			cone(b,c,.006*k,.006*k,"flat","535522",4,false)
			var d=choice(["9fa044","799246","b0b74c","bc943d","9b9d36","bf9038"])
			var x=-1 if j%2 else 1
			woody_lobe(c,.061*k,V(.083*x,-.059,.03)*k,d)
			b=c
func pepper_braid(p,how_many,hue):
	for i in how_many:
		var a=p+V(i*.142,-.034,0)
		var h=rnd(.316,.644)
		cone(a,a-Y*h,.008,.007,"flat","a8864e",5)
		var n=rng.randi_range(4,7)
		for k in n:
			var q=a-Y*h*((k+.791)/n)
			var dir=V(.049*(1. if k%2 else -1.),-.107,.018)
			cone(q,q+dir,.031,.013,"flat",shade(hue,rnd(.68,1.074)),6,false)
			cone(q+dir,q+dir*1.14-X*.016,.015,.005,"flat","9e3419",5,false)
			cyl(q,.016,.021,"flat","63732a",5)
func rush_mat(p,width,turn0=0.):
	push(p,turn0)
	for j in 13:
		var dx=(j-6)*width/13.
		box(V(dx,.027,0),V(width/13.,.037,width*.618),"cedar",shade("ffdd9b",rnd(.88,1.)),0.,false)
	for j in [-1,1]:
		box(V(0,.049,j*width*.191),V(width,.013,.027),"flat","c8ac79")
	pop()
func tray_of_tea(p,w,angle=0.):
	push(p,angle)
	stool(V(-.314,0,0)*w,.537*w)
	stool(V(.303,0,0)*w,.537*w)
	basket(Y*.508*w,.897*w,4,.121)
	pop()
func stacked_poles(p,h,num):
	for j in num:
		var a=V(rnd(-.08,.14),0,rnd(-.087,.06))
		var b=V(rnd(-.366,.315),h*rnd(.77,1.),-.187)
		cone(p+a,p+b,.026,.019,"flat",choice(["aa864b","8b772e","a98c52","898041"]),6)
		for i in range(1,6):
			var q=p+a.lerp(b,.166*i)
			cyl(q,.025,.021,"flat","b4a465",6)
	cyl(p+Y*h*.341,.133,.067,"flat","6a4427",9)
func daily_scenes():
	rng.seed=765766
	var plateau=Land.HIGH
	# Pepper strings below the grocery's front eaves and the covered left counter.
	pepper_braid(V(-7.924,1.947,-1.256),4,"ce5426")
	pepper_braid(V(-5.536,1.96,-1.255),3,"bc461f")
	pepper_braid(V(-13.881,1.79,3.999),4,"c14522")
	pepper_braid(V(18.953,Land.BANK+1.871,10.092),4,"b53922")
	basket(V(-4.459,.063,-1.808),.499,4,.217)
	jar(V(-3.962,.018,-1.934),.468,1)
	L.disc(-4.,-1.904,.171)
	# Torn straw mat and split bamboo rods next to a covered vegetable stall.
	rush_mat(V(-3.131,.014,2.909),1.214,.06)
	chest(V(-3.28,.057,3.033),.454)
	basket(V(-3.126,.442,3.072),.418,0,.32)
	basket(V(-2.852,.063,2.957),.41,4,.534)
	L.solid(-3.074,3.027,.832,.433)
	stacked_poles(V(-7.559,.006,3.484),1.65,7)
	var market_end=V(2.365,0,4.096)
	tray_of_tea(market_end,.679,-.31)
	jar(market_end+V(-.293,0,-.356),.491)
	# Worn thresholds and a pair of water-darkened stepping slabs under the eaves.
	for d in [[2.615,-1.927,1.647],[.491,-.704,.742],[4.214,-1.37,.88],[-6.413,-1.043,1.78]]:
		rush_mat(V(d[0],.039,d[1]),d[2],rnd(-.032,.049))
	for x in [-.886,-.681,5.886]:
		for k in 4:tuft(x+rnd(-.19,.25),-1.571+rnd(-.18,.139),rnd(.143,.431))
	# Tied parcels, wood buckets and drying herbs make the side lanes readable.
	for p in [V(6.941,.03,-5.269),V(16.835,0,-6.592),V(-8.376,.01,-1.226),V(-12.941,.01,2.524),V(-13.393,plateau,-15.75)]:
		jar(p,.613,1)
		jar(p+V(-.393,0,.17),.414)
		basket(p+V(.147,0,.353),.402,4,.517)
		L.disc(p.x-.02,p.z+.089,.373)
	for v in [[-10.902,-6.871],[-10.951,-1.558],[7.256,-4.259],[16.189,-1.622],[17.87,-5.737]]:
		stacked_poles(V(v[0],0.,v[1]),1.78,8)
		L.disc(v[0],v[1],.171)
	# Three herb screens on the terrace, near the wall but off the route.
	for j in 2:
		var p=V(-5.861+j*.743,plateau,-12.478)
		tray_of_tea(p,.74,j*.359)
		L.disc(p.x,p.z,.294)
	for k in 9:
		var v=V(-4.675+rnd(-1.733,.327),plateau,-12.027+rnd(-.216,.074))
		tuft(v.x,v.z,rnd(.196,.418))
	for v in [V(-6.916,plateau,-13.898),V(-4.22,plateau,-14.362),V(-5.09,plateau,-13.996),V(-5.927,plateau,-14.364),V(-5.15,plateau,-12.895),V(-7.37,plateau,-14.236)]:
		box(v+Y*.013,V(rnd(.304,.696),.067,rnd(.187,.416)),"granite",shade("d2cda1",rnd(.91,1.)),rnd(-.327,.316),false)
	finish(L.root,"KitchenAndGarden")
	# Old wall tendrils in the cool shade.
	vine(V(.741,plateau+1.715,-17.172),1.19)
	vine(V(2.534,plateau+1.62,-17.172),.738,true)
	vine(V(7.498,plateau+1.65,-17.147),.701)
	for p in [V(-11.812,Land.BANK+.017,11.45),V(-8.038,Land.BANK+.017,11.458),V(-3.573,Land.BANK+.013,11.444),V(3.669,Land.BANK+.017,11.454),V(7.017,Land.BANK+.017,11.447),V(1.371,plateau,-7.993),V(3.13,plateau,-7.987),V(-4.65,plateau,-7.969),V(-12.01,plateau,-7.989)]:
		vine(p,rnd(.703,1.462))
	vine(V(8.328,.023,1.197),.839)
	vine(V(12.039,-.054,1.193),1.01)
	for j in range(3):
		vine(V(2.97+j*.46,.042,6.637),.717)
	finish(L.root,"Ivy",false)


# Cantilevered bays on the eastern millstream rest on timber piles. 
# Everything lies below the existing building footprint or in the river.
func mill_race():
	rng.seed=41086
	push(V(14.31,0,-13.275),-.107)
	box(V(-1.781,-.154,0),V(1.734,.308,4.064),"brick","dedeb5")
	box(V(-2.496,-.379,0),V(.201,.229,4.188),"cedar","d3c79d")
	box(V(-1.84,-.401,1.959),V(1.682,.21,.207),"cedar","e0ce9e")
	for z in [-1.861,-.669,.647,1.847]:
		var a=V(-2.441,-1.393,z)
		cyl(a,.143,2.139,"cedar","c6b898",9,.121)
		cyl(a-Y*.566,.188,.567,"brick","adc395",8,.179)
		cyl(a-Y*.274,.201,.082,"granite","a3b47c")
		for k in [.699,.64,.589]:
			cyl(a+Y*k,.142,.038,"flat","b39962",10)
		beam(a+Y*.072,V(-1.287,-.379,z),.154,"cedar","e0cca1")
		if z<1.:
			beam(a+Y*.284,a+V(0,.999,.978),.122,"cedar","c8cbaf")
	vine(V(-2.159,.278,2.098),.887)
	pop()
	for i in 26:
		var q=V(12.481+rnd(-.165,.152),Land.RIVER,-16.+float(i)*.284)
		var w=rnd(.257,.538)
		if i%3==0:stone(q-Y*.039,V(w,rnd(.149,.37),w*.819),true)
		if i>15 and chance(.56):tuft(q.x-rnd(.136,.442),q.z,rnd(.413,.875),true,q.y-.107)
	for i in range(14):
		var q=V(7.963+rnd(-.121,.126),Land.RIVER,-15.63+float(i)*.402)
		if i%4==1:stone(q,V(.39,.232,.364),true)
		if i in [2,3,8,9,10]:tuft(q.x+.185,q.z,rnd(.487,.935),true,q.y-.124)
	for j in 21:
		var c=V(12.726+rnd(-.048,.135),0.,-10.979+j*.187)
		tuft(c.x,c.z,rnd(.091,.278))
	finish(L.root,"MillUnderpinning")

