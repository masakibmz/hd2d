extends "res://code/props.gd"
# Local datum = center of ground floor. +Z is the street front.
func roof_point(w,d,h,ridge,wing,side,t,j):
	# All four slopes share the same hip curve. Each gable contracts to
	# a single ridge point, including its height. The eaves bow in plan.
	var span=w*.5-ridge
	var x0=ridge+span*t*(1.+.064*(1.-t))
	var z0=d*.5*t
	var slip=1.-j*j
	var camber=j*j*(.31+.69*j*j)
	var rise=.26+.076*t+.664*t*t*t
	var y0=h*(1.-t)*(1.-.577*t)
	var hollow=(rise-.031*(1.-t))*(1.-camber)
	if side%2==1:hollow*=t*(.52+.48*t)
	y0+=wing*(rise-hollow)
	if side%2==0:
		return V(x0*j,y0,z0*(1.-.029*slip)) if side==0 else V(-x0*j,y0,-z0*(1.-.029*slip))
	x0-=.039*span*t*slip
	return V(x0,y0,-z0*j) if side==1 else V(-x0,y0,z0*j)

func roof(center,w,d,h,mat="tiley",wing=.4,hip=.68,trim="red",fine=true):
	push(center)
	var ridge=w*.5*hip
	if L and L.map=="town" and origin.z> -23.:
		var spouts=clampi(ceili(w*1.79),4,14)
		for k in range(spouts):
			var t=2.*(k+.43+.211*sin(k*7.347+w*1.32))/spouts-1.
			var lip=world(roof_point(w,d,h,ridge,wing,0,1.,t)+V(0,-.053,.061))
			L.drips.append(lip)
	var sc=Materials.SCALE[mat]
	var tilecolor=shade(WHITE,rnd(.91,1.03))
	var crown="566867" if mat=="tiley" else ("465f55" if mat=="tileg" else "695951")
	var clay="617878" if mat=="tiley" else ("506b61" if mat=="tileg" else "806d60")
	var k0=clampf(.189*w,.64,1.)
	var grand=wing>=.415
	for side0 in 4:
		var horizontal=side0%2==0
		var span=w if horizontal else d
		var rowdepth=(d*.5 if horizontal else w*.5-ridge)
		var rows=(9 if grand else 7) if fine else 5
		var resolution=(20 if horizontal else 12) if fine else 10
		if library.lite:
			rows=5 if fine else 3
			resolution=12 if horizontal and fine else 8
		var ll=sqrt(rowdepth*rowdepth+h*h)
		var tm=(round(span/sc*9.)/9.)
		var outward=[Z,X,-Z,-X][side0]
		var grid=_tile_pitch(w,d,h,ridge,wing,side0,resolution,rows,tm,ll/sc,mat,tilecolor)
		var eaves=grid[0]
		var inset=-outward*.34
		for j in resolution:
			var e1=eaves[j]
			var e2=eaves[j+1]
			quad(e1-Y*.102,e2-Y*.102,e2,e1,"flat","333b36")
			quad(e1-Y*.106,e2-Y*.106,e2+inset-Y*.1,e1+inset-Y*.1,"cedar","d1b480",0.,.31,0.,.14,-Y)
			# Fascia and the underside of the flying rafters. Extend the lap a
			# few millimetres at the rising corners to keep daylight out.
			var lap=(e2-e1).normalized()*.009
			beam(e1-Y*.148+inset*.22-lap,e2-Y*.148+inset*.22+lap,.099,trim,"efe1c9",.119)
			if fine:
				beam(e1-Y*.205+inset*.34-lap,e2-Y*.205+inset*.34+lap,.025,"flat","b48d56")
				if j%2==0:
					beam(e1-Y*.187+inset*.419,e1-Y*.349+inset*1.49,.092,trim,"ecd5b3")
		# The small clay faces at the drip-line retain their rounded mouth.
		if fine:
			var total=roundi(tm*9.)
			for k in total:
				var j1=(k+.5)*2./total-1.
				var p=roof_point(w,d,h,ridge,wing,side0,1.,j1)-Y*.029
				var tip=choice(["42514f","4e5e57","505f5e","5a6962"])
				if mat=="tileb":tip="625248"
				cone(p-outward*.08,p+outward*.039,.049,.061,"flat",tip,8)
				if not library.lite and (side0==0 or (grand and side0!=2)):
					var offset=p+outward*.036
					cone(offset,offset+outward*.015,.044,.037,"flat",shade(tip,.827),8)
					cone(offset+outward*.012,offset+outward*.022,.017,.011,"flat",shade(tip,1.364),6)
				if side0==0 and (grand or w>=5.016):
					# A half-round capping tile, dark where its lip meets the pan.
					# Its section tapers as the fan of rows narrows at the ridge.
					var centers=[]
					var radii=[]
					var g=(k+.5)*resolution/total
					var cell=floori(g)
					for m in range(rows+1):
						centers.append(grid[m][cell].lerp(grid[m][cell+1],g-cell)-Y*.004)
						radii.append(lerpf(.042,.042*hip,float(m)/rows))
					_fired_roll(centers,radii,shade(clay,.961+.041*cos(k*2.971)),4,1.367,.508,.61*k)
				if k%3==0 or side0==0:
					cyl(p-Y*.093,.023,.038,"flat","b17e44",6,.029)
		var path=[]
		var radius=[]
		for l in range(rows,-1,-1):
			path.append(grid[l][resolution]+Y*(.038*k0))
			radius.append(k0*lerpf(.099,.084,float(l)/rows))
		var last=eaves[resolution]
		var dir=(last-Vector3(sign(last.x)*ridge,last.y,0.)).normalized()
		if wing>.214:
			# One continuous upward stroke beyond the fascia, with a small
			# countercurve at the tip rather than two cones meeting at a kink.
			var foot=path[-1]
			var kick=k0*(1. if grand else .705)
			if side0 in [1,2]:kick*=.779
			for j in range(1,7):
				var u=j/6.
				path.append(foot+kick*(dir*(.396*u-.147*u*u)+Y*(.117*u+.219*u*u)))
				radius.append(k0*(.096*(1.-u*u)+.008))
			if grand:
				_eave_bell(last+dir*.062,k0)
		_fired_roll(path,radius,crown,8,PI,.952,side0*.743)
	# The main ridge is laid on the same curved bed as both slopes.
	var bed=[]
	var caps=[]
	var parts=clampi(ceili(5.55*ridge),8,19)
	for i in range(parts+1):
		var j=2.*i/parts-1.
		var c=roof_point(w,d,h,ridge,wing,0,0.,j)
		bed.append(c+Y*(.074*k0))
		caps.append(k0*(.1+.008*cos(i*1.741)))
		if i>0:
			var v0=bed[i-1]-Y*.091*k0
			var v1=bed[i]-Y*.091*k0
			beam(v0-X*.009,v1+X*.009,.149*k0,"granite","b8bbaa",.177*k0)
	for side_sign in [-1,1]:
		var heel=bed[0] if side_sign<0 else bed[-1]
		for i in range(1,8):
			var u=i/7.
			var p=heel+k0*V(side_sign*(.526*u-.295*u*u),(.069*u+.277*u*u)*(1. if grand else .714),0.)
			var r=k0*(.116*(1.-u*u)+.008)
			if side_sign<0:
				bed.push_front(p)
				caps.push_front(r)
			else:
				bed.append(p)
				caps.append(r)
		if grand:
			var cheek=heel+k0*V(side_sign*.101,.044,0.)
			cone(cheek+Z*.095,cheek+Z*.116,.071,.056,"flat","889183",9)
			cone(cheek+Z*.114,cheek+Z*.127,.035,.022,"flat",crown,8)
	_fired_roll(bed,caps,crown,10,PI,1.,.137)
	pop()

