extends "res://code/combat_fx.gd"
## Pigments are in sRGB for the two existing ImmediateMesh batches. The
## airborne flecks and pieces of shale use the same 248-entry ballistic pool.
const PALE=[Color("d9f0e9"),Color("ffe1a1"),Color("fff1e2"),Color("dcecf5")]
const SILK=[Color("8dcec1"),Color("cf9650"),Color("be4232"),Color("8fbaca")]
const DARK=[Color("213e40"),Color("563925"),Color("6b201e"),Color("324359")]
const COAL=Color("1d2525")
var style=0
var flowers=[]
var faults=[]
var warning=false
var warning_at=Vector3.ZERO
var warning_tip=Vector3.ZERO

func _warm_sword(at):
	ward(at,.8,2.8,.71)
	gather(at+Y*.62,at+Y*1.13+X*.57,3.,1.,at)
	for j in 3:wake_ink(at,Vector2.RIGHT,j)
	for j in 4:sword_accent(at,Vector2.RIGHT,j)
	blossom(at+Y*.72,Vector2.RIGHT)

func wipe():
	super.wipe()
	flowers.clear()
	faults.clear()
	warning=false

func begin(dt):
	var actor=get_parent()
	warning=actor.duel and actor.foe_move=="tell"
	if warning:
		warning_at=actor._eye(actor.enemy_pos,.98)
		warning_tip=actor.enemy.steel_point(true)
	super.begin(dt)
	for i in range(flowers.size()-1,-1,-1):
		var f=flowers[i]
		f.t+=dt
		if f.t>=f.life:flowers.remove_at(i)
		else:_flower(f)
	for i in range(faults.size()-1,-1,-1):
		var mark=faults[i]
		mark.t+=dt
		if mark.t>=mark.life:faults.remove_at(i)
		else:_fault(mark)

func _clear(p:Vector3)->float:
	if not warning:return 1.
	var body=p-warning_at
	var tip=p-warning_tip
	var d=minf(Vector2(body.x,body.dot(UP)*.73).length(),Vector2(tip.x,tip.dot(UP)).length())
	return .19+.81*smoothstep(.16,.88,d)

func _shine(p:Vector3,direction:Vector3,size:float,strength:float,tone:Color):
	if size<.013 or strength<.013:return
	var axis=(direction-VIEW*direction.dot(VIEW)).normalized()
	if axis.is_zero_approx():axis=UP
	var cross_arm=VIEW.cross(axis)
	var a=_clear(p)*strength
	_diamond(1,p,axis*size,cross_arm*(size*.079),_c(tone,.93*a))
	_diamond(1,p,axis*(size*.019+.004),cross_arm*size*.47,_c(PALE[style],a))
	_diamond(1,p,axis*(size*.43),cross_arm*size*.043,_c(Color("fff9e6"),a))
	_halo(p,size*.47,tone,.216*a,axis,.24)

func needle(p:Vector3,axis:Vector3,phase:float,gain:float,palette:int,seed:int):
	var fade=sin(PI*phase)*gain*_clear(p)
	if fade<.039:return
	var line=(axis-VIEW*axis.dot(VIEW)).normalized()
	if line.is_zero_approx():line=UP
	var s=.014+.027*(.5+.5*sin(seed*5.4))+.022*phase
	var v=VIEW.cross(line)
	var tone=PALE[palette] if seed%3 else SILK[palette]
	_diamond(1,p,line*s,v*(.006+.005*phase),_c(tone,fade))
	if seed%5==0:
		_diamond(1,p,line*.006,v*s*.82,_c(PALE[palette],fade*.84))
	elif seed%3==1:
		_tri(0,p-line*s*1.21,p-line*s-v*.017,p+line*s*.23,_c(DARK[palette],.56*fade))

func _shards(p:Vector3,dir:Vector3,count:int,force:float):
	for i in count:
		var arm=X.rotated(VIEW,2.39*i+_rnd(-.217,.217))
		var v=(arm*_rnd(1.41,4.38)+dir*_rnd(.29,2.39)+Y*_rnd(.23,1.63))*force
		var point=p+v*_rnd(.009,.072)
		var length=_rnd(.027,.081)*force
		var k=_particle("shard",point,v,Vector2(length,_rnd(.006,.016)),Color.WHITE,_rnd(.195,.468)*sqrt(force),1.97)
		_release(k)

