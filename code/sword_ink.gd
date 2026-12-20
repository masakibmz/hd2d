extends "res://code/combat_fx.gd"
## Fine, ballistic accents for the player. Geometry goes to the existing
## ink and spark batches so a leaf or an ink drop never creates a node.
const COLD=Color("ebfaff")
const GILT=Color("ffcc68")
const COAL=Color("100f15")
const BAMBOO=[Color("174c32"),Color("34853e"),Color("72aa39"),Color("0d352d")]
var flower_origin=Vector3.ZERO
var flower_time=1.
var flower_sign=1.

func _warm_sword(at):
	ward(at,.8,2.8,.71)
	gather(at+Y*.62,at+Y*1.13+X*.57,3.,1.,at)
	for j in 3:
		flourish(at,Vector2.RIGHT,j,.21,1.)
		wake_ink(at,Vector2.RIGHT,j)
	for j in 4:sword_accent(at,Vector2.RIGHT,j)
	blossom(at+Y*.72,Vector2.RIGHT)

# Three broken, pressure-tapered strokes. The sea-green spine sits
# behind the body, the fine gold thread turns across the lip. The
# centre stays empty so the grip and the three glints remain legible.
func ward(foot:Vector3,strength:float,remaining:float,flash:float):
	var fade=smoothstep(0.,.27,remaining)
	var ink=_c(Color("164951"),fade*(.46+.22*flash))
	var jade=_c(SEA.lerp(COLD,flash),fade*(.52+.21*strength+.23*flash))
	var gold=_c(GILT,fade*(.53+.34*flash))
	var center=foot+UP*.724+VIEW*.112
	var radius=.816+.027*sin(clock*4.9)+flash*.082
	var phase=-clock*.69+.26
	for i in 3:
		var a=phase+i*TAU/3.
		var prev=X.rotated(VIEW,a)
		var width=Vector3.ZERO
		var tip=center+prev*radius
		var curl=i==1
		for j in 14:
			var u=(j+1.)/14.
			var axis=X.rotated(VIEW,a+u*(1.41+.41*strength))
			var next=axis*(radius+.031*sin(PI*u))
			var w=axis*(.039+.018*flash)*sin(PI*u)*(.52+u)
			var to=center+next
			_quad(0,tip-width,tip+width,to+w,to-w,ink)
			_quad(1,tip-width*.23,tip+width*.42,to+w*.42,to-w*.23,jade)
			if j>4:
				var d=.071 if curl else -.058
				_line(1,tip+prev*d,to+axis*d,.011,gold)
			prev=axis
			width=w
			tip=to
		_diamond(1,tip,prev*.024,VIEW.cross(prev)*.063,gold)
		_halo(tip,.18,SEA,fade*(.34+.35*flash))

func wipe():
	super.wipe()
	flower_time=1.

func begin(dt):
	super.begin(dt)
	if flower_time<.33:
		flower_time+=dt
		if flower_time<.33:_flower()

func _leaf_blade(p:Vector3,theta:float,roll:float,r:float,paint:int,alpha:float):
	var axis=X.rotated(VIEW,theta)
	var side=VIEW.cross(axis)
	var length=axis*r*(.85+.15*cos(roll))
	var width=side*r*(.057+.149*absf(sin(roll)))
	var arch=side*r*.34*sin(roll+.65)
	var a=p-length
	var b=p+length
	var tone=BAMBOO[paint%4]
	var upper=_c(tone.darkened(.29),alpha)
	var lower=_c(tone.lightened(.074),alpha)
	var vein=_c(Color("c7d877"),alpha*.72)
	var prev=a
	var edge=Vector3.ZERO
	# Curved ribs, a short stem, and a twisting fold. A turning leaf
	# narrows to its vein instead of flipping a flat triangle.
	for j in 5:
		var f=(j+1.)*.2
		var mid=a.lerp(b,f)+arch*(4.*f*(1.-f))
		var w=width*sin(f*PI)*(1.23-.69*f)
		_quad(0,prev,prev+edge,mid+w,mid,upper)
		_quad(0,prev,mid,mid-w*.86,prev-edge*.86,lower)
		_quad(0,prev-edge*.029,prev+edge*.068,mid+w*.068,mid-w*.029,vein)
		prev=mid
		edge=w
	_tri(0,a,a+width*.21,a-length*.28-arch*.47,_c(COAL,alpha))