# Share the normal across adjacent pans, keeping the four hips independent.
# We keep a local grid for placing end tiles exactly on the lip of the mesh.
func _tile_pitch(w,d,h,ridge,wing,side0,n,rows,umax,vmax,mat,ink):
	var grid=[]
	var normals=[]
	var f=batch(mat)
	for l in range(rows+1):
		var line=PackedVector3Array()
		for j in range(n+1):
			line.append(roof_point(w,d,h,ridge,wing,side0,1.-float(l)/rows,2.*j/n-1.))
		grid.append(line)
	for l in range(rows+1):
		var line=PackedVector3Array()
		var row=grid[rows-1] if side0%2==1 and l==rows else grid[l]
		for j in range(n+1):
			var crosswise=row[mini(n,j+1)]-row[maxi(0,j-1)]
			var uphill=grid[mini(rows,l+1)][j]-grid[maxi(0,l-1)][j]
			line.append(spin*crosswise.cross(uphill).normalized())
		normals.append(line)
	for l in rows:
		var lower=grid[l]
		var upper=grid[l+1]
		var rise0=normals[l]
		var rise1=normals[l+1]
		var v=Vector2(1.-float(l+1)/rows,1.-float(l)/rows)*vmax
		for j in n:
			var tang=spin*(lower[j+1]-lower[j]).normalized()
			var u=Vector2(j,j+1)*umax/n
			var start=f.tint.size()
			f.face(world(lower[j]),world(lower[j+1]),world(upper[j+1]),world(upper[j]),
				rise0[j],rise0[j+1],rise1[j+1],rise1[j],tang,u,v,ink)
			# Encode eave / wing exposure in the unused alpha of opaque tiles.
			for t in f.tint.size()-start:
				var s=absf(2.*(j+(1 if t==1 or t==2 else 0))/n-1.)
				var lip_t=1.-float(l+(1 if t>=2 else 0))/rows
				var paint0=ink
				paint0.a=1.-pow(lip_t,4.8)*(.315+.685*pow(s,3.))
				f.tint[start+t]=paint0
	return grid

# Sweep the ceramic section on a common frame. This avoids a ring of
# differently facing flat caps at every change in the pitch of the roof.
func _fired_roll(path,radii,tone,n,arc,flatten,phase):
	if library.lite:n=mini(n,4)
	# Fine mineral grain from the lime wash. Cancel its ochre tint and
	# set the UV by course length so the grain never stretches at a corner.
	var band=batch("lime")
	var rail=Y.cross(path[-1]-path[0]).normalized()
	var prev=PackedVector3Array()
	var norms=PackedVector3Array()
	var base=color(tone)*Color(1.185,1.246,1.493)
	var length=phase
	for i in path.size():
		var u0=length
		if i>0:length+=path[i-1].distance_to(path[i])*.813
		var flow=(path[mini(i+1,path.size()-1)]-path[maxi(0,i-1)]).normalized()
		var up=flow.cross(rail).normalized()
		var across=up.cross(flow).normalized()
		var row=PackedVector3Array()
		var directions=PackedVector3Array()
		var ink=shade(base,.965+.057*cos(phase+2.399*i))
		var tang=spin*flow
		var c=world(path[i])
		var lift=spin*up
		var span=spin*across
		for j in range(n+1):
			var a=arc*(2.*j/n-1.)
			var side=span*sin(a)
			var axis=lift*cos(a)
			row.append(c+radii[i]*(axis*flatten+side))
			directions.append((axis+side*flatten).normalized())
			if i>0 and j>0:
				var dv=radii[i]*arc*1.626/n
				var v=phase-j*dv
				band.face(prev[j-1],row[j-1],row[j],prev[j],
					norms[j-1],directions[j-1],directions[j],norms[j],
					tang,Vector2(u0,length),Vector2(v,v+dv),ink)
		prev=row
		norms=directions

func _eave_bell(p,k):
	cyl(p-Y*.14*k,.012*k,.27*k,"flat","745834",6)
	cyl(p-Y*.257*k,.045*k,.057*k,"flat","b78f53",8,.028*k)
	cyl(p-Y*.327*k,.072*k,.097*k,"flat","866b43",9,.042*k)
	cyl(p-Y*.374*k,.079*k,.02*k,"flat","d8ab62",9)
	cyl(p-Y*.409*k,.017*k,.056*k,"flat","604129",6)
	cyl(p-Y*.47*k,.024*k,.091*k,"flat","933722",7,.013*k)

func door(p,w,h,temple=false,open=false,hinged=false):
	var plank="red" if temple else "cedar"
	var ink=WHITE if temple else "c28c73"
	if hinged:L.dynamic.leaves=[]
	else:front(p+Y*h*.5-Z*.018,w,h,"flat","21171a")
	for i in [-1,1]:
		var u=p+X*(i*w*.253)
		var joinery=bins
		var pivot=u+X*w*i*.248
		if hinged:bins={}
		push(pivot,0. if not open else -i*1.04)
		var center=-X*w*i*.248
		box(center+Y*h*.5,V(w*.47,h,.059),plank,ink)
		for j in 4:
			box(center+V((j-1.5)*w*.111,h*.5,.03),V(w*.102,h*.969,.029),plank,shade(ink,rnd(.84,1.02)))
		for j in [.156,.721,.923]:
			box(center+V(0,h*j,.065),V(w*.49,.061,.061),plank,"c3977d")
			if temple:
				for k in [-1,0,1]:
					blob(center+V(k*w*.138,h*j,.104),V(.036,.036,.03),"flat",BRASS,6,3)
		var hand=center+V(-i*w*.116,h*.46,.094)
		blob(hand,V(.065,.069,.03),"flat",BRASS,7,4)
		blob(hand+V(0,-.068,.041),V(.039,.053,.026),"flat","a67540",6,3)
		pop()
		if hinged:
			var hinge=Node3D.new()
			hinge.position=world(pivot)
			hinge.name="HingeL" if i<0 else "HingeR"
			L.root.add_child(hinge)
			var panel=finish(hinge,"Carpentry")
			panel.position=-hinge.position
			L.dynamic.leaves.append(hinge)
			bins=joinery
		box(p+V(i*w*.536,h*.5,.026),V(.121,h+.066,.139),plank)
	box(p+Y*h,V(w+.37,.137,.185),plank)
	box(p+V(0,.062,.08),V(w+.31,.127,.221),"granite")
