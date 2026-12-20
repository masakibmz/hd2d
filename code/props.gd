extends "res://code/bough.gd"
const Land=preload("res://code/land.gd")
const OCHRE="bd8346"
const BRASS="e7aa54"
const BURNT="63341e"
const SMOKE="342022"
const INK="242022"
const JASPER="768370"
const MOSS="77803a"
const SANDSTONE="b5b299"
const REDDYE="ae3321"
const VARNISH="7d2919"
const NUT="794328"
const STEEL="404645"

var L
func lantern(p,k=1.,lit=true,drop=.21):
	var hold=bins
	bins={}
	# Wood spindle, split bamboo ribs, silk body and a weighted tassel.
	cone(p+Y*(.30*k+drop),p+Y*.24*k,.014*k,.014*k,"cord","39221a",5)
	for side0 in [-1,1]:
		var q=p+side0*Y*.265*k
		cyl(q,.132*k,.076*k,"cord","41241a",10)
		cyl(q-side0*Y*.03*k,.137*k,.022*k,"cord",BRASS,10)
	lathe(p,[[-.236*k,.113*k],[-.204*k,.183*k],[-.12*k,.215*k],[.11*k,.215*k],[.21*k,.179*k],[.238*k,.111*k]],"lamp","ed3d17",12)
	for i in range(-3,4):
		var r=(.219-maxi(0,absi(i)-1)*.013)*k
		cyl(p+Y*i*.058*k,r,.011*k,"cord","9d2214",12)
	for j in 6:
		var a=TAU*j/6.
		var vw=V(cos(a),0,sin(a))
		cone(p+vw*.218*k-Y*.11*k,p+vw*.218*k+Y*.11*k,.005*k,.005*k,"cord","b93217",4)
	cyl(p-Y*.35*k,.026*k,.108*k,"glow",BRASS,6)
	cyl(p-Y*.452*k,.043*k,.16*k,"lamp","b02611",6,.025*k)
	if lit:
		L.lamps.append([world(p),2.2*k,3.55*k,.076])
	else:
		# Smaller members of a lantern string light just the adjacent timber.
		L.lamps.append([world(p),.538*k,2.276*k,.0])
	suspend(L,hold,p+Y*(.30*k+drop),p,L.lamps.size()-1)
func lantern_pole(p,h=2.1,hook=.42):
	cyl(p+Y*h*.51,.056,h*1.02,"cedar",WHITE,8)
	cyl(p+Y*.15,.132,.32,"granite","d9ceb1",8)
	beam(p+V(-.13,h-.08,0),p+V(hook+.09,h-.08,0),.073,"red")
	beam(p+V(.02,h-.35,0),p+V(hook*.72,h-.1,0),.05,"cedar")
	cyl(p+Y*(h+.02),.079,.103,"flat",BRASS,7)
	lantern(p+V(hook,h-.52,0),.96)
func stone_lamp(p,k=1.,lit=true):
	var a=choice(["c9cdad","babca2","cad0ba"])
	var q=p
	for v in [[.118,.46],[.076,.362],[.083,.292],[.36,.205],[.082,.358],[.057,.435]]:
		box(q+Y*v[0]*.5*k,V(v[1],v[0],v[1])*k,"granite",a)
		q+=Y*v[0]*k
	box(q+Y*.138*k,V(.27,.27,.27)*k,"glow","ffcc79")
	for h in [-1,1]:
		for j in [-1,1]:
			box(q+V(h*.139,.14,j*.139)*k,V(.052,.29,.052)*k,"granite",a)
	box(q+Y*.281*k,V(.414,.069,.414)*k,"granite",a)
	push(q+Y*.315*k,PI*.25)
	cyl(Y*.094*k,.392*k,.198*k,"granite","8e9d87",4,.094*k)
	pop()
	blob(q+Y*.555*k,V(.07,.091,.07)*k,"granite",a,7,4)
	if lit:L.lamps.append([world(q+Y*.14*k),1.36*k,2.76*k,.016])

