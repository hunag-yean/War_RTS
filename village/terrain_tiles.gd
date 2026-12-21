extends TileMapLayer
## One tile per simulation cell. The atlas stores terrain classes, not pre-cut art.
## An independent texture baked once per seed keeps continuous colour at tile edges.
const Land=preload("res://wilderness.gd")
const Surface=preload("res://surface.gdshader")
const CELL:=Vector2i(32,24)
enum { MEADOW, TRAIL, LAKE, RIVER, BRIDGE, MOUNTAIN, CLIFF }
const NAMES:=["草地","道路","湖泊","河流","橋面","山脈","懸崖"]
var world_size:Vector2
var coast:Image
var water_and_paths:ImageTexture
var clearings:={}
var brush:=ShaderMaterial.new()

# Map generation walks the river one row at a time. Reconstruct the centre
# of each reach once, including rows occupied by a bridge. Smooth the banks
# over five rows so the current bends rather than jumping a cell at a time.
static func river_profile(land:Land)->Image:
	var mean:=PackedFloat32Array()
	var count:=PackedInt32Array()
	mean.resize(land.side)
	count.resize(land.side)
	for p:Vector2i in land.river:
		mean[p.y]+=p.x+.5
		count[p.y]+=1
	for y in land.side:
		if count[y]: mean[y]/=float(count[y])
	var profile:=Image.create_empty(1,land.side,false,Image.FORMAT_RGBA8)
	for y in land.side:
		var center:=0.
		var weights:=0.
		for j in range(maxi(0,y-2),mini(land.side,y+3)):
			if not count[j]: continue
			var weight:=3.-absi(y-j)
			center+=mean[j]*weight
			weights+=weight
		if not weights: continue
		center/=weights
		# Whole cell plus fractional cell for linear filtering, even on WebGL.
		profile.set_pixel(0,y,Color(floorf(center)/255.,center-floorf(center),0.,1.))
	return profile

func setup(land:Land,ground:Texture2D) -> void:
	clearings.clear()
	world_size=Vector2(CELL*land.side)
	tile_set=TileSet.new()
	tile_set.tile_size=CELL
	var source:=TileSetAtlasSource.new()
	var codes:=Image.create_empty(CELL.x*NAMES.size(),CELL.y,false,Image.FORMAT_RGBA8)
	for id in NAMES.size():
		# R = water, G = current, B = road. The high-resolution terrain supplies albedo.
		var wet:=id in [RIVER,LAKE,BRIDGE]
		codes.fill_rect(Rect2i(Vector2i(id*CELL.x,0),CELL),Color(float(wet),float(id in [RIVER,BRIDGE]),float(id==TRAIL)))
	source.texture=ImageTexture.create_from_image(codes)
	source.texture_region_size=CELL
	source.use_texture_padding=true
	tile_set.add_source(source,0)
	for id in NAMES.size(): source.create_tile(Vector2i(id,0))
	texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST
	collision_enabled=false
	navigation_enabled=false
	for y in land.side:
		for x in land.side: paint(Vector2i(x,y),MEADOW)
	for pos:Vector2i in land.shoulders: paint(pos,TRAIL)
	for trail in land.trails:
		for pos:Vector2i in trail: paint(pos,TRAIL)
	for pos:Vector2i in land.water:
		paint(pos,BRIDGE if land.bridge.has_point(pos) else (RIVER if land.river.has(pos) else LAKE))
	for rect in land.ridges: region(rect,MOUNTAIN)
	for rect in land.cliffs: region(rect,CLIFF)
	# Interpolate river strength beyond tile edges, so reflected light does not
	# stop at square boundaries when the painted shoreline curves into another tile.
	coast=Image.create_empty(land.side,land.side,false,Image.FORMAT_RGBA8)
	for pos in get_used_cells():
		var kind:=get_cell_atlas_coords(pos).x
		coast.set_pixelv(pos,Color(float(kind in [RIVER,LAKE,BRIDGE]),float(kind in [RIVER,BRIDGE]),0.,float(kind==MEADOW)))
	brush.shader=Surface
	water_and_paths=ImageTexture.create_from_image(coast)
	brush.set_shader_parameter("coast",water_and_paths)
	brush.set_shader_parameter("ground",ground)
	brush.set_shader_parameter("channel",ImageTexture.create_from_image(river_profile(land)))
	brush.set_shader_parameter("meadow_gain",.32 if land.biome==3 else 1.)
	material=brush

# Only reveal a clearing once seen. Updating a tiny control texture avoids
# rebaking the 4096 x 3072 base texture each time a worker finishes a tree.
func reveal_clearings(observed:Dictionary) -> void:
	if clearings.size()==observed.size(): return
	for cell:Vector2i in observed:
		if clearings.has(cell): continue
		clearings[cell]=true
		for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
			var color:=coast.get_pixelv(cell+offset)
			color.b=1.
			coast.set_pixelv(cell+offset,color)
	water_and_paths.update(coast)

func paint(pos:Vector2i,kind:int) -> void:
	set_cell(pos,0,Vector2i(kind,0))

func region(rect:Rect2i,kind:int) -> void:
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x): paint(Vector2i(x,y),kind)

func describe(pos:Vector2i) -> String:
	var kind:=get_cell_atlas_coords(pos).x
	if kind<0: return ""
	return NAMES[kind]

func update_view(origin:Vector2,scale_factor:float,clock:float,enhanced:bool) -> void:
	position=origin
	scale=Vector2.ONE*scale_factor
	brush.set_shader_parameter("origin",origin)
	brush.set_shader_parameter("span",world_size*scale_factor)
	brush.set_shader_parameter("seconds",clock)
	brush.set_shader_parameter("enhanced",enhanced)
