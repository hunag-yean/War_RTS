extends RefCounted
## Fixed simulation clock. Positions, hits and group orders never depend on the camera.
const Flow = preload("res://flow_field.gd")
const TICK := 0.05
const STRIDE := 6
const TYPES := [
	["guard","ranger","rider","elite","hero","cleric","worker","catapult"],
	["raider","spear","cyclops","elite","hero","shaman","worker","catapult"]
]
# HP, damage, reach (grid steps), ticks between attacks, ticks to release.
const STATS := [
	[160, 19, 1, 19, 7], [78, 17, 5, 23, 7], [138, 24, 1, 19, 7],
	[170, 29, 1, 22, 7], [196, 31, 1, 21, 7], [83, 15, 4, 20, 7],
	[71, 10, 1, 20, 7], [112, 40, 7, 41, 7]
]
enum Mode { HOLD, MOVE, ASSAULT, FOCUS, HUNT }
enum Shape { BLOCK, LINE, WEDGE }
enum Outcome { PLAYING, WON, LOST, DRAW }

class Command:
	var mode: int
	var path: Flow
	var slots := {}
	var radius := 0
	var target := -1
	func _init(kind: int, route: Flow = null) -> void:
		mode = kind
		path = route

class Soldier:
	var id: int
	var ally: bool
	var role: int
	var sprite: String
	var hp: int
	var max_hp: int
	var damage: int
	var reach: int
	var period: int
	var windup: int
	var cell: Vector2i
	var dest: Vector2i
	var heading: int
	var command := Command.new(Mode.HOLD)
	var target := -1
	var hit_at := -1
	var ready_at := 0
	var swings := 0
	var brace_tick := -1
	var animation_end := 0
	var death_tick := -1
	var flash_until := -1
	var blocked := 0

	func _init(index: int, friendly: bool, east: bool, pos: Vector2i, kind: int) -> void:
		id = index
		ally = friendly
		role = kind
		sprite = ("red_" if east else "blue_") + TYPES[int(east)][kind]
		cell = pos
		dest = pos
		heading = 4 if east else 0
		var stats: Array = STATS[kind]
		max_hp = stats[0]
		hp = max_hp
		damage = stats[1]
		reach = stats[2]
		period = stats[3]
		windup = stats[4]
		if east and kind in [2,3]:
			windup = 10
			period += 4
			damage += 6

	func face(delta: Vector2i) -> void:
		if delta != Vector2i.ZERO:
			heading = posmod(roundi(Vector2(delta).angle() / (PI / 4.0)), 8)

	func assign(order: Command) -> void:
		command = order
		brace_tick = -1
		blocked = 0
		target = -1
		hit_at = -1
		animation_end = 0

var troops: Array[Soldier] = []
var board: Flow
var pursuit: Array[Flow] = []
var time := 0
var started := false
var result := Outcome.PLAYING
var friendly_count: int
var enemy_count: int
var shots: Array[Dictionary] = []
var hits: Array[Dictionary] = []
var last_order: Command
var stand := Command.new(Mode.HOLD)
var hunt := Command.new(Mode.HUNT)

func _init(terrain: Array, size: int, red: bool) -> void:
	board = Flow.new(terrain)
	pursuit = [new_path(), new_path()]
	friendly_count = size
	enemy_count = size
	for friendly in [true, false]:
		var east: bool = red if friendly else not red
		var cells := Flow.formation(size, east)
		for i in size:
			var kind := (i + 3 * floori(i / 8.0)) % 8
			troops.append(Soldier.new(troops.size(), friendly, east, cells[i], kind))

func new_path() -> Flow:
	return Flow.new(board.terrain, board.edges)

func valid(id: int, ally: bool) -> bool:
	return id >= 0 and id < troops.size() and troops[id].ally == ally and troops[id].hp > 0

func friendly(ids: Array) -> Array[int]:
	var found: Array[int] = []
	for id: int in ids:
		if valid(id, true) and not found.has(id):
			found.append(id)
	return found

func hold(ids: Array) -> void:
	if result != Outcome.PLAYING:
		return
	for id in friendly(ids):
		started = true
		troops[id].assign(stand)
		troops[id].brace_tick = time