func fence(a,b,h=.67,n=4,aged=true,mat="cedar"):
	var d=(b-a)/n
	var last=a
	for i in n+1:
		var q=a+d*i
		var tip=q+V(rnd(-.069,.067) if aged else 0.,h*rnd(.88,1.1) if aged else h,0)
		beam(q,tip,.104,mat)
		if i>0:
			if not aged or i!=2 or n<=3:
				beam(last-Y*.134,tip-Y*.134,.068,mat)
			beam((last+a+d*(i-1))*.5,(tip+q)*.5,.07,mat)
			if aged and chance(.27):
				beam(last-Y*.06,q+Y*.17,.051,"cedar")
		if aged:cyl(tip-Y*.157,.074,.057,"flat","b09268",7)
		last=tip
func chest(p,s=.56,opened=false):
	var n=choice(["f8dbac","d6b997","fff9cc","d2c8ad"])
	box(p+Y*s*.39,V(.97,.76,.87)*s,"cedar",n)
	for j in [-1,1]:
		for k in [-1,1]:
			box(p+V(.434*j,.4,.432*k)*s,V(.112,.84,.106)*s,"cedar")
		for h in [.063,.736]:
			box(p+V(0,h,j*.454)*s,V(1.02,.098,.049)*s,"cedar")
			box(p+V(.493*j,h,0)*s,V(.056,.098,.95)*s,"cedar")
	if not opened:
		for j in 5:box(p+V(.181*(j-2),.81,0)*s,V(.171,.045,.8)*s,"cedar",shade(WHITE,rnd(.78,1.)))
	else:
		box(p+Y*.782*s,V(.89,.013,.8)*s,"flat",SMOKE)
func jar(p,s=.63,kind=0):
	var ink=choice(["78432b","67402b","5b3021","503322","7a4d32"]) if kind!=2 else choice(["70704a","4f6151","856032","bb9c72","897852"])
	lathe(p,[[.0,.228*s],[.08*s,.319*s],[.426*s,.405*s],[.646*s,.384*s],[.754*s,.25*s],[.863*s,.185*s],[.941*s,.222*s]],"flat",ink,11)
	cyl(p+Y*.929*s,.238*s,.081*s,"flat",shade(ink,1.45),11)
	cyl(p+Y*.977*s,.178*s,.01*s,"flat","201717",11)
	cyl(p+Y*.717*s,.31*s,.032*s,"flat",shade(ink,1.3),11)
	if kind==0:
		cyl(p+Y*.944*s,.31*s,.178*s,"flat",choice(["a7301b","c24922","922512"]),8,.21*s)
		cyl(p+Y*.904*s,.29*s,.034*s,"flat","d49a58",10)
		front(p+V(0,.507,.405)*s,.25*s,.266*s,"flat","a63420")
		front(p+V(0,.537,.41)*s,.13*s,.041*s,"flat","441e16")
		front(p+V(0,.497,.41)*s,.058*s,.137*s,"flat","441e16")
	elif kind==1:
		for i in 6:
			var a=rnd(0,TAU)
			cone(p+Y*.91*s,p+V(sin(a)*.22,rnd(1.28,1.65),cos(a)*.22)*s,.021*s,.017*s,"flat","9f7238",5)
func basket(p,s=.6,crop=-1,k=.64):
	var col=choice(["ab6936","a06635","b58649","c79955"])
	var h=k*s
	cone(p,p+Y*h,s*.356,s*.501,"flat",col,13)
	for i in 13:
		var d=V(cos(i*.483322),0,sin(i*.483322))
		cone(p+d*s*.37,p+Y*h+d*s*.495,s*.012,s*.012,"flat","7e4624",4)
	for j in [0.15,.34,.64,.95]:
		cyl(p+Y*h*j,(.382+j*.142)*s,.037*s,"flat",shade(col,1.28 if j>.8 else 1.13),12)
	cyl(p+Y*(h+.001),.455*s,.012*s,"flat",SMOKE,13)
	if crop>-1:
		var colors=["e38c25","a9b63c","d14320","e1c785","7a8b40","ba7241","754f32"]
		cyl(p+Y*(h+.01),.43*s,.021*s,"flat",shade(colors[crop],.71),11)
		for j in 15:
			var a=2.39996*j
			var r=.092*sqrt(float(j))
			var q=p+V(cos(a)*r,k+.143-.31*r,sin(a)*r)*s
			var c=shade(colors[crop],rnd(.83,1.14))
			if crop==4:
				cone(q-Y*.04*s,q+V(rnd(-.12,.12),.06,.07)*s,.041*s,.083*s,"flat",c,5)
			else:
				blob(q,V(.096,.098,.10)*s,"flat",c,5,3)
				if j%4==0:cone(q+Y*.071*s,q+V(.04,.133,.03)*s,.019*s,.016*s,"flat","586022",4)
