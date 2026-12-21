extends RefCounted
const RIVER=-2.04
const BANK=-.96
const HIGH=2.16
const BRIDGE_L=7.32
const BRIDGE_R=13.18
const CANAL_L=7.84
const CANAL_R=12.66
const NORTH=[[-1.98,2.64],[5.03,2.72]]
const SOUTH=[[.25,3.05],[-11.42,2.44],[6.34,2.22],[15.12,2.74]]
const HERO_RADIUS=.245
# South edge, north edge, rise, number of treads, clear width.
const CLIMBS=[[6.6,2.2,1.6,10,3.72],[-5.3,-8.5,1.25,8,3.48]]
var map="town"
var arena:bool:
	get:return map in ["ridge","cliff"]
var solids=[]
var discs=[]
var oriented=[]
var paths=[]
var ground_sample:Image
func prepare_surface():
	# CPU-only copy of the original R8 terrain samples, baked off-line.
	ground_sample=preload("res://assets/tiles/footing.res")
var marks={}
var npcs={}
var gates=[]
var lamps=[]
var lantern_fx=[]
var smoke=[]
var wisps=[]
var flocks=[]
var wanderers=[]
var garden=[]
var dynamic={}
var lantern_colors=[]
var splashes=[]
var drips=PackedVector3Array()
var water=null
var night_lights=[]
var bounds=Rect2(-15.32,-22.3,36.6,33.58)
var actor_colliders=[]
var moving_person=null
var root
func _init(id,node):
	map=id
	root=node
	if id=="town":
		shelves(-28.,CANAL_L,-11.56,-8.,NORTH)
		shelves(-28.,28.,3.70,6.60,[SOUTH[1],SOUTH[0],SOUTH[2],SOUTH[3]])
	if id=="ridge":bounds=Rect2(-9.35,-6.24,18.7,13.6)
	if id=="room":bounds=Rect2(-8.17,-5.54,16.34,11.03)
	if id=="cliff":bounds=Rect2(-9.35,-6.35,18.7,12.9)
	if id=="trail":
		bounds=Rect2(-6.65,-10.25,13.3,20.25)
		for c in CLIMBS:shelves(-7.,7.,c[1],c[0],[[0.,c[4]]])
		shelves(-7.,7.,6.6,11.,[[0.,5.3]])
		shelves(-7.,7.,-11.,-8.5,[[0.,4.65]])

func shelves(x0,x1,z0,z1,openings):
	# The side faces meet the landings in true convex corners. The circular
	# footprint rounds off each lip instead of snagging on an expanded box.
	var edge=x0
	for lane in openings:
		var left=lane[0]-.5*lane[1]
		if left>edge:solids.append(Rect2(edge,z0,left-edge,z1-z0))
		edge=left+lane[1]
	if x1>edge:solids.append(Rect2(edge,z0,x1-edge,z1-z0))

func solid(x,z,w,h):
	solids.append(Rect2(x-w*.5,z-h*.5,w,h))
func shell(x,z,w,d,angle):
	if absf(angle)<.001:
		solid(x,z,w,d)
		return
	var xf=Transform2D(angle,Vector2(x,z))
	oriented.append([xf.affine_inverse(),Vector2(w,d)*.5])
func disc(x,z,r):
	discs.append(Vector3(x,z,r))
func mark(id,x,z,reach=1.35,yoff=1.2):
	marks[id]={"id":id,"p":Vector2(x,z),"reach":reach,"up":yoff}
func npc(id,x,z,rad=.26,reach=1.61):
	npcs[id]=Vector2(x,z)
	mark(id,x,z,reach,.92 if id=="temple_cat" else 1.51)
	if rad>0:actor_colliders.append(Vector3(x,z,rad))
func spot(x,z,off=0.):
	return Vector3(x,floor_at(Vector2(x,z))+off,z)
func on_steps(p:Vector2)->bool:
	if map=="trail":
		for c in CLIMBS:
			if p.y<c[0] and p.y>c[1]:return true
		return false
	if map!="town":return false
	if p.y< -8.:return p.x<CANAL_L and p.y> -11.55
	if p.y>10.58:return p.y<13.22 and absf(p.x-.25)<1.63
	return p.y>3.7 and p.y<6.6

func height_steps(f:float,start:float,end:float,total:float,count:int,half:float=.055)->float:
	# Blend only across the worn lip. Retain a flat centre on every stone.
	var pitch=(end-start)/count
	var d=clampf(f-start+.035*signf(total),0.,end-start)
	var i=floorf(d/pitch)
	var lip=(i+.5)*pitch
	return total*(i+smoothstep(lip-half,lip+half,d))/count
func floor_at(p,half=.055):
	if map=="trail":
		var level=0.
		for c in CLIMBS:
			if p.y>=c[0]:break
			level+=height_steps(-p.y,-c[0],-c[1],c[2],c[3],half)
		return level
	if map!="town":return 0.
	if p.x>=BRIDGE_L and p.x<=BRIDGE_R and absf(p.y)<1.48:
		return sin(PI*(p.x-BRIDGE_L)/(BRIDGE_R-BRIDGE_L))*.73+.04
	if p.x<CANAL_L and p.y< -8.:
		if p.y<=-11.55:return HIGH
		return height_steps(-p.y,8.,11.55,HIGH,12,half)
	if p.y>3.70:
		if p.y<6.6:return height_steps(p.y,3.7,6.6,BANK,6,half)
		if p.y>10.58 and absf(p.x-.25)<1.63:
			return BANK+height_steps(p.y,10.58,13.22,RIVER-BANK-.044,7,half)
		return BANK
	return 0.
