extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	var g:=S.new(60811,2)
	for red in [false,true]:
		for y in range(4,122):
			for x in range(4,122):
				if g.occupied.size()>= (200 if not red else 400): break
				var c:=Vector2i(x,y)
				if (x+y)%2!=int(red) or not g.graph.open(c) or g.occupied.has(c): continue
				var unit:=g.add(S.RAIDER if red else S.GUARD,c,red)
				g.equip(unit,(x*3+y)%7)
	assert(g.occupied.size()==400)
	g.update_sight()
	var start:=Time.get_ticks_msec()
	for i in 100:
		g.step()
		for p in g.forces.values():
			if p.kind>=S.WORKER: assert(g.occupied.get(p.at)==p.id)
	print("400 units, 100 combat ticks in ",Time.get_ticks_msec()-start," ms, survivors ",g.occupied.size()," PASS")
	quit()
