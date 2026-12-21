extends RefCounted
const WORLD = preload("res://shaders/world.gdshader")
const TILES = ["street","brick","stair","slate","tiley","tileb","tileg","granite","lime","floor","red","bark","cedar","orange","blue","linen","window","grass","rush"]
const SIGNS = ["house","goods","gate","temple","arena","stele","flag"]
const SCALE = {"street":3.545,"brick":3.12,"stair":3.6,"slate":4.0,"tiley":2.03,"tileb":2.09,"tileg":2.29,"granite":1.96,"lime":3.7,"floor":2.81,"red":1.7,"bark":2.1,"cedar":1.58,"orange":1.6,"blue":1.92,"linen":1.62,"window":1.1,"grass":5.42,"rush":1.16}
var all = {}
var wet = []
var lite=false
func get_mat(id):
	if all.has(id): return all[id]
	var mat=ShaderMaterial.new()
	mat.shader=WORLD
	all[id]=mat
	mat.set_shader_parameter("stain",load("res://assets/tiles/variation.png"))
	if id in TILES or id=="dressed":
		var path="res://assets/tiles/"+("granite" if id=="dressed" else id)
		if id=="dressed":
			mat.set_shader_parameter("masonry",true)
			mat.set_shader_parameter("tooth",.439)
		for pair in [["paint",""],["relief","_n"],["grain","_r"]]:
			mat.set_shader_parameter(pair[0],load(path+pair[1]+".png"))
		mat.set_shader_parameter("maps",true)
		mat.set_shader_parameter("soil",id=="grass")
		if id in ["cedar","red","bark"]:
			mat.set_shader_parameter("tooth",.312)
			mat.set_shader_parameter("timber",true)
			if id=="bark":mat.set_shader_parameter("wild",true)
		if id=="rush":mat.set_shader_parameter("tooth",.267)
		mat.set_shader_parameter("window",id=="window")
		if id=="street":
			mat.set_shader_parameter("street",true)
			mat.set_shader_parameter("margins",load("res://assets/tiles/ecotone.png"))
			mat.set_shader_parameter("meadow",preload("res://assets/tiles/grass.png"))
			mat.set_shader_parameter("meadow_n",preload("res://assets/tiles/grass_n.png"))
			mat.set_shader_parameter("mud",preload("res://assets/tiles/earth.png"))
			mat.set_shader_parameter("lichen",preload("res://assets/tiles/lichen.png"))
			mat.set_shader_parameter("course_h",preload("res://assets/tiles/flagstone_h.png"))
		if id in ["street","slate","stair","granite","floor","dressed"]:
			mat.set_shader_parameter("paving",true)
			wet.append(mat)
		if id.begins_with("tile"):
			mat.set_shader_parameter("tooth",.517)
			mat.set_shader_parameter("fired",true)
		if id in ["orange","blue","linen"]:
			mat.set_shader_parameter("silk",true)
			mat.set_shader_parameter("wave",.047)
	elif id in SIGNS:
		mat.set_shader_parameter("paint",load("res://assets/ui/"+id+".png"))
		mat.set_shader_parameter("lettering",true)
		if id=="flag":
			mat.set_shader_parameter("silk",true)
			mat.set_shader_parameter("wave",.154)
	elif id.begins_with("@"):
		mat.set_shader_parameter("paint",load("res://assets/flora/"+id.substr(1)+".png"))
		mat.set_shader_parameter("leaf",true)
		var kind=1
		if id.contains("willow"):kind=3
		elif id.contains("bamboo"):kind=4
		elif id.contains("grass") or id.contains("reed"):kind=2
		mat.set_shader_parameter("botany",kind)
		var h=.068
		if id.contains("bamboo"): h=.125
		if id.contains("reed") or id.contains("grass"): h=.043
		if id.contains("willow"):
			h=.18
			mat.set_shader_parameter("silk",true)
		mat.set_shader_parameter("wave",h)
	else:
		mat.set_shader_parameter("plain_color",true)
		if id=="leaf_litter":mat.set_shader_parameter("litter",true)
		if id=="culm" or id=="tuft":
			mat.set_shader_parameter("botany",5 if id=="culm" else 2)
			mat.set_shader_parameter("wave",.139 if id=="culm" else .039)
		if id in ["lamp","glow","cord"]:
			mat.set_shader_parameter("lamp",id=="lamp")
			mat.set_shader_parameter("emissive",id=="glow")
			mat.set_shader_parameter("wave",0.)
		if id=="ribbon" or id=="knot":
			mat.set_shader_parameter("vermilion",true)
		if id=="ribbon":
			mat.set_shader_parameter("silk",true)
			mat.set_shader_parameter("wave",.265)
	return mat

func set_lamps(packed):
	for mat in wet:mat.set_shader_parameter("lanterns",packed)

