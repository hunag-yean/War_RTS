extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	v.activate("ledger")
	v.activate("idle_gold")
	v.activate("auto_transfer")
	assert(g.auto_transfer and g.jobs()[S.MINE].size()==3 and g.mine_forecast().contains("剩"))
	v.activate("close")
	var crew:Array=v.ids(S.WORKER)
	var mine:S.Piece=g.things[g.forces[crew[0]].resource]
	mine.hp=20
	var second:=g.add(S.MINE,g.land.blue.camp)
	g.refresh_graph()
	g.update_sight()
	for i in 35: g.step()
	assert(not g.things.has(mine.id) and not g.exhausted)
	for id in crew: assert(g.forces[id].resource==second.id)
	v.selected=crew
	v.activate("industry")
	v.activate("place_9")
	v.point=v.loc(g.land.blue.farm+Vector2i(2,1))*v.zoom+v.offset
	g.gold=0
	v.click(true,false)
	assert(g.plans.size()==1 and v.place==S.FARM and g.plan_status().contains("95 金"))
	var record:=Save.capture(v)
	var copy=Save.restore(record)
	assert(copy and copy.plans==g.plans and copy.auto_transfer)
	record.plans[0].special=12
	assert(not Save.restore(record))
	record.plans[0].special=98
	assert(not Save.restore(record))
	g.gold=400
	g.step_plans()
	assert(g.plans.is_empty() and g.jobs().build.size()==3 and g.gold==305)
	for i in 70: g.step()
	assert(g.built==1 and g.jobs()[S.MINE].size()==3)
	print("Forecast, automatic transfer, three-worker lumber yard reservation, single charge and return PASS")
	v.queue_free()
	quit()
