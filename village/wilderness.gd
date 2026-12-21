extends RefCounted
## Generate a reproducible battlefield. The same cells drive pathfinding, building and rendering.
const SIDE:=128
const LEGACY_SIDE:=64
var side:int
var bounds:Rect2i
var density:int
const DEMO:=60811
const MIN_SEED:=10000
const MAX_SEED:=99999

static func valid_seed(digits:String) -> bool:
	return digits.length()==5 and digits.is_valid_int() and digits.to_int()>=MIN_SEED and digits.to_int()<=MAX_SEED

static func random_seed(previous:int) -> int:
	var next:=randi_range(MIN_SEED,MAX_SEED-1)
	return next+1 if next>=previous else next
const NONE:=Vector2i(-1,-1)
const HALL_SIZE:=Vector2i(8,5)
const MINE_SIZE:=Vector2i(5,3)
const MINE_GATE:=Vector2i(2,3)
const TREE_SIZE:=Vector2i(2,2)
const DIRS:=[Vector2i.LEFT,Vector2i.DOWN,Vector2i.RIGHT,Vector2i.UP]

class Village:
	var center:Vector2i
	var mine:Vector2i
	var farm:Vector2i
	var camp:Vector2i
	var hall:Vector2i
	var timber:Vector2i
	var side:int
	var yard:Rect2i
	var gate:Vector2i
	# x runs from the barracks towards the mine, independently of spawn side.
	var entrance:Vector2i
	var alley:Vector2i
	var back_trees:Array[Vector2i]=[]

	func local_site(x:int,y:int,width:int) -> Vector2i:
		return center+Vector2i(x if side>0 else 1-x-width,y)

	func _init(c:Vector2i, direction:int) -> void:
		center=c
		side=direction
		yard=Rect2i(c-Vector2i(13,7),Vector2i(26,20))
		gate=c+Vector2i(0,4)
		hall=c-Vector2i(4,4)
		mine=c+Vector2i(7 if side>0 else -13,-5)
		camp=c+Vector2i(-12 if side>0 else 6,2)
		farm=c+Vector2i(-11 if side>0 else 6,8)
		timber=c+Vector2i(9 if side>0 else -11,4)

	func worker(i:int) -> Vector2i:
		return center+Vector2i(side*[6,7,-5][i],[0,2,1][i])

	func rank(i:int) -> Vector2i:
		return center+Vector2i((i%5)*2-4,3+2*floori(i/5.0))

var number:int
var blue:Village
var red:Village
var mines:Array[Vector2i]=[]
var trees:Array[Vector2i]=[]
var varieties:Array[int]=[]
var water:Dictionary={}
var river:Dictionary={}
var bridge:=Rect2i()
var bridge_variant:=0
var ridges:Array[Rect2i]=[]
var cliffs:Array[Rect2i]=[]
var opaque:Dictionary={}
var trails:Array[Array]=[]
var shoulders:Dictionary={}
var rocks:Array[Vector2i]=[]
var grass:Array[Vector2i]=[]
var lakes:Array[Vector2i]=[]
var main_path:Array[Vector2i]=[]
var flank_path:Array[Vector2i]=[]
var scout_path:Array[Vector2i]=[]
var rng:=RandomNumberGenerator.new()
var noise:=FastNoiseLite.new()
var footprints:Array[Rect2i]=[]
var reserved:Dictionary={}
var terrain:Array=[]
var grid:=AStarGrid2D.new()

