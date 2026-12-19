extends SceneTree
const S=preload("res://settlement.gd")
func _initialize():
	for clan in [false,true]:
		var rules:=S.Rules.new()
		rules.clan=clan
		var g:=S.new(60811,1,rules)
		var site:=Vector2i(75,70)
		var foe:=g.add(S.RAIDER,site)
		var friend:=g.add(S.GUARD,site+Vector2i.LEFT)
		var striker:=g.add(S.GUARD,site+Vector2i.RIGHT)
		g.equip(striker,3 if clan else 8)
		var gate:=g.add(S.FARM,site+Vector2i.UP*3,true)
		gate.variant=12
		var before:=Vector2i(g.gold,g.wood)
		assert(g.field_orders.formation_bonus(g,striker,foe)==(12 if clan else 6))
		var hp:=striker.hp
		g.hit(striker,20)
		assert(hp-striker.hp==(20 if clan else 17))
		g.equip(foe,2)
		if clan: assert(g.field_orders.formation_bonus(g,striker,foe)==0)
		else:
			g.equip(friend,2)
			assert(g.field_orders.formation_bonus(g,striker,foe)==0)
			g.equip(friend,0)
		g.equip(striker,10 if clan else 8)
		assert(g.field_orders.formation_bonus(g,striker,gate)==(36 if clan else 6))
		gate.variant=13
		if clan: assert(g.field_orders.formation_bonus(g,striker,gate)==0)
		gate.variant=12
		assert(g.command_power())
		assert(g.field_orders.formation_bonus(g,striker,gate)==0)
		assert(g.field_orders.cover_value(g,striker)==0)
		g.tick+=40
		assert(g.field_orders.formation_bonus(g,striker,gate)>0 and Vector2i(g.gold,g.wood)==before)
	print("Cover, crossfire, flanks, spears, gate breaches and F4 exclusion PASS")
	quit()
