extends "res://tools/verify/r12.gd"
# Measure full uninterrupted clips through the actual combat sampler, not the sheet layout.
func run():
	g=Game.new()
	g.qa=true
	root.add_child(g)
	g.set_process(false)
	a=g.cast
	flight=a.flight
	check(g.preview=="practice" and g.savefile=="","isolation")
	var counts={"pass":11,"gather":23,"dive":10,"cross":9,"lift":12,"fall":28}
	for rate in [30,60,144]:
		hz=rate
		for id in counts:
			fresh()
			if id not in ["pass","gather"]:flight.heart=16.
			flight._begin(a,id)
			var seen={}
			var hit_at=-1.
			for j in range(2*hz):
				if flight.move!=id:break
				a._pose()
				seen[a.hero.frame]=true
				check(a.hero.atlas==a.hero.CURRENTS,"no equipment delta")
				a.tick(1./hz,true)
				if flight.hit and hit_at<0.:hit_at=a.elapsed
			var length=flight.BEAT[id][1 if id=="gather" else 2]
			print(hz," Hz ",id," ",seen.size()," cels, strike ",hit_at)
			check(flight.move=="" and absf(hit_at-flight.BEAT[id][0])<=1./hz+.0001,"contact")
			check(seen.size()>=ceili(24*length) and (hz<60 or seen.size()==counts[id]),"exposure count")
	print("R15 MOTION ",checks," failures=",failed)
	g.playing=false
	g.leave(int(failed>0))