func goods(p,k=1.0):
	push(p,rnd(-.1,.1))
	chest(V(.16,0,-.048)*k,k*.61)
	jar(V(-.3,0,0)*k,k*.6)
	basket(V(.04,0,.42)*k,k*.44,choice([1,2,4]),.51)
	jar(V(.39,.53,0)*k,k*.37,2)
	pop()
func stool(p,s=.45):
	for a in [-1,1]:
		for b in [-1,1]:
			beam(p+V(a*.31,.8,b*.26)*s,p+V(a*.42,0,b*.337)*s,.12*s,"cedar")
	box(p+Y*s*.838,V(1.,.178,.84)*s,"cedar")
func table(p,w=1.51,d=.85,h=.76):
	for i in [-1,1]:
		for j in [-1,1]:
			box(p+V(i*(w/2-.101),h*.45,j*(d/2-.101)),V(.087,h,.087),"cedar")
		box(p+V(i*(w/2-.101),h*.28,0),V(.068,.09,d*.9),"cedar")
	box(p+Y*(h-.112),V(w-.132,.122,d-.13),"cedar")
	for i in 4:
		box(p+V(0,h-.034,(i-1.5)*d/4.),V(w,.072,d*.25-.009),"cedar",shade(WHITE,rnd(.89,1.)))
func tea_set(p,k=.85):
	var c="452926"
	var h=p+V(-.08,0,-.05)*k
	blob(h+Y*.117*k,V(.143,.129,.143)*k,"flat",c,9,5)
	cone(h+V(.1,.099,0)*k,h+V(.232,.227,0)*k,.05*k,.035*k,"flat",c,7)
	cyl(h+Y*.23*k,.095*k,.035*k,"flat","803b26",9)
	cyl(h+Y*.266*k,.031*k,.042*k,"flat",c,7)
	for i in 8:
		var a=i*PI/8
		var b=(i+1)*PI/8
		cone(h+V(cos(a)*.13,.148+sin(a)*.218,0)*k,h+V(cos(b)*.13,.148+sin(b)*.218,0)*k,.011*k,.011*k,"flat","b7834e",4)
	for j in [-1,1]:
		var q=p+V(.28*j,0,.143)*k
		cyl(q+Y*.052*k,.048*k,.109*k,"flat","d8d6b1",9,.085*k)
		cyl(q+Y*.106*k,.071*k,.014*k,"flat","965526",8)
func old_seats(p):
	for i in 4:
		var a=i*PI*.5+.5
		var q=p+V(cos(a),0,sin(a))*.97
		cyl(q+Y*.21,.161,.415,"granite",WHITE,9,.124)
		cyl(q+Y*.442,.24,.11,"granite",WHITE,10)
		L.disc(q.x,q.z,.181)
	cyl(p+Y*.354,.274,.71,"granite",WHITE,9,.195)
	cyl(p+Y*.717,.665,.149,"granite",WHITE,14)
	cyl(p+Y*.736,.671,.026,"granite","727964",14)
	tea_set(p+Y*.796)
	L.disc(p.x,p.z,.6)

func post(p,h=.99):
	cyl(p+Y*h*.44,.092,h*1.13,"cedar",WHITE,8,.109)
	cyl(p+Y*h,.123,.041,"flat","b17b45",9)
	for i in 3:cyl(p+Y*(h-.24+i*.048),.126,.041,"flat","c5a071",8)
func rope(a,b,fall=.23,size=.014):
	var last=a
	for i in range(1,9):
		var t=i*.125
		var q=a.lerp(b,t)-Y*sin(t*PI)*fall
		cone(last,q,size,size,"flat","ad8956",5)
		last=q