func _paint(k:Fleck):
	if k.kind!="shard":
		super._paint(k)
		return
	var u=k.t/k.life
	var a=_clear(k.p)*(1.-smoothstep(.23,1.,u))
	var dir=(k.v-VIEW*k.v.dot(VIEW)).normalized()
	var v=VIEW.cross(dir)*k.size.y
	var h=dir*k.size.x*(1.38-u)
	var tone=PALE[style] if k.phase>4.29 else SILK[style]
	_quad(1,k.p-h*1.26,k.p+v,k.p+h*.61,k.p-v,_c(tone,a))
	_tri(1,k.p-h*.52,k.p+v*.66,k.p+h*.87,_c(PALE[style],a*.88))
	if k.phase<1.61:_diamond(1,k.p,dir*.009,v*2.27,_c(PALE[style],a))

# The shield remains an independent three-part sea-green status mark.
func ward(foot:Vector3,strength:float,remaining:float,flash:float):
	var fade=smoothstep(0.,.27,remaining)
	var center=foot+UP*.724+VIEW*.113
	var radius=.822+.022*sin(clock*4.91)+flash*.068
	for i in 3:
		var a=-clock*.69+.26+i*TAU/3.
		var tip=center+X.rotated(VIEW,a)*radius
		var width=Vector3.ZERO
		for j in 15:
			var u=(j+1.)/15.
			var axis=X.rotated(VIEW,a+u*(1.41+.41*strength))
			var to=center+axis*(radius+.031*sin(PI*u))
			var w=axis*(.031+.014*flash)*sin(PI*u)*(.39+u)
			var f=fade*_clear(to)
			_quad(0,tip-width,tip+width,to+w,to-w,_c(Color("184440"),f*.51))
			_quad(1,tip-width*.18,tip+width*.41,to+w*.41,to-w*.18,_c(PALE[0],f*(.36+.24*strength+.18*flash)))
			if j>6:
				var d=.062 if i==1 else -.048
				_line(1,tip+(tip-center).normalized()*d,to+axis*d,.009,_c(PALE[1],.62*f))
			width=w
			tip=to
		_shine(tip,tip-center,.091+.05*flash,.71*fade,PALE[0])

# Broken arcs stay outside the body. They never connect the wrists to a sword.
const LIGHT=[Color("45fced"),Color("ffd872"),Color("ff606f")]
func orbit(actor,hand:Vector3,tip:Vector3):
	var t=actor.elapsed
	var pulse=t-(actor.NOTES[1] if t>=actor.NOTES[1] else actor.NOTES[0])
	if actor.charge_limit==1:pulse=t-actor.EDGES[0]
	if pulse>=0. and pulse<.19:
		var f=pulse/.19
		_shine(hand.lerp(tip,.17+.83*smoothstep(0.,1.,f))+VIEW*.035,tip-hand,.17,sin(PI*f),LIGHT[style])
	var fade=smoothstep(.147,1.164,t)*(.41+.13*actor.charge)
	if fade<=.001:return
	var lite=sky and sky.lite
	var unit=actor.hero.pixel_size
	var center=actor.swords.anchor+UP*(30.*unit)
	var tick=actor.swords.age
	var steps=7 if lite else 13
	for i in (4 if lite else 7):
		var a=tick*.49+2.12*(i%3)+floorf(i/3.)*2.59
		var span=(.73+.77*absf(sin(i*7.51)))*(1.+.1*actor.charge_flash)
		var prev=Vector3.ZERO
		for j in steps+1:
			var u=float(j)/steps
			var angle=a+span*u
			var radius=57.+7.*sin(a*1.5+i)+3.*cos(angle*2.14+tick*1.6)
			var p=center+X*(unit*(radius+3.)*cos(angle))-UP*(unit*(radius*.73*sin(angle)+4.*sin(angle+1.6*i)))
			p+=VIEW*(.24+.22*sin(angle))
			if j:
				var amount=sin(PI*(j-.5)/steps)
				_line(1,prev,p,unit*.51*amount,_c(LIGHT[style],.52*fade*amount))
				if j==steps-2:needle(p,p-prev,.45,fade*.81,style,i)
			prev=p

func socket(site:Vector3,line:Vector3,k:float,i:int,lit:float,flash:float,t:float,opacity:float):
	var tip=site+line*k*.5
	var cross_arm=VIEW.cross(line)
	for j in (1 if sky and sky.lite else 2):
		var u=fposmod(t*(.53+.22*lit)+.71*j+.234*i,1.)
		var bend=(.061+.115*u)*(-1. if j%2 else 1.)
		var q=site+line*(.41-.83*u)*k+cross_arm*bend*sin(t*3.+i*1.68+.79*j+u*3.)
		needle(q,line,u,(.4+.48*lit)*opacity,style,i+j)
	var flare=.025+.042*lit+.11*flash
	_shine(tip,line,flare,opacity*(.33+.35*lit+.21*flash),LIGHT[style])
	if flash>.021:pressure(tip,line,1.-flash,.63,true)

