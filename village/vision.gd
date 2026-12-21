extends RefCounted
## Shared player sight. Cache rays relative to each observer, not the current map.
const Map=preload("res://wilderness.gd")
const SOLDIER_RADIUS:=10
const TOWER_RADIUS:=3*SOLDIER_RADIUS
var side:int
var current:=PackedByteArray()
var explored:=PackedByteArray()
var rays:Dictionary={}
var stamps:Dictionary={}
var sources:Dictionary={}
var terrain:Dictionary
var opaque:Dictionary
var revision:=0
var discovered:=0

func _init(land:Map) -> void:
	side=land.side
	terrain=land.opaque
	opaque=terrain
	current.resize(side*side)
	explored.resize(side*side)

func percent() -> int:
	return floori(discovered*100./explored.size())

func visible(c:Vector2i) -> bool:
	return c.x>=0 and c.y>=0 and c.x<side and c.y<side and current[c.x+c.y*side]!=0

func sees(rect:Rect2i) -> bool:
	if rect.size==Vector2i.ONE: return visible(rect.position)
	for y in range(rect.position.y,rect.end.y):
		for x in range(rect.position.x,rect.end.x):
			if current[x+y*side]: return true
	return false

func circle(radius:int) -> Array:
	if rays.has(radius): return rays[radius]
	# Trace to the square perimeter, clipping at the circular sight radius.
	var pattern:=[]
	for end in range(-radius,radius+1):
		for edge:Vector2i in [Vector2i(end,radius),Vector2i(end,-radius),Vector2i(radius,end),Vector2i(-radius,end)]:
			var line:Array[Vector2i]=[]
			for i in range(1,radius+1):
				var delta:=Vector2i((Vector2(edge)*i/radius).round())
				if delta.length_squared()>radius*radius: break
				line.append(delta)
			pattern.append(line)
	rays[radius]=pattern
	return pattern

func stamp(source:Vector3i,terrain_blocks:=true) -> PackedInt32Array:
	var center:=Vector2i(source.x,source.y)
	# A tower in open country needs no ray tracing. Visit each cell just once.
	var indices:=PackedInt32Array()
	if not terrain_blocks and is_same(opaque,terrain):
		var radius:=source.z
		for y in range(maxi(0,center.y-radius),mini(side,center.y+radius+1)):
			var dy:=y-center.y
			var span:=floori(sqrt(radius*radius-dy*dy))
			for x in range(maxi(0,center.x-span),mini(side,center.x+span+1)):
				indices.append(y*side+x)
		return indices
	indices.append(center.y*side+center.x)
	for ray in circle(source.z):
		for d:Vector2i in ray:
			var pos:=center+d
			if pos.x<0 or pos.x>=side or pos.y<0 or pos.y>=side: break
			indices.append(pos.x+pos.y*side)
			if opaque.has(pos) and (terrain_blocks or not terrain.has(pos)): break
	return indices

# Keys encode center and radius. The value says whether rock blocks the view.
func update(observers:Dictionary) -> void:
	if observers==sources: return
	revision+=1
	current.fill(0)
	# Retain only active stamps so scouting never grows the cache indefinitely.
	var active:Dictionary={}
	for source:Vector3i in observers:
		var terrain_blocks:bool=observers[source]
		if stamps.has(source) and sources.get(source)==terrain_blocks:
			active[source]=stamps[source]
		else:
			active[source]=stamp(source,terrain_blocks)
		for index:int in active[source]:
			current[index]=1
			if not explored[index]:
				explored[index]=1
				discovered+=1
	sources=observers
	stamps=active