func stone(p,s=Vector3(.41,.21,.45),green=false):
	var col=choice(["c8bc9d","a59c8a","b7b5aa","979f96","ebe1cc"])
	push(p,rnd(-1.3,1.3))
	if s.y<1. and p.y<-.771:
		# Rounded boulders use a few broad lobes. The waterline darkens with the masonry.
		_tumbled(s,"dressed",color(col),4)
		if green:_tumbled(V(.871,.411,.865)*s,"grass",shade(WHITE,rnd(.678,.931)),3,Y*s.y*.634)
	else:
		blob(O,s,"granite",col,7,4,.225)
		if green:blob(V(.025,.657,0)*s,s*V(.867,.415,.856),"grass",shade(WHITE,rnd(.67,.95)),7,3,.216)
	pop()
func _tumbled(s,mat,ink,levels,base=O):
	var broad=[]
	for j in levels-1:
		var r=[]
		for i in 7:r.append(rnd(-.166,.166))
		broad.append(r)
	var old=[]
	var nn=[]
	var f=batch(mat)
	for j in levels*2+1:
		var a=PI*(j/(2.*levels)-.5)
		var y=sin(a)
		var layer=[]
		var normals=[]
		for i in 14:
			var tt=TAU*i/14.
			var rr=broad[clampi(floori(j*.5)-1,0,levels-2)]
			var id=floori(i*.5)
			var rock=lerpf(rr[id],rr[(id+1)%7],.5*(i%2))
			var k=pow(maxf(.0,cos(a)),.741)*(1.+rock+.04*y)
			var d=V(sin(tt)*k,y*(1.+.468*rock*cos(a)),cos(tt)*k)
			var pt=base+s*(d+V(.194,-.026,.042)*y)
			layer.append(world(pt))
			normals.append((spin*(d/s)).normalized())
		if j>0:
			for i in 14:
				var h=(i+1)%14
				var t=(old[h]-old[i] if j>1 else layer[h]-layer[i]).normalized()
				var n=t.cross(layer[i]-old[i]).normalized()
				var na=nn[i].lerp(n,.351).normalized()
				var nb=nn[h].lerp(n,.351).normalized()
				var nc=normals[h].lerp(n,.351).normalized()
				var nd=normals[i].lerp(n,.351).normalized()
				f.face(old[i],old[h],layer[h],layer[i],na,nb,nc,nd,t,Vector2(i,i+1)*.057,Vector2(j-1,j)*.087,ink)
		old=layer
		nn=normals

func tuft(x,z,h=.5,reed=false,y0=999.):
	var mat=("@reed" if reed else "@grass")+str(1 if chance(.244) else 0)
	var a=V(x,L.floor_at(Vector2(x,z)) if y0==999. else y0,z)
	var col=shade(WHITE,rnd(.69,1.04))
	col.a=clampf(h,.04,1.)
	for i in 2:
		var d=V(cos(i*1.51+.13),0,sin(i*1.51+.13))*h*.56
		for k in 3:
			var t=k/3.
			var end=(k+1)/3.
			var lo=a+Y*h*t+Z*.10*h*t*t
			var hi=a+Y*h*end+Z*.10*h*end*end
			quad(lo-d,lo+d,hi+d,hi-d,mat,col,0,1,1.-end,1.-t,(Y+Z*.3).normalized())

