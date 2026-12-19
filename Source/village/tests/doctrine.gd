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
	v.selected=v.ids(S.GUARD)
	var p:S.Piece=g.forces[v.selected[0]]
	v.activate("tactics")
	v.activate("doctrine_1")
	g.equip(p,1)
	assert(g.command_power() and g.field_orders.name_for(g)=="齊射")
	v.activate("doctrine_0")
	assert(g.field_orders.power_bonus(g,p,p)==12)
	var hp:=p.hp
	g.hit(p,20)
	assert(p.hp==hp-20)
	g.rules.clan=true
	var hall=g.things[v.ids(S.HALL)[0]]
	assert(g.field_orders.power_bonus(g,p,hall)==25 and g.field_orders.power_bonus(g,p,p)==0)
	g.equip(p,10)
	assert(g.field_orders.power_bonus(g,p,hall)==45)
	var data:=Save.capture(v)
	var r:=Save.restore(data)
	assert(r and r.field_orders.name_for(r)=="破城")
	r.tick+=40
	assert(r.field_orders.power_bonus(r,p,hall)==0 and not r.command_power())
	data.field_orders.erase("alternate")
	assert(not Save.restore(data).field_orders.alternate)
	data.field_orders.alternate="bad"
	assert(Save.restore(data)==null)
	print("Four doctrines, cooldown and legacy saves PASS")
	v.queue_free()
	quit()