func _ink_bead(p:Vector3,axis:Vector3,r:float,a:float):
	var h=axis*r
	var v=VIEW.cross(h)*.7
	var tone=_c(COAL,a)
	_quad(0,p-h*1.39,p-h*.42+v*.72,p+h*.37+v,p+h*.83+v*.44,tone)
	_quad(0,p-h*1.39,p+h*.83+v*.44,p+h,p+h*.71-v*.72,tone)
	_quad(0,p-h*1.39,p+h*.71-v*.72,p+h*.14-v,p-h*.57-v*.53,tone)

func _fleck(p:Vector3,theta:float,s:float,hot:bool,a:float):
	var arm=X.rotated(VIEW,theta)
	var cross_arm=VIEW.cross(arm)
	var c=CINNABAR if hot else LEAF_GOLD
	_quad(1,p-arm*1.58*s,p+cross_arm*.32*s,p+arm*.63*s,p-cross_arm*.32*s,_c(c,a))
	_tri(1,p-arm*.71*s,p+arm*.54*s+cross_arm*.097*s,p+arm*.32*s-cross_arm*.14*s,_c(SILVER,a))
	_halo(p,s*2.3,c,.65*a,arm,.54)

func _glint(p:Vector3,r:float,tone:Color,alpha:float,turn:float):
	for j in 4:
		var axis=X.rotated(VIEW,j*PI*.5+turn)
		var cross_arm=VIEW.cross(axis)
		var w=cross_arm*(.031+.008*(j%2))*r
		var spike=axis*r*(1. if j%2 else .71)
		_tri(1,p-w,p+w,p+spike,_c(tone,alpha))
		_tri(1,p-.41*w,p+.41*w,p+spike*1.23,_c(Color.WHITE,alpha))
	_diamond(1,p,X*.078*r,UP*.078*r,_c(COLD,alpha))
	_halo(p,.31*r,tone,.53*alpha)
	_halo(p,.72*r,tone,.43*alpha,X.rotated(VIEW,turn),.041)

func gather(hand:Vector3,tip:Vector3,level:float,flash:float,base:Vector3):
	var hilt=hand.lerp(tip,.17)+VIEW*.067
	var p=tip+VIEW*.067
	var line=p-hilt
	var wing=VIEW.cross(line).normalized()
	var pull=clampf(level/3.,0.,1.)
	var second=smoothstep(1.72,2.03,level)
	var third=level>=2.9999
	var tint=COLD.lerp(GILT,second*.78)
	_line(1,hilt,p,.014+.018*pull,_c(COLD,.63))
	if second>0.:
		_tri(0,hilt-wing*.065,hilt+wing*.062,p,_c(COAL,.52*second))
		_tri(1,hilt-wing*.041,hilt-wing*.023,p+wing*.008,_c(tint,.94*second))
		_halo(hilt.lerp(p,.56),line.length()*.73,tint,.38*second,line.normalized(),.108)
		_draw_in(base,hilt,p,second)
	for i in 3:
		var u=fposmod(clock*(1.1+.6*pull)+i/3.,1.)
		var q=hilt.lerp(p,u)+wing*sin(PI*u)*(.046 if i%2 else -.046)
		_diamond(1,q,wing*.014,line*.086,_c(tint,sin(PI*u)))
	if level>=1.:
		for i in 7:
			var u=fposmod((level-1.)*.97+i*.353+.033*sin(clock*3.+i),1.)
			var a=clock*(2.3+.12*i)+i*2.4+u*1.5
			var radius=(1.42-.78*u)*(.97-.15*second)
			var q=_seg(base,a,radius,.055+sin(u*PI)*(.23+.17*second))
			_leaf_blade(q,a+.64,clock*8.+i,.134+.029*(i%3),i,.88*sin(PI*u))
			_tri(0,q,q+UP*.028,_seg(base,a-.56,radius+.15,.079),_c(COAL,sin(PI*u)*.43))
	if flash>.001:
		var size=.47 if level<2. else .56 if not third else .88
		var tone=COLD if third or level<2. else GILT
		_glint(p,size*pow(flash,.77),tone,minf(1.,flash*2.),.12 if not third else -.143)
		if third:_collapse(p,flash)
	elif third:
		_glint(p,.17+.023*sin(clock*9.),COLD,.86,-.143)

