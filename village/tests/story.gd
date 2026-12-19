extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
var v
func _initialize(): call_deferred("run")
func play(n:int):
	for i in n:
		v.g.step()
		if v.g.result!="": return
func run():
	v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.lobby.act(v,"title_campaign")
	await process_frame
	assert(v.lobby.page=="campaign")
	v.story.start(v,5)
	assert(not v.started)
	for n in range(1,6):
		v.story.start(v,n)
		var g:S=v.g
		assert(g.rules.mission==n and g.result=="" and g.chapter.id==n)
		var troops:Array=v.ids(S.GUARD)
		var workers:Array=v.ids(S.WORKER)
		print("Mission ",n," at ",g.chapter.point(g))
		assert(Save.restore(Save.capture(v)).chapter.id==n)
		match n:
			1:
				var hall=g.things[v.ids(S.HALL)[0]]
				g.recruit(hall)
				play(70)
				assert(not g.chapter.bonus(g))
				assert(g.build(S.FARM,g.land.blue.farm,workers))
				play(110)
				assert(g.build(S.BARRACKS,g.land.blue.camp,workers))
				play(110)
				for once in 2: g.recruit(g.things[v.ids(S.BARRACKS)[0]])
				play(100)
				assert(g.chapter.bonus(g) and Save.restore(Save.capture(v)).chapter.stage==2)
				preload("res://tests/fixture.gd").gather(v.g)
				play(180)
			2:
				g.order(troops,g.chapter.point(g))
			3:
				var c:=g.land.bridge.get_center()
				var d:=1 if g.land.blue.center.x>c.x else -1
				g.order(troops,c+Vector2i(d*4,1))
				g.bridge_order(workers)
			4:
				g.secure(troops,g.land.posts[0])
				play(160)
				var spot:=g.destination_for_building(S.FARM,g.land.posts[0])
				print("Tower ",spot," post ",g.front.posts[0].side)
				assert(spot!=S.INVALID and g.build(S.FARM,spot,workers,2))
			5:
				preload("res://tests/fixture.gd").gather(v.g)
				var b=g.things[v.ids(S.BARRACKS)[0]]
				for once in 3: g.recruit(b)
				play(160)
				g.assault(v.ids(S.GUARD))
		play(700)
		print("Result ",g.result," stars ",g.chapter.stars," tick ",g.tick," goal ",g.chapter.goal(g))
		if g.result!="won": quit(1); return
		v.story.record(v)
		v.refresh_display(0,[])
		await process_frame
		assert(v.story.best[n]>=1)
	print("Campaign 5/5 via live orders, unlocks, save round trips PASS")
	v.queue_free()
	quit()