func tree(p,height,kind="green",ancient=false,lean=0.,collide=true,profile=0):
	var s=height
	var k=.043 if not ancient else .079
	if collide:L.disc(p.x,p.z,s*k*.91)
	var a0=rnd(0,TAU)
	var color0=shade(WHITE,rnd(.81,1.))
	var b=p+V(lean*.37+rnd(-.096,.096),.21,rnd(-.056,.056))*s
	var c=p+V(lean*.83+rnd(-.139,.139),.44,rnd(-.081,.081))*s
	var d=p+V(lean,.62,rnd(-.077,.077))*s
	if profile==2:
		b.x+=s*.128
		c.x+=s*.096
		c.z+=s*.067
	var thick=s*k
	var shaped=collide and L.map=="town"
	if shaped:
		grown_trunk(p,b,c,d,thick,color0,ancient)
	else:
		cone(p-Y*.1,b,thick*1.52,thick*.96,"bark",color0,9)
		cone(b-Y*.105,c,thick,thick*.83,"bark",color0,9)
		cone(c-Y*.115,d,thick*.86,thick*.53,"bark",color0,8)
		blob(b,V(1.,1.24,.98)*thick,"bark",color0,8,4,.1)
		blob(c,V(.91,1.,.91)*thick,"bark",color0,8,4,.11)
	for i in (8 if ancient else 4):
		var a=a0+i*1.51
		var e=V(cos(a),0,sin(a))
		var toe=p+e*thick*rnd(2.1,3.21)-Y*.076
		if shaped:
			ground_root(p,b,e,toe,s,thick,color0,ancient)
		else:
			cone(p+Y*.116*s,toe,.61*thick,.02,"bark",color0,6)
	var sprigs=(11 if ancient else rng.randi_range(5,8))
	for j in sprigs:
		var a=a0+j*2.3999+rnd(-.23,.23)
		var radial=V(cos(a),0,sin(a))
		var start=c.lerp(d,rnd(.05,1.)) if j>1 else b.lerp(c,.75)
		var length0=s*rnd(.26,.476)*(1.22 if ancient else 1.)
		var end=start+radial*length0+Y*s*rnd(.095,.314)
		if profile==3:
			# Leave a window through the western ginkgo to the old locust.
			end.x-=maxf(0.,radial.x)*.079*s
			end.y+=minf(1.,maxf(0.,radial.x+.2))*.073*s
		var joint=start.lerp(end,.47)+V(rnd(-.077,.077),rnd(-.045,.068),rnd(-.052,.046))*s
		var r0=thick*rnd(.36,.61)
		if shaped:
			woodway([start,joint,end],[r0,r0*.674,.024],color0,9 if ancient else 7,3)
		else:
			cone(start,joint,r0,r0*.64,"bark",color0,7)
			cone(joint,end,r0*.71,.027,"bark",color0,6)
		var fork=joint+radial.rotated(Y,rnd(.43,1.))*.189*s+Y*.148*s
		if profile==3:fork.x-=maxf(0.,radial.x)*.059*s
		cone(joint,fork,r0*.53,.013,"bark",color0,5)
		var col="spring" if kind=="willow" or ancient else kind
		for k0 in (4 if ancient else 3):
			var q=end if k0<2 else fork
			var aim=rnd(0,TAU)
			var size=s*rnd(.315,.532)
			q+=V(cos(aim)*.066,rnd(-.015,.111),sin(aim)*.084)*s
			var pigment=shade(WHITE,rnd(.75,.9) if k0==0 else rnd(.90,1.12))
			if k0==0:q.y-=size*.094
			if ancient:
				q.y+=.43+maxf(0.,q.z-p.z)*.31
				if q.z>p.z:q.z-=.26
				if k0==0:col="green"
				elif k0==1:col="spring"
			var tall=size*rnd(.41,.75)
			if profile!=0:
				var airy=j%2==0 and k0==2
				tall*=.61 if airy else .781
				size*=.69 if airy else .885
				q.y+=.147 if profile==1 else .256
				if profile==1 and q.x>p.x+1.1:q.x-=.159
				if profile==2 and k0==0:q.y+=.083
			leaf(q,size,tall,col+str(rng.randi()%2),pigment,rnd(-.27,.27),rnd(-.75,.75),rnd(-.77,-.11))
			if kind=="willow" and k0==1:
				leaf(q-Y*s*.227,size*.94,s*rnd(.56,.81),"willow"+str(j%2),pigment,rnd(-.14,.15),a*.23,0)
		if ancient and j%2==0:
			var attach=joint.lerp(end,.56)
			var u=V(.045,0,.033)
			for t in 2:
				attach+=V(.108,.022,.035)
				var length1=rnd(.98,1.64)
				var ends=[attach,attach+V(-.03,-.31,.002)*length1,attach+V(.036,-.72,.051)*length1,attach+V(.237,-1.,.077)*length1]
				strip(ends,[u,u*1.39,u*1.11,u*.91],"ribbon",choice(["bc3c2a","a02d21","c45034","a93322"]))
			blob(attach,V(.137,.11,.126),"flat",REDDYE,5,3)
	leaf(d+Y*s*.265,s*(.531 if profile else .645),s*(.30 if profile else .39),("spring" if kind=="willow" or ancient else kind)+str(rng.randi()%2),WHITE,rnd(-.15,.15))
	if kind in ["gold","peach","spring"] or ancient:
		L.garden.append([p+Y*s*.79+X*lean*s,kind,s*.45])