func lattice(p,w,h,bar=true):
	# Pigment varies by room instead of by individual pane. The muntins
	# cover the printed joins of the paper and throw their own thin shadows.
	var at=world(p)
	var tint=sin(at.x*3.419+at.z*1.772+at.y*.931)
	var gallery=not bar or (at.y>3.23 and h>1.22)
	var paper=shade("fff3df" if tint>-.26 else "ead8b9",.92+.077*tint)
	front(p,w,h,"window",paper)
	for i in [-1,1]:
		box(p+V(i*w*.5,0,.04),V(.071,h+.11,.084),"cedar","e6c5aa")
		box(p+V(0,i*h*.5,.037),V(w+.112,.072,.121),"cedar","e1c3a3")
		if w>.669:
			box(p+V(0,i*h*.3,.019),V(w-.032,.026,.031),"cedar","d1a482")
		if w>1.1 or gallery:
			box(p+V(i*w/6.,0,.021),V(.024,h*.82,.035),"cedar","dbb797")
		if gallery:
			# Stepped returns at the corners of the transom, with an
			# amber peg set into the join rather than a painted gold line.
			var corner=p+V(i*w*.333,h*.3,.046)
			box(corner+V(0,-.067*h,0),V(.027,h*.145,.033),"cedar","d7b494")
			box(corner+V(i*w*.072,-.137*h,0),V(w*.177,.028,.029),"cedar","d7b494")
			cone(corner+Z*.012,corner+Z*.021,.024,.016,"flat","b78751",6)
	if bar:box(p+V(0,0,.042),V(.047,h+.028,.071),"cedar")
	elif gallery:
		# A diamond of small mortised sticks on the teahouse gallery.
		var pivot=p+V(0,h*.103,.046)
		var r=minf(.153*w,.105*h)
		for i in [-1,1]:
			for j in [-1,1]:
				beam(pivot+X*i*r,pivot+Y*j*r,.026,"cedar","e2be92",.022)
	if w>.678:
		# A crack of candlelight between the shutter and its sill.
		box(p+V(0,-h*.497,.084),V(w+.147,.043,.131),"cedar","d7b393")
		if tint>-.305 or gallery:
			front(p+V(tint*.051*w,-h*.44,.063),w*(.614+tint*.113),.015,"glow","b66b32")

func post_beam(p,h,mat="red",width=.141):
	var k=width/.141
	var rich=mat=="red"
	var k1=minf(k,h*1.064)
	# A turned stone foot carries the shaft on a recessed bronze shoe.
	# Each section overlaps the next by a few millimetres.
	cyl(p+Y*(h*.491),width*.645,h*.983,mat,WHITE,12,width*.596)
	cyl(p+Y*.051*k1,width*1.067,.101*k1,"granite","c1bba3",10,width)
	cyl(p+Y*.151*k1,width,.108*k1,"granite","eee4cf",10,width*.839)
	cyl(p+Y*.226*k1,width*.827,.059*k1,"granite","ada890",10,width*.921)
	cyl(p+Y*.267*k1,width*.941,.053*k1,"granite","d6d2c5",12,width*.851)
	cyl(p+Y*.322*k1,width*.774,.065*k1,"flat","62503c",12,width*.698)
	cyl(p+Y*.36*k1,width*.724,.023*k1,"flat","c59752",12)
	var q=p+Y*h
	var neck=q-Y*(.351*k1)
	cyl(neck,width*.736,.082*k1,mat,"deb9a1",12)
	cyl(neck-Y*.041*k1,width*.762,.018*k1,"flat","bc874d",12)
	if not rich:
		box(q-Y*.279*k1,V(.216,.102,.213)*k1,mat)
		box(q-Y*.172*k1,V(.386,.121,.259)*k1,mat)
		box(q-Y*.066*k1,V(.524,.097,.362)*k1,mat)
		for j in [-1,1]:
			beam(q+V(j*.069,-.322,.015)*k1,q+V(j*.265,-.092,.015)*k1,.066*k1,mat,"e1cca9")
		return
	# A seated block, a pair of turned-up bracket arms and a projecting
	# lever carry the eaves. The jade wash stays in the recessed faces.
	box(q-Y*.293*k1,V(.246,.134,.248)*k1,"red","cfaa88")
	box(q-Y*.222*k1,V(.341,.083,.278)*k1,"red")
	var jade="43685b" if width>.155 else "476055"
	for j in [-1,1]:
		var a=q+V(j*.089,-.226,.047)*k1
		var b=q+V(j*.29,-.153,.047)*k1
		beam(a,b,.091*k1,"red","f8d1a3",.152*k1)
		box(b+Y*.061*k1,V(.138,.084,.167)*k1,"red")
		box(b+V(0,.046,.094)*k1,V(.109,.05,.03)*k1,"flat",jade)
		cone(b+V(0,.046,.105)*k1,b+V(0,.046,.122)*k1,.017*k1,.013*k1,"flat","d9a251",6)
	box(q+V(0,-.057,.021)*k1,V(.756,.094,.281)*k1,"red","f6d5b2")
	box(q+V(0,-.056,.159)*k1,V(.683,.033,.037)*k1,"flat",jade)
	beam(q+V(0,-.219,-.18)*k1,q+V(0,-.112,.364)*k1,.133*k1,"red","f2c99f",.118*k1)
	beam(q+V(0,-.187,.046)*k1,q+V(0,-.308,.31)*k1,.091*k1,"red","e3c0a4")
	box(q+V(0,-.126,.344)*k1,V(.166,.131,.079)*k1,"red")
	front(q+V(0,-.123,.386)*k1,.116*k1,.079*k1,"flat",jade)
	cone(q+V(0,-.123,.388)*k1,q+V(0,-.123,.41)*k1,.028*k1,.019*k1,"flat","cda461",8)
	box(q+V(0,-.306,.315)*k1,V(.091,.055,.044)*k1,"flat","b88450")
func plaque(p,w,h,id):
	box(p,V(w+.094,h+.073,.126),"cedar","cea068")
	front(p+Z*.069,w,h,id)
func step_unit(p,w):
	for j in 2:
		var q=p+V(0,.087+.081*j,.331-j*.249)
		box(q,V(w-j*.137,.168+j*.163,.348),"granite","e1d9c6")
		box(q+Y*(.082+.079*j),V(w+.09-j*.137,.035,.379),"granite")
