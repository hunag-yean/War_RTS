extends SceneTree
const S=preload("res://settlement.gd")
const Save=preload("res://checkpoint.gd")
var v
func _initialize():
	call_deferred("run")

func key(code:int,ctrl:=false,shift:=false,alt:=false):
	var e:=InputEventKey.new()
	e.keycode=code
	e.ctrl_pressed=ctrl
	e.shift_pressed=shift
	e.alt_pressed=alt
	e.pressed=true
	v._input(e)

func run():
	v=preload("res://village.tscn").instantiate()
	v.saves.enabled=false
	root.add_child(v)
	v.set_process(false)
	v.muted=true
	v.activate("play")
	var g:S=v.g
	var guards:Array=v.ids(S.GUARD)
	var workers:Array=v.ids(S.WORKER)
	var hall:Array=v.ids(S.HALL)
	var lead:S.Piece=g.forces[guards[0]]
	var mason:S.Piece=g.forces[workers[0]]
	v.selected=workers.duplicate()
	for d in 10:
		var k:=KEY_0+d
		key(k)
		assert(v.place<0 and v.confirm=="" and v.selected==workers)
		var team:Array=guards if d else hall
		v.selected=team.duplicate()
		key(k,true)
		v.selected=[]
		key(k)
		assert(v.selected==team and v.place<0)
		v.selected=workers.duplicate()
	assert(Save.capture(v).ui[Save.UI.find("groups")]==v.groups and v.groups.size()==10)
	key(KEY_1,false,true)
	key(KEY_1,false,true)
	assert(v.selected==workers+guards)
	key(KEY_TAB)
	assert(v.selected==workers)
	key(KEY_TAB)
	assert(v.selected==guards)
	key(KEY_TAB)
	assert(v.selected==workers+guards)
	v.selected=workers.duplicate()
	key(KEY_1,true,true)
	assert(v.members(KEY_1)==guards+workers)
	key(KEY_1,false,false,true)
	assert(v.members(KEY_1)==guards)
	v.following=true
	key(KEY_1)
	assert(v.following)
	key(KEY_1)
	assert(not v.following)
	key(KEY_B)
	assert(v.place<0 and v.confirm=="" and v.selected==guards)
	key(KEY_P)
	assert(v.action=="patrol")
	key(KEY_H)
	assert(lead.task=="hold")
	key(KEY_S)
	assert(lead.task=="idle")
	v.selected=[mason.id]
	key(KEY_G)
	assert(v.action=="work")
	key(KEY_R)
	assert(v.action=="repair")
	key(KEY_ESCAPE)
	v.point=v.avatar_bounds(lead).get_center()*v.zoom+v.offset
	v.command()
	assert(mason.task=="escort" and mason.escort==lead.id)
	var loaded:S=Save.restore(Save.capture(v))
	assert(loaded and loaded.forces[mason.id].escort==lead.id)
	key(KEY_S)
	assert(mason.task=="idle")
	g.report_attack(mason)
	v.following=true
	key(KEY_SPACE)
	assert(not v.following and not v.paused)
	key(KEY_F10)
	assert(v.confirm=="options")
	key(KEY_F10)
	assert(v.confirm=="")
	assert(v.edge_scroll(Vector2(1279,357))==Vector2.RIGHT)
	v.down=true
	assert(v.edge_scroll(Vector2(1279,357))==Vector2.ZERO)
	v.down=false
	for classic in [true,false]:
		v.layout(classic)
		v.refresh_display(0,[])
		await process_frame
		await process_frame
		for d in 10:
			assert(v.zones.any(func(z):return z[1]=="squad_"+str(d)))
	print("10 groups, cycle, commands, follow, save, shortcuts and both layouts PASS")
	quit()