var biome:=0
var heights:={}
var ruins:Array[Vector2i]=[]
var start_region:=0
var sheltered:=false
var clustered:=false
func _init(map_number:=DEMO,dimension:=SIDE,region:=0,climate:=0,groves:=true,clusters:=true) -> void:
	sheltered=groves and dimension==SIDE
	clustered=sheltered and clusters
	start_region=region
	biome=climate
	# The smaller dimension is only used to replay saved terrain from V25.1–7.
	assert(dimension in [SIDE,LEGACY_SIDE])
	side=dimension
	bounds=Rect2i(1,2,side-2,side-3)
	density=side*side/(LEGACY_SIDE*LEGACY_SIDE)
	number=map_number
	rng.seed=map_number
	noise.seed=map_number
	noise.frequency=.084
	noise.fractal_octaves=3
	while true:
		reset()
		if not bases(): continue
		if not resources(): continue
		if not waterways(): continue
		if not carve_river(): continue
		if sheltered:
			for base in [blue,red]: woodland(base)
		if not roads(): continue
		if not highlands(): continue
		if clustered: grow_woods()
		else: forest()
		if connected() and routes_have_space(): break
	# Only open the deck after validating both land routes with the final forest in place.
	for y in range(bridge.position.y,bridge.end.y):
		for x in range(bridge.position.x,bridge.end.x): terrain[y][x]=0
	scout_path=main_path
	if bridge.has_area():
		grid.fill_solid_region(bridge.grow_individual(1,0,1,0),false)
		var shortcut:=grid.get_id_path(blue.gate,red.gate)
		if not shortcut.is_empty() and shortcut.size()<main_path.size(): scout_path=shortcut
	decorate()
	for ridge in cliffs:
		for x in range(ridge.position.x,ridge.end.x):
			heights[Vector2i(x,ridge.position.y-1)]=true
	for path in [main_path,flank_path]:
		for part in [.3,.7]:
			var pos:Vector2i=path[int(path.size()*part)]
			if not bridge.grow(3).has_point(pos) and not ruins.has(pos): ruins.append(pos)

func reset() -> void:
	mines.clear()
	trees.clear()
	varieties.clear()
	water.clear()
	river.clear()
	bridge=Rect2i()
	ridges.clear()
	cliffs.clear()
	opaque.clear()
	trails.clear()
	shoulders.clear()
	footprints.clear()
	lakes.clear()
	reserved.clear()
	terrain.clear()
	for y in side:
		var row:=[]
		for x in side: row.append(int(not bounds.has_point(Vector2i(x,y))))
		terrain.append(row)

func location() -> Vector2i:
	if sheltered: return Vector2i(rng.randi_range(21,side-21),rng.randi_range(16,side-19))
	return Vector2i(rng.randi_range(14,side-14),rng.randi_range(9,side-15))

func bases() -> bool:
	var a:=location()
	var b:=location()
	# Fixed starting regions let the introductory seed demonstrate a full crossing.
	if side==SIDE and start_region:
		a=Vector2i(24 if start_region in [1,3] else 103,24 if start_region<=2 else 99)
		b=Vector2i(127-a.x,123-a.y)
	elif side==SIDE and number==DEMO:
		a=Vector2i(22,22)
		b=Vector2i(103,84)
	var gap:=28 if side==LEGACY_SIDE else SIDE/2
	if a.distance_squared_to(b)<gap*gap: return false
	blue=Village.new(a,1 if rng.randi()%2 else -1)
	red=Village.new(b,1 if rng.randi()%2 else -1)
	if sheltered:
		for base:Village in [blue,red]:
			base.yard=Rect2i(base.center-Vector2i(18,13),Vector2i(37,29))
	if blue.yard.grow(1).intersects(red.yard): return false
	for base:Village in [blue,red]:
		footprints.append(Rect2i(base.hall,HALL_SIZE))
		footprints.append(Rect2i(base.mine,MINE_SIZE))
		footprints.append(Rect2i(base.camp,Vector2i(6,4)))
		footprints.append(Rect2i(base.farm,Vector2i(5,3)))
		mines.append(base.mine)
		for offset in [Vector2i.ZERO,Vector2i(0,2),Vector2i(-base.side*2,3),Vector2i(0,4)]:
			plant(base.timber+offset)
	return true

