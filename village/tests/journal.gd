extends SceneTree
const Save=preload("res://checkpoint.gd")
func _initialize(): call_deferred("run")
func run():
	var v=preload("res://main.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.lobby.act(v,"title_duel")
	v.lobby.act(v,"arena_3")
	v.lobby.act(v,"challenge")
	var g=v.g
	assert(g.command_power(g.forces[v.ids(g.GUARD)[0]],0) and g.journal.back().y==11)
	for i in 8:
		g.step()
		g.log_event(i if i<5 else i+6)
	assert(g.journal.size()==5 and g.journal.front().x==4)
	v.activate("report")
	v.activate("trend")
	v.activate("trend")
	await process_frame
	assert(v.show_journal and not v.show_income)
	var data:=Save.capture(v)
	assert(Save.restore(data).journal==g.journal)
	data.journal[0]=Vector2i(44,15)
	assert(Save.restore(data)==null)
	data.erase("journal")
	assert(Save.restore(data).journal.is_empty())
	v.activate("trend")
	assert(not v.show_journal and not v.show_income)
	v.activate("close")
	g.result="won"
	v.activate("next_map")
	assert(v.lobby.page=="duel")
	print("Bounded combat journal, restore, legacy and AI rematch PASS")
	v.queue_free()
	quit()