# Rank reachable cells in local coordinates. The front faces the destination.
func deploy(order: Command, ids: Array[int], shape: int) -> void:
	var origin := Vector2.ZERO
	var taken := {}
	for u in troops:
		if ids.has(u.id):
			origin += Vector2(u.dest)
		elif u.hp > 0:
			taken[u.dest] = true
	var center := order.path.goal
	var aim := Vector2(center) - origin / ids.size()
	var axis := Vector2i.RIGHT if aim.x >= 0 else Vector2i.LEFT
	if absf(aim.y) > absf(aim.x):
		axis = Vector2i.DOWN if aim.y > 0 else Vector2i.UP
	var ranks := {}
	var depth := sqrt(float(ids.size())) * 0.45
	for p: Vector2i in board.edges:
		var cost := order.path.distance_at(p)
		if cost == Flow.INF_COST or taken.has(p):
			continue
		var d := p - center
		var front := d.x * axis.x + d.y * axis.y
		var side := absi(d.y * axis.x - d.x * axis.y)
		var score := float(maxi(absi(front), side)) + 0.01 * (d.length_squared())
		if shape == Shape.LINE:
			score = absi(front) * 5.0 + side
		elif shape == Shape.WEDGE:
			score = absf(front + side - depth) * 2.0 + side
		# Discourage ranks split across banks or through a forest.
		ranks[p] = score + 4.0 * (cost - maxi(absi(d.x), absi(d.y)))
	var candidates := ranks.keys()
	candidates.sort_custom(func(a, b): return ranks[a] < ranks[b])
	for i in mini(ids.size(), candidates.size()):
		order.slots[candidates[i]] = true
		order.radius = maxi(order.radius, order.path.distance_at(candidates[i]))

func issue(ids: Array, cell: Vector2i, mode: int, shape := Shape.BLOCK, target := -1) -> bool:
	if result != Outcome.PLAYING or mode not in [Mode.MOVE, Mode.ASSAULT, Mode.FOCUS]:
		return false
	var members := friendly(ids)
	if members.is_empty() or not board.open(cell):
		return false
	var order := Command.new(mode, new_path())
	if mode == Mode.FOCUS:
		if not valid(target, false):
			return false
		order.target = target
		cell = troops[target].cell
	order.path.order(cell)
	if mode != Mode.FOCUS:
		deploy(order, members, shape)
		if order.slots.is_empty():
			return false
	for id in members:
		troops[id].assign(order)
	last_order = order
	started = true
	return true

func advance() -> void:
	if result != Outcome.PLAYING or not started:
		return
	time += 1
	while not hits.is_empty() and time - hits[0].tick > 11:
		hits.pop_front()
	# Resolve all hits due together before removing casualties.
	var damage := {}
	for u in troops:
		if u.hp <= 0 or u.hit_at != time or not valid(u.target, not u.ally):
			continue
		var victim := troops[u.target]
		if u.reach == 1:
			if board.can_step(u.cell, victim.cell):
				damage[victim.id] = damage.get(victim.id, 0) + u.damage
		else:
			var travel := maxi(3, ceili(Vector2(u.cell).distance_to(Vector2(victim.cell)) * 1.35))
			shots.append({"from": u.cell, "target": victim.id, "damage": u.damage,
				"role": u.role, "start": time, "end": time + travel})
	for i in range(shots.size()-1, -1, -1):
		var shot := shots[i]
		if shot.end <= time:
			damage[shot.target] = damage.get(shot.target, 0) + shot.damage
			shots.remove_at(i)
	for id: int in damage:
		var victim := troops[id]
		if victim.hp <= 0:
			continue
		victim.hp = maxi(0, victim.hp - damage[id])
		victim.flash_until = time + 3
		hits.append({"id": id, "tick": time, "damage": damage[id]})
		if victim.hp == 0:
			victim.death_tick = time
			victim.assign(stand)
			if victim.ally:
				friendly_count -= 1
			else:
				enemy_count -= 1
	if friendly_count == 0 or enemy_count == 0:
		if friendly_count == enemy_count:
			result = Outcome.DRAW
		else:
			result = Outcome.WON if friendly_count else Outcome.LOST
		shots.clear()
		return
	if (time - 1) % STRIDE == 0:
		plan_stride()

func in_range(u: Soldier, v: Soldier) -> bool:
	if u.reach == 1:
		return board.can_step(u.cell, v.cell)
	return (u.cell - v.cell).length_squared() <= u.reach * u.reach

func acquire(u: Soldier, opponents: Array[Soldier]) -> int:
	if u.command.mode == Mode.FOCUS:
		return u.command.target if in_range(u, troops[u.command.target]) else -1
	if valid(u.target, not u.ally) and in_range(u, troops[u.target]):
		return u.target
	var closest := -1
	var minimum := 999999
	for v in opponents:
		var d := (u.cell - v.cell).length_squared()
		if d < minimum and in_range(u, v):
			minimum = d
			closest = v.id
	return closest