func pressure(p:Vector3,axis:Vector3,q:float,strength:float,inward=false):
	var dir=(axis-VIEW*axis.dot(VIEW)).normalized()
	var side=VIEW.cross(dir)
	var part=1.-q if inward else q
	var amount=(.071+(.394 if inward else .55)*(1.-pow(1.-part,2.)))*strength
	var front=p+dir*((.029 if inward else .37)*q)
	var fade=(1.-smoothstep(.15,1.,q))*_clear(p)
	var n=7 if sky and sky.lite else 12
	for i in 3:
		var a0=i*TAU/3.+.48*q+.134*sin(i*4.123)
		var prev=Vector3.ZERO
		var edge=Vector3.ZERO
		for j in n+1:
			var u=float(j)/n
			var ang=a0+(1.64+.17*i)*u
			var r=side*cos(ang)+(dir*.411+VIEW*.34)*sin(ang)
			var pt=front+r*amount*(.87+.16*u+.048*sin(ang*3.))
			var w=r*strength*sin(PI*u)*(.015+.016*fade)
			if j>0:
				_quad(0,prev-edge,prev+edge,pt+w,pt-w,_c(DARK[style],fade*.59))
				_quad(1,prev+edge*.27,prev+edge*1.19,pt+w*1.19,pt+w*.27,_c(PALE[style],fade*.9))
				if j>4 and not inward:
					_line(1,front.lerp(prev,1.19),front.lerp(pt,1.19),.009,_c(SILK[style],fade*.78))
				if j in [4,9]:needle(pt+r*.067,dir,.45,fade*.81,style,j)
			edge=w
			prev=pt

func breach(p:Vector3,axis:Vector3,ordinal:int):
	_shards(p,-axis,8 if ordinal==0 else 6,.73)
	burst(p,"ink",5,-Vector2(axis.x,axis.z),.58)
	_shine(p,axis,.48,.92,PALE[style])

func aftercut(p:Vector3,axis:Vector3,ordinal:int,back:float,t:float):
	# Two short opposing phantom cuts, on separate sides of the same
	# swept sample. Only the real strand is registered with sword_waves.
	var dir=(axis-VIEW*axis.dot(VIEW)).normalized()
	if back>0.:dir=-dir
	var wing=VIEW.cross(dir)
	var weight=smoothstep(.043,.146,t)*(1.-smoothstep(.68,.88,back))
	# A single scissor closes at the first blade. The later ones cut
	# across it at different heights, never three identical printed Xs.
	var reach=[2.84,2.27,2.56][ordinal]
	var pulse=.47+.53*pow(sin(PI*clampf(t/.62,0.,1.)),2.)
	for j in 2:
		if ordinal>0 and j==ordinal%2:continue
		var side=1. if j==0 else -1.
		var last=Vector3.ZERO
		var w=Vector3.ZERO
		var n=9 if sky and sky.lite else 16
		for i in n+1:
			var s=float(i)/n
			var drift=.074*sin(4.3*s+ordinal+t*7.3)
			var height=side*(.269-.717*s+drift)+.148*sin(s*3.3+.8*ordinal)
			var at=p-dir*(.03+s*reach*(1.-j*.18))+wing*height
			var width=wing*(.044-.021*s)*sin(PI*s)
			if i:
				var a=weight*_clear(at)*(.24+.76*sin(PI*s))
				var torn=.6+.34*sin(i*1.67+t*23.+ordinal)
				_quad(0,last-w*2.31,last+w*1.56,at+width*1.56,at-width*2.31,_c(DARK[2],.59*a))
				_quad(1,last-w*.28,last+w*.47,at+width*.47,at-width*.28,_c(SILK[2],.81*a))
				if s>.125 and s<.6875:
					_line(1,last+w*.16,at+width*.16,.009,_c(PALE[2],a*pulse*(.46+.53*torn)))
				if torn>.45:_tri(1,last-w*1.71,last-w*2.13,at-width*1.43,_c(SILK[2],a*.74))
			last=at
			w=width

func undercurrent(p:Vector3,axis:Vector3,ordinal:int,t:float):
	# Broken echoes on the paving. Sample the actual tread so no streak
	# can bridge a step. These have no additive light or shadow caster.
	var wing=axis.cross(Y)
	for i in (2 if sky and sky.lite else 4):
		var v=sin(i*3.84+t*10.+ordinal)
		var point=p-axis*(.247+i*.414)+wing*.153*v
		point.y=_floor(point)+.017
		if absf(point.y-p.y)>.11:continue
		var s=(.38+.132*v)*(1.-.126*i)
		_puff(point,axis*s,wing*.169,_c(DARK[style],.18))
		_puff(point+Y*.003,axis*s*.83,wing*.088,_c(SILK[style],.119))

