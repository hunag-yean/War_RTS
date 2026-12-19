extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
var v
func play(n:int):
	for i in n:
		v.g.step()
		if v.g.result!="": break
func _initialize(): call_deferred("run")
func run():
	v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.lobby.act(v,"title_campaign")
	v.lobby.act(v,"switch_book")
	assert(v.story.chosen==6)
	v.lobby.act(v,"chapter_10")
	assert(v.story.chosen==6)
	for n in range(6,11):
		v.story.start(v,n)
		var g:S=v.g
		assert(g.rules.mission==n and g.rules.clan)
		var troops:Array=v.ids(S.GUARD)
		var workers:Array=v.ids(S.WORKER)
		print("Start ",n," ",g.chapter.point(g)," ",g.chapter.goal(g))
		var r:=Save.restore(Save.capture(v))
		assert(r and r.chapter.id==n and r.rules.clan)
		match n:
			6:
				var site:=g.destination_for_building(S.FARM,g.land.blue.farm)
				assert(g.build(S.FARM,site,workers,1))
				play(120)
				preload("res://tests/fixture.gd").gather(v.g)
				S.Industry.act(v,"research_1")
			7:
				for i in 3:
					g.order(troops,g.chapter.point(g))
					play(150)
					if g.result!="": break
			8:
				preload("res://tests/fixture.gd").gather(v.g)
				for once in 4: g.recruit(g.forces[v.ids(S.BARRACKS)[0]])
				g.secure(troops,g.land.posts[1])
				for j in 320:
					g.step()
					if g.chapter.stage>=15: break
				assert(g.chapter.stage>=15 and Save.restore(Save.capture(v)).chapter.stage==g.chapter.stage)
				g.command_power()
				play(45)
				g.secure(v.ids(S.GUARD),g.land.posts[1])
			9,10:
				preload("res://tests/fixture.gd").gather(v.g)
				for once in 4: g.recruit(g.forces[v.ids(S.BARRACKS)[0]])
				play(140)
				g.assault(v.ids(S.GUARD))
		play(900)
		print("End ",n," ",g.result," stars ",g.chapter.stars," tick ",g.tick," ",g.chapter.goal(g))
		if g.result!="won": quit(1); return
		v.story.record(v)
		assert(v.story.best[n]>0 and v.story.best[1]==0)
		v.refresh_display(0,[])
		await process_frame
	v.activate("story_map")
	v.lobby.act(v,"chapter_10")
	assert(v.story.chosen==10)
	print("Fang campaign 5/5 live orders, saves and separate unlocks PASS")
	v.queue_free()
	quit()
