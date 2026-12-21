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
	var ids:Array=v.ids(S.GUARD)
	var a:S.Piece=g.forces[ids[0]]
	var b:S.Piece=g.forces[ids[1]]
	var shield:S.Piece=g.forces[ids[2]]
	var worker:S.Piece=g.forces[v.ids(S.WORKER)[0]]
	var hall:S.Piece=g.things[v.ids(S.HALL)[0]]
	g.equip(a,1)
	g.equip(b,1)
	g.equip(shield,0)
	var orders=g.field_orders
	var wallet:=Vector2i(g.gold,g.wood)
	assert(not g.command_power([worker.id],0) and not g.command_power([hall.id],0))
	assert(not g.command_power([],1) and not g.command_power([shield.id],1))
	assert(not g.command_power([a.id],-1) and not g.command_power([a.id],2))
	shield.banner=1
	assert(not g.command_power([shield.id],0))
	shield.banner=0
	shield.red=true
	assert(not g.command_power([shield.id],0))
	shield.red=false
	shield.hp=0
	assert(not g.command_power([shield.id],0))
	shield.hp=shield.total
	assert(shield.skill_tick==-1)
	for mixed in [[a.id,worker.id],[a.id,b.id,shield.id],[a.id,-1]]:
		assert(not g.command_power(mixed,0) and a.skill_tick==-1 and b.skill_tick==-1)
	assert(g.command_power([a.id],0))
	assert(orders.remaining(g,b)==0 and orders.active_slot(g,b)==-1)
	var hp:=a.hp
	g.hit(a,20)
	assert(hp-a.hp==12)
	hp=b.hp
	var cover:int=orders.cover_value(g,b)
	g.hit(b,20)
	assert(hp-b.hp==20-cover)
	g.tick+=7
	assert(g.command_power([a.id,b.id,b.id],1) and not g.command_power([a.id,b.id],1))
	assert(a.skill_tick==0 and b.skill_tick==7 and orders.skill_group(g,[a.id,b.id,b.id]).total==2)
	assert(orders.power_bonus(g,b,hall)==12 and orders.power_bonus(g,a,hall)==0)
	assert(orders.active_slot(g,a)==0 and orders.active_slot(g,shield)==-1)
	assert(Vector2i(g.gold,g.wood)==wallet)
	var data:=Save.capture(v)
	var r:=Save.restore(data)
	assert(r and not orders.can_use(r,shield,0))
	var first:S.Piece=r.forces[a.id]
	var second:S.Piece=r.forces[b.id]
	assert(orders.active_slot(r,first)==0 and orders.active_slot(r,second)==1)
	r.tick=40
	assert(orders.active_slot(r,first)==-1 and orders.active_slot(r,second)==1)
	assert(not r.command_power([first.id],1))
	r.tick=225
	assert(r.command_power([first.id],1) and not r.command_power([second.id],0))
	data.field_orders.skills[worker.id]=Vector2i(0,g.tick)
	assert(Save.restore(data)==null)
	data.field_orders.skills.erase(worker.id)
	data.field_orders.skills[a.id]=Vector2i(0,g.tick+1)
	assert(Save.restore(data)==null)
	data.field_orders.erase("skills")
	data.version=17
	data.command_tick=g.tick
	data.field_orders.alternate=true
	r=Save.restore(data)
	assert(r and r.tick==g.tick and r.gold==g.gold)
	for unit in r.forces.values():
		assert(orders.remaining(r,unit)==0 and orders.active_slot(r,unit)==-1)
	data.field_orders.alternate="bad"
	assert(Save.restore(data)==null)
	g.rules.clan=true
	g.tick+=225
	assert(g.command_power([a.id],0))
	assert(orders.power_bonus(g,a,b)==8 and orders.power_bonus(g,b,a)==0)
	assert(g.command_power([b.id],1))
	assert(orders.power_bonus(g,b,hall)==25 and orders.power_bonus(g,b,a)==0)
	g.equip(shield,10)
	assert(g.command_power([shield.id],1) and orders.power_bonus(g,shield,hall)==45)
	assert(orders.power_bonus(g,b,hall)==25)
	print("Personal skills, independent damage, cooldowns and legacy saves PASS")
	v.queue_free()
	quit()
