extends SceneTree
const S=preload("res://settlement.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for n in [5,3,4]:
		for level in 5:
			for clan in [false,true]:
				v.duel.scenario=n
				v.duel.level=level
				v.duel.clan=clan
				v.duel.start(v)
				var g:S=v.g
				assert(g.arena.scene==n and g.ai.level==level and g.rules.clan==clan)
				for site in [[10],[],[4]][n-3]:
					assert(g.Industry.has_site(g,site) and g.arena.red_site(g,site)!=null,str(n)+"/"+str(site))
				var initial:=Vector2i(g.gold,g.wood)
				assert(g.jobs().idle.size()==3 and v.selected.is_empty())
				for i in 45: g.step()
				assert(g.jobs().idle.size()==3 and g.plans.is_empty() and g.built==0 and g.recruited==0)
				assert(g.delivered==0 and initial==Vector2i(g.gold,g.wood))
				if level==2:
					preload("res://tests/fixture.gd").gather(g)
					for i in 605:
						g.step()
						if g.result!="": break
					assert(g.delivered>0 and g.built==0 and g.recruited==0)
				assert(not g.forces.values().any(func(p):return p.kind==S.FARM and p.variant in [11,12,13]))
				assert(mini(g.red_gold,g.gold)>=0 and mini(g.red_wood,g.wood)>=0)
	print("Thirty manual arena openings and paid economy PASS")
	v.queue_free()
	quit()
