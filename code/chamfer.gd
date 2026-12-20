extends RefCounted
## Shared templates for joinery generated in the town's own moving frames.
## An inset cuboid and a radial normal determine each position, so an
## extremely long beam still has the same fillet radius on all twelve edges.
## The edge rings are welded in position, split at UV seams for normal maps.

const DIR=[Vector3.RIGHT,Vector3.UP,Vector3.BACK]
var signs=PackedVector3Array()
var radial=PackedVector3Array()
var normals=PackedVector3Array()
var coordinates=PackedVector2Array()
var turn_axis=PackedInt32Array()
var tex_tangent=PackedVector3Array()
var indices=PackedInt32Array()

func _init(detailed:bool):
	var seams={}
	var steps=4 if detailed else 2
	for k in 3:
		var u=DIR[(k+1)%3]
		var v=DIR[(k+2)%3]
		if k==1:
			u=Vector3.RIGHT
			v=Vector3.FORWARD
		elif k==0:
			u=Vector3.FORWARD
			v=Vector3.UP
		for side in [-1,1]:
			var base=signs.size()
			var n=DIR[k]*side
			var right=u*side
			var up=v
			for j in steps:
				var t=-1 if j<steps/2 else 1
				for i in steps:
					var s=-1 if i<steps/2 else 1
					var tag=n+right*s+up*t
					var offset=n
					if detailed:
						if j==0 or j==3:offset+=up*t
						if i==0 or i==3:offset+=right*s
					else:seams[[tag,k]]=signs.size()
					signs.append(tag)
					radial.append(offset.normalized())
					normals.append(offset.normalized() if detailed else (n+tag*.118).normalized())
					tex_tangent.append(right)
					turn_axis.append(k)
					coordinates.append(Vector2(i,steps-1-j) if detailed else Vector2(i,1-j)*3.)
					if i==0 or j==0:continue
					var ix=base+i+j*steps
					_quad(ix-steps-1,ix-steps,ix,ix-1)
	if detailed:return
	# Faces already have clockwise winding. Orient the corner triangles by their normal.
	for x in [-1,1]:
		for y in [-1,1]:
			for z in [-1,1]:
				var p=Vector3(x,y,z)
				var a=seams[[p,0]]
				var b=seams[[p,1]]
				var c=seams[[p,2]]
				if x*y*z==1:indices.append_array(PackedInt32Array([a,c,b]))
				else:indices.append_array(PackedInt32Array([a,b,c]))
				for k in 3:
					if p[k]<0.:continue
					var end=p-2.*DIR[k]
					var i=(k+1)%3
					var j=(k+2)%3
					var l=seams[[p,i]]
					var m=seams[[p,j]]
					var f=seams[[end,j]]
					var g=seams[[end,i]]
					if p[i]*p[j]>0.:_quad(m,l,g,f)
					else:_quad(l,m,f,g)

func _quad(a:int,b:int,c:int,d:int):
	indices.append_array(PackedInt32Array([a,c,b,a,d,c]))

func put(buf,p:Vector3,frame:Basis,extent:Vector3,r:float,sc:float,offset:Vector2,colour:Color):
	var base=buf.verts.size()
	var count=radial.size()
	var inner=extent-Vector3.ONE*r
	var size=extent*2./sc
	var shift=r/sc
	var spans=[Vector2(size.z,size.y),Vector2(size.x,size.z),Vector2(size.x,size.y)]
	for j in count:
		var n:Vector3=frame*normals[j]
		var t:Vector3=frame*tex_tangent[j]
		var local=signs[j]*inner+radial[j]*r
		var uv=coordinates[j]
		var span:Vector2=spans[turn_axis[j]]
		uv.x=uv.x*shift if uv.x<2. else span.x-(3.-uv.x)*shift
		uv.y=uv.y*shift if uv.y<2. else span.y-(3.-uv.y)*shift
		buf.verts.append(p+frame*local)
		buf.normals.append(n)
		buf.tint.append(colour)
		buf.uv.append(uv+offset)
		buf.tan.append(t.x)
		buf.tan.append(t.y)
		buf.tan.append(t.z)
		buf.tan.append(1.)
	for i in indices:buf.index.append(i+base)

