extends RefCounted
# Static geometry is assembled in material batches. The very same mesh casts shadows
# in both the real camera and the mirrored view below the river.
const Materials=preload("res://code/materials.gd")
const Chamfer=preload("res://code/chamfer.gd")
static var ebonized=Chamfer.new(false)
static var dressed=Chamfer.new(true)
const STRUTS={"red":.168,"cedar":.157,"lime":.178,"granite":.231,"slate":.183,"stair":.217,"brick":.186,"floor":.139}
const WHITE=Color.WHITE
static func V(x,y,z):return Vector3(x,y,z)
const X=Vector3.RIGHT
const Y=Vector3.UP
const Z=Vector3.BACK
const O=Vector3.ZERO
const TAU_F=6.28318530718

class Bucket:
	var verts=PackedVector3Array()
	var normals=PackedVector3Array()
	var uv=PackedVector2Array()
	var tint=PackedColorArray()
	var tan=PackedFloat32Array()
	var index=PackedInt32Array()
	func face(a,b,c,d,na,nb,nc,nd,t,u,v,ink):
		var i=verts.size()
		verts.append(a)
		verts.append(b)
		verts.append(c)
		if c!=d:verts.append(d)
		normals.append(na)
		normals.append(nb)
		normals.append(nc)
		if c!=d:normals.append(nd)
		uv.append(Vector2(u.x,v.y))
		uv.append(Vector2(u.y,v.y))
		uv.append(Vector2(u.y,v.x))
		if c!=d:uv.append(Vector2(u.x,v.x))
		for j in (3 if c==d else 4):
			tint.append(ink)
			tan.append(t.x)
			tan.append(t.y)
			tan.append(t.z)
			tan.append(1.0)
		index.append(i)
		index.append(i+2)
		index.append(i+1)
		if c!=d:
			index.append(i)
			index.append(i+3)
			index.append(i+2)
	func surface(mesh,mat):
		var a=[]
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX]=verts
		a[Mesh.ARRAY_NORMAL]=normals
		a[Mesh.ARRAY_TEX_UV]=uv
		a[Mesh.ARRAY_COLOR]=tint
		a[Mesh.ARRAY_TANGENT]=tan
		a[Mesh.ARRAY_INDEX]=index
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
		mesh.surface_set_material(mesh.get_surface_count()-1,mat)

var bins={}
var library
var rng=RandomNumberGenerator.new()
var ink_cache={}
var origin=O
var turn=0.
var spin=Basis.IDENTITY
var using_frame=false
var stack=[]
func _init(mats,seed_value=1703):
	library=mats
	rng.seed=seed_value
func rnd(a,b):return rng.randf_range(a,b)
func choice(a):return a[rng.randi()%a.size()]
func chance(p):return rng.randf()<p
func color(c):
	if c is Color:return c
	if not ink_cache.has(c):ink_cache[c]=Color(c)
	return ink_cache[c]
func shade(c,v):
	var t=color(c)
	return Color(minf(t.r*v,1.),minf(t.g*v,1.),minf(t.b*v,1.),1.)
func push(p,a=0.):
	stack.append([origin,turn])
	origin=origin+spin*p
	turn+=a
	spin=Basis(Y,turn)
	using_frame=true
func pop():
	var state=stack.pop_back()
	origin=state[0]
	turn=state[1]
	spin=Basis(Y,turn)
	using_frame=stack.size()>0
func world(p):
	return origin+spin*p
func batch(mat):
	if not bins.has(mat):bins[mat]=Bucket.new()
	return bins[mat]
func finish(parent,title="Scene",shadow=true,layer=1):
	var obj=MeshInstance3D.new()
	obj.name=title
	var mesh=ArrayMesh.new()
	for id in bins:
		bins[id].surface(mesh,library.get_mat(id))
	obj.mesh=mesh
	obj.layers=layer
	if not shadow:obj.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	obj.extra_cull_margin=.51
	parent.add_child(obj)
	bins.clear()
	return obj

# vertices ordered bottom left, bottom right, top right, top left when seen from outside
func quad(a,b,c,d,mat="flat",ink=WHITE,u0=0.,u1=1.,v0=0.,v1=1.,normal=O):
	if using_frame:
		a=world(a)
		b=world(b)
		c=world(c)
		d=world(d)
		normal=spin*normal
	var tang=(b-a).normalized()
	var nn=normal
	if nn==O:nn=tang.cross(d-a).normalized()
	if nn==O:nn=Y
	batch(mat).face(a,b,c,d,nn,nn,nn,nn,tang,Vector2(u0,u1),Vector2(v0,v1),color(ink))

