extends SceneTree
const S=preload("res://settlement.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	g.gold=4000
	g.wood=2000
	var b=g.add(S.BARRACKS,g.land.blue.camp)
	g.add(S.FARM,g.land.blue.farm)
	v.selected=[b.id]
	for j in range(3,7): g.add(S.FARM,Vector2i(5+j*8,70)).variant=j
	for i in 7:
		var id:int=g.Industry.FACILITY[i]
		var producer=b if not id else g.forces.values().filter(func(h):return h.kind==S.FARM and h.variant==id and not h.red)[0]
		v.selected=[producer.id]
		v.refresh_display(0,[])
		await process_frame
		await process_frame
		assert(v.confirm=="" and v.zones.any(func(z):return z[1]=="role_"+str(i)))
		var cost=g.gold
		v.activate("role_"+str(i))
		assert(producer.recruits==[i])
		g.recruit(producer,true)
		assert(g.gold==cost)
		v.activate("role_"+str(i))
		for j in S.Corps.TIME[i]*5: g.train(producer)
		assert(g.things[g.uid].variant==i and producer.queue==0)
	var restore=preload("res://checkpoint.gd").restore(preload("res://checkpoint.gd").capture(v))
	assert(restore and restore.things[g.uid].hp==95)
	var a=g.things[v.ids(S.GUARD)[0]]
	var e=g.add(S.RAIDER,a.at+Vector2i(4,0),true)
	g.equip(a,1)
	g.update_sight()
	g.order([a.id],e.at,e.id)
	g.fight(a)
	assert(e.hp==e.total and g.shots.size()==1)
	var saved=preload("res://checkpoint.gd").restore(preload("res://checkpoint.gd").capture(v))
	assert(saved.shots==g.shots)
	g.tick+=6
	g.resolve_shots()
	assert(e.hp<e.total and g.shots.is_empty())
	g.destroy(a)
	v.refresh_display(0,[])
	await process_frame
	await process_frame
	print("Corps recruitment, refund, archery, restore PASS")
	v.queue_free()
	quit()
