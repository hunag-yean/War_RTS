extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	var g:=S.new()
	var hall:S.Piece=g.things[1]
	hall.hp-=36
	g.maintenance=true
	g.idle_repairs()
	assert(g.jobs().build.size()==1)
	for i in 24: g.step()
	assert(hall.hp==hall.total and g.wood<210)
	var crew:Array=g.jobs().idle
	var mine:=g.closest(g.things[crew[0]],S.MINE)
	mine.hp=20
	g.order(crew,mine.at,mine.id)
	for i in 45: g.step()
	assert(not g.things.has(mine.id) and g.exhausted.size()==3)
	var other:=g.add(S.MINE,g.land.blue.farm)
	g.refresh_graph()
	g.update_sight()
	g.relocate_miners()
	assert(g.exhausted.is_empty() and g.jobs()[S.MINE].size()==3)
	assert(g.build(S.FARM,g.land.blue.camp,crew))
	assert(g.jobs().build.size()==3)
	print("Maintenance, exhausted mine relocation and crew PASS")
	quit()
