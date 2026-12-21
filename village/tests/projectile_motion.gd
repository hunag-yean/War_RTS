extends "res://tests/review31617.gd"
const P=preload("res://projectile_art.gd")
const Store=preload("res://checkpoint.gd")
const Fx=preload("res://field_fx.gd")
const VIEW=Rect2(0,0,4096,3072)

func record_hit()->Dictionary:
	for i in range(g.effects.size()-1,-1,-1):
		var e:Dictionary=g.effects[i]
		if e.has("contact"): return e
	return {}

func trajectories(clan:bool):
	yard(clan)
	var a:=g.add(S.GUARD,CENTER+Vector2i(-2,0))
	var b:=g.add(S.RAIDER,CENTER+Vector2i(2,0),true)
	g.update_sight()
	for role in [1,4,5,6,8,11]:
		g.equip(a,role)
		g.equip(b,11 if role==11 else 0)
		g.tick+=10
		a.facing=b.at-a.at
		a.last_strike=g.tick
		a.wait=g.tick+S.Corps.RATE[role]
		g.launch(a,b,19,role)
		var shot:Array=g.shots.back()
		assert(shot.size()==8 and shot[6]==19 and shot[3]==2)
		var before:=Store.capture(v)
		v.gait.sample(g)
		var bolt:=P.new()
		v.elapsed=0.
		assert(not bolt.sample(v,shot,VIEW))
		v.elapsed=.19
		assert(bolt.sample(v,shot,VIEW))
		assert(bolt.clan==clan and bolt.hue!=P.palette(role,not clan))
		assert(bolt.point(0.)==bolt.start and bolt.point(1.)==bolt.end)
		assert(bolt.point(.5).y<bolt.start.lerp(bolt.end,.5).y)
		for k in 40:
			var f:=k/40.
			var delta:=bolt.point(f+.0001)-bolt.point(f)
			assert(delta.normalized().dot(bolt.tangent(f))>.998)
		assert(not P.new().sample(v,shot,Rect2(0,0,1,1)))
		v.elapsed=0.
		assert(Store.capture(v)==before)
		g.tick+=1
		g.resolve_shots()
		assert(b.hp==b.total and g.shots.size()==1)
		g.tick+=1
		g.resolve_shots()
		assert(b.hp==b.total-19 and g.shots.is_empty())
		var e:=record_hit()
		assert(e.weapon==role and e.connected and e.airborne==(role==11))
		v.fx.clear()
		v.fx.impact(e,VIEW,.04,clan)
		var hit:Dictionary=v.fx.heat.back()
		assert(hit.at==bolt.end and hit.color==bolt.hue)
		v.fx.update(g,0.,v.fx.clock,VIEW,0.)
		assert(is_equal_approx(hit.age,.04))
		v.fx.update(g,.1,v.fx.clock+.2,VIEW,2.)
		assert(is_equal_approx(hit.age,.24))
		v.fx.update(g,1.,v.fx.clock+1.,VIEW,1.)
		assert(v.fx.heat.is_empty())
	print("Clan ",clan," six weapons, release, tangent, air, shot state, pause and expiry PASS")

func contacts():
	yard(false)
	var a:=g.add(S.GUARD,CENTER+Vector2i(-3,0))
	var tower:=g.add(S.FARM,CENTER+Vector2i(1,-1),true)
	tower.variant=8
	g.update_sight()
	g.launch(a,tower,25,4)
	var shot:Array=g.shots.back()
	var bolt:=P.new()
	assert(bolt.sample(v,shot,VIEW))
	assert(shot[1]!=tower.area.get_center())
	g.tick+=shot[3]
	g.resolve_shots()
	var e:=record_hit()
	assert(e.contact==tower.area.get_center() and e.pos==shot[1])
	v.fx.impact(e,VIEW,0.)
	assert(v.fx.heat.back().at==bolt.end)
	var b:=g.add(S.RAIDER,CENTER+Vector2i(0,2),true)
	g.launch(a,b,16,1)
	b.at+=Vector2i(0,1)
	b.area.position=b.at
	b.prev=b.at
	assert(bolt.sample(v,g.shots[0],VIEW))
	g.tick+=2
	g.resolve_shots()
	e=record_hit()
	assert(e.connected and e.contact==b.at and e.contact!=e.pos)
	v.fx.impact(e,VIEW,0.)
	assert(v.fx.heat.back().at==bolt.end)
	g.launch(a,b,16,1)
	var aimed:=b.at
	b.at+=Vector2i(0,4)
	b.area.position=b.at
	assert(bolt.sample(v,g.shots[0],VIEW))
	g.tick+=2
	g.resolve_shots()
	e=record_hit()
	assert(not e.connected and e.contact==aimed and b.hp==b.total-16)
	v.fx.impact(e,VIEW,0.)
	assert(v.fx.heat.back().at==bolt.end)
	for i in 140: v.fx.impact(e,VIEW,0.)
	assert(v.fx.heat.size()==Fx.MAX_CONTACTS)
	v.fx.clear()
	e.contact=Vector2i(120,120)
	assert(not g.sight.visible(e.contact))
	v.refresh_display(.01,[e])
	assert(v.fx.heat.is_empty())
	print("Building, moving target, ground miss, bounded bursts and fog PASS")

func run():
	v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for clan in [false,true]: trajectories(clan)
	contacts()
	v.queue_free()
	await process_frame
	quit()
