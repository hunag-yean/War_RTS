extends SceneTree
const S=preload("res://settlement.gd")
const Hit=preload("res://reactions.gd")
const Fall=preload("res://fall_motion.gd")
const Store=preload("res://checkpoint.gd")
const R=preload("res://regiment.gd")

func _initialize(): call_deferred("run")

func check_directions():
	var count:=0
	for role in 13:
		for direction in S.Flow.STEPS:
			var force:=Vector2(direction).normalized()
			var strike:=Hit.recoil(role,.17*Hit.SPAN[role],force)
			assert(strike.is_finite() and strike.length()>0.)
			assert(is_zero_approx(strike.w) if not direction.x else strike.w*direction.x>0.)
			assert(Hit.recoil(role,0.,force)==Vector4.ZERO)
			assert(Hit.recoil(role,3.,force)==Vector4.ZERO)
			if role!=S.Corps.AIR:
				var index:=11 if role==12 else role
				for frame in 41:
					var u:=frame*.025
					var sole:=Vector2(12,0)
					var mounted:=index in [3,7,10]
					for side in [-1.,1.]:
						var floor_pt:=Fall.collapse(sole,R.HEIGHT[index],side,force,u,mounted,false)
						assert(floor_pt.is_equal_approx(sole))
						var head:=Fall.collapse(Vector2(0,-65),R.HEIGHT[index],side,force,u,mounted,false)
						assert(head.is_finite() and head.y<=1.)
			count+=1
	assert(absf(Hit.recoil(10,.30,Vector2.RIGHT).x)<absf(Hit.recoil(1,.30,Vector2.RIGHT).x))
	for army in 2:
		for role in 12:
			var art:=Fall.frame(army,role)
			assert(Rect2(Vector2.ZERO,art[0].get_size()).encloses(art[1]))
			assert(art[3]>0 and art[3]<=art[1].size.y*art[2])
	assert(Fall.fade(.67)==1. and Fall.fade(1.)==0.)
	print(count," hit directions, 24 prone frames and foot contact PASS")

func run():
	check_directions()
	var v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	v.muted=true
	var g:S=v.g
	var response:Hit=v.gait.reactions
	var spot:=Vector2i(52,62)
	for army in 2:
		g.rules.clan=army==1
		for role in 13:
			var p:=g.add(S.WORKER if role==12 else S.GUARD,spot)
			if role!=12: g.equip(p,role)
			g.tick+=10
			var start:=p.hp
			g.hit(p,5,Vector2i.RIGHT,1)
			g.hit(p,4,Vector2i.RIGHT,8)
			v.elapsed=.07
			var save:=Store.capture(v)
			v.gait.sample(g)
			var j:=response.response(v,p)
			assert(j.w>0. and response.hits[p.id].impulse.length()<=1.651)
			assert(j==response.response(v,p) and g.forces.has(p.id) and p.hp<start)
			assert(save==Store.capture(v))
			var foot:Vector2=v.loc(spot)+Vector2(-16,0)
			response.remember(p.id,g.tick,foot,[])
			g.tick+=1
			g.hit(p,p.hp+60,Vector2i.LEFT,4)
			assert(not g.forces.has(p.id) and not g.things.has(p.id))
			assert(not g.occupied.has(spot) and not g.airspace.has(spot))
			assert(g.effects.back().style=="fall" and g.effects.back().life==9)
			v.gait.sample(g)
			assert(response.deaths[p.id].previous[1]==foot)
			assert(response.deaths[p.id].blow.x<0)
			var replacement:=g.add(S.GUARD,spot)
			assert(replacement.id!=p.id and response.response(v,replacement)==Vector4.ZERO)
			g.destroy(replacement)
			g.tick+=9
			v.gait.sample(g)
			assert(response.deaths.is_empty() and response.hits.is_empty())
	v.gait.reset()
	assert(response.recent.is_empty() and response.last_tick==-1)
	print("Both clans, volley, impact side, save, immediate reuse and expiry PASS")
	v.queue_free()
	await process_frame
	quit()
