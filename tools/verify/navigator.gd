extends RefCounted
# Utility used only by integration tests. Every simplified segment is also
# replayed using the game's collision-aware sliding function.
var land
var step=.165
var margin=.317
var area
var cols=0
var rows=0
var walk=PackedByteArray()
var zones=PackedInt32Array()
var height=PackedFloat32Array()
var region_counts=[]
var marker_cells={}
var points=PackedVector2Array()
var lanes=PackedInt32Array()
var opens=0
var spawn
var main_zone=0
var goal={}
var glow={}
var adjacency=[]
func inside(index):
	return index>=0 and index<walk.size() and walk[index]!=0
func straight(a,b,r=-1.):
	if r<0:r=margin
	var n=maxi(1,ceili(a.distance_to(b)/.087))
	var dir=(b-a)/n
	var y=land.floor_at(a)
	for j in range(1,n+1):
		var p=a+dir*j
		if not land.permitted(p,r):return false
		var y2=land.floor_at(p)
		if absf(y2-y)>.252:return false
		y=y2
	return true
func prepare(the_land,origin,precision=.165,r=.317):
	land=the_land
	spawn=origin
	step=precision
	margin=r
	main_zone=0
	opens=0
	region_counts=[]
	marker_cells={}
	goal={}
	glow={}
	area=land.bounds
	if land.map=="town":area=Rect2(-15.56,-22.52,37.1,36.5)
	area=area.grow(1.)
	cols=ceili(area.size.x/step)+1
	rows=ceili(area.size.y/step)+1
	var len=cols*rows
	lanes=PackedInt32Array([1,-1,cols,-cols,cols+1,cols-1,-cols+1,-cols-1])
	points.resize(len)
	walk.resize(len)
	walk.fill(0)
	height.resize(len)
	height.fill(0.)
	zones.resize(len)
	zones.fill(0)
	for k in land.marks:marker_cells[k]=PackedInt32Array()
	for z in rows:
		for x in cols:
			var p=area.position+Vector2(x,z)*step
			var i=x+z*cols
			points[i]=p
			if not land.permitted(p,margin):continue
			walk[i]=1
			height[i]=land.floor_at(p)
			opens+=1
			var id=land.interact(p)
			if not id.is_empty():marker_cells[id].append(i)
	adjacency=[]
	adjacency.resize(len)
	for i in len:
		if walk[i]==0:continue
		var edges=PackedInt32Array()
		for j in 8:
			var u=i+lanes[j]
			if walk[u]==0:continue
			if j>=4 and (walk[i+lanes[(j-4)%2]]==0 or walk[i+lanes[2+((j-4)>>1)]]==0):continue
			if absf(height[u]-height[i])>.253:continue
			edges.append(u)
		adjacency[i]=edges
	for i in len:
		if walk[i]==0 or zones[i]!=0:continue
		var zone=region_counts.size()+1
		var q=PackedInt32Array([i])
		zones[i]=zone
		var head=0
		while head<q.size():
			var j=q[head]
			head+=1
			for u in adjacency[j]:
				if zones[u]!=0:continue
				zones[u]=zone
				q.append(u)
		region_counts.append([q.size(),points[i]])
	var near=nearest(spawn)
	if near>=0:main_zone=zones[near]
	for k in marker_cells:
		var anchor=land.marks[k]
		var best=-1
		var cost=INF
		var count=0
		for j in marker_cells[k]:
			if zones[j]!=main_zone:continue
			count+=1
			var p=points[j]
			var offset=p-anchor.p
			var d=offset.length()
			var facing=Vector2.DOWN
			if k in ["return","exit"]:facing=Vector2.UP
			if k=="waterwheel":facing=Vector2.RIGHT
			if k=="fisherman":facing=Vector2.RIGHT
			if k=="pass":facing=Vector2.DOWN
			if k=="tea_banner":facing=Vector2.LEFT
			var bias=absf(d-anchor.reach*.59)+maxf(0.,d-anchor.reach*.78)*5.+(1.-facing.dot(offset.normalized()))*.093
			if not land.permitted(p,.385):bias+=.29
			if not land.permitted(p,.45):bias+=.09
			if not land.permitted(p,.52):bias+=.037
			for dxy in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
				if land.interact(p+dxy*.18)!=k:bias+=.23
			if bias<cost:
				cost=bias
				best=j
		glow[k]=count
		if best>=0:goal[k]=best
	return self
