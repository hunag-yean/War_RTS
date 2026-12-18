extends SceneTree
## Both winning routes use the same opening and only regular player commands.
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
	run(460)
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
	for i in 5: g.recruit(barracks)
	run(230)
	for i in 2: g.recruit(barracks)
	run(90)
	print("Buildings ",g.built," pop ",g.pop()," trained ",g.recruited)
	return g.built==2 and g.recruited==7

func defend() -> bool:
	for n in 3:
		g.order(ids(S.GUARD),g.defense_point())
		run(55 if n==0 else 300)
		if n==0: g.start_wave()
		for i in 430:
			g.step()
			if not g.attackers or g.result!="":break
		print("Wave ",g.wave," guards ",ids(S.GUARD).size()," slain ",g.slain," foes ",g.attackers," town ",g.count(S.HALL)," result ",g.result)
		if g.result!="":break
	return g.result=="won" and g.slain>=25 and not g.conquered and g.count(S.HALL)>0

func counterattack() -> bool:
	g.assault(ids(S.GUARD))
	run(450)
	print("Conquest ",g.conquered," result ",g.result)
	if not g.conquered or g.result!="won" or g.find_red(S.HALL) or g.reserve()!=0: return false
	# Continue in free build mode. The old enemy camp must now be usable.
	g.result=""
	run(50)
	return g.valid_site(S.BARRACKS,g.land.red.camp) and g.attackers==0

func _initialize() -> void:
	var defense:=opening() and defend()
	g=S.new()
	var attack:=opening() and counterattack()
	print("PASS" if defense and attack else "FAIL")
	quit(int(not (defense and attack)))