func rail(a,b,count,height=.621):
	var d=(b-a)/count
	for j in count+1:
		var t=a+d*j
		box(t+Y*height*.51,V(.073,height,.073),"red")
		if j%3==0:
			cyl(t+Y*(height+.047),.054,.069,"flat","c88642",6)
		if j<count:
			box(t+d*.5+Y*.235,V(.038,.41,.044),"red")
	beam(a+Y*height,b+Y*height,.083,"red")
	beam(a+Y*.097,b+Y*.097,.087,"cedar")
	beam(a+Y*.41,b+Y*.41,.048,"red")

func house(p,w,d,tile_id="tiley",two=false,style=0,angle=0.,collide=true):
	push(p,angle)
	var h=2.38 if style==0 else 2.63
	var z=d*.5
	var mat="cedar" if style==0 else "red"
	var ink=choice(["fff5e6","efe2cb","ffefdc","e8ebca"])
	if collide:L.shell(p.x,p.z,w+.227,d+.164,-angle)
	box(Y*.161,V(w+.244,.332,d+.192),"brick")
	box(Y*.34,V(w+.191,.112,d+.139),"granite")
	box(Y*(h*.5+.201),V(w,h-.26,d),"lime",ink)
	for j in [-1,1]:
		for k in [-1,1]:
			var a=V(j*(w*.5-.044),0,k*z)
			box(a+Y*h*.511,V(.158,h,.156),mat)
			box(a+Y*.255,V(.257,.51,.25),"granite")
		var x1=w*.5*j
		box(V(x1,.561,0),V(.129,.082,d),mat)
		box(V(x1,h-.2,0),V(.14,.152,d),mat)
		push(V(x1,0,0),j*PI*.5)
		lattice(V(0,1.33,.04),minf(1.65,d*.61),1.14)
		pop()
	for y0 in [.527,h-.413,h-.176]:
		box(V(0,y0,z+.037),V(w+.09,.117,.176),mat)
	var off=w*.082*(-1 if style==0 else 1)
	var dw=minf(w*.391,1.48)
	door(V(off,.302,z+.06),dw,h-.59,false)
	for t in [-1,1]:
		var dx0=absf(w*.5-t*off)-dw*.5
		if dx0>.661:
			var x0=off+(dw*.5+dx0*.5)*t
			lattice(V(x0,1.42,z+.077),maxf(.398,dx0-.359),1.019)
			for i in range(-1,2):
				box(V(x0+i*(dx0-.31)*.334,.714,z+.04),V(.043,.474,.047),mat)
	step_unit(V(off,0,z+.226),dw+.22)
	if two:
		box(Y*h,V(w+.49,.26,d+.73),mat)
		box(Y*(h+1.136),V(w,2.24,d),"lime",ink)
		for i in range(5):
			var xx=(i-2)*w*.198
			lattice(V(xx,h+1.199,z+.05),w*.198-.093,1.383)
			if i in [0,4]:
				post_beam(V(xx,h,z+.342),2.216,"red")
				lantern(V(xx,h+1.56,z+.502),.86)
		rail(V(-w*.49,h+.09,z+.293),V(w*.49,h+.09,z+.293),12)
		var trim_z=z+.619
		for i in [-1,1]:
			beam(V(i*(w*.5-.17),h-.76,z),V(i*(w*.5-.17),h-.076,trim_z),.1,"red")
		quad(V(-.5*w-.35,h-.14,trim_z),V(.5*w+.35,h-.14,trim_z),V(.5*w+.3,h+.252,z-.12),V(-.5*w-.3,h+.252,z-.12),tile_id,WHITE,0,w*.5,0,.42)
		h+=2.25
	if style>0:
		lantern(V(w*.4,h-.85,z+.331),.96)
		lantern(V(-w*.407,h-.85,z+.331),.94)
	if style==0 or chance(.48):
		var cp=V(w*.26,h+1.,-.19*d)
		box(cp,V(.376,1.67,.373),"brick")
		box(cp+Y*.857,V(.451,.137,.442),"granite")
		if chance(.52):L.smoke.append([world(cp+Y*.935),.89,1.92])
	roof(Y*h,w+.88,d+.893,clampf(d*.267,.821,1.42),tile_id,.296 if style else .235,.69,mat,w>3.3)
	pop()

func cloth(p,w,span,mat,droop=.45,slope=.4,pole=true):
	var inc=1./8.
	var fabric=batch(mat)
	var columns=maxi(4,ceili(w/.477))
	for j in 8:
		var a=j*inc
		var b=(j+1)*inc
		var h0=a*slope-sin(PI*a)*.088
		var h1=b*slope-sin(PI*b)*.088
		var q=p+V(0,-h1,span*b)
		var qq=p+V(0,-h0,span*a)
		# Four nailed sides, some give between battens. Keep the UV print intact.
		for i in columns:
			var lo=i/float(columns)
			var hi=(i+1)/float(columns)
			var left=X*w*(lo-.5)
			var right=X*w*(hi-.5)
			quad(q+left,q+right,qq+right,qq+left,mat,WHITE,lo*w/1.96,hi*w/1.96,a,b)
			for j0 in 4:
				var u=lo if j0==0 or j0==3 else hi
				var v=b if j0<2 else a
				var ease=maxf(0.,sin(PI*u)*sin(PI*v))*.384
				fabric.tint[fabric.tint.size()-4+j0]=Color(1.,1.,1.,ease)
	var end=p+V(0,-slope,span)
	if L and L.map=="town":
		var outlets=ceili(w*2.053)
		for k in outlets:
			var x=((k+.41)/outlets-.5)*w
			L.drips.append(world(end+V(x,-droop*.793,.085)))
	var count=maxi(4,roundi(w/.222))
	for j in count:
		var dx=w/count
		var at=end+X*(j*dx-w*.5)
		var down=V(0,-droop*(.72+.18*absf(sin(j*4.42))),.042)
		quad(at+down,at+down+X*(dx-.004),at+X*dx,at,mat,WHITE,j*dx/1.96,(j+1)*dx/1.96,.723,1.)
		# The top of the valance meets the nailed seam. Only the fringe is loose.
		for j0 in 4:
			fabric.tint[fabric.tint.size()-4+j0]=Color(1.,1.,1.,clampf(-down.y*2.11,.341,.667) if j0<2 else 0.)
	for side0 in [-1,1]:
		var top=end+X*(w*.5-.062)*side0
		if pole:beam(V(top.x,0,top.z),top+Y*.095,.063,"cedar")
		beam(p+X*(w*.5-.061)*side0,top,.066,"cedar")
	beam(end-X*(w*.5+.087),end+X*(w*.5+.087),.058,"cedar")

func market(p,w,d,mat="blue",turn0=0.,fruit=true):
	push(p,turn0)
	for side0 in [-1,1]:
		box(V(side0*w*.469,1.065,-d*.5),V(.087,2.133,.093),"cedar")
		if chance(.72):basket(V(side0*w*.346,0,d*.51),.59,rng.randi_range(0,4))
	table(V(0,0,.18),w*.944,d*.59,.706)
	box(V(0,.49,d*.37),V(w*.903,.41,.069),"cedar")
	cloth(V(0,2.21,-d*.521),w,d*1.06,mat,.255,.325,true)
	for j in 6:
		var at=V((j-2.5)*w*.147,.701,.154)
		if fruit:basket(at,minf(.61,w*.139),j%5,.285)
		else:jar(at,rnd(.331,.628),j%3)
	pop()
	L.shell(p.x,p.z,w*.971,d*.987,-turn0)

