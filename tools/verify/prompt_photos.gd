extends "res://tools/verify/r10_photos.gd"

func _maps():
	stage("town",g.START)
	for id in ["tea_banner","laundry","stone_well","waterwheel","archway","pass","tea_master"]:
		var m=g.land.marks[id]
		var found=false
		for i in 16:
			var p=m.p+Vector2.DOWN.rotated(i*TAU/16.)*m.reach*.87
			if not g.land.permitted(p) or g.land.interact(p)!=id:continue
			g.cast.warp(p)
			g.rig.tick(.016,p,true)
			step(66)
			var h=g.ink
			var box=h.prompt_rect()
			check(h.prompt_visible() and h.prompt_id==id and not box.has_point(h.state.anchor),"target "+id)
			check(Rect2(0.,0.,1920.,810.).encloses(box),"fits "+id)
			print("PIN ",id," ",h.state.anchor," ",box)
			await shot(id,true)
			if id=="tea_banner":
				var click=InputEventMouseButton.new()
				click.position=box.get_center()
				click.button_index=MOUSE_BUTTON_LEFT
				click.pressed=true
				g._input(click)
				check(h.memo==g.book.inspects[id],"banner click")
				click.pressed=false
				g._input(click)
			found=true
			break
		check(found,"reachable "+id)

func _swords():pass
func _duel():pass
