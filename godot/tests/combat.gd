extends SceneTree
const Battle = preload("res://battle.gd")
const BOARD = preload("res://world/terrain.json")
var failed := false

func check(ok: bool, label: String) -> void:
	if not ok:
		failed = true
		push_error(label)

func duel(role: int, distance: int) -> Battle:
	var b := Battle.new(BOARD.data, 1, false)
	b.troops[0] = Battle.Soldier.new(0,true,false,Vector2i(3,6),role)
	b.troops[1] = Battle.Soldier.new(1,false,true,Vector2i(3+distance,6),0)
	b.started = true
	return b

func run_until(b: Battle, tick: int) -> void:
	while b.time < tick and b.result == Battle.Outcome.PLAYING:
		b.advance()

func timing() -> void:
	var b := duel(0,1)
	var defender := b.troops[1]
	var attacker := b.troops[0]
	run_until(b,7)
	check(defender.hp == defender.max_hp and attacker.target == 1,"no damage during wind-up")
	run_until(b,8)
	check(defender.hp == defender.max_hp-attacker.damage,"melee release")
	run_until(b,attacker.ready_at-1)
	check(defender.hp == defender.max_hp-attacker.damage,"cooldown")
	b = duel(1,4)
	defender = b.troops[1]
	run_until(b,7)
	b.hold([0])
	run_until(b,18)
	check(defender.hp == defender.max_hp and b.shots.is_empty(),"interrupt before release")
	b = duel(1,4)
	defender = b.troops[1]
	run_until(b,8)
	check(defender.hp == defender.max_hp and b.shots.size()==1,"arrow has travel time")
	var impact: int = b.shots[0].end
	b.hold([0])
	run_until(b,impact)
	check(defender.hp == defender.max_hp-b.troops[0].damage and b.shots.is_empty(),"released shot persists")
	b = duel(0,3)
	run_until(b,30)
	check(b.troops[0].cell == Vector2i(3,6) and b.hits.is_empty(),"hold does not pursue")
	b = duel(0,1)
	for u in b.troops:
		u.hp = 1
	run_until(b,8)
	check(b.result==Battle.Outcome.DRAW and b.friendly_count==0 and b.enemy_count==0,"simultaneous casualties")
	check(not b.issue([0],Vector2i(5,5),Battle.Mode.MOVE),"ended match rejects commands")

func orders() -> void:
	var b := Battle.new(BOARD.data,12,false)
	var north := [0,1,2,3]
	var south := [8,9,10,11]
	check(not b.issue([12],Vector2i(5,5),Battle.Mode.MOVE),"reject opponent commands")
	check(not b.issue(north,Vector2i(5,5),Battle.Mode.FOCUS,0,4),"no friendly fire")
	check(not b.started,"invalid order does not start battle")
	check(b.issue(north,Vector2i(16,6),Battle.Mode.MOVE,Battle.Shape.LINE),"first group")
	var path := b.last_order
	check(not b.issue(north,Vector2i(19,11),Battle.Mode.MOVE) and b.last_order==path,"invalid ground preserves order")
	b.issue(south,Vector2i(16,17),Battle.Mode.MOVE,Battle.Shape.WEDGE)
	run_until(b,31)
	check(b.troops[0].command==path and b.troops[8].command==b.last_order,"two orders at once")
	check(b.troops[0].cell.y<b.troops[8].cell.y and b.troops[4].cell==Vector2i(2,12),"unselected squad stays put")
	b = Battle.new(BOARD.data,12,false)
	var target := b.troops[12]
	b.issue(north,target.cell,Battle.Mode.FOCUS,0,12)
	run_until(b,85)
	check(b.last_order.path.goal==target.cell and b.last_order.path.builds > 1,"pursuit follows moving target")
	b = Battle.new(BOARD.data,12,false)
	b.troops[12].cell = Vector2i(3,9)
	b.troops[12].dest = Vector2i(3,9)
	b.troops[12].hp = 1
	b.issue([0],Vector2i(3,9),Battle.Mode.FOCUS,0,12)
	run_until(b,25)
	check(b.troops[12].hp == 0 and b.troops[0].command.mode==Battle.Mode.HOLD,"dead target disengages")

func encounter(n: int, red: bool) -> int:
	var b := Battle.new(BOARD.data,n,red)
	b.issue(range(n),Vector2i(5 if red else 34,12),Battle.Mode.ASSAULT)
	for tick in 2400:
		b.advance()
		if tick % Battle.STRIDE == 0:
			var taken := {}
			var crossings := {}
			for u in b.troops:
				if u.hp <= 0:
					continue
				check(not taken.has(u.dest) and b.board.can_step(u.cell,u.dest),"live occupancy")
				taken[u.dest] = true
				if u.cell != u.dest:
					check(not crossings.has(u.cell+u.dest),"live crossing")
					crossings[u.cell+u.dest] = true
		if b.result != Battle.Outcome.PLAYING:
			break
	print(n," vs ",n," red=",red," survivors ",b.friendly_count," / ",b.enemy_count)
	check(b.result != Battle.Outcome.PLAYING and mini(b.friendly_count,b.enemy_count)==0,"battle resolves")
	return b.result

func _initialize() -> void:
	timing()
	orders()
	for n in [12,48,96]:
		for red in [false,true]:
			encounter(n,red)
	for winner in [true,false]:
		var b := duel(0,1)
		b.troops[int(winner)].hp = 1
		run_until(b,8)
		check(b.result==(Battle.Outcome.WON if winner else Battle.Outcome.LOST),"winner determined")
	print("Combat rules: ", "failed" if failed else "passed")
	quit(int(failed))
