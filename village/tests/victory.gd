extends SceneTree
## Test an opening using only regular player commands and no guide.
const S=preload("res://settlement.gd")
var g=S.new()

func ids(k: int) -> Array:
	return g.things.keys().filter(func(id):return not g.things[id].red and g.things[id].kind==k)

func run(ticks: int) -> void:
	for i in ticks:
		g.step()
		if g.result!="": return

func opening() -> bool:
	var workers:=ids(S.WORKER)
	var mine=g.things[ids(S.MINE)[0]]
	var tree=g.things[ids(S.TREE)[0]]
	g.order([workers[0]],tree.at,tree.id)
	g.order(workers.slice(1),mine.at,mine.id)
	# Cover the rear of the hall while the other three guards watch the gate.
	g.order(ids(S.GUARD).slice(0,3),g.land.blue.center+Vector2i(0,-5))
	# Begin production before a second enemy mine can fund reinforcements.
	run(240)
	print("Resources ",g.gold," ",g.wood)
	if not g.build(S.FARM,g.land.blue.farm,workers):
		push_error("farm site unavailable")
		return false
	run(110)
	if not g.build(S.BARRACKS,g.land.blue.camp,workers):
		push_error("barracks site unavailable")
		return false
	var barracks=g.things[g.uid]
	run(120)
	g.order(workers,mine.at,mine.id)
	for role in [1,1,1,2,2]: g.recruit(barracks,false,role)
	run(230)
	for i in 2: g.recruit(barracks)
	run(90)
	print("Buildings ",g.built," pop ",g.pop()," trained ",g.recruited)
	return g.built==2 and g.recruited==7

func counterattack() -> bool:
	g.assault(ids(S.GUARD))
	run(450)
	print("Conquest ",g.conquered," result ",g.result)
	if not g.conquered or g.result!="won" or g.find_red(S.HALL) or g.count(S.RAIDER,false,true)!=0: return false
	# Continue in free build mode. The old enemy camp must now be usable.
	g.result=""
	run(50)
	return g.valid_site(S.BARRACKS,g.land.red.camp)

func _initialize() -> void:
	var success:=opening() and counterattack()
	print("PASS" if success else "FAIL")
	quit(int(not success))
