extends "res://tests/review31617.gd"
const Sites=preload("res://site_art.gd")
const FX=preload("res://site_fx.gd")

func check_atlases():
	var n:=0
	for team in 2:
		for kind in [S.HALL,S.FARM,S.BARRACKS]:
			var variants:=[0]
			if kind==S.HALL: variants.append_array([1,2])
			if kind==S.FARM: variants.append_array(S.Industry.BUILD+[7,8])
			var b:=Sites.bounds(kind,bool(team),Vector2(640,500))
			for id in variants:
				for stage in 5:
					var part:=Sites.layer(kind,id,team,b,stage)
					assert(Rect2(Vector2.ZERO,part.tex.get_size()).encloses(part.src))
					assert(part.box.has_area() and part.box.position.is_finite())
					assert(is_equal_approx(part.box.end.y,b.end.y))
					n+=1
				if id==S.Industry.PORT: assert(Sites.vessel(team,b).box.size.x==b.size.x)
	for seed_id in 50:
		var area:=0.
		for y in 3:
			for x in 4:
				var a:=FX.joint(x,y,seed_id)
				var b:=FX.joint(x+1,y,seed_id)
				var c:=FX.joint(x+1,y+1,seed_id)
				var d:=FX.joint(x,y+1,seed_id)
				var face:=((b-a).cross(c-a)+(c-a).cross(d-a))*.5
				assert(face>0.)
				area+=face
		assert(is_equal_approx(area,1.))
	print(n," atlas regions, both airships and 50 fracture layouts PASS")

func lifecycle(clan:bool):
	yard(clan)
	var sites:Sites=v.structures
	assert(sites.current.is_empty() and sites.ending==0.)
	var a:=g.add(S.WORKER,CENTER+Vector2i(-3,1))
	var b:=g.add(S.WORKER,CENTER+Vector2i(3,1))
	g.update_sight()
	var pos:=CENTER+Vector2i(-2,-1)
	assert(g.build(S.FARM,pos,[a.id,b.id]))
	var p:S.Piece=g.forces[g.uid]
	assert(not g.graph.open(pos))
	sites.sample(g)
	var before:=0.
	for i in ceili(float(S.build_seconds(S.FARM))/(2*S.STEP)):
		g.step()
		sites.sample(g)
		for j in 9:
			var pose:=sites.state(p,j/8.,true)
			assert(pose.x>=before and pose.y==0.)
			before=pose.x
	assert(p.progress==1. and p.hp==p.total)
	g.hit(p,240)
	sites.sample(g)
	assert(sites.breach(p,0.,true)==0. and sites.breach(p,1.,true)==1.)
	assert(sites.state(p,0.,true).y==0. and sites.state(p,1.,true).y>.63)
	assert(sites.state(p,.5,true).y<sites.state(p,1.,true).y)
	assert(sites.state(p,0.,false)==sites.state(p,1.,false))
	sites.sample(g)
	assert(sites.breach(p,.5,true)==1.)
	assert(g.order([a.id,b.id],p.at,p.id))
	for i in 19:
		var old_loss:=sites.state(p,1.,true).y
		g.step()
		sites.sample(g)
		assert(sites.state(p,1.,true).y<=old_loss)
	assert(sites.state(p,1.,true).y==0.)
	g.hit(p,270)
	g.hit(p,100)
	var e:Dictionary=g.effects.back()
	assert(e.style=="ruin" and e.life==14 and e.site_id==p.id)
	assert(e.hp==90 and e.total==360 and not e.demolish and e.progress==1.)
	assert(g.graph.open(pos) and not g.things.has(p.id))
	assert(g.build(S.FARM,pos,[a.id,b.id]))
	var second:S.Piece=g.forces[g.uid]
	for i in 8: g.step()
	assert(second.progress>0. and second.progress<1.)
	var used:=g.gold
	g.destroy(second,true)
	e=g.effects.back()
	assert(e.demolish and e.progress==second.progress and g.graph.open(pos))
	assert(Sites.condition(e.progress,e.hp,e.total).y==0. and g.gold==used+60)
	var unseen:=g.add(S.FARM,CENTER+Vector2i(14,1))
	unseen.red=true
	g.update_sight()
	sites.sample(g)
	assert(not g.seen(unseen) and not sites.current.has(unseen.id))
	g.result="won"
	v.paused=true
	v._process(.1)
	assert(sites.ending==0.)
	v.paused=false
	v._process(.1)
	assert(sites.ending>0.)
	print("Clan ",clan," progress, damage, repair, demolition, fog, pause and final collapse PASS")

func run():
	check_atlases()
	v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for clan in [false,true]: lifecycle(clan)
	v.queue_free()
	await process_frame
	quit()