func plane(center,w,h,mat,ink=WHITE,u=1.,v=1.,dx=0.,dy=0.):
	var a=X*w*.5
	var b=Z*h*.5
	quad(center-a+b,center+a+b,center+a-b,center-a-b,mat,ink,dx,dx+u,dy,dy+v)
func tile(center,w,h,mat,ink=WHITE):
	var sc=Materials.SCALE.get(mat,1.)
	var a=world(center)
	plane(center,w,h,mat,ink,w/sc,h/sc,(a.x-w*.5)/sc,(a.z-h*.5)/sc)
func front(center,w,h,mat,ink=WHITE,u=1.,v=1.):
	var a=X*w*.5
	var b=Y*h*.5
	quad(center-a-b,center+a-b,center+a+b,center-a+b,mat,ink,0.,u,0.,v)
func side(center,w,h,mat,ink=WHITE):
	var a=-Z*w*.5
	var b=Y*h*.5
	quad(center-a-b,center+a-b,center+a+b,center-a+b,mat,ink)
func box(p,s,mat="flat",ink=WHITE,turn_y=0.,bottom=true):
	var rot=Basis(Y,turn_y)
	prism(p,rot.x*s.x*.5,rot.y*s.y*.5,rot.z*s.z*.5,mat,ink,bottom)
func prism(p,a,b,c,mat,ink=WHITE,bottom=true):
	var sc=Materials.SCALE.get(mat,1.)
	var l=a.length()*2./sc
	var h=b.length()*2./sc
	var w=c.length()*2./sc
	var offset=fmod((p.x*1.926+p.y*2.47+p.z*.73),1.)
	var yo=fmod((p.y*.371+p.z*.62),1.)
	# At the reduced 3D resolution most fillets occupy less than a pixel.
	# Keep the beam silhouette, UVs and placement, without its edge rings.
	if not library.lite and STRUTS.has(mat):
		var shortest=minf(l,minf(h,w))*sc
		if shortest>=.045:
			var stone=mat in ["granite","slate","stair","brick"]
			var radius=minf(.063 if stone else .038,shortest*STRUTS[mat])
			var detail=shortest>=(.109 if stone else .183)
			var form=dressed if detail else ebonized
			var frame=Basis(a.normalized(),b.normalized(),c.normalized())
			if using_frame:frame=spin*frame
			var o=world(p) if using_frame else p
			form.put(batch(mat),o,frame,V(l,h,w)*sc*.5,radius,sc,Vector2(offset,yo),color(ink))
			return
	if mat=="window":
		l=1.
		h=1.
		w=1.
		offset=0.
		yo=0.
	var t=p+c
	quad(t-a-b,t+a-b,t+a+b,t-a+b,mat,ink,offset,offset+l,yo,yo+h)
	t=p-c
	quad(t+a-b,t-a-b,t-a+b,t+a+b,mat,ink,offset,offset+l,yo,yo+h)
	t=p+a
	quad(t+c-b,t-c-b,t-c+b,t+c+b,mat,ink,offset,offset+w,yo,yo+h)
	t=p-a
	quad(t-c-b,t+c-b,t+c+b,t-c+b,mat,ink,offset,offset+w,yo,yo+h)
	t=p+b
	quad(t-a+c,t+a+c,t+a-c,t-a-c,mat,ink,offset,offset+l,yo,yo+w)
	if bottom:
		t=p-b
		quad(t-a-c,t+a-c,t+a+c,t-a+c,mat,ink,offset,offset+l,yo,yo+w)
func beam(a,b,w,mat="cedar",ink=WHITE,thick=-1.):
	var n=(b-a).normalized()
	if n==O:return
	var t=Z if abs(n.z)<.94 else -Y
	var u=n.cross(t).normalized()
	var v=u.cross(n).normalized()
	prism((a+b)*.5,u*w*.5,(b-a)*.5,v*(w if thick<0 else thick)*.5,mat,ink)
func cyl(p,r,h,mat,ink=WHITE,n=10,top=-1.):
	cone(p-Y*h*.5,p+Y*h*.5,r,r if top<0 else top,mat,ink,n)