func vestibule(w,z):
	# A recess with its own threshold, floor boards, inner lattice and lamp.
	# Keep a void in the plaster wall so each panel can actually swing inside.
	var keep=rng.state
	for k in [-1,1]:
		var span=w*.5-.751
		box(V(k*(.751+span*.5),1.402,0),V(span,2.234,z*2),"lime","fff1db")
		box(V(k*.766,1.392,1.151),V(.047,2.033,1.531),"cedar","94654a")
		box(V(k*.701,1.322,.512),V(.081,2.136,.097),"red")
	box(V(0,1.402,-.882),V(1.516,2.234,2.056),"lime","e7c797")
	box(V(0,.339,1.016),V(1.475,.036,1.753),"floor","d39e73")
	box(V(0,1.428,.183),V(1.546,2.232,.041),"cedar","8b503e")
	lattice(V(.171,1.635,.211),1.106,1.181)
	table(V(.174,.368,.713),1.013,.471,.616)
	tea_set(V(.227,.994,.755),.772)
	jar(V(-.46,.361,.878),.584,0)
	var lamp=OmniLight3D.new()
	lamp.name="HallLight"
	lamp.light_color=Color("ffb668")
	lamp.position=world(V(-.14,1.522,1.446))
	lamp.omni_range=2.771
	lamp.light_energy=0.
	lamp.visible=false
	L.root.add_child(lamp)
	L.dynamic.entry_lamp=lamp
	rng.state=keep

func teahouse():
	var p=V(2.59,0,-4.64)
	var w=5.72
	var z=1.91
	push(p)
	vestibule(w,z)
	box(Y*2.48,V(w+.289,.212,4.314),"cedar")
	L.solid(p.x,p.z,w+.214,z*2+.158)
	L.solid(2.59,-2.422,1.841,.98)
	for j in [-1,1]:L.solid(2.59+j*1.919,-2.214,1.759,.856)
	door(V(0,.29,z+.077),1.42,1.977,false,false,true)
	L.mark("enter",p.x,p.z+z+.672,1.127,1.63)
	L.npc("tea_master",4.76,-.848,.237,1.594)
	for j in [-1,1]:
		var xw=2.719*j
		for x1 in [xw,1.018*j]:
			post_beam(V(x1,.143,z+.48),2.325,"red",.152)
			beam(V(x1,1.788,z+.45),V(x1,2.47,z+.94),.105,"red")
		push(V(j*w*.5,0,0),PI*.5*j)
		for i in [-1,1]:
			lattice(V(i*.885,1.416,.05),1.45,1.246)
			post_beam(V(i*1.806,.026,.031),2.514,"cedar",.183)
			lattice(V(i*.836,3.738,-.195),1.293,1.47)
		pop()
		lattice(V(j*1.874,1.473,z+.069),1.541,1.313)
		var posx=j*1.923
		cloth(V(posx,2.193,z+.17),1.736,1.077,"orange",.205,.308,false)
		table(V(posx,.176,z+.477),1.333,.685,.654)
		for t in 3:
			jar(V(posx+(t-1)*.355,.834,z+.472),.388,t%3)
		lantern(V(j*2.7,1.86,z+.85),.847,true,.107)
	# Recessed upper story; wraparound gallery at a different depth.
	box(Y*3.654,V(5.178,2.219,3.412),"lime","ffeec9")
	box(Y*2.681,V(6.016,.172,4.62),"cedar")
	for j in 6:
		var x0=(j-2.5)*.82
		lattice(V(x0,3.806,1.731),.771,1.61,false)
	for i in [-1,1]:
		post_beam(V(i*2.53,2.74,2.149),2.14,"red",.163)
		post_beam(V(i*.851,2.74,2.123),2.134,"cedar",.137)
		rail(V(i*2.547,2.782,-1.41),V(i*2.547,2.782,2.14),8,.703)
		rail(V(i*2.547,2.782,2.14),V(i*.851,2.782,2.14),5,.695)
		lantern(V(i*2.375,4.057,2.234),.968)
		lantern(V(i*.872,4.048,2.129),.814,false)
		beam(V(i*2.44,4.53,2.13),V(i*2.936,4.797,2.442),.115,"red")
	rail(V(-.843,2.78,2.14),V(.843,2.78,2.14),5,.704)
	for yy in [2.61,4.543,4.73]:
		box(V(0,yy,2.138),V(5.977,.16,.174),"red")
		box(V(0,yy+.052,2.235),V(5.993,.026,.029),"flat","b77533")
	# Projecting lower tiled brow in front of a dark horizontal shop sign.
	# Tuck the upper lap beneath the deck. Keep the existing drip line.
	push(V(0,2.518,2.254))
	var brow=_tile_pitch(6.49,1.206,.178,3.042,.184,0,30,4,30./9.,.325,"tiley",WHITE)
	for i in range(30):
		var a=brow[0][i]
		var b=brow[0][i+1]
		var q=a.lerp(b,.5)-Y*.031
		quad(a-Y*.089,b-Y*.089,b,a,"flat","353e39")
		beam(a-Y*.091-Z*.084-X*.01,b-Y*.091-Z*.084+X*.01,.074,"red","d39463",.121)
		cone(q-Z*.078,q+Z*.037,.047,.055,"flat","475757",8)
		cone(q+Z*.033,q+Z*.049,.032,.022,"flat","65726b",7)
		cyl(q-Y*.075,.021,.035,"flat","ae7b44",6,.028)
		var path=[]
		for l in 5:path.append(brow[l][i].lerp(brow[l][i+1],.5)-Y*.005)
		_fired_roll(path,[.041,.039,.038,.037,.036],"617878",4,1.367,.501,i*.617)
	for j in [0,30]:
		var edge=[]
		for l in range(4,-1,-1):edge.append(brow[l][j]+Y*.015)
		edge.append(edge[-1]+V(.029*signf(j-15.),.045,.063))
		edge.append(edge[-1]+V(.013*signf(j-15.),.076,.025))
		_fired_roll(edge,[.062,.061,.063,.065,.065,.047,.008],"566867",8,PI,.984,j*.332)
	pop()
	plaque(V(0,2.259,2.891),1.837,.491,"house")
	for j in 3:
		box(V(-1.604+j*.091,4.95,-.41),V(.122,2.33,.345),"brick")
	box(V(-1.507,6.164,-.412),V(.462,.131,.434),"granite")
	L.smoke.append([world(V(-1.507,6.256,-.412)),1.,2.6])
	roof(V(0,4.847,0),6.73,5.44,1.462,"tiley",.491,.558,"red")
	pop()
	# Hanging linen streamer, tapering three-lantern string.
	var q=V(-.545,0,-1.315)
	cone(q,q+Y*3.739,.053,.049,"cedar",WHITE,7)
	beam(q+V(-.62,3.435,0),q+V(.904,3.435,0),.065,"cedar")
	beam(q+Y*2.912,q+V(-.384,3.431,0),.049,"cedar")
	cone(q+V(-.51,1.464,0),q+V(-.51,3.45,0),.012,.012,"flat","74351e",4)
	for j in 3:lantern(q+V(-.513,3.012-.597*j,0),.835,j==0,.111)
	drape(q+V(.403,3.408,.016),.692,1.609,"flag")
	post(q,.587)
	L.disc(q.x,q.z,.097)
	L.mark("tea_banner",q.x,q.z,1.271,3.57)
	L.marks.tea_banner.pin=q+V(.403,2.92,.016)
	table(V(.748,0,-1.198),1.09,.734,.641)
	stool(V(1.48,0,-1.103),.422)
	tea_set(V(.81,.648,-1.027))
	L.solid(.744,-1.193,1.104,.675)
	# Sitting warps onto the stool and back. Walking remains outside its legs.
	L.solid(1.48,-1.103,.404,.339)
	L.disc(-.121,-1.332,.206)
	L.disc(5.103,-1.316,.236)
	L.disc(5.418,-1.131,.156)
	L.mark("tea_cup",1.37,-.94,1.08,1.039)
	basket(V(-.121,.024,-1.332),.458,4,.531)
	jar(V(5.103,.026,-1.316),.67,0)
	jar(V(5.418,.026,-1.131),.442,2)
	# Hero shopkeeper's red cotton parasol-sized shade on the right.
