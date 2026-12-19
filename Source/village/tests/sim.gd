extends SceneTree
const S=preload("res://settlement.gd")
var ok:=true
func check(test: bool, label: String):
	if not test:
		push_error(label)
		ok=false
func get_ids(g, k):
	return g.things.keys().filter(func(id):return not g.things[id].red and g.things[id].kind==k)
func _initialize():
	var g=S.new()
	var workers=get_ids(g,S.WORKER)
	var guards=get_ids(g,S.GUARD)
	check(workers.size()==3 and guards.size()==6,"starting army")
	check(not g.build(S.FARM, g.land.lakes[0], workers),"river")
	var tree: S.Piece=g.things[get_ids(g,S.TREE)[0]]
	g.order([workers[0]],tree.at,tree.id)
	g.order([workers[1]],g.land.blue.mine,2)
	for i in 250: g.step()
	print("Gather ",g.gold," ",g.wood," tree ",tree.hp)
	check(g.gold>280 and g.wood>210,"both delivered")
	check(not g.things.has(tree.id) and g.graph.open(tree.at),"clear tree")
	check(g.build(S.FARM,g.land.blue.farm,workers),"farm")
	var farm: S.Piece=g.things[g.uid]
	for i in 9: g.step()
	for id in workers:g.things[id].stop()
	var before:=farm.progress
	for i in 20: g.step()
	check(farm.progress==before,"pause work")
	g.order(workers,farm.at,farm.id)
	for i in 100: g.step()
	check(g.cap()==16,"capacity")
	g.hit(farm,200)
	g.order([workers[0]],farm.at,farm.id)
	for i in 60:g.step()
	check(farm.hp==farm.total,"repair")
	g.destroy(farm,true)
	check(g.cap()==10 and g.graph.open(farm.at),"rubble")
	check(g.build(S.BARRACKS,g.land.blue.camp,workers),"barracks")
	var barracks:S.Piece=g.things[g.uid]
	for i in 120:g.step()
	check(barracks.progress>=1,"construction")
	g.recruit(barracks)
	for i in 45:g.step()
	check(g.count(S.GUARD)==7,"train")
	g.order(guards,g.defense_point())
	for i in 32:g.step()
	var raids:=0
	for i in 500:
		g.step()
		var marching:=0
		for p:S.Piece in g.things.values():
			if p.task in ["raid","flank"]: marching+=1
		check(marching<=2,"normal difficulty sends at most two attackers")
		raids=maxi(raids,marching)
	check(g.result=="" and raids>0 and not g.conquered,"defending alone cannot win")
	var rebuild=S.new()
	var crew=get_ids(rebuild,S.WORKER)
	var center:S.Piece=rebuild.things[get_ids(rebuild,S.HALL)[0]]
	var balance=rebuild.gold
	rebuild.recruit(center)
	check(rebuild.pop()==10 and rebuild.gold==balance-S.COST[S.WORKER][0],"train farmer")
	rebuild.recruit(center,true)
	check(rebuild.pop()==9 and rebuild.gold==balance,"training refund")
	rebuild.hit(center,center.total)
	rebuild.step()
	check(rebuild.result=="" and rebuild.graph.open(center.at),"rebuild possible")
	check(rebuild.build(S.HALL,center.at,crew),"rebuild on ruins")
	for i in 130: rebuild.step()
	check(rebuild.count(S.HALL,true)==1 and rebuild.cap()==10,"town restored")
	var bare=S.new()
	for id in get_ids(bare,S.GUARD)+get_ids(bare,S.WORKER):bare.destroy(bare.things[id])
	for i in 1000:
		bare.step()
		if bare.result!="": break
	check(bare.result=="lost","unprotected hall falls")
	print("PASS" if ok else "FAIL")
	quit(int(not ok))