func plan_stride() -> void:
	var occupied := {}
	var crossings := {}
	var allies: Array[Soldier] = []
	var enemies: Array[Soldier] = []
	var ally_cells: Array[Vector2i] = []
	var enemy_cells: Array[Vector2i] = []
	for u in troops:
		if u.hp <= 0:
			continue
		u.cell = u.dest
		occupied[u.cell] = u
		if u.ally:
			allies.append(u)
			ally_cells.append(u.cell)
		else:
			enemies.append(u)
			enemy_cells.append(u.cell)
			if time >= 60:
				u.command = hunt
	pursuit[0].integrate(ally_cells)
	pursuit[1].integrate(enemy_cells)
	var arrivals := {}
	var movers: Array[Soldier] = []
	var paths := {}
	for u in troops:
		if u.hp <= 0 or u.animation_end > time:
			continue
		var cmd := u.command
		if cmd.mode == Mode.FOCUS:
			if valid(cmd.target, false):
				cmd.path.order(troops[cmd.target].cell)
			else:
				u.assign(stand)
				cmd = stand
		if cmd.mode != Mode.MOVE or cmd.slots.has(u.cell):
			var target := acquire(u, enemies if u.ally else allies)
			if target >= 0:
				u.target = target
				u.face(troops[target].cell - u.cell)
				if time >= u.ready_at:
					u.swings += 1
					u.hit_at = time + u.windup
					u.ready_at = time + u.period
					u.animation_end = time + (22 if u.windup == 10 else 15)
				continue
		u.target = -1
		if cmd.mode == Mode.HOLD:
			continue
		var field := pursuit[int(u.ally)]
		if cmd.mode == Mode.HUNT or (cmd.mode == Mode.ASSAULT and field.distance_at(u.cell) <= 6):
			paths[u.id] = field
		elif cmd.slots.has(u.cell):
			continue
		else:
			paths[u.id] = cmd.path
		movers.append(u)
	movers.sort_custom(func(a, b): return paths[a.id].distance_at(a.cell) < paths[b.id].distance_at(b.cell))
	for u in movers:
		var path: Flow = paths[u.id]
		var slots := u.command.slots if path == u.command.path else {}
		if not slots.is_empty() and path.distance_at(u.cell) <= u.command.radius + 3:
			if not arrivals.has(u.command):
				arrivals[u.command] = rank_routes(u.command, occupied)
			var routes: Dictionary = arrivals[u.command]
			if routes.has(u.cell):
				if not step_rank(u, routes, occupied, crossings):
					u.blocked += 1
				continue
		var dest := path.downhill(u.cell, occupied, crossings)
		if dest == u.cell and u.blocked % 4 == 1:
			dest = path.detour(u.cell, occupied, crossings, slots, 1)
		if dest == u.cell:
			u.blocked += 1
			if u.blocked >= 35 and u.command.mode == Mode.MOVE:
				u.assign(stand)
			continue
		reserve(u, dest, occupied, crossings)

func reserve(u: Soldier, dest: Vector2i, occupied: Dictionary, crossings: Dictionary) -> void:
	u.blocked = 0
	occupied.erase(u.cell)
	occupied[dest] = u
	crossings[u.cell + dest] = true
	u.dest = dest
	u.face(dest - u.cell)

# One reverse search per arriving squad, seeded by the unfilled ranks.
# Propagate vacancies through settled soldiers so the front row can make room.
func rank_routes(cmd: Command, occupied: Dictionary) -> Dictionary:
	var queue: Array[Vector2i] = []
	var routes := {}
	for p: Vector2i in cmd.slots:
		if not occupied.has(p):
			queue.append(p)
			routes[p] = p
	var front := 0
	while front < queue.size():
		var a := queue[front]
		front += 1
		for b: Vector2i in board.edges[a]:
			if routes.has(b) or cmd.path.distance_at(b) > cmd.radius + 5:
				continue
			if cmd.slots.has(b) and not cmd.slots.has(a):
				continue
			var occupant: Soldier = occupied.get(b)
			if occupant and (occupant.command != cmd or occupant.animation_end > time or occupant.cell != b):
				continue
			routes[b] = a
			queue.append(b)
	return routes

func step_rank(u: Soldier, routes: Dictionary, occupied: Dictionary, crossings: Dictionary) -> bool:
	var dest: Vector2i = routes[u.cell]
	if dest == u.cell or crossings.has(u.cell + dest):
		return false
	var ahead: Soldier = occupied.get(dest)
	if ahead:
		# Only shift completed ranks. Approaching troops take their own turn.
		if ahead.cell != dest or not u.command.slots.has(dest) or not step_rank(ahead, routes, occupied, crossings):
			return false
	reserve(u, dest, occupied, crossings)
	return true