func _draw_in(base:Vector3,hilt:Vector3,tip:Vector3,alpha:float):
	# Each changing segment curls up from the paving and drains toward a
	# point on the current drawing's steel, even when the caster is moving.
	for j in 5:
		var a=.93+j*2.4+clock*1.07
		var head=fposmod(clock*1.47+.44*j,1.)
		var end=hilt.lerp(tip,.32+.59*fposmod(.68*j+.14,1.))
		var start=_seg(base,a,1.08+.095*j,.04)
		var elbow=_seg(base,a+1.08,.76+.12*j,.125)
		var lift=_seg(base,a+1.67,.49,.27+.091*j)
		var prev=start
		var edge=Vector3.ZERO
		for k in 18:
			var f=(k+1.)/18.
			var r=1.-f
			var pt=r*r*r*start+3.*r*r*f*elbow+3.*r*f*f*lift+f*f*f*end
			var energy=(1.-smoothstep(.0,.35,absf(f-head)))*alpha
			var w=VIEW.cross(pt-prev).normalized()*sin(f*PI)*(.005+.016*energy)
			_quad(0,prev-edge,prev+edge,pt+w,pt-w,_c(COAL,alpha*.37+energy*.47))
			_quad(1,prev+edge*.52,prev+edge*1.08,pt+w*1.08,pt+w*.52,_c(GILT if j%2 else COLD,.32*alpha+.61*energy))
			if absf(f-head)<.026:_diamond(1,pt,w*.77,(pt-prev)*.38,_c(GILT,alpha))
			prev=pt
			edge=w

func _collapse(p:Vector3,energy:float):
	var r=.54*pow(energy,1.42)
	for j in 3:
		var a=TAU*j/3.+.54-energy*.63
		var prev=p+X.rotated(VIEW,a)*r
		for k in 12:
			var t=(k+1.)/12.
			var axis=X.rotated(VIEW,a+t*1.68)
			var q=p+axis*r*(1.-t*.16)
			var w=axis*(.032+.019*sin(j*1.31))*sin(t*PI)*energy
			_tri(0,prev-w,prev+w,q+(q-prev)*1.29,_c(COAL,.46*energy))
			_line(1,prev-w*.58,q-w*.58,.006,_c(COLD,.59*energy))
			prev=q
		_diamond(1,p+X.rotated(VIEW,a+.96)*r*1.08,X*.022*energy,UP*.013*energy,_c(COLD,energy))

func _across(axis:Vector2):
	return Vector3(-axis.y,0.,axis.x)*(-1. if axis.x<0. else 1.)

func flourish(foot:Vector3,axis:Vector2,k:int,t:float,alpha:float):
	var v=Vector3(axis.x,0.,axis.y)
	var wing=_across(axis)
	var spread=smoothstep(.0,.129,t)
	if k==0:
		for j in 7:
			var u=fposmod(t*1.53+.382*j,1.)
			var a=j*2.41+t*(4.57+j*.3)
			var q=foot+v*(.79-1.67*u)*spread+Y*(.19+1.37*u+.18*sin(a))+wing*(.82*cos(a))
			_leaf_blade(q,.39+j*.91+t*(5.2+j*.57),a*1.37,.146+.023*(j%4),j,alpha*minf(1.,sin(PI*u)*2.))
	elif k==1:
		for j in 21:
			var u=fposmod(t*2.46+j*.618,1.)
			var a=t*3.19+j*3.74
			var q=foot+v*(.22-1.47*u+.24*sin(a))*spread+Y*(.12+1.57*u+.19*sin(2.41*a))+wing*(u*.69-.38+.51*cos(a))
			var fade=alpha*minf(1.,1.7*sin(u*PI))
			if j%4==1:_fleck(q,.45-.56*sin(a),.052+.02*(j%3),j%8==5,fade)
			else:
				var toward=X.rotated(VIEW,.68*sin(a))
				_ink_bead(q,toward,.018+.012*(j%5),fade)
				if j%3==0:_ink_bead(q-toward*.144,toward,.022,fade)
	else:
		for j in 12:
			var u=fposmod(j*.491+t*1.86,1.)
			var a=2.4*j-5.27*t
			var q=foot-v*(u*2.52-.21)*spread+wing*.51*sin(a)+Y*(.088+.38*sin(PI*u)*absf(cos(a)))
			var fade=alpha*minf(1.,2.33*sin(u*PI))*(.24+.76*spread)
			if j%3==0:
				q.y+=.11+.73*sin(PI*u)
				_leaf_blade(q,a,a*1.3,.136+.035*(j%4),j,fade)
			else:_fleck(q,a*.26,.057+.012*(j%4),j%2==0,fade)