func grocer():
	var p=V(-6.494,0,-4.32)
	push(p)
	box(Y*1.377,V(4.448,2.277,3.3),"lime")
	front(V(0,1.393,1.674),3.64,1.906,"flat","241d18")
	for j in [-1,1]:
		post_beam(V(j*2.064,.012,1.749),2.441,"cedar")
		push(V(j*2.214,0,0),j*PI*.5)
		lattice(V(0,1.373,.059),1.841,1.17)
		pop()
	for j in 3:
		var y0=.712+j*.459
		box(V(0,y0,1.823),V(3.315,.076,.318),"cedar")
		for k in range(7):
			jar(V((k-3)*.435,y0+.038,1.871),rnd(.218,.407),2 if j>0 else 0)
	roof(Y*2.525,5.225,4.55,1.19,"tileb",.217,.861,"cedar")
	for j in [-1,1]:
		lantern(V(j*1.749,1.856,2.365),.79,true,.18)
	cloth(V(.013,2.351,1.817),3.36,1.064,"linen",.251,.372,true)
	beam(V(-1.796,1.94,2.96),V(1.762,1.94,2.96),.096,"red")
	plaque(V(.0,2.043,3.01),1.679,.496,"goods")
	for j in 10:
		var k=(j-4.5)*.311
		box(V(k,.431,2.678),V(.304,.801,.617),"cedar",shade(WHITE,rnd(.73,1.)))
	box(V(0,.844,2.671),V(3.254,.097,.687),"cedar")
	for j in 6:
		basket(V((j-2.5)*.492,.891,2.71),.441,j%5,.31)
	jar(V(1.78,0,2.971),.606,0)
	goods(V(-1.898,0,2.744),.954)
	pop()
	L.solid(p.x,p.z,4.583,3.387)
	L.solid(p.x,p.z+2.348,3.616,1.433)
	L.disc(p.x+1.781,p.z+2.969,.231)
	L.solid(p.x,-1.943,3.679,1.496)
	L.npc("grocer",-6.831,-.572,.236,1.6)
func well(p):
	push(p)
	cyl(Y*.517,.462,.016,"flat","183934",24)
	# A copper sleeve and coils around the windlass; the stone ring is in the masonry scene.
	for j in range(9):
		var pt=V(-.158+.0337*j,1.174,0)
		cone(pt,pt+X*.029,.116,.115,"flat","c1a06e" if j%3 else "aa8958",11)
	for k in range(5):
		var a=-1.196+k*.091
		var pt=V(.719*sin(a),.366,.719*cos(a))
		blob(pt,V(.069,.084,.075),"grass","afbe73",7,3,.21)
	for j in [-1,1]:
		box(V(.613*j,1.162,0),V(.11,1.816,.146),"cedar")
		beam(V(.617*j,1.464,0),V(.926*j,1.907,0),.079,"cedar")
	beam(V(-.87,1.179,0),V(.893,1.179,0),.092,"cedar")
	cone(V(-.19,1.174,0),V(.14,1.174,0),.107,.107,"flat","af8d54",10)
	cone(V(0,.53,0),V(0,1.167,0),.017,.017,"flat","c3a164",5)
	beam(V(.748,1.188,0),V(.748,.972,.106),.061,"cedar")
	cyl(V(.397,.767,.336),.143,.27,"cedar",WHITE,9,.167)
	cyl(V(.397,.894,.336),.174,.027,"flat",STEEL,9)
	roof(V(0,1.931,0),1.88,1.36,.466,"tiley",.138,.938,"cedar",false)
	pop()
	L.disc(p.x,p.z,.792)
	L.mark("stone_well",p.x,p.z,1.684,2.18)
	L.dynamic["well"]=p+Y*.553