func cone(a,b,r1,r2,mat,ink=WHITE,n=8,cap=true,smooth=true):
	if using_frame:
		a=world(a)
		b=world(b)
	var dir=(b-a).normalized()
	if dir==O:return
	var q=Z if abs(dir.z)<.97 else X
	var l=dir.cross(q).normalized()
	var m=l.cross(dir).normalized()
	var sc=Materials.SCALE.get(mat,1.)
	var h=(b-a).length()/sc
	var w=TAU*max(r1,r2)/sc
	var dy=dir*((r1-r2)/(b-a).length())
	var cc=color(ink)
	var f=batch(mat)
	var lip=0.
	if library.lite:
		n=mini(n,6 if maxf(r1,r2)<.09 else 10)
	elif cap and smooth and minf(r1,r2)>.062 and h*sc>.052 and mat in ["red","cedar","brick","stair","granite"]:
		lip=minf(minf(r1,r2)*.171,minf(.033,h*sc*.206))
		n=maxi(n,12)
	var cur=m
	for i in n:
		var angle=TAU*(i+1)/n
		var nex=m*cos(angle)+l*sin(angle)
		var aa=a+cur*r1+dir*lip
		var bb=a+nex*r1+dir*lip
		var c=b+nex*r2-dir*lip
		var d=b+cur*r2-dir*lip
		var n1=(cur+dy).normalized()
		var n2=(nex+dy).normalized()
		if not smooth:
			n1=((cur+nex)*.5+dy).normalized()
			n2=n1
		var seg=(nex-cur).normalized()
		f.face(aa,bb,c,d,n1,n2,n2,n1,seg,Vector2(w*i/n,w*(i+1)/n),Vector2(0,h),cc)
		if lip>0.:
			var t0=Vector2(w*i/n,w*(i+1)/n)
			var a0=a+cur*(r1-lip)
			var a1=a+nex*(r1-lip)
			var b0=b+cur*(r2-lip)
			var b1=b+nex*(r2-lip)
			var fa=(cur*.188-dir).normalized()
			var fb=(nex*.188-dir).normalized()
			var fc=(nex*.188+dir).normalized()
			var fd=(cur*.188+dir).normalized()
			f.face(a0,a1,bb,aa,fa,fb,n2,n1,seg,t0,Vector2(h,h+lip/sc),cc)
			f.face(d,c,b1,b0,n1,n2,fc,fd,seg,t0,Vector2(-lip/sc,0.),cc)
			aa=a0
			bb=a1
			c=b1
			d=b0
		if cap:
			var uu=Vector2(0,max(r1,r2)/sc)
			if r2>.002:f.face(d,c,b,b,dir,dir,dir,dir,seg,uu,uu,cc)
			if r1>.002:f.face(bb,aa,a,a,-dir,-dir,-dir,-dir,-seg,uu,uu,cc)
		cur=nex
func lathe(p,rings,mat,ink=WHITE,n=10):
	for i in rings.size()-1:
		var a=rings[i]
		var b=rings[i+1]
		cone(p+Y*a[0],p+Y*b[0],a[1],b[1],mat,ink,n,i==0 or i==rings.size()-2)
func blob(p,s,mat="flat",ink=WHITE,n=8,steps=5,noise=0.):
	# Hand-faceted rocks and round pottery. Shared ring positions avoid light leaks.
	var last=[]
	for j in steps+1:
		var a=PI*(float(j)/steps-.5)
		var ring=[]
		for i in n:
			var b=TAU*i/n
			var k=1.+(rnd(-noise,noise) if j>0 and j<steps else 0.)
			var local=V(sin(b)*cos(a)*k,sin(a)*(1.+(k-1.)*.37),cos(b)*cos(a)*k)
			ring.append(p+s*local)
		if j>0:
			for i in n:
				var i2=(i+1)%n
				var norm=((last[i]+last[i2]+ring[i]+ring[i2])*.25-p).normalized()
				if noise>0.:norm=((last[i2]-last[i]).cross(ring[i]-last[i])).normalized() if j>1 else norm
				quad(last[i],last[i2],ring[i2],ring[i],mat,ink,float(i)/n,float(i+1)/n,1.-float(j)/steps,1.-float(j-1)/steps,norm)
		last=ring