func wake_ink(foot:Vector3,axis:Vector2,k:int):
	var v=Vector3(axis.x,0.,axis.y)
	var wing=_across(axis)
	var r=_rnd(-.44,.44)
	match k:
		0:
			_leaf("bamboo",foot+wing*r+Y*.23,v*1.27+Y*1.49+wing*r*1.77,3.88,.0)
		1:
			burst(foot+Y*.83+wing*r,"ink",3,-axis,.77)
			burst(foot+Y*.38,"ember",1,-axis,.54)
		2:
			burst(foot+wing*r,"dust",2,-axis,.88)
			burst(foot+wing*r+Y*.109,"ember",3,-axis,.73)
			_leaf("bamboo",foot+Y*.07+wing*r,v*1.17+Y*2.28-wing*r*1.86,6.3,0.)
			var scuff=_particle("scuff",foot+wing*r*.53,Vector3.ZERO,Vector2(.92,.076),COAL,.57,0.)
			scuff.angle=axis.angle()
			scuff.rest=true
			_release(scuff)

func _paint(k:Fleck):
	if k.kind!="scuff":
		super._paint(k)
		return
	var axis=Vector3(cos(k.angle),0.,sin(k.angle))
	var wing=axis.cross(Y)
	var a=.52*(1.-smoothstep(.14,1.,k.t/k.life))
	for j in 4:
		var p=k.p+wing*(.061*j-.121)+Y*.01
		var v=axis*(.58+.23*sin(k.phase+j))
		var width=wing*(.023 if j else .053)
		_tri(0,p-v,p+width,p+v,_c(COAL,a))
		_tri(0,p-v*.74,p-width*.72,p+v*.84,_c(COAL,.75*a))

func sword_accent(foot:Vector3,axis:Vector2,k:int):
	var v=Vector3(axis.x,0.,axis.y)
	var wing=_across(axis)
	match k:
		1:
			burst(foot+v*1.42+Y*1.18,"ink",7,axis,.83)
		2:
			var toe=foot+v*1.46
			burst(toe,"dust",6,axis,.72)
			for sign0 in [-1.,1.]:
				_leaf("bamboo",toe+wing*sign0*.13+Y*.108,v*1.39+Y*1.85+wing*sign0,5.*sign0,0.)
			star(foot+v*2.08+Y*.58+VIEW*.23,.52,.142,COLD)
		3:
			for j in 3:
				var q=foot+v*(.46+.54*j)+Y*(1.31-.17*j)+wing*(j-1.)*.52
				burst(q,"ember",4,axis,.91)

func blossom(p:Vector3,axis:Vector2):
	flower_origin=p+VIEW*.37
	flower_sign=-1. if axis.x<0. else 1.
	flower_time=0.
	_flower()
	burst(p,"ember",8,axis,.81)

func _flower():
	var t=flower_time/.33
	var weight=1.-smoothstep(.21,.98,t)
	var r=.67+.47*(1.-pow(1.-t,3.))
	var p=flower_origin
	for j in 7:
		var a=j*2.39+.24+sin(j*.78)*.137
		var limb=X.rotated(VIEW,a*flower_sign)
		var side=VIEW.cross(limb)
		var size=(.32+.37*fposmod(.61*j+.37,1.))*r
		var q=p+limb*(.09+t*.19)
		var tip=q+limb*size+side*.09
		var belly=q+limb*size*.57
		var w=side*(.105+.057*sin(2.7*j+.49))*weight
		var crown=tip+limb*.046
		var ink=_c(COAL,.92*weight)
		_quad(0,q,belly+w,tip+w*.47,crown,ink)
		_quad(0,q,crown,tip-w*.51,belly-w*.65,ink)
		_tri(0,q+side*.037,belly+w*1.52,tip+limb*.14,_c(COAL,.46*weight))
		_tri(0,belly-w*.28,tip-w*.54,tip+limb*.11-w*.47,_c(COAL,.71*weight))
		_tri(1,q,belly+side*.017,tip+limb*.23,_c(GILT,.85*weight))
		_ink_bead(tip+limb*.13-side*.044,limb,.044,weight)
		_fleck(tip+side*.14,a,.05,j%2==0,weight)
	_glint(p,.51*weight,GILT,weight,.38)
