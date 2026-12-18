extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	var rules:=S.Rules.new()
	rules.teams=3
	rules.clan=true
	rules.style=4
	var g:=S.new(60811,1,rules)
	var team:=[]
	for p in g.forces.values():
		if p.kind==S.GUARD and not p.banner: team.append(p.id)
	while team.size()<97:
		var c:=g.destination(g.land.blue.gate,{})
		assert(c!=S.INVALID)
		var unit:=g.add(S.GUARD,c)
		g.equip(unit,team.size()%7)
		team.append(unit.id)
	assert(g.pop()==100)
	g.order(team,g.land.main_path[32])
	var start:=Time.get_ticks_msec()
	for i in 130:
		g.step()
		assert(g.fields.size()<=128 and g.dry_fields.size()<=128)
		for p in g.forces.values():
			if p.kind>=S.WORKER: assert(g.occupied[p.at]==p.id)
	print("100 population, mixed units + computer wings, 130 ticks in ",Time.get_ticks_msec()-start," ms, ",g.fields.size()," fields PASS")
	quit()
