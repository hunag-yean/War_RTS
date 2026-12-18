extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	var g=S.new()
	var p=g.add(S.WORKER,g.destination(g.land.main_path[24],{}))
	var d=g.add(S.FARM,p.at+Vector2i.RIGHT)
	d.variant=9
	p.cargo_kind=S.TREE
	p.cargo=20
	assert(g.depot(p)==d)
	var before=g.wood
	g.carry(p)
	assert(g.wood==before+20)
	p.cargo_kind=S.MINE
	assert(g.depot(p)!=d)
	d.variant=10
	assert(g.depot(p)==d)
	g.destroy(d)
	assert(g.depot(p)!=d)
	assert(g.cap()==10)
	print("Lumber, outpost and delivery fallback PASS")
	quit()