# These are ordinary resource footprints. Only the two rock shoulders are
# permanent. Generate before routing so neither cart tracks nor mines are buried.
func woodland(base:Village) -> void:
	var front:=rng.randi_range(-3,-1)
	base.entrance=base.local_site(front,10,5)
	base.alley=base.local_site(-14,-2,5)
	for x in range(-16,16,2):
		var rise:=1 if x in [-12,-10,-6,-4,-2,0,2,4,6] else 0
		for y in [-8,-10]:
			var at:=base.local_site(x,y-rise,2)
			plant(at)
			if x==4: base.back_trees.append(at)
		if x!=4 and rng.randf()<.52: plant(base.local_site(x,-12-rise,2))
	# The break opposite the mine is three tiles high. The two flanks
	# are staggered to meet the existing tree patch inside the settlement.
	for y in [-6,-4,1,3,5,7,9,11]:
		plant(base.local_site(-16,y,2))
		if rng.randf()<.58: plant(base.local_site(-18,y,2))
	for y in range(-6,13,2):
		plant(base.local_site(14,y,2))
		if rng.randf()<.72: plant(base.local_site(16,y,2))
	for x in range(-14,-8,2):
		plant(base.local_site(x,11,2))
		if rng.randf()<.55: plant(base.local_site(x,13,2))
	for x in range(8,14,2):
		plant(base.local_site(x,10,2))
		if rng.randf()<.55: plant(base.local_site(x,12,2))
	# The five-tile opening accepts a farm or another building of the same size.
	for span in [Vector2i(-8,front),Vector2i(front+5,8)]:
		var width:int=span.y-span.x
		var shelf:=Rect2i(base.local_site(span.x,11,width),Vector2i(width,2))
		cliffs.append(shelf)
		for y in range(shelf.position.y,shelf.end.y):
			for x in range(shelf.position.x,shelf.end.x):
				opaque[Vector2i(x,y)]=true
				terrain[y][x]=1

func resources() -> bool:
	# One guaranteed mine per base and four wild deposits per 64×64 of terrain.
	var target:=2+4*density
	var quotas:=[0,0,0,0]
	for i in 240*density:
		if mines.size()==target: break
		var v:=Vector2i(rng.randi_range(3,side-9),rng.randi_range(6,side-8))
		var quadrant:=int(v.x>=side/2)+2*int(v.y>=side/2)
		if side==SIDE and quotas[quadrant]>=4: continue
		var rect:=Rect2i(v,MINE_SIZE).grow(2)
		if blue.yard.intersects(rect) or red.yard.intersects(rect): continue
		var good:=true
		for q in mines:
			if v.distance_squared_to(q)<13*13: good=false
		if not good: continue
		quotas[quadrant]+=1
		mines.append(v)
		footprints.append(Rect2i(v,MINE_SIZE))
	return mines.size()==target

func waterways() -> bool:
	# Each basin is local, leaving room to walk around its ends.
	var shore_exclusion:={}
	for rect in footprints:
		var margin:=rect.grow(2)
		for y in range(margin.position.y,margin.end.y):
			for x in range(margin.position.x,margin.end.x): shore_exclusion[Vector2i(x,y)]=true
	for i in 160*density:
		if lakes.size()==4*density: break
		var c:=Vector2i(rng.randi_range(3,side-4),rng.randi_range(3,side-4))
		if blue.yard.grow(4).has_point(c) or red.yard.grow(4).has_point(c): continue
		if lakes.any(func(q):return q.distance_squared_to(c)<225): continue
		var shape:=Vector2(rng.randf_range(5,9),rng.randf_range(3.6,6.3))
		var angle:=rng.randf_range(0,PI)
		var patch:={}
		for y in range(maxi(1,c.y-11),mini(side-1,c.y+12)):
			for x in range(maxi(1,c.x-11),mini(side-1,c.x+12)):
				var v:=Vector2i(x,y)
				var delta:=Vector2(v-c).rotated(angle)/shape
				var d:=delta.length()+noise.get_noise_2d(x*1.55,y*1.55)*.44
				if d>1.0 or blue.yard.has_point(v) or red.yard.has_point(v): continue
				if shore_exclusion.has(v): continue
				patch[v]=true
		if patch.size()<42 or not patch.has(c): continue
		# Avoid disconnected puddles or two lakes touching at one pixel.
		var flood:={c:true}
		var queue:=[c]
		var joins:=false
		while not queue.is_empty():
			var cell:Vector2i=queue.pop_back()
			for step:Vector2i in DIRS:
				var v:=cell+step
				if water.has(v): joins=true
				if not flood.has(v) and patch.has(v):
					flood[v]=true
					queue.append(v)
		if joins or flood.size()<42: continue
		lakes.append(c)
		for v in flood:
			terrain[v.y][v.x]=1
			water[v]=true
	return lakes.size()>=3*density and water.size()>215*density

