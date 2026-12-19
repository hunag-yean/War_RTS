extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
func _initialize():
	call_deferred("run")

func run():
	var v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	v.selected=v.ids(S.GUARD)
	v.activate("tactics")
	assert(not v.g.field_orders.cooperate)
	assert(not Save.restore(Save.capture(v)).field_orders.cooperate)
	v.activate("cooperate")
	assert(v.g.field_orders.cooperate and Save.restore(Save.capture(v)).field_orders.cooperate)
	v.activate("cooperate")
	assert(not v.g.field_orders.cooperate)
	for enabled in [false,true]:
		bridge(enabled)
	print("Mixed company crossings, disengagement and saved controls PASS")
	v.queue_free()
	quit()

func bridge(enabled:bool):
	var opts:=S.Rules.new()
	opts.practice=true
	var g:=S.new(60811,0,opts)
	g.field_orders.cooperate=enabled
	var deck:=g.land.bridge.get_center()
	var team:=[]
	for i in 20:
		var p:=g.add(S.GUARD,g.destination(deck-Vector2i(11,0),{}))
		g.equip(p,[0,2,0,1,8,5,6,4,2,0][i%10])
		team.append(p.id)
	g.order(team,deck+Vector2i(14,-4))
	var crossed:={}
	for i in 185:
		g.step()
		for id in team:
			if g.land.bridge.has_point(g.forces[id].at): crossed[id]=true
	assert(crossed.size()>=16)
	var healer:S.Piece=g.forces[team[5]]
	var origin:=healer.at
	for i in 4:
		var enemy:=g.add(S.RAIDER,g.destination(origin+Vector2i(i,1),{}),true)
		enemy.task="raid"
	g.update_sight()
	var exposed:=0
	for i in 15:
		for id in team:
			var p:S.Piece=g.forces.get(id)
			if p and p.variant in [1,4,5,6,8] and g.closest(p,S.RAIDER,1):
				exposed+=1

		g.step()
		for id in team:
			if g.forces.has(id): assert(g.occupied[g.forces[id].at]==id)
	var survivors:=team.filter(func(id):return g.forces.has(id))
	g.order(survivors,deck-Vector2i(13,0))
	for id in survivors:
		var p:S.Piece=g.forces[id]
		assert(p.task=="move" and not p.target and not g.field_orders.support(g,p))
	var first:=g.tick
	for i in 210: g.step()
	var returned:=survivors.filter(func(id):return g.forces.has(id) and g.forces[id].at.x<deck.x)
	print("cooperation ",enabled," crossed ",crossed.size()," exposure unit-ticks ",exposed," returned ",returned.size()," retreat tick ",first)
	assert(returned.size()>=15)
