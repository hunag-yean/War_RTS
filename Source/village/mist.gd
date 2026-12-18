extends RefCounted
## Smoothly filtered visibility overlay shared by the field and minimap.
const Vision=preload("res://vision.gd")
var side:int
var texture:ImageTexture
var revision:=-1
var colors:=PackedColorArray()
var mask:Image

func _init(dimension:int) -> void:
	side=dimension
	mask=Image.create_empty(side,side,false,Image.FORMAT_RGBA8)
	var clouds:=FastNoiseLite.new()
	clouds.frequency=.09
	clouds.fractal_octaves=4
	for y in side:
		for x in side:
			var v:=clampf(.48+clouds.get_noise_2d(x,y)*.87,0,1)
			colors.append(Color("04080a").lerp(Color("101b1b"),v))

func paint(sight:Vision) -> ImageTexture:
	if revision==sight.revision: return texture
	revision=sight.revision
	for y in side:
		for x in side:
			var index:=x+y*side
			var color:=colors[index]
			if sight.current[index]: color.a=0
			elif sight.explored[index]: color=Color("07102492")
			mask.set_pixel(x,y,color)
	if not texture: texture=ImageTexture.create_from_image(mask)
	else: texture.update(mask)
	return texture