func ground(p):
	if map=="cliff":return "stone"
	if map=="trail":return "stone" if absf(p.x)<=2. or p.x<0. or p.y< -5. or p.y>2. else "grass"
	if map=="room":return "floor"
	if map=="ridge":return "stone" if p.length()<7.9 or absf(p.x)<2. else "grass"
	var x=p.x
	var z=p.y
	if z>12.70 and absf(x-.25)<1.61:return "water"
	if z>10.56 and absf(x-.25)<1.58:return "stone"
	if x>BRIDGE_L-.1 and x<BRIDGE_R+.1 and absf(z)<1.26:return "floor"
	if z>10.78 and 12.85<x and x<17.06:return "floor"
	if z>3.696 and z<6.604:return "stone"
	if z< -7.993 and z> -11.554 and x<CANAL_L:return "stone"
	if ground_sample:
		var pos=(p+Vector2(21.,27.))*(512./48.)
		var stone=ground_sample.get_pixel(clampi(floori(pos.x),0,511),clampi(floori(pos.y),0,511)).r
		return "stone" if stone>.505 else "grass"
	for segment in paths:
		if segment.has_point(p):return "stone"
	return "grass"
func permitted(p:Vector2,r:float=HERO_RADIUS,people:bool=true)->bool:
	var x:float=p.x
	var z:float=p.y
	if map=="town":
		if x< -15.3+r or x>21.3-r or z< -22.18+r:return false
		if x>CANAL_L-r and x<CANAL_R+r and absf(z)>1.14-r:return false
		if x>=BRIDGE_L and x<=BRIDGE_R and absf(z)>1.09-r and absf(z)<1.5+r:return false
		if z>11.30-r and not (absf(x-.25)<=1.5-r and z<=13.46-r):return false
		if z>10.59-r and z<11.48 and absf(x-.25)<1.75+r and absf(x-.25)>1.49-r:return false
	elif map=="ridge":
		if not bounds.grow(-r).has_point(p):return false
		if (absf(x)*.68+absf(z)>10.78-r) or (z>5.63 and absf(x)>2.06-r):return false
	else:
		if not bounds.grow(-r).has_point(p):return false
		if map=="cliff" and absf(x)+absf(z)>12.75-1.415*r:return false
	var radius2=r*r
	for box:Rect2 in solids:
		var dx:float=maxf(maxf(box.position.x-x,x-box.end.x),0)
		if dx>=r:continue
		var dz:float=maxf(maxf(box.position.y-z,z-box.end.y),0)
		if dx*dx+dz*dz<radius2:return false
	for area in oriented:
		var local:Vector2=(area[0]*p).abs()-area[1]
		var dx:float=maxf(0.,local.x)
		var dz:float=maxf(0.,local.y)
		if dx*dx+dz*dz<radius2:return false
	for pole:Vector3 in discs:
		var dx:float=pole.x-x
		var dz:float=pole.y-z
		var reach:float=pole.z+r
		if dx*dx+dz*dz<reach*reach:return false
	if people:
		for pole:Vector3 in actor_colliders:
			var dx:float=pole.x-x
			var dz:float=pole.y-z
			var reach:float=pole.z+r
			if dx*dx+dz*dz<reach*reach:return false
	return true

# Use the contact tangent at circular feet, corners and rotated shop fronts.
# Only the unblocked component is retained, so moving directly into a wall stops.
func deflect(p,d,r,people):
	var t=p+d
	var normal=Vector2.ZERO
	for box in solids:
		if t.distance_squared_to(t.clamp(box.position,box.end))<r*r:
			normal=(p-p.clamp(box.position,box.end)).normalized()
			break
	if normal==Vector2.ZERO:
		for area in oriented:
			var xf=area[0]
			var h=area[1]
			var local=xf*t
			if local.distance_squared_to(local.clamp(-h,h))<r*r:
				var previous=xf*p
				normal=xf.basis_xform_inv(previous-previous.clamp(-h,h)).normalized()
				break
	if normal==Vector2.ZERO:
		for group in [discs,actor_colliders]:
			for v in group:
				var at=Vector2(v.x,v.y)
				if t.distance_squared_to(at)<(v.z+r)**2:
					normal=(p-at).normalized()
					break
			if normal!=Vector2.ZERO or not people:break
	if normal==Vector2.ZERO or normal.dot(d)>=0.:return Vector2.ZERO
	var along=d.slide(normal)
	if along.length_squared()<d.length_squared()*.003:return Vector2.ZERO
	if permitted(p+along,r,people):return along
	return Vector2.ZERO

func slide(pos,delta,r=HERO_RADIUS,people=true):
	var count=maxi(1,ceili(delta.length()/.092))
	var d=delta/count
	var p=pos
	for i in count:
		var t=p+d
		if permitted(t,r,people):
			p=t
		else:
			var contact=deflect(p,d,r,people)
			if contact!=Vector2.ZERO:
				p+=contact
				continue
			var dx=Vector2(d.x,0)
			var dy=Vector2(0,d.y)
			if absf(d.y)>absf(d.x):
				var u=dx
				dx=dy
				dy=u
			if permitted(p+dx,r,people):p+=dx
			if permitted(p+dy,r,people):p+=dy
	return p

func interact(p):
	var best=""
	var score=99.
	for key in marks:
		var a=marks[key]
		var d=p.distance_to(a.p)
		if d>a.reach:continue
		# Avoid talking across the cabinet or through the teahouse wall.
		if absf(floor_at(p)-floor_at(a.p))>1.15:continue
		if key=="enter" and (p.y<a.p.y-.31 or absf(p.x-a.p.x)>.86):continue
		if key=="return" and p.y<5.4:continue
		if key=="pass" and (absf(p.x-5.03)>1.33 or p.y> -17.454):continue
		var bias=-.21 if key in ["enter","return","pass","exit"] else 0.
		if d+bias<score:
			score=d+bias
			best=key
	return best

