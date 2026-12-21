extends SceneTree
const S=preload("res://settlement.gd")
const Bank=preload("res://voice_bank.gd")
var v

func _initialize(): call_deferred("run")

func check_clips():
	var paths:={}
	for role in Bank.ROLES:
		var bank:Dictionary=Bank.ROLES[role]
		for action in ["select","order","attack"]:
			var captions:Array=bank[action]
			assert(captions.size()==3 and captions[0]!=captions[1] and captions[1]!=captions[2] and captions[0]!=captions[2])
			for i in captions.size():
				var path:="res://art/voices/%s_%s%d.ogg"%[bank.id,action,i]
				var clip:AudioStreamOggVorbis=load(path)
				assert(not paths.has(path) and clip and not clip.loop and clip.get_length()>.4 and clip.get_length()<3.)
				paths[path]=true
	assert(paths.size()==198)
	for key in v.audio.NOTICES:
		for i in v.audio.NOTICES[key].size():
			var clip:AudioStreamOggVorbis=load("res://art/voices/notice_%s%d.ogg"%[key,i])
			assert(clip and clip.get_length()>.4)

func run():
	v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.activate("play")
	var g:S=v.g
	var a=v.audio
	assert(a.speech and not v.muted and a.dialogue.max_polyphony==1)
	check_clips()
	var soldier:S.Piece=g.forces[v.ids(S.GUARD)[0]]
	var worker:S.Piece=g.forces[v.ids(S.WORKER)[0]]
	var hall:S.Piece=g.forces[v.ids(S.HALL)[0]]
	# Exercise the real first slot and clan mapping, including workers and airships.
	var original:=soldier.variant
	var heard:={}
	for clan in [false,true]:
		g.rules.clan=clan
		for role in ([0,1,2,3,4,5,6,9,10,11] if clan else [0,1,2,3,4,5,6,7,8,11]):
			soldier.variant=role
			v.selected=[soldier.id,worker.id]
			v.unit_reply("select")
			var title:String=(S.Corps.RED if clan else S.Corps.BLUE)[role]
			assert(a.reply==Bank.ROLES[title].select[0])
			heard[title]=true
		v.selected=[worker.id,soldier.id]
		v.unit_reply("select")
		var name_:String="苦工" if clan else "農民"
		assert(a.reply==Bank.ROLES[name_].select[0])
		heard[name_]=true
	assert(heard.size()==22)
	g.rules.clan=false
	soldier.variant=1
	a.stop_all()
	a.next_line.clear()

	# No per-member or per-tick reply. The next command can follow immediately.
	var entire_map:=Rect2(0,0,99999,99999)
	v.box_select(entire_map,false,true)
	assert(v.selected.size()>1 and v.selected[0]==soldier.id)
	assert(a.next_line=={"archer_select":1} and a.dialogue.playing)
	var dest:=g.land.blue.gate
	v.focus_at(v.loc(dest))
	for cell in g.spaces(hall.area):
		if g.graph.open(cell) and not v.pick(v.loc(cell)):
			dest=cell
			break
	var event:=InputEventMouseButton.new()
	event.button_index=MOUSE_BUTTON_RIGHT
	event.position=v.loc(dest)*v.zoom+v.offset
	event.pressed=true
	assert(v.FIELD.has_point(event.position))
	v._input(event)
	assert(a.reply==Bank.ROLES["弓箭手"].order[0] and a.dialogue.playing)
	var last=a.next_line.duplicate()
	a.mix(g,Rect2(),.1,false)
	assert(last==a.next_line)
	for i in 6:
		v.give_order(v.selected,dest)
	assert(last==a.next_line and a.reply==Bank.ROLES["弓箭手"].order[0])
	for i in [1,2,0]:
		a.silence()
		v.give_order(v.selected,dest)
		assert(a.reply==Bank.ROLES["弓箭手"].order[i])
	v.field_order(dest,"advance")
	assert(a.reply==Bank.ROLES["弓箭手"].attack[0])

	v.point=v.avatar_bounds(worker).get_center()*v.zoom+v.offset
	v.click(false,false)
	assert(v.selected==[worker.id] and a.reply==Bank.ROLES["農民"].select[0])
	v.box_select(entire_map,true,false)
	assert(v.selected[0]==worker.id and a.reply==Bank.ROLES["農民"].select[1])
	v.squad(KEY_3,true)
	v.selected=[]
	v.squad(KEY_3,false)
	assert(v.selected[0]==worker.id and a.reply==Bank.ROLES["農民"].select[2])
	v.give_order(v.selected,dest)
	assert(a.reply==Bank.ROLES["農民"].order[0])

	# Rally points, automated trips, foreign units and empty selections are silent.
	a.silence()
	v.selected=[hall.id]
	v.give_order(v.selected,dest)
	v.unit_reply("select")
	v.selected=[g.find_red(S.HALL).id]
	v.unit_reply("select")
	v.selected=[soldier.id]
	soldier.banner=1
	v.unit_reply("select")
	soldier.banner=0
	soldier.red=true
	v.unit_reply("select")
	soldier.red=false
	v.selected=[]
	v.unit_reply("select")
	v.selected=[worker.id]
	g.order(v.selected,dest)
	a.mix(g,Rect2(),.1,false)
	assert(a.reply=="" and not a.dialogue.playing)
	v.unit_reply("select")
	v.activate("speech")
	assert(not a.speech and not a.dialogue.playing and a.reply=="")
	v.unit_reply("order")
	assert(not a.dialogue.playing)
	v.activate("speech")
	a.levels[2]=0
	v.unit_reply("select")
	assert(not a.dialogue.playing)
	a.levels[2]=80
	v.unit_reply("order")
	assert(a.dialogue.playing)
	v.activate("sound")
	v.unit_reply("select")
	assert(not a.dialogue.playing and a.reply=="")
	soldier.variant=original
	v.muted=false
	v.duel.crowd(v)
	a.next_line.clear()
	v.box_select(Rect2(Vector2(54,73)*v.CELL,Vector2(19,19)*v.CELL),false,false)
	assert(v.selected.size()==75 and a.next_line=={"guard_select":1})
	v.unit_reply("order")
	assert(a.next_line=={"guard_select":1,"guard_order":1})
	a.stop_all()
	await create_timer(.45).timeout
	v.queue_free()
	await process_frame
	print("22 roles, 198 replies, 7 reports, 75v75 first speaker, command timing and mute PASS")
	quit()
