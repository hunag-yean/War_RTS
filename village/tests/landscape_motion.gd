extends "res://tests/review31617.gd"
const Nature=preload("res://landscape_motion.gd")
const Tiles=preload("res://terrain_tiles.gd")

func mesh():
	var rig:=Nature.new()
	assert(rig.links.size()==Nature.COLS*Nature.ROWS*6)
	for uvs in rig.tree_uv:
		assert(uvs.size()==rig.joints.size())
		for uv in uvs: assert(Rect2(0,0,1,1).has_point(uv))
	assert(rig.tree_uv[0][0]==rig.tree_uv[2][Nature.COLS])
	assert(rig.tree_uv[1][0]==rig.tree_uv[4][Nature.COLS])
	for pine in [false,true]:
		for i in 240:
			var t:=i*.025
			var wind:=Nature.wind(Vector2(350,600),t)
			var hit:=Nature.recoil(fposmod(t,.8))
			var points:=PackedVector2Array()
			for uv in rig.joints:
				var d:=Nature.branch(uv,132.,wind,t,pine,hit)
				assert(d.is_finite() and d.length()<15.)
				if uv.y>=.85: assert(d==Vector2.ZERO)
				points.append(uv*Vector2(106,132)+d)
			for k in range(0,rig.links.size(),3):
				var a:=points[rig.links[k]]
				var b:=points[rig.links[k+1]]
				var c:=points[rig.links[k+2]]
				assert((b-a).cross(c-a)>0.)
	assert(Nature.recoil(-1.)==0. and Nature.recoil(.8)==0.)
	print("Oak and pine, fixed roots, UVs and 480 gust/impact poses PASS")

func rivers():
	for side in [64,128]:
		for seed_id in [60811,60812,23456]:
			var land:=S.Map.new(seed_id,side)
			var path:=Tiles.river_profile(land)
			assert(path.get_height()==side)
			for p:Vector2i in land.river:
				var sample:=path.get_pixel(0,p.y)
				var center:=255.*sample.r+sample.g
				assert(sample.a==1. and absf(center-p.x-.5)<3.1)
			assert(path.get_data()==Tiles.river_profile(land).get_data())
	print("Six seeded river profiles, both map sizes and bridge variants PASS")

func gather(clan:bool):
	yard(clan)
	var fx:Nature=v.nature
	var count:=fx.patches.size()
	assert(count>0 and fx.strikes.is_empty())
	var key:Vector2i=fx.patches.keys()[0]
	var example:Nature.Grass=fx.patches[key][0]
	fx.seed_meadow(g.land,v.tiles)
	assert(fx.patches[key][0].blades==example.blades)
	for chunk in fx.patches.values():
		for plant:Nature.Grass in chunk:
			assert(not g.land.water.has(plant.cell) and v.tiles.describe(plant.cell)=="草地")
	var tree:=g.add(S.TREE,CENTER+Vector2i(-4,-1))
	var mine:=g.add(S.MINE,CENTER+Vector2i(1,-2))
	var a:=g.add(S.WORKER,CENTER+Vector2i(-2,0))
	var b:=g.add(S.WORKER,CENTER+Vector2i(0,0))
	var remote:=g.add(S.MINE,CENTER+Vector2i(12,9))
	var enemy:=g.add(S.WORKER,CENTER+Vector2i(11,9),true)
	g.refresh_graph()
	g.update_sight()
	assert(g.order([a.id],tree.at,tree.id))
	assert(g.order([b.id],mine.at,mine.id))
	assert(not g.seen(remote))
	var hits:=0
	for i in range(1,13):
		g.cues.clear()
		g.step()
		enemy.work=3
		enemy.task="gather"
		enemy.resource=remote.id
		fx.sample(g)
		assert(not fx.strikes.has(remote.id) and fx.patches.size()==count)
		var strike:=i in [3,7,11]
		assert(g.cues.has("axe")==strike and g.cues.has("pick")==strike)
		if strike:
			assert(fx.contact(v,tree)==Vector2(0,-1) and fx.contact(v,mine)==Vector2(0,1))
			hits+=1
		assert(not strike or fx.contact(v,g.known[mine.id]).x<0.)
	assert(hits==3 and mine.hp==mine.total-20 and tree.hp==tree.total-20)
	v.paused=true
	v.refresh_display(0.,[])
	var clock:float=v.tiles.brush.get_shader_parameter("seconds")
	var previous:=fx.contact(v,mine)
	v._process(.17)
	assert(v.tiles.brush.get_shader_parameter("seconds")==clock and previous==fx.contact(v,mine))
	v.paused=false
	v.speed=2.
	v._process(.05)
	assert(is_equal_approx(v.tiles.brush.get_shader_parameter("seconds"),clock+.1))
	g.destroy(mine)
	assert(g.graph.open(mine.at) and fx.contact(v,mine).x<0.)
	g.step()
	fx.sample(g)
	assert(not fx.strikes.has(mine.id))
	print("Clan ",clan," meadow, two jobs, fog, pause, 2x and depletion PASS")

func run():
	mesh()
	rivers()
	v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	for clan in [false,true]: gather(clan)
	v.queue_free()
	await process_frame
	quit()