func leaf(p,w,h,id,ink=WHITE,roll=0.,yaw=0.,tilt=-.29):
	# A shallow, irregular ellipsoid with loose painted edges. The sides of
	# the mesh catch light at a grazing angle, never a single flat normal.
	var willow=id.begins_with("willow")
	var cane=id.begins_with("bamboo")
	var blade=id.begins_with("reed") or id.begins_with("grass")
	var cluster=not (willow or cane or blade)
	if cluster:
		roll+=yaw*.185
		yaw=0.
		tilt=-.593412
	var basis0=spin*Basis(Y,yaw)*Basis(X,tilt)*Basis(Z,roll)
	var wp=world(p)
	if cluster:
		# The tilt-shift lens never changes heading. Keep adjacent canopies
		# in parallel depth bands, but light their full, convex normals.
		basis0=Basis(X,tilt)*Basis(Z,roll)
		var dd=wp.dot(basis0.z)
		wp+=basis0.z*(snappedf(dd,.137)-dd+sin(p.z*13.4+p.x*3.9)*.019)
	var f=batch("@"+id)
	var col=color(ink)
	if blade:col.a=clampf(h,.04,1.)
	var cols=5 if cluster else (3 if willow else 2)
	var rows=4 if cluster else (6 if willow or blade else 2)
	if library.lite:
		cols=3 if cluster else 2
		rows=3 if cluster or willow or blade else 2
	var last=PackedVector3Array()
	var ns=PackedVector3Array()
	var phase=p.x*2.873+p.y*.351+p.z*.712
	for j in rows+1:
		var v=float(j)/rows
		var y=(v-.5)*2.
		var verts=PackedVector3Array()
		var current=PackedVector3Array()
		for i in cols+1:
			var u=float(i)/cols
			var x=(u-.5)*2.
			var dome=maxf(0.,1.-x*x*.882-y*y*.821)
			var irregular=sin(phase+x*4.32+1.734*y)*.043
			var depth=(.073*dome+.235*irregular)/maxf(1.,w) if cluster else (.015*dome+.37*irregular)
			var local=V(x*w*.5,(y*.5+irregular*(.71 if cluster else .137))*h,depth*w)
			if willow:local.z+=.119*(1.-v)*sin(v*7.+phase)
			var normal=basis0*V(.898*x,.92*y,.689+.892*dome).normalized()
			if not cluster:normal=(Z*.617+Y*.933+X*(x*.28)).normalized()
			verts.append(wp+basis0*local)
			current.append(normal)
			if i>0 and j>0:
				var t=(verts[i]-verts[i-1]).normalized()
				f.face(last[i-1],last[i],verts[i],verts[i-1],ns[i-1],ns[i],current[i],current[i-1],t,Vector2(i-1,i)/cols,Vector2(1.-v,1.-v+1./rows),col)
		last=verts
		ns=current

func drape(top,w,length0,mat,tone=WHITE,repeat=1.):
	# A pinned upper seam, pleated at rest. Extra rows let the lower hem lag.
	var f=batch(mat)
	var h0=world(top)
	var last=PackedVector3Array()
	const U=4
	const H=10
	var n=spin*Z
	for j in H+1:
		var t=j/float(H)
		var row=PackedVector3Array()
		for i in U+1:
			var u=i/float(U)
			var pleat=sin(1.542*i+1.116*t+h0.x)*t
			var p=V((u-.5)*w+.037*t*t,-length0*t+pleat*.019,.041*pleat+.044*t*t)
			row.append(h0+spin*p)
			if i>0 and j>0:
				var normal=spin*V(.281*cos(1.542*i+h0.x)*t,.029,1.).normalized()
				f.face(row[i-1],row[i],last[i],last[i-1],normal,normal,n,n,spin*X,Vector2(u-.25,u)*repeat,Vector2(t-.1,t),color(tone))
		last=row
func strip(points,widths,mat,ink=WHITE):
	var d=0.
	for j in points.size()-1:
		var a=points[j]
		var b=points[j+1]
		var w1=widths[j]
		var w2=widths[j+1]
		quad(b-w2,b+w2,a+w1,a-w1,mat,ink,0.,1.,float(j)/(points.size()-1),float(j+1)/(points.size()-1))


func suspend(lot,hold,pin,center,index):
	# Retain the rigid object around the nail. The flame and halo use the
	# transformed centre of the same pendulum at each simulation step.
	var hinge=Node3D.new()
	hinge.name="LanternPivot"
	var a=world(pin)
	var b=world(center)
	hinge.position=a
	lot.root.add_child(hinge)
	var obj=finish(hinge,"LanternBody",true)
	obj.position=-a
	bins=hold
	lot.lantern_fx.append({"pivot":hinge,"origin":b,"index":index,"arm":b.distance_to(a),"angle":Vector2.ZERO,"rate":Vector2.ZERO})


func stem_mask(index0,p,height):
	var f=batch("culm")
	var root=world(p)
	for i in range(index0,f.verts.size()):
		var tone=f.tint[i]
		tone.a=clampf((f.verts[i].y-root.y)/maxf(.24,height),0.,1.)
		f.tint[i]=tone