func reform(p:Vector3,axis:Vector3,q:float):
	var point=p+axis*lerpf(-.3,.671,q)
	_shine(point,axis,.25*sin(PI*q),.77,PALE[style])
	for j in 3:
		var side=VIEW.cross(axis)*(.26-.207*q)*(1. if j%2 else -1.)
		needle(point+side-axis*(.163*j),axis,q,.74,style,j)

func gather(hand:Vector3,tip:Vector3,level:float,flash:float,base:Vector3,fingers=null):
	var hilt=hand.lerp(fingers,.61) if fingers!=null else hand.lerp(tip,.17)
	hilt+=VIEW*.064
	var p=tip+VIEW*.044
	var line=p-hilt
	var wing=VIEW.cross(line).normalized()
	var pull=clampf(level/3.,0.,1.)
	var clear=_clear(tip)
	_line(1,hilt,p,.012+.011*pull,_c(PALE[style],.68*clear))
	for j in 3:
		var u=fposmod(clock*(1.1+.6*pull)+j/3.,1.)
		var q=hilt.lerp(p,u)+wing*sin(PI*u)*(.046 if j%2 else -.046)
		_diamond(1,q,wing*.011,line*.079,_c(SILK[style],sin(PI*u)*clear))
	if level<.41:return
	var rise=smoothstep(.42,1.07,level)
	var n=9 if sky and sky.lite else 16
	for j in 4:
		var a=1.19+j*2.4+clock*(.91 if style!=2 else 1.68)
		var head=fposmod(clock*(1.17+pull*.42)+.44*j,1.)
		var end=hilt.lerp(p,.11*fposmod(.68*j+.141,1.))
		var start=_seg(base,a,.99+.131*j,.049)
		var elbow=_seg(base,a+1.17,.76+.101*j,.133)
		var lift=_seg(base,a+1.93,.61,.28+.089*j)
		var prev=start
		var edge=Vector3.ZERO
		for i in n:
			var f=(i+1.)/n
			var pt=start.bezier_interpolate(elbow,lift,end,f)
			var energy=(1.-smoothstep(.0,.35,absf(f-head)))*rise
			var w=VIEW.cross(pt-prev).normalized()*sin(f*PI)*(.006+.017*energy)
			_quad(0,prev-edge,prev+edge,pt+w,pt-w,_c(DARK[style],rise*.37+energy*.31))
			_quad(1,prev+edge*.22,prev+edge,pt+w,pt+w*.22,_c(SILK[style] if j%2 else PALE[style],(.22*rise+.69*energy)*clear))
			if absf(f-head)<.032:needle(pt,pt-prev,head,rise,style,j)
			prev=pt
			edge=w
	var length=.042+.046*pull+flash*(.141+.084*pull)
	_shine(p,line,length*.48,.69*rise,PALE[style])
	_shine(hilt,line,length,.65*rise+.32*flash,PALE[style])
	if flash>.01:pressure(hilt,line,1.-flash,.39,true)

func wake_ink(foot:Vector3,axis:Vector2,k:int):
	if k==2 and style==1:
		quarry(foot,axis,.65)
		return
	var v=Vector3(axis.x,0.,axis.y)
	var wing=v.cross(Y)
	var at=foot-v*.31+wing*_rnd(-.69,.67)+Y*_rnd(.33,1.02)
	_shards(at,-v,3,.57)

func sword_accent(foot:Vector3,axis:Vector2,k:int):
	var v=Vector3(axis.x,0.,axis.y)
	var p=foot+v*[1.29,1.47,1.68,1.6,2.24][k]+Y*[1.17,.66,.44,.34,.683][k]
	_shards(p,v,5 if k!=3 else 11,.77)
	if k==3 and style==1:quarry(foot+v*1.29,axis,1.53)
	if k in [2,4]:
		burst(foot+v*1.36,"dust",3,axis,.54)
		_shine(p,v,.253,.78,PALE[style])

func quarry(foot:Vector3,axis:Vector2,scale0:float):
	var p=foot
	p.y=_floor(p)+.026
	burst(p,"ore",ceili(6.*scale0),axis,scale0)
	_shards(p+Y*.132,Vector3(axis.x,0.,axis.y),ceili(5.*scale0),.78*scale0)
	var wave={"p":p,"a":axis.angle(),"r":scale0,"life":.261+.087*scale0,"t":0.}
	faults.append(wave)
	if painting:_fault(wave)

