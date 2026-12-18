extends RefCounted
## Smoothly filtered 64 × 64 visibility overlay shared by the field and minimap.
const Vision=preload("res://vision.gd")
const SIDE=Vision.SIDE
var texture:ImageTexture
var revision:=-1
var colors:=PackedColorArray()
var mask:=Image.create_empty(SIDE,SIDE,false,Image.FORMAT_RGBA8)

func _init() -> void:
	var clouds:=FastNoiseLite.new()
	clouds.frequency=.09
	clouds.fractal_octaves=4
	for y in SIDE:
		for x in SIDE:
			var v:=clampf(.48+clouds.get_noise_2d(x,y)*.87,0,1)
			colors.append(Color("04080a").lerp(Color("101b1b"),v))

func paint(sight:Vision) -> ImageTexture:
	if revision==sight.revision: return texture
	revision=sight.revision
	for y in SIDE:
		for x in SIDE:
			var index:=x+y*SIDE
			var color:=colors[index]
			if sight.current[index]: color.a=0
			elif sight.explored[index]: color=Color("07102492")
			mask.set_pixel(x,y,color)
	if not texture: texture=ImageTexture.create_from_image(mask)
	else: texture.update(mask)
	return texture
