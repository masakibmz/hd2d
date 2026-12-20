extends "res://code/brush.gd"
## Continuous trunk, branch and root sweeps. Transport the first ring along
## the curve so bark grooves keep their direction through a change of axis.
func woodway(points,widths,tone,sides=12,steps=4,fluting=.068):
	var spine=PackedVector3Array()
	var radii=PackedFloat32Array()
	for j in points.size()-1:
		var a=points[j]
		var b=points[j+1]
		var before=points[j-1] if j>0 else a+a-b
		var after=points[j+2] if points.size()>j+2 else b+b-a
		for i in steps:
			var u=float(i)/steps
			spine.append(world(a.cubic_interpolate(b,before,after,u)))
			radii.append(lerpf(widths[j],widths[j+1],u))
	spine.append(world(points.back()))
	radii.append(widths.back())
	var barrel=batch("bark")
	var end=spine.size()-1
	var offset=spine[0].dot(V(.448,.164,.086))
	var phase=offset*3.59
	var v=offset
	var around=maxf(.181,TAU*radii[0]/1.68)
	var axis=Z if absf((spine[1]-spine[0]).normalized().z)<.854 else X
	var prev=PackedVector3Array()
	var norms=PackedVector3Array()
	var base=color(tone)
	for k in spine.size():
		var lo=maxi(0,k-1)
		var hi=mini(end,k+1)
		var path=spine[hi]-spine[lo]
		var tangent=path.normalized()
		var slope=(radii[lo]-radii[hi])/maxf(.0001,path.length())
		var plane0=tangent.cross(axis).normalized()
		axis=plane0.cross(tangent).normalized()
		var ring=PackedVector3Array()
		var ns=PackedVector3Array()
		var v1=v-spine[k].distance_to(spine[lo])*.632
		var twist=sin(v1*1.839+phase)*.204
		for side in sides:
			var a=TAU*side/sides+twist
			var n=axis*cos(a)+plane0*sin(a)
			var rib=sin(a*5.-twist*4.+phase)*.713+sin(a*3.+v1*2.4)*.588
			var scale0=1.+fluting*rib
			ring.append(spine[k]+n*radii[k]*scale0)
			var groove=(plane0*cos(a)-axis*sin(a))*fluting*(1.99*cos(a*5.-twist*4.+phase)+.86*cos(a*3.+v1*2.4))
			ns.append((n+tangent*slope-groove).normalized())
		if k>0:
			for i in sides:
				var j=(i+1)%sides
				var t=(ring[j]-ring[i]).normalized()
				var st=Vector2(float(i),float(i+1))*around/sides+Vector2.ONE*offset
				barrel.face(prev[i],prev[j],ring[j],ring[i],norms[i],norms[j],ns[j],ns[i],t,st,Vector2(v1,v),base)
				if k==1:
					barrel.face(prev[j],prev[i],spine[0],spine[0],-tangent,-tangent,-tangent,-tangent,-t,st,Vector2(v1,v),base)
				if k==end:
					barrel.face(ring[i],ring[j],spine[k],spine[k],tangent,tangent,tangent,tangent,t,st,Vector2(v1,v),base)
		prev=ring
		norms=ns
		v=v1

func grown_trunk(p,b,c,d,r,ink,ancient):
	var heel=p.lerp(b,.272)
	heel.y+=r*.159
	woodway([p-Y*.129,heel,b,c,d],[r*1.528,r*1.222,r,r*.866,r*.571],ink,18 if ancient else 12,5 if ancient else 3,.095 if ancient else .075)
	# Maintain the rest of the hand-placed tree's original seed stream.
	for i in 48:rng.randf()

func ground_root(p,b,v,root,s,r,ink,ancient):
	var crown=p.lerp(b,.544)
	crown.y+=.003*s
	var knee=p+v*r*.98+Y*r*.914
	var wrist=p.lerp(root,.679)+Y*r*.517
	woodway([crown,knee,wrist,root],[.49*r,.434*r,.279*r,.018],ink,9 if ancient else 6,3 if ancient else 2,.091)
	if ancient:
		var e=v.rotated(Y,.315)
		var joint=b+e*r*.769
		var toe=p.lerp(knee,.854)
		var shoulder=toe.lerp(joint,.529)+v*r*.22
		woodway([toe,shoulder,joint,b.lerp(crown,.11)+Y*r*1.14+v*r*.53],[r*.384,r*.321,r*.221,r*.026],"e6d1bc",9,4,.128)