func monastery():
	var p=V(-5.827,Land.HIGH,-19.374)
	push(p)
	var w=5.44
	var y0=2.96
	box(Y*1.724,V(w,2.41,3.4),"lime")
	box(Y*3.137,V(3.81,1.46,2.83),"red")
	door(V(0,.512,1.733),1.677,2.044,true)
	for j in [-1,1]:
		post_beam(V(2.585*j,.464,1.965),2.38,"red",.213)
		post_beam(V(1.084*j,.486,2.047),2.37,"red",.201)
		lattice(V(1.812*j,1.553,1.717),1.317,1.267)
		box(V(j*2.01,.72,1.74),V(1.43,.156,.19),"red")
		lantern(V(j*2.586,2.215,2.413),1.064,true,.261)
		lantern(V(j*1.35,2.269,2.223),.771,false)
		front(V(j*1.916,1.864,1.955),.71,.962,"orange",WHITE,1.42,1.)
		for k in 2:
			beam(V(j*2.553,2.21+k*.21,1.88),V(j*3.03,2.562+k*.26,2.315),.122,"red")
		box(V(2.8*j,1.77,0),V(.163,2.464,3.599),"red")
		for j0 in [-1,1]:
			box(V(j*2.591,2.676,j0*1.921),V(.825,.212,.462),"red")
			box(V(j*2.591,2.796,j0*1.932),V(.952,.113,.669),"cedar")
	for i in 3:
		var t=2.459+(2-i)*.286
		for j in [-1,1]:
			box(V(1.25*j,.136*(i+1),t),V(.206,.282*(i+1),.314),"granite")
	for i in range(-6,7):
		box(V(i*.438,2.709,2.117),V(.145,.461,.521),"red")
		box(V(i*.438,2.63,2.35),V(.172,.076,.146),"flat",BRASS)
	box(V(0,2.727,2.192),V(6.098,.213,.211),"red")
	roof(Y*2.936,6.961,5.258,1.347,"tileg",.542,.578,"red")
	for i in range(4):lattice(V((i-1.5)*.947,3.866,1.399),.861,.779)
	roof(Y*4.216,5.441,4.396,1.29,"tileg",.575,.435,"red")
	plaque(V(0,2.474,2.529),2.071,.65,"temple")
	pop()
	L.solid(p.x,p.z,6.209,4.85)
	L.solid(p.x,-16.624,2.651,.753)
	L.npc("temple_cat",-3.111,-16.424,.231,1.31)
	L.npc("taoist",-5.481,-15.807,.247,1.713)
	stone_lamp(V(-7.502,Land.HIGH,-16.338),1.25)
	L.disc(-7.502,-16.338,.251)
	crooked(V(-1.721,Land.HIGH,-19.11),1.131)
	jar(V(-2.437,Land.HIGH,-18.831),.585,2)
	var incense=V(-7.951,Land.HIGH,-15.977)
	cyl(incense+Y*.531,.229,.214,"flat","916738",10,.316)
	cyl(incense+Y*.231,.141,.461,"flat","695738",9)
	for i in range(-2,3):
		cone(incense+Y*.641+X*i*.071,incense+Y*.974+X*i*.098,.008,.006,"flat",REDDYE,4)
	L.smoke.append([incense+Y*.968,.359,1.774])
	L.disc(incense.x,incense.z,.218)

func gateway():
	var p=V(5.03,Land.HIGH,-17.48)
	push(p)
	for j in [-1,1]:
		var q=V(j*1.801,0,0)
		box(q+Y*.223,V(.848,.446,.895),"brick")
		box(q+Y*.516,V(.761,.179,.79),"granite")
		box(q+Y*1.392,V(.615,1.619,.639),"brick")
		box(q+Y*2.197,V(.796,.139,.839),"granite")
		post_beam(q+Y*2.147,1.53,"red",.297)
		cyl(q+Y*.477+Z*.474,.388,.943,"granite",WHITE,8,.255)
		cyl(q+Y*1.949+Z*.474,.144,2.927,"red",WHITE,12)
		beam(q+V(0,2.132,.485),q+V(-j*.843,3.035,.475),.15,"red")
		beam(q+V(0,2.224,.477),q+V(j*.627,3.027,.477),.122,"red")
		lantern(q+V(j*.16,2.331,.884),1.031,true,.209)
		var side=V(j*2.081,0,0)
		box(q+side+Y*.927,V(3.678,1.85,.45),"lime")
		for y0 in [.313,1.668,1.823]:
			box(q+side+Y*y0,V(3.806,.144,.568),"red")
		box(q+side+X*j*1.275+Y*.916,V(.185,1.893,.636),"red")
		roof(q+side+Y*1.912,4.132,1.311,.512,"tiley",.284,.906,"red",false)
		L.solid(5.03+j*3.769,-17.483,4.543,.711)
		L.solid(5.03+j*1.8,-17.251,.953,1.51)
		stone_lamp(q+Z*1.421,1.196)
		L.disc(5.03+j*1.8,-16.054,.248)
	for h in [2.838,3.233,3.573]:
		box(Y*h,V(5.016,.22,1.085),"red")
		box(Y*(h-.085)+Z*.557,V(4.978,.032,.064),"flat",BRASS)
	for j in range(-6,7):
		box(V(j*.362,3.35,.507),V(.105,.889,.168),"red")
		box(V(j*.362,3.365,.591),V(.149,.12,.081),"flat","d49b43")
	plaque(V(0,2.655,1.027),2.109,.673,"gate")
	roof(Y*3.643,6.418,3.037,1.071,"tileg",.497,.773,"red")
	box(Y*4.404,V(3.646,1.316,1.535),"red")
	front(Y*4.641+Z*.796,3.666,.713,"window",WHITE,3.,1.)
	for j in [-1,1]:
		for k in [.729,1.72]:
			box(V(k*j,4.617,.841),V(.147,.987,.181),"red")
	roof(Y*5.05,5.056,3.146,1.047,"tileg",.459,.661,"red")
	pop()
	L.mark("archway",3.34,-15.847,1.245,1.474)
	L.marks.archway.pin=p+V(-.89,2.68,1.027)
	L.mark("pass",5.03,-18.913,1.726,1.557)
func bridge():
	var a=Land.BRIDGE_L
	var b=Land.BRIDGE_R
	var count=25
	var step=(b-a)/count
	for i in count:
		var x0=a+step*(i+.5)
		var t=(x0-a)/(b-a)
		var y0=.73*sin(t*PI)+.04
		var q=V(x0,y0,0)
		for j in [-1,1]:
			var pos=q+Z*j*1.07
			if i%4==2:
				beam(pos+Y*.17,pos+Y*.549,.079,"granite","d9e1ce")
			if i%4==0 or i==count-1:
				box(pos+Y*.386,V(.154,.751,.175),"granite","f2f6e5")
				box(pos+Y*.136,V(.215,.212,.222),"granite","d4ddc7")
				box(pos+Y*.733,V(.221,.081,.226),"granite","e2e2d6")
				cyl(pos+Y*.814,.111,.106,"granite","c1c8b1",10,.071)
				# Pear-shaped lotus finial with a fan of carved sepals.
				lathe(pos+Y*.851,[[0.,.061],[.081,.093],[.136,.046],[.164,.006]],"granite","f3f4de",9)
				for l in 6:
					var v=V(sin(TAU*l/6.),0,cos(TAU*l/6.))
					cone(pos+Y*.861+v*.053,pos+Y*.951+v*.106,.038,.006,"granite","cad4b6",6)
				for ratio in [.246,.691]:box(pos+ratio*Y,V(.177,.038,.19),"granite","d9ddcc")
			if i<count-1:
				var q2=V(x0+step,.73*sin((t+1./count)*PI)+.04,j*1.071)
				beam(pos+Y*.556,q2+Y*.556,.113,"granite")
				beam(pos+Y*.206,q2+Y*.206,.072,"granite")
				if i%4 in [0,3]:
					var u=pos if i%4==0 else q2
					var v=q2 if i%4==0 else pos
					beam(u+Y*.327,v+Y*.512,.056,"granite","d0dac5")
	# Relief of two curling waves around a worn pearl on the central voussoir.
	var seal=V((a+b)*.5,.335,1.306)
	cone(seal-Z*.027,seal+Z*.034,.148,.136,"granite","d5dec9",14)
	cone(seal+Z*.032,seal+Z*.042,.109,.112,"granite","808877",12)
	blob(seal+Z*.035,V(.048,.05,.035),"granite","e4e1c6",8,4)
	for j in [-1.,1.]:
		for i in 7:
			var t=.405*i
			var u=.405*(i+1.)
			var v=seal+Z*.054+V(sin(t),cos(t)*.821,0)*.096*j
			var w0=seal+Z*.054+V(sin(u),cos(u)*.821,0)*.096*j
			cone(v,w0,.013,.012,"granite","b9b9aa",6,false)
	for j in [-1,1]:
		lantern_pole(V(a-.39,0,1.311*j),1.897,.303)
		lantern_pole(V(b+.354,0,1.315*j),1.97,-.302)
		L.disc(a-.39,1.311*j,.122)
		L.disc(b+.354,1.315*j,.124)
	L.flocks.append(V(7.537,.139,.398))
	L.flocks.append(V(8.681,.558,-.414))
