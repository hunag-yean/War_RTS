extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.lobby.act(v,"title_custom")
	v.activate("faction")
	v.activate("style")
	v.activate("apply")
	assert(v.g.rules.clan and v.g.rules.style==1)
	v.activate("play")
	var g:S=v.g
	var p:S.Piece=g.things[v.ids(S.GUARD)[0]]
	v.selected=[p.id]
	assert(v.clan_text("赤牙主堡")=="王國主堡")
	assert(g.command_power([p.id],0) and not g.command_power([p.id],0))
	var e:=g.add(S.RAIDER,g.destination(p.at,{}),true)
	g.update_sight()
	g.order(v.selected,e.at,e.id)
	g.fight(p)
	assert(e.hp<e.total-22)
	var r:=Save.restore(Save.capture(v))
	assert(r and r.rules.clan and r.forces[p.id].skill_tick==0 and r.rules.style==1)
	g.rules.clan=false
	var hp:=p.hp
	g.hit(p,20)
	assert(hp-p.hp==12)
	g.rules.clan=true
	g.destroy(g.find_red(S.HALL))
	assert(g.result=="won")
	v.activate("rematch")
	assert(v.g.rules.clan)
	print("Clan play, allegiance, battle cry, shield wall, save and rematch PASS")
	v.queue_free()
	quit()
