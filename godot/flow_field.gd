extends RefCounted
## A uniform-time grid. Each order builds one reverse integration field.
## Agents share the gradient, and reserve cells in front-to-back order.

const INF_COST := 999999
const STEPS := [Vector2i.RIGHT, Vector2i.DOWN, Vector2i.LEFT, Vector2i.UP,
	Vector2i(1, 1), Vector2i(-1, 1), Vector2i(-1, -1), Vector2i(1, -1)]
var width: int
var height: int
var terrain: Array
var cost := PackedInt32Array()
var goal := Vector2i(-1, -1)
var builds := 0

func _init(board: Array) -> void:
	terrain = board
	width = terrain[0].size()
	height = terrain.size()
	cost.resize(width * height)
	cost.fill(INF_COST)

func open(p: Vector2i) -> bool:
	return p.x >= 0 and p.y >= 0 and p.x < width and p.y < height and terrain[p.y][p.x] == 0

func distance_at(p: Vector2i) -> int:
	return cost[p.x + width * p.y] if open(p) else INF_COST

func can_step(a: Vector2i, b: Vector2i) -> bool:
	if not open(b) or not open(a) or (a-b).length_squared() > 2:
		return false
	if a.x == b.x or a.y == b.y:
		return true
	return open(Vector2i(a.x,b.y)) and open(Vector2i(b.x,a.y))

func order(p: Vector2i) -> bool:
	if not open(p):
		return false
	if p == goal:
		return true
	goal = p
	builds += 1
	cost.fill(INF_COST)
	cost[p.x + width * p.y] = 0
	var queue: Array[Vector2i] = [p]
	var front := 0
	while front < queue.size():
		var a := queue[front]
		front += 1
		var next := distance_at(a) + 1
		for step: Vector2i in STEPS:
			var b := a + step
			if can_step(a,b) and distance_at(b) > next:
				cost[b.x + width * b.y] = next
				queue.push_back(b)
	return true

func downhill(a: Vector2i, occupied: Dictionary, crossings: Dictionary) -> Vector2i:
	var best := a
	var best_dist := distance_at(a)
	var best_score := INF_COST
	if best_dist == INF_COST:
		return a
	for step: Vector2i in STEPS:
		var b := a + step
		if occupied.has(b) or crossings.has(a+b) or not can_step(a,b):
			continue
		var dist := distance_at(b)
		if dist > best_dist or (dist == best_dist and (b-goal).length_squared() >= (a-goal).length_squared()):
			continue
		var score := dist * width * height + (b-goal).length_squared()
		if score < best_score:
			best_score = score
			best = b
	return best

func advance(cells: Array[Vector2i]) -> Array[Vector2i]:
	var result := cells.duplicate()
	var filled := {}
	var crossings := {}
	var indices := range(cells.size())
	for cell in cells:
		filled[cell] = true
	indices.sort_custom(func(i, j): return distance_at(cells[i]) < distance_at(cells[j]))
	for i: int in indices:
		var a := cells[i]
		var b := downhill(a, filled, crossings)
		if a == b:
			continue
		filled.erase(a)
		filled[b] = true
		crossings[a+b] = true
		result[i] = b
	return result

static func formation(count: int, east_bank: bool) -> Array[Vector2i]:
	var positions: Array[Vector2i] = []
	for i in count:
		var a := Vector2i(1+i%8,6+floori(i/8.0))
		if count == 12:
			a = Vector2i(2+2*(i%4),9+3*floori(i/4.0))
		elif count == 48:
			a.y = 6+2*floori(i/8.0)
		if east_bank:
			a.x = 39-a.x
		positions.append(a)
	return positions