func waterwheel():
	# Allow the outermost paddle to clear both courses of river masonry.
	var p=V(10.46,-.293,-5.619)
	for i in [-1,1]:
		for j in [-1,1]:
			var a=p+V(i*.839,-1.93,j*.789)
			beam(a,p+Z*.789*j,.182,"cedar","e8d4bc")
			cyl(a+Y*.57,.172,1.067,"brick","bfc8ad",10,.152)
			cyl(a+Y*1.076,.184,.097,"granite","c2c4ab",10)
			cyl(a+Y*1.141,.159,.068,"granite","989e85",10,.142)
		beam(p+V(-1.394,-.131,i*.789),p+V(2.384,-.131,i*.789),.211,"cedar","e4cea9")
		# Bearing block and the oxidised bronze sleeve stay on the trestle.
		var bearing=p+Z*i*.809
		box(bearing-Y*.057,V(.613,.357,.216),"cedar","dbc0a1")
		cone(bearing-Z*i*.089,bearing+Z*i*.143,.264,.236,"flat","615445",16)
		cone(bearing+Z*i*.142,bearing+Z*i*.181,.234,.208,"flat","9a7853",16)
		for j in [-1,1]:
			var peg=bearing+V(j*.247,-.083,.115*i)
			cone(peg,peg+Z*i*.028,.032,.022,"flat","b39467",8)
	beam(p+V(1.444,.475,.782),p+V(1.444,-1.92,.782),.182,"cedar")
	L.mark("waterwheel",12.944,-5.138,1.843,1.02)
	L.marks.waterwheel.pin=p+V(1.15,.86,.45)
	var rotor=preload("res://code/brush.gd").new(library)
	for side in [-1,1]:
		var depth=.516*side
		_wheel_hoop(rotor,depth,1.767,.071,.067,"f0d4aa")
		_wheel_hoop(rotor,depth,1.51,.058,.059,"e1c99f")
		var out=side*Z
		rotor.cone(out*.591,out*.678,.337,.312,"flat","594e3e",16)
		rotor.cone(out*.673,out*.702,.316,.288,"flat","937656",16)
		rotor.cone(out*.655,out*1.098,.18,.171,"cedar","daab7d",16)
		rotor.cone(out*1.061,out*1.137,.186,.179,"flat","59504b",16)
		rotor.cone(out*1.137,out*1.162,.159,.144,"cedar","f2d194",16)
		rotor.cone(out*1.161,out*1.176,.069,.049,"flat","968061",8)
		for k in 6:
			var peg=out*.697+V(sin(k*TAU/6.),cos(k*TAU/6.),0)*.253
			rotor.cone(peg,peg+out*.041,.026,.02,"flat","b7955b",7)
	for i in 16:
		var a=TAU*i/16
		var d=V(sin(a),cos(a),0)
		var across=V(cos(a),-sin(a),0)
		for j in [-1,1]:
			var o=Z*(.507*j)
			if i%2==0:
				rotor.beam(o+d*.219,o+d*1.779,.159,"cedar","efd1a8",.136)
				rotor.beam(o+d*.235,o+d*.539,.197,"cedar","c6ad83",.169)
				rotor.prism(o+d*.452,across*.108,d*.028,Z*.088,"flat","675340")
			for radius in [1.51,1.767]:
				var peg=o+d*radius+Z*j*.071
				rotor.cone(peg,peg+Z*j*.024,.051,.043,"flat","544435",9)
				rotor.cone(peg+Z*j*.021,peg+Z*j*.045,.032,.023,"flat","bd9964",8)
		# Split paddle boards with a dark water-worn nose, slightly raked
		# in the direction of rotation. Keep the old splash radius.
		var normal=across*.994+d*.109
		var along=d*.994-across*.109
		var hub=d*1.69
		for sign0 in [-1,1]:
			var dye=shade("e9d4b0",.923+.076*sin(i*2.17+sign0*.541))
			rotor.prism(hub+along*sign0*.116,normal*.037,along*.113,Z*.566,"cedar",dye)
		rotor.prism(hub+along*.212,normal*.044,along*.028,Z*.575,"cedar","a59e83")
		rotor.prism(hub-along*.2-normal*.061,normal*.045,along*.042,Z*.487,"cedar","c29e74")
	rotor.cone(-Z*.718,Z*.718,.304,.304,"cedar","c7ac8a",18)
	var wheel=rotor.finish(L.root,"Waterwheel")
	wheel.position=p
	L.dynamic.wheel=wheel
	L.splashes.append(p)

# Each curved wooden hoop has a rounded rectangular section with a
# continuous grain. A shallow change of stain marks the steamed staves.
func _wheel_hoop(rotor,depth,radius,half,thick,tone):
	var f=rotor.batch("cedar")
	var cuts=64
	var n=12
	var prev=PackedVector3Array()
	var norms=PackedVector3Array()
	for i in range(cuts+1):
		var a=TAU*i/cuts
		var ray=V(sin(a),cos(a),0)
		var rim=ray*radius+Z*depth
		var row=PackedVector3Array()
		var directions=PackedVector3Array()
		var v1=radius*TAU*i/(cuts*1.58)
		var ink=shade(tone,.934+.058*sin(floorf((i-1)/4.)*2.11+radius+depth))
		for j in range(n+1):
			var t=TAU*j/n
			# Rounded shoulders between the two flatter faces of the rail.
			var x=signf(cos(t))*pow(absf(cos(t)),.5)
			var z=signf(sin(t))*pow(absf(sin(t)),.5)
			row.append(rim+ray*x*half+Z*z*thick)
			directions.append((ray*x*x*x+Z*z*z*z).normalized())
			if j>0 and i>0:
				var u1=float(j)*.31/n
				var tex=Vector2(u1-.31/n,u1)+Vector2.ONE*depth
				var along=Vector2(v1-radius*TAU/(cuts*1.58),v1)
				f.face(prev[j-1],prev[j],row[j],row[j-1],
					norms[j-1],norms[j],directions[j],directions[j-1],
					(row[j]-row[j-1]).normalized(),tex,along,ink)
		prev=row
		norms=directions

