extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	for clan in [false,true]:
		var v=preload("res://village.tscn").instantiate()
		v.saves.enabled=false
		root.add_child(v)
		v.set_process(false)
		v.activate("play")
		var g=v.g
		g.rules.clan=clan
		g.tech.fill(true)
		g.gold=3000
		g.wood=3000
		var b=g.add(S.BARRACKS,g.land.blue.camp)
		v.selected=[b.id]
		var first:=9 if clan else 7
		assert(S.Industry.need(g,first)!="")
		var fort=g.add(S.FARM,g.land.blue.farm)
		fort.variant=15
		fort.total=820
		fort.hp=820
		g.add(S.FARM,Vector2i(55,72))
		var stable=g.add(S.FARM,Vector2i(60,72))
		stable.variant=3
		for role in [first,first+1]:
			var producer=b if not S.Industry.FACILITY[role] else stable
			v.selected=[producer.id]
			v.activate("corps")
			await process_frame
			v.activate("role_"+str(role))
			v.activate("close")
			assert(producer.recruits==[role])
			for n in S.Corps.TIME[role]*5: g.train(producer)
			assert(g.things[g.uid].variant==role)
			v.selected=[g.uid]
			await process_frame
			v.selected=[b.id]
		var restore=Save.restore(Save.capture(v))
		assert(restore and restore.tech[7] and restore.things[g.uid].variant==first+1)
		assert(S.Corps.adjust(34,8,0)==48)
		v.queue_free()
		await process_frame
	print("Elite sites, faction rosters and saves PASS")
	quit()