func outside_base(rect:Rect2i) -> bool:
	if not bounds.encloses(rect): return false
	if blue.yard.intersects(rect) or red.yard.intersects(rect): return false
	return not footprints.any(func(r):return r.grow(1).intersects(rect))

func dry(rect:Rect2i) -> bool:
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			if terrain[y][x] or reserved.has(Vector2i(x,y)): return false
	return true

func carve_river() -> bool:
	# Grow a winding channel in both directions from a straight reach.
	# The first candidates favour a useful crossing near the middle of the field.
	var middle:=(blue.gate+red.gate)/2
	var spanning:=rng.randf()<.65
	# The three preset seeds keep the advertised crossing even on the larger map.
	if side==SIDE and number in [DEMO,23456,60812]: spanning=number!=60812
	for attempt in 120:
		var c:=Vector2i(rng.randi_range(7,side-8),rng.randi_range(9,side-10))
		if side==SIDE and attempt<48: c=middle+Vector2i(rng.randi_range(-13,13),rng.randi_range(-13,13))
		if side==SIDE and number==DEMO and attempt==0: c=middle
		if attempt<48 and c.distance_squared_to(middle)>20*20: continue
		var banks:=Rect2i(c-Vector2i(5,3),Vector2i(11,7))
		if not outside_base(banks) or not dry(banks): continue
		var channel:Dictionary={}
		for direction:int in [-1,1]:
			var x:=c.x
			var drift:=rng.randi_range(-1,1)
			var reach:=rng.randi_range(12,24)
			for i in reach*(side/LEGACY_SIDE):
				if i>3:
					if rng.randf()<.39: drift=rng.randi_range(-1,1)
					x+=drift
				var point:=Vector2i(x,c.y+direction*i)
				var cross_section:=Rect2i(point-Vector2i.ONE,Vector2i(3,3))
				if not outside_base(cross_section): break
				for y in range(point.y-1,point.y+2):
					for u in range(x-1,x+2): channel[Vector2i(u,y)]=true
				if water.has(point): break
		if channel.size()<(96 if side==SIDE else 66): continue
		river=channel
		for v:Vector2i in river:
			terrain[v.y][v.x]=1
			water[v]=true
		if spanning:
			bridge=Rect2i(c-Vector2i.ONE,Vector2i(3,3))
			bridge_variant=rng.randi_range(0,1)
			if side==SIDE and number in [DEMO,23456]: bridge_variant=int(number==DEMO)
			forbid(banks)
		return true
	return false

func highlands() -> bool:
	# Leave paths, harvesting entrances and future village footprints clear.
	forbid(blue.yard)
	forbid(red.yard)
	if clustered: return mountain_ranges()
	for low:bool in [false,true]:
		var features:=cliffs if low else ridges
		var count:=rng.randi_range(3,5) if low else rng.randi_range(2,4)
		count*=density
		if biome==2: count+=density
		if biome==4: count=(3 if low else 2)*density
		for i in 300*density:
			if features.size()>=count: break
			var size:=Vector2i(rng.randi_range(5,8),2) if low else Vector2i(rng.randi_range(7,9),4)
			var rect:=Rect2i(Vector2i(rng.randi_range(2,side-2-size.x),rng.randi_range(5 if low else 6,side-2-size.y)),size)
			if not dry(rect): continue
			features.append(rect)
			forbid(rect.grow(1))
			for y in range(rect.position.y,rect.end.y):
				for x in range(rect.position.x,rect.end.x):
					opaque[Vector2i(x,y)]=true
					terrain[y][x]=1
	return ridges.size()>=2*density and cliffs.size()>=3*density

