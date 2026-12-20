extends SceneTree
## Check the artist's PNGs directly, before Godot updates its imported copies.
## Only active cells are mandatory. Report excess padding and exact sole errors
## per direction/cell, so the artist can locate a mistake in the contact sheet.
var faults=0

func problem(detail):
	faults+=1
	if faults<=15:printerr("  ",detail)

func _initialize():
	for actor in ["hero","rival"]:
		inspect(actor)
	if faults:
		printerr("检查到 %d 处问题，请调整相应的源图后重试。"%faults)
	else:print("两张精灵表均通过检查。")
	quit(1 if faults>0 else 0)

func inspect(actor):
	var path="res://assets/sprites/"+actor+"/"
	var layout=JSON.parse_string(FileAccess.get_file_as_string(path+"layout.json"))
	if not layout is Dictionary or not layout.has_all(["image","clips","columns","pivot","size"]):
		problem(path+"layout.json 无法读取")
		return
	var img=Image.new()
	var source=path+layout.image
	if img.load_png_from_buffer(FileAccess.get_file_as_bytes(source))!=OK:
		problem(source+" 无法读取透明 PNG")
		return
	var size=Vector2i(layout.size[0],layout.size[1])
	var expected=Vector2i(size.x*24,size.y*layout.clips.size())
	if img.get_size()!=expected or img.detect_alpha()==Image.ALPHA_NONE:
		problem("%s 须为 %s 且包含透明背景"%[source,expected])
		return
	var bottom=int(layout.pivot[1])
	var count=0
	var min_margin=size.x
	for row in layout.clips:
		for face in layout.columns:
			for frame in int(row[2]):
				var column=int(layout.columns[face])+frame
				var p=Vector2i(column,int(row[0]))*size
				var bounds=img.get_region(Rect2i(p,size)).get_used_rect()
				var where="%s %s_%s 帧 %d（行 %d，列 %d，从 1 开始）"%[actor,row[1],face,frame+1,int(row[0])+1,column+1]
				if not bounds.has_area():
					problem(where+" 没有图像")
				elif bounds.end.y!=bottom:
					problem("%s 末行像素 Y=%d，应为 %d（从 0 开始）"%[where,bounds.end.y-1,bottom-1])
				if bounds.position.y==0 or bounds.position.x==0 or bounds.end.x>=size.x:
					problem(where+" 图案触及格子边缘，请检查剑尖和衣角")
				min_margin=mini(min_margin,mini(bounds.position.x,size.x-bounds.end.x))
				count+=1
	print("%s   %d × %d   %d 帧   脚底边界 Y=%d   最小水平余量 %d 像素"%[actor,expected.x,expected.y,count,bottom,min_margin])