func _fault(mark):
	var q=mark.t/mark.life
	var r=mark.r*(.1+1.16*(1.-pow(1.-q,2.91)))
	var opacity=1.-smoothstep(.16,1.,q)
	var extent=TAU if mark.r>.91 else PI*.83
	var prev=Vector3.ZERO
	var w=Vector3.ZERO
	for j in 33:
		var tilt=mark.a+extent*(j/32.-.5)
		var arm=Vector3(cos(tilt),0.,sin(tilt))
		var point=mark.p+arm*r*(1.+.067*sin(j*.96+mark.p.x))
		point.y=_floor(point)+.021
		var breadth=arm*(.068+.037*sin(j*.76))*mark.r
		if j and absf(prev.y-point.y)<.08 and j%7!=0:
			_quad(0,prev-w*1.4,prev+w,point+breadth,point-breadth*1.4,_c(DARK[1],.61*opacity))
			var dust_show=smoothstep(.71,1.21,mark.r)
			_quad(1,prev-w*.36,prev+w*.11,point+breadth*.11,point-breadth*.36,_c(SILK[1],(.43+.27*dust_show)*opacity))
			if j%5==3:_tri(1,prev-w*.35,prev+w*.07,point+arm*.087,_c(PALE[1],.86*opacity))
			if j%3==1:
				var size=.29*mark.r*(.72+.49*q)
				var dust=_c(Color("b29a7e"),.57*opacity)
				_puff(point+Y*size*.43,X*size*1.23,UP*size*.79,dust)
				_puff(point-arm*size*.48+Y*size*.45,X*size,UP*size*.46,_c(Color("e7bf84"),.32*opacity))
				_tri(0,point-breadth,point+breadth,point+arm*size*1.43,_c(DARK[1],.78*opacity))
		w=breadth
		prev=point

func contact(p:Vector3,axis:Vector2,power:float):
	var line=Vector3(axis.x,0.,axis.y)
	_shards(p+VIEW*.13,line,roundi(11.*power),power)
	burst(p,"ink",4,axis,.643*power)
	if style==1 and power>1.1:quarry(p,axis,.87)
	var f={"p":p+VIEW*.26,"dir":line,"size":power,"life":.156,"t":0.}
	flowers.append(f)
	if painting:_flower(f)

func blossom(p:Vector3,axis:Vector2):
	var line=Vector3(axis.x,0.,axis.y)
	var f={"p":p+VIEW*.32,"dir":line,"size":1.39,"life":.279,"t":0.}
	flowers.append(f)
	if painting:_flower(f)
	_shards(p+VIEW*.11,line,12,1.19)
	if style==1:quarry(p,axis,1.41)

func _flower(f):
	var q=f.t/f.life
	var p=f.p
	var a=(1.-smoothstep(.11,.98,q))*_clear(p)
	var r=f.size*(.56+.46*(1.-pow(1.-q,3.)))
	var along=(f.dir-VIEW*f.dir.dot(VIEW)).normalized()
	var accent=PALE[style]
	var size=1.27 if f.life>.2 else .77
	# Irregular feathered spokes and, on the swift sword, two crossing nicks.
	for j in 9:
		var dir=along.rotated(VIEW,j*2.399+.27+.146*sin(j*1.91))
		var v=VIEW.cross(dir)
		var length=(.38+.21*sin(j*3.92))*size
		if j==0:length*=1.66
		var start=p+dir*q*r*.42
		var end=start+dir*length*r+v*.034
		var w=v*(.021+.012*cos(j*2.4))*r*(1.-q*.71)
		_tri(0,start-w*1.82,start+w*2.36,end+w*1.51,_c(DARK[style],.87*a))
		_tri(1,start-w,start+w,end,_c(SILK[style],a))
		_tri(1,start-w*.17,start+w*.23,end+dir*.075,_c(accent,a))
		needle(end+dir*.077,dir,.54,a,style,j)
	if style==2:
		for turn in [-.286,.353]:
			var dir=along.rotated(VIEW,turn)
			var cross_arm=VIEW.cross(dir)
			_diamond(0,p,dir*1.51*r,cross_arm*.046*r,_c(DARK[2],.84*a))
			_diamond(1,p,dir*1.33*r,cross_arm*.021*r,_c(SILK[2],.91*a))
			_diamond(1,p,dir*.983*r,cross_arm*.009*r,_c(accent,a))
	_shine(p,along.rotated(VIEW,.336),r*.408,a,accent)