# Attach each piece along an edge, with a staggered crest instead of a straight wall.
func spur(parent:Rect2i,size:Vector2i) -> Rect2i:
	var pos:=parent.position
	var direction:=1 if rng.randi()%2 else -1
	if rng.randi()%2:
		pos.x+=parent.size.x if direction>0 else -size.x
		pos.y+=rng.randi_range(1-size.y,parent.size.y-1)
	else:
		pos.x+=direction*rng.randi_range(1,mini(size.x,parent.size.x)-2)
		pos.y+=parent.size.y if rng.randi()%2 else -size.y
	return Rect2i(pos,size)

func place_rock(area:Rect2i,low:bool) -> void:
	if low: cliffs.append(area)
	else: ridges.append(area)
	forbid(area)
	grid.fill_solid_region(area)
	for y in range(area.position.y,area.end.y):
		for x in range(area.position.x,area.end.x):
			opaque[Vector2i(x,y)]=true
			terrain[y][x]=1

func mountain_ranges() -> bool:
	var peaks:=rng.randi_range(2,4)*density
	var shelves:=rng.randi_range(3,5)*density
	if biome==2:
		peaks+=density
		shelves+=density
	elif biome==4:
		peaks=2*density
		shelves=3*density
	var area:=Rect2i(2,6,side-4,side-8)
	# Commit a new range only after finding room for two touching peaks.
	for attempt in 300*density:
		if ridges.size()>=peaks: break
		var base:=Rect2i(rng.randi_range(2,side-11),rng.randi_range(6,side-6),rng.randi_range(7,9),4)
		if not dry(base): continue
		var length:=mini(peaks-ridges.size(),rng.randi_range(2,4))
		if length<2: break
		if peaks-ridges.size()==length+1: length+=1
		for part in length-1:
			var next:=Rect2i()
			for trial in 12:
				var candidate:=spur(base,Vector2i(rng.randi_range(7,9),4))
				if area.encloses(candidate) and dry(candidate):
					next=candidate
					break
			if not next.has_area(): break
			if part==0: place_rock(base,false)
			place_rock(next,false)
			base=next
	if ridges.size()<2*density: return false
	# Low ledges follow the mountains. Keep the existing stone gateposts intact.
	for attempt in 300*density:
		if cliffs.size()>=shelves: break
		var next:=spur(ridges[rng.randi()%ridges.size()],Vector2i(rng.randi_range(5,8),2))
		if area.encloses(next) and dry(next): place_rock(next,true)
	ridges.sort_custom(func(a,b):return a.end.y<b.end.y)
	return cliffs.size()>=3*density

func forbid(r:Rect2i) -> void:
	for y in range(r.position.y,r.end.y):
		for x in range(r.position.x,r.end.x):
			reserved[Vector2i(x,y)]=true

func road(path:Array[Vector2i]) -> void:
	trails.append(path)
	# Both overland routes get a five-cell clearance. Mine tracks stay narrower.
	var margin:=2 if clustered and trails.size()<=2 else 1
	for c in path: forbid(Rect2i(c,Vector2i.ONE).grow(margin))

