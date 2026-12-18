extends RefCounted
## One immutable grid topology per battle. All squads reuse its legal edges.
const INF_COST := 999999
const STEPS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP,
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]
var width: int
var height: int
var terrain: Array
var edges: Dictionary
var cost := PackedInt32Array()
var goal := Vector2i(-1, -1)
var builds := 0
var queue: Array[Vector2i] = []
var front := 0

func _init(board: Array, shared_edges := {}) -> void:
	terrain = board
	width = terrain[0].size()
	height = terrain.size()
	cost.resize(width * height)
	cost.fill(INF_COST)
	edges = shared_edges
	if not edges.is_empty():
		return
	for y in height:
		for x in width:
			var cell := Vector2i(x, y)
			rebuild_edges(cell)

func rebuild_edges(cell:Vector2i) -> void:
	if not open(cell):
		edges.erase(cell)
		return
	var neighbors:Array[Vector2i]=[]
	for delta:Vector2i in STEPS:
		if can_step(cell,cell+delta): neighbors.append(cell+delta)
	edges[cell]=neighbors

func open(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height and terrain[p.y][p.x] == 0

func distance_at(p: Vector2i) -> int:
	if not open(p): return INF_COST
	var index:=p.x + width * p.y
	if cost[index]==INF_COST and front<queue.size(): expand_to(index)
	return cost[index]

func can_step(a: Vector2i, b: Vector2i) -> bool:
	if not open(b) or not open(a) or (a-b).length_squared() > 2:
		return false
	if a.x == b.x or a.y == b.y:
		return true
	return open(Vector2i(a.x,b.y)) and open(Vector2i(b.x,a.y))

func order(p: Vector2i) -> bool:
	if not open(p):
		return false
	if p != goal:
		integrate([p])
	return true

# Seeding all opponents at zero gives the army a single pursuit field.
func integrate(sources: Array[Vector2i]) -> void:
	goal = sources[0] if sources.size() == 1 else Vector2i(-1, -1)
	builds += 1
	cost.fill(INF_COST)
	queue = sources.duplicate()
	front = 0
	for p in sources:
		cost[p.x + p.y * width] = 0

# Expand only as far as a caller needs. Each next query resumes the same BFS.
# Distant troops can share the field without paying a full flood for every local swing.
func expand_to(target:int) -> void:
	while front < queue.size() and cost[target]==INF_COST:
		var a := queue[front]
		front += 1
		var step_cost := cost[a.x + a.y * width] + 1
		for b: Vector2i in edges[a]:
			var index := b.x + b.y * width
			if cost[index] > step_cost:
				cost[index] = step_cost
				queue.push_back(b)

func downhill(a: Vector2i, occupied: Dictionary, crossings: Dictionary) -> Vector2i:
	var best := a
	var current := distance_at(a)
	var best_score := INF_COST
	if current == INF_COST or current == 0:
		return a
	for b: Vector2i in edges[a]:
		if occupied.has(b) or crossings.has(a+b):
			continue
		var dist := distance_at(b)
		if dist > current or (dist == current and (goal.x < 0 or (b-goal).length_squared() >= (a-goal).length_squared())):
			continue
		var score := dist * (width * width + height * height) + (b-goal).length_squared()
		if score < best_score:
			best_score = score
			best = b
	return best

# Find the first step around stationary troops when a gradient is blocked.
# Stop when the route reaches a free formation slot or a lower distance.
func detour(start: Vector2i, occupied: Dictionary, crossings: Dictionary, slots: Dictionary, reach: int) -> Vector2i:
	var queue: Array[Vector2i] = [start]
	var via := {start: start}
	var front := 0
	while front < queue.size() and front<300:
		var a := queue[front]
		front += 1
		for b: Vector2i in edges[a]:
			if occupied.has(b) or via.has(b) or (a == start and crossings.has(a+b)):
				continue
			via[b] = b if a == start else via[a]
			if slots.has(b) or (slots.is_empty() and distance_at(b) <= reach):
				return via[b]
			queue.push_back(b)
	return start
