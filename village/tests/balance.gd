extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	var g:=S.new()
	var p:S.Piece
	for unit in g.forces.values():
		if unit.kind==S.GUARD: p=unit
	var a:=g.add(S.RAIDER,g.destination(p.at+Vector2i(2,0),{}),true)
	var b:=g.add(S.RAIDER,g.destination(p.at+Vector2i(4,0),{}),true)
	g.equip(b,1)
	b.hp=1
	g.update_sight()
	p.priority=2
	assert(g.watch_target(p)==b)
	g.equip(p,4)
	assert(not g.ranged_position(p,b))
	g.tick+=4
	assert(g.ranged_position(p,b))
	p.stance=2
	p.deployed=0
	assert(not g.ranged_position(p,a))
	for r in 7:
		for t in 7:
			assert(S.Corps.adjust(30,r,t)>0)
	assert(S.Corps.adjust(20,1,0)<20 and S.Corps.adjust(20,6,0)>20)
	var medic:=g.add(S.GUARD,g.destination(p.at,{}))
	g.equip(medic,5)
	p.hp=1
	assert(g.heal(medic) and p.hp==27)
	print("49 armor pairs, ranged stance, deployment and healing PASS")
	quit()