func roads() -> bool:
	grid.clear()
	grid.region=Rect2i(0,0,side,side)
	grid.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
	grid.update()
	for y in side:
		for x in side:
			var pos:=Vector2i(x,y)
			if terrain[y][x] or x<2 or x>side-3 or y<3 or y>side-3:
				grid.set_point_solid(pos)
			else:
				grid.set_point_weight_scale(pos,1.5+noise.get_noise_2d(x,y)*.65)
	for rect in footprints:
		grid.fill_solid_region(rect)
		forbid(rect.grow(1))
	for pos:Vector2i in water:
		for d:Vector2i in DIRS: grid.set_point_solid(pos+d)
	main_path=grid.get_id_path(blue.gate,red.gate)
	if main_path.is_empty(): return false
	# Force a second corridor around the middle section of the main trail.
	var cuts:Array[Vector2i]=[]
	for c in main_path:
		if c.distance_to(blue.gate)<10 or c.distance_to(red.gate)<10: continue
		for dy in range(-4,5):
			for dx in range(-4,5):
				var v:=c+Vector2i(dx,dy)
				if grid.region.has_point(v) and not grid.is_point_solid(v):
					cuts.append(v)
					grid.set_point_solid(v)
	flank_path=grid.get_id_path(blue.gate,red.gate)
	for v in cuts: grid.set_point_solid(v,false)
	if flank_path.is_empty() or cuts.is_empty(): return false
	if clustered:
		# Feather just the two main roads. Protect the shore and existing plots.
		for path in [flank_path,main_path]:
			var strength:=.23 if path==main_path else .17
			for c:Vector2i in path:
				for d:Vector2i in DIRS:
					var edge:=c+d
					if not terrain[edge.y][edge.x] and not reserved.has(edge):
						shoulders[edge]=strength
	road(main_path)
	road(flank_path)
	var entrances:Array[Vector2i]=[]
	for m in mines: entrances.append(m+MINE_GATE)
	if bridge.has_area():
		for d in [-3,3]: entrances.append(bridge.get_center()+Vector2i(d,0))
	for end in entrances:
		# Connect to the existing trail network instead of painting parallel cart tracks.
		var start:=blue.gate
		for trail in trails:
			for v:Vector2i in trail:
				if end.distance_squared_to(v)<end.distance_squared_to(start): start=v
		var path:=grid.get_id_path(start,end)
		if path.is_empty(): return false
		road(path)
	return true

func plant(v:Vector2i) -> void:
	trees.append(v)
	var autumn:=noise.get_noise_2d(v.x+100,v.y)>.17
	var mix: Array=[0,1,1,2,2,3,4,4,4] if autumn else [0,0,0,1,1,1,2,3,3]
	var kind:int=mix[rng.randi()%mix.size()]
	varieties.append(1 if biome in [1,3] and kind!=4 else kind)
	footprints.append(Rect2i(v,TREE_SIZE))
	forbid(Rect2i(v,TREE_SIZE))

func clear_of_roads(v:Vector2i) -> bool:
	for d in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
		if reserved.has(v+d) or water.has(v+d): return false
	return true

# Grow irregular, connected 2x2 tree footprints. Use a private frontier for
# each grove so a failed start never leaves an isolated tree behind.
func grove(root:Vector2i,limit:int) -> void:
	var fringe:=[root]
	var visited:={root:true}
	var patch:Array[Vector2i]=[]
	while fringe and patch.size()<limit:
		var index:=rng.randi()%fringe.size()
		var cell:Vector2i=fringe[index]
		fringe[index]=fringe.back()
		fringe.pop_back()
		if not bounds.encloses(Rect2i(cell,TREE_SIZE)) or not clear_of_roads(cell): continue
		patch.append(cell)
		for d:Vector2i in DIRS:
			var neighbor:=cell+d*2
			if visited.has(neighbor): continue
			visited[neighbor]=true
			fringe.append(neighbor)
	if patch.size()>=8 and (patch.size()==limit or limit-patch.size()>=8):
		for cell in patch: plant(cell)

func grow_woods() -> void:
	var target:int=[172,218,154,162,136][biome]*density
	var half:=side/2
	for attempt in 320*density:
		var remaining:=target-trees.size()
		if remaining<=0: break
		var root:Vector2i
		if attempt%3==0:
			# Tie some of the woodland to the foot of a range.
			var peak:=ridges[rng.randi()%ridges.size()]
			root=Vector2i(peak.get_center().x,peak.end.y if rng.randi()%2 else peak.position.y-2)
		else:
			var quadrant:=Vector2i(attempt%2,(attempt/2)%2)
			root=quadrant*half+Vector2i(rng.randi_range(1,half-3),rng.randi_range(2,half-3))
		if not clear_of_roads(root): continue
		var count:=rng.randi_range(18,34)
		if remaining-count<8: count=remaining
		grove(root,count)