func nearest(pos):
	var p=(pos-area.position)/step
	var x=roundi(p.x)
	var z=roundi(p.y)
	var best=-1
	var mincost=INF
	for i in range(1,18):
		for dz in range(-i,i+1):
			for dx in range(-i,i+1):
				if i>1 and abs(dx)!=i and abs(dz)!=i:continue
				var j=x+dx+(z+dz)*cols
				if not inside(j):continue
				if main_zone!=0 and zones[j]!=main_zone:continue
				var d=pos.distance_squared_to(points[j])
				if d<mincost and straight(pos,points[j],.245):
					best=j
					mincost=d
		if best>=0:break
	return best
func tree(source):
	var root=nearest(source)
	var parent=PackedInt32Array()
	if root<0:return parent
	parent.resize(walk.size())
	parent.fill(-1)
	parent[root]=root
	var queue=PackedInt32Array([root])
	var ix=0
	while ix<queue.size():
		var u=queue[ix]
		ix+=1
		for v in adjacency[u]:
			if parent[v]>=0:continue
			parent[v]=u
			queue.append(v)
	return parent
func path(start,marker,parent=PackedInt32Array()):
	if not goal.has(marker):return PackedVector2Array()
	if parent.is_empty():parent=tree(start)
	var i=goal[marker]
	if parent.is_empty() or parent[i]<0:return PackedVector2Array()
	var raw=PackedVector2Array([points[i]])
	while parent[i]!=i:
		i=parent[i]
		raw.append(points[i])
	raw.reverse()
	var final=PackedVector2Array([start])
	var index=0
	while index<raw.size():
		var origin=final[-1]
		var safe=.245 if final.size()==1 and not land.permitted(origin,margin) else margin
		var next=raw.size()-1
		if not straight(origin,raw[next],safe):
			var lo=index
			var hi=next
			while hi-lo>1:
				var mid=(lo+hi)>>1
				if straight(origin,raw[mid],safe):lo=mid
				else:hi=mid
			next=lo
		if not straight(origin,raw[next],.245):return PackedVector2Array()
		if origin.distance_to(raw[next])>.001:final.append(raw[next])
		index=next+1
	return final
func validate(polyline,marker):
	if polyline.is_empty():return false
	var p=polyline[0]
	if not land.permitted(p):return false
	for i in range(1,polyline.size()):
		if not straight(p,polyline[i],.245):return false
		var end=land.slide(p,polyline[i]-p)
		if end.distance_to(polyline[i])>.009:return false
		p=end
	return land.interact(p)==marker
func as_arrays(path):
	var out=[]
	for p in path:out.append([snappedf(p.x,.0001),snappedf(p.y,.0001)])
	return out
func save_routes(full=true,extras={}):
	var graph={"spawn":as_arrays([spawn])[0],"goals":{},"paths":{},"links":{},"precision":step,"radius":margin,"validated":0,"failures":[]}
	var sources={"spawn":spawn}
	for key in extras:sources[key]=extras[key]
	for k in goal:
		var pt=points[goal[k]]
		graph.goals[k]=as_arrays([pt])[0]
		if full:sources[k]=pt
	for key in sources:
		var p=sources[key]
		var predecessor=tree(p)
		var entries={}
		for k in goal:
			var poly=path(p,k,predecessor)
			if validate(poly,k):
				entries[k]=as_arrays(poly)
				graph.validated+=1
			else:graph.failures.append([key,k])
		if key=="spawn":graph.paths=entries
		else:graph.links[key]=entries
	return graph