func bamboo(p,h=5.,count=6,collide=true):
	if collide:L.disc(p.x,p.z,.38)
	for i in count:
		var a=rnd(0,TAU)
		var start=p+V(cos(a),0,sin(a))*rnd(.06,.56)
		var d=V(cos(a)*rnd(.015,.23),1.,sin(a)*rnd(.018,.136))
		var size=h*rnd(.69,1.22)
		var r=rnd(.037,.067)
		var color0=choice(["546229","758137","526131","9e9f48"])
		var index0=batch("culm").verts.size()
		for j in range(6):
			var k=j/6.
			cone(start+d*size*k,start+d*size*(k+.16666667),r*(1.-.49*k),r*(1.-.49*(k+.16666667)),"culm",color0,6,j==0 or j==5)
		for j in range(1,9):
			var t=j/9.
			var spot=start+d*size*t
			var w=r*(1.-.42*t)
			cone(spot,spot+d*.042,w*1.28,w*1.24,"culm","abad60",6)
			if j>2 and chance(.56):
				var dir=V(rnd(-1.,1.),.371,rnd(-.4,.4))
				cone(spot,spot+dir*.53,.021,.009,"culm",color0,5)
				leaf(spot+dir*.55,rnd(1.1,1.87),rnd(.78,1.38),"bamboo"+str(j%2),shade(WHITE,rnd(.81,1.06)),rnd(-.52,.52),rnd(-.78,.78))
		leaf(start+d*size,1.49,1.22,"bamboo"+str(i%2))
		stem_mask(index0,start,size)
func crooked(p,k=1.):
	# A small moss-edged wayside shrine, clay offering bowl and three joss sticks.
	push(p)
	box(Y*.122*k,V(1.13,.243,.89)*k,"brick")
	box(Y*.37*k,V(.94,.32,.73)*k,"granite")
	box(Y*.566*k,V(1.093,.114,.852)*k,"granite")
	box(V(0,.916,-.127)*k,V(.879,.65,.412)*k,"cedar")
	front(V(0,.92,.089)*k,.573*k,.564*k,"flat","381a12")
	blob(V(0,.789,.118)*k,V(.144,.162,.096)*k,"flat","ad7940",8,4)
	blob(V(0,1.007,.128)*k,V(.11,.118,.102)*k,"flat","dfa959",8,4)
	for side0 in [-1,1]:
		box(V(side0*.405,.921,.212)*k,V(.084,.634,.085)*k,"red")
		quad(V(-.605,1.171,.49*side0)*k,V(.605,1.171,.49*side0)*k,V(.57,1.49,0)*k,V(-.57,1.49,0)*k,"tileg",WHITE,0.,.68,0.,.32,Y)
		beam(V(-.62,1.156,.47*side0)*k,V(.62,1.156,.47*side0)*k,.084*k,"red")
	box(Y*1.516*k,V(1.256,.097,.11)*k,"granite")
	cyl(V(.03,.68,.395)*k,.117*k,.117*k,"flat","905233",8,.136*k)
	for j in [-1,0,1]:
		cone(V(.03+j*.033,.709,.411)*k,V(.03+j*.061,.961,.411)*k,.008*k,.006*k,"flat","a3441a",4)
	L.smoke.append([world(V(.03,.974,.413)*k),.27,1.36])
	for j in range(5):
		blob(V(rnd(-.43,.19),.25,rnd(.372,.425))*k,V(.137,.025,.054)*k,"grass",WHITE,6,3,.246)
	pop()
	L.solid(p.x,p.z,1.11*k,.876*k)

