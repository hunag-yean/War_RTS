extends SubViewport
## Bake once on the GPU per map. World, chart and minimap share the same texture.
const Land=preload("res://wilderness.gd")
const Painter=preload("res://landscape.gdshader")
const GROUND=preload("res://art/bank.png")
const DETAIL=preload("res://art/ground_detail.webp")

func paint(land:Land) -> void:
	size=Vector2i(land.side*32,land.side*24)
	disable_3d=true
	var mask:=Image.create_empty(land.side,land.side,false,Image.FORMAT_RGBA8)
	for y in land.side:
		for x in land.side:
			var green:=clampf(.52+land.noise.get_noise_2d(x,y)*.88,0,1)
			mask.set_pixel(x,y,Color(float(land.water.has(Vector2i(x,y))),0,green,0))
	# Expose gravel beneath the foot of each ridge.
	for c in land.opaque:
		var color:=mask.get_pixelv(c)
		color.g=.62
		mask.set_pixelv(c,color)
	for pos in land.trees:
		for shift in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
			var c:Vector2i=pos+shift
			var color:=mask.get_pixelv(c)
			color.a=1
			mask.set_pixelv(c,color)
	for edge:Vector2i in land.shoulders:
		var color:=mask.get_pixelv(edge)
		color.g=maxf(color.g,land.shoulders[edge])
		mask.set_pixelv(edge,color)
	for i in land.trails.size():
		for cell:Vector2i in land.trails[i]:
			var color:=mask.get_pixelv(cell)
			color.g=maxf(color.g,1.0 if i==0 else (.75 if i==1 else .67))
			mask.set_pixelv(cell,color)
	for base:Land.Village in [land.blue,land.red]:
		for x in range(-3,4):
			for y in range(0,6):
				var v:=base.center+Vector2i(x,y)
				var col:=mask.get_pixelv(v)
				col.g=maxf(col.g,1.-Vector2(x,y-2).length()*.24)
				mask.set_pixelv(v,col)
	var canvas:=ColorRect.new()
	var brush:=ShaderMaterial.new()
	brush.shader=Painter
	brush.set_shader_parameter("biome",land.biome)
	brush.set_shader_parameter("cells",ImageTexture.create_from_image(mask))
	brush.set_shader_parameter("meadow",GROUND)
	brush.set_shader_parameter("detail",DETAIL)
	canvas.material=brush
	canvas.size=Vector2(size)
	add_child(canvas)
	render_target_update_mode=SubViewport.UPDATE_ONCE