func forest() -> void:
	forbid(blue.yard)
	forbid(red.yard)
	var seeds:Array[Vector2i]=[]
	for i in 34*density:
		seeds.append(Vector2i(rng.randi_range(1,side-3),rng.randi_range(2,side-3)))
	for i in 3200*density:
		if trees.size()>=[172,218,154,162,136][biome]*density: break
		var root:=seeds[rng.randi()%seeds.size()]
		var v:=root+Vector2i(rng.randi_range(-4,4),rng.randi_range(-4,4))
		if i%3==0:
			v=Vector2i(rng.randi_range(1,side-3),rng.randi_range(2,side-3))
			if i%2==0: v.x=1 if rng.randi()%2 else side-3
			else: v.y=2 if rng.randi()%2 else side-3
		if not bounds.encloses(Rect2i(v,TREE_SIZE)) or not clear_of_roads(v): continue
		plant(v)

func connected() -> bool:
	# Validate the actual obstacle footprints, including room for both future farms.
	for r in footprints: grid.fill_solid_region(r)
	if trees.size()<135*density: return false
	for m in mines:
		if grid.get_id_path(blue.gate,m+MINE_GATE).is_empty(): return false
	if sheltered:
		for home in [blue,red]:
			var away:Village=red if home==blue else blue
			var front:=Rect2i(home.entrance,Vector2i(5,3))
			var lane:=Rect2i(home.alley,Vector2i(5,3))
			# A path that merely reaches the edge of the woods could be
			# a dead end in the hills. Check all the way to the other town.
			for mouth in [front,lane]:
				grid.fill_solid_region(mouth)
				if grid.get_id_path(home.gate,away.gate).is_empty(): return false
				grid.fill_solid_region(mouth,false)
			grid.fill_solid_region(front)
			grid.fill_solid_region(lane)
			var outside:Vector2i=home.local_site(4,-12,1)
			if grid.get_id_path(outside,away.gate).is_empty(): return false
			grid.fill_solid_region(front,false)
			grid.fill_solid_region(lane,false)
	return not grid.get_id_path(blue.gate,red.gate).is_empty()

# Preserve the old seed rejection sequence for saved worlds and map codes.
# These temporary samples only check road separation. No tile is reserved.
func routes_have_space() -> bool:
	var edges:Array[Vector2i]=[]
	var bends:Array[Vector2i]=[]
	for path:Array[Vector2i] in [main_path,flank_path]:
		var best:=INF
		var edge:=NONE
		var bend:=NONE
		for i in range(5,path.size()-5):
			var c:Vector2i=path[i]
			if c.distance_to(blue.gate)<10 or c.distance_to(red.gate)<10: continue
			if sheltered and (blue.yard.has_point(c) or red.yard.has_point(c)): continue
			for d:Vector2i in DIRS:
				var spot:=c+d
				if grid.is_point_solid(spot) or terrain[spot.y][spot.x] or spot in path: continue
				if bridge.has_area() and bridge.grow(2).has_point(spot): continue
				if not edges.is_empty() and spot.distance_to(edges[0])<10: continue
				var score:=absf(i-(path.size()-1)*.5)+absf(spot.distance_to(blue.gate)-spot.distance_to(red.gate))*.3
				score+=maxi(0,7-spot.y)*2+(0 if d==Vector2i.UP else 1)
				if score>=best: continue
				for sign_value:int in [-1,1]:
					var turn:=path[i+4*sign_value]
					if turn.distance_to(spot)<3.5 or turn.distance_to(spot)>6: continue
					if not edges.is_empty() and (turn.distance_to(edges[0])<7 or spot.distance_to(bends[0])<7): continue
					if bridge.has_area() and bridge.grow(1).has_point(turn): continue
					edge=spot
					bend=turn
					best=score
					break
		if edge==NONE: return false
		edges.append(edge)
		bends.append(bend)
	return true

func decorate() -> void:
	for i in 280*density:
		var p:=Vector2i(rng.randi_range(1,side-3),rng.randi_range(2,side-3))
		if not clear_of_roads(p): continue
		if rocks.size()<16*density and i%3==0:
			rocks.append(p)
			forbid(Rect2i(p,TREE_SIZE))
		else: grass.append(p)
