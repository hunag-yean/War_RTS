extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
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
				v.duel.start(v,true)
				var g:S=v.g
				assert(g.arena.scene==n and g.ai.level==level and g.rules.clan==clan)
				assert(g.rules.beacons==(n==4))
				for site in [[10],[],[12,4]][n-3]:
					assert(g.Industry.has_site(g,site) and g.arena.red_site(g,site)!=null,str(n)+"/"+str(site))
				for i in (650 if level==2 else 45):
					g.step()
					v.duel.think(g)
					if i==29:
						var state:=Save.capture(v).duplicate(true)
						state.ui[0]=1.
						v.activate("autoplay")
						var after:=Save.capture(v)
						for field in state:
							if state[field]!=after[field]: print("Unexpected change ",field)
						assert(not v.duel.autoplay and v.speed==1 and state==after)
						v.activate("autoplay")
						assert(v.duel.autoplay and state==Save.capture(v))
					if g.result!="": break
				print(n," ",level," ",clan," trained ",v.duel.recruited," tech ",g.tech[0]," roles ",g.forces.values().filter(func(p):return p.kind>=S.GUARD and p.variant>=3).size())
				assert(mini(g.red_gold,g.gold)>=0 and mini(g.red_wood,g.wood)>=0)
	print("Thirty arena combinations and takeover continuity PASS")
	v.queue_free()
	quit()
