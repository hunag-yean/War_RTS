extends Control
## Tactical overlay in the same 1280 x 720 canvas as the projected picking rays.
const Battle = preload("res://battle.gd")
const IVORY := Color("fcf3d9")
const GOLD := Color("f6cd7a")
const DIM := Color("abc0c1")
const INK := Color("101e27f7")
const EDGE := Color("516569")
const MINT := Color("94ffae")
const CORAL := Color("ff8665")
const BLUE := Color("7accff")
var game
var font := SystemFont.new()
var sizes: Array[Button] = []
var slots: Array[Button] = []
var shape: Button
var pause_button: Button
var assault: Button
var restart: Button
var panels: Array[Control] = []

func setup(level) -> void:
	game = level
	font.font_names = PackedStringArray(["Microsoft JhengHei","Noto Sans CJK TC","PingFang TC","Noto Serif CJK TC"])
	theme = Theme.new()
	theme.default_font = font
	theme.default_font_size = 16
	# Only the two strips intercept map input. A drag that ends here still selects.
	for rect in [Rect2(0,0,1280,65), Rect2(0,616,1280,104)]:
		var block := Control.new()
		block.position = rect.position
		block.size = rect.size
		add_child(block)
	button(700,14,76,36,"圖鑑 G","切換兩族兵種、檢視骨架和動作",game.inspect_guard)
	for i in 3:
		var n: int = [12,48,96][i]
		var item := button(785+49*i,14,45,36,str(n),"每方 %d 人，重新開戰" % n,game.change_size.bind(n))
		item.toggle_mode = true
		sizes.append(item)
	button(943,14,94,36,"換邊 Tab","交換陣營並重新開戰",game.swap_team)
	pause_button = button(1045,14,107,36,"暫停 空白","暫停期間仍可下達命令",game.toggle_pause)
	button(1160,14,99,36,"重開 R","重開本局",game.reset)
	for i in 9:
		var item := button(305+46*i,656,41,49,str(i+1),"Ctrl + 數字編隊，數字選取，連按兩次定位",choose.bind(i+1))
		item.toggle_mode = true
		item.add_theme_font_size_override("font_size",15)
		slots.append(item)
	shape = button(739,656,96,49,"方陣 Q","循環切換下次移動的隊形",game.cycle_shape)
	assault = button(843,656,108,49,"進攻 A","再點地面攻擊移動，點敵軍集中攻擊",game.ready_attack)
	assault.toggle_mode = true
	button(959,656,94,49,"駐守 S","停止行軍，攻擊射程內的敵人",game.stop)
	button(1061,656,94,49,"渡河 C","選取的部隊向對岸攻擊移動",game.cross)
	button(1163,656,96,49,"全選","Ctrl + A 選取所有友軍",game.select_all)
	restart = button(563,387,154,43,"再戰一局   R","重新開始",game.reset)

func choose(number: int) -> void:
	game.group(number, Input.is_key_pressed(KEY_CTRL), Input.is_key_pressed(KEY_SHIFT))

func style(bg: Color, edge: Color, radius := 5) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = bg
	box.border_color = edge
	box.set_border_width_all(1)
	box.set_corner_radius_all(radius)
	return box

func button(x: int, y: int, w: int, h: int, label: String, tip: String, action: Callable) -> Button:
	var b := Button.new()
	b.position = Vector2(x,y)
	b.size = Vector2(w,h)
	b.focus_mode = Control.FOCUS_NONE
	b.text = label
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.tooltip_text = tip
	b.add_theme_stylebox_override("normal",style(Color("223640"),EDGE))
	b.add_theme_stylebox_override("hover",style(Color("35515a"),GOLD))
	b.add_theme_stylebox_override("pressed",style(Color("805628"),GOLD))
	b.add_theme_stylebox_override("hover_pressed",style(Color("906334"),GOLD))
	b.add_theme_color_override("font_color",IVORY)
	b.pressed.connect(action)
	add_child(b)
	if y > 600:
		panels.append(b)
	return b

func refresh() -> void:
	var ended: bool = game.battle.result != Battle.Outcome.PLAYING
	restart.visible = ended
	for item in panels:
		item.disabled = ended
	for item in sizes:
		item.set_pressed_no_signal(int(item.text) == game.squad_size)
	for i in slots.size():
		var members: Array = game.groups.get(i+1,[])
		var count := members.size()
		var item := slots[i]
		item.text = str(i+1) + ("\n%d人" % count if count else "")
		item.set_pressed_no_signal(count > 0 and members == game.selected)
		item.modulate = Color.WHITE if count else Color("93a3a9")
	shape.text = game.FORMATIONS[game.shape] + " Q"
	assault.set_pressed_no_signal(game.aiming)
	pause_button.disabled = ended
	pause_button.text = "繼續 空白" if game.paused else "暫停 空白"
	queue_redraw()

func words(pos: Vector2, text: String, size: int, color := IVORY, width := -1.0) -> void:
	draw_string(font,pos,text,HORIZONTAL_ALIGNMENT_CENTER if width > 0 else HORIZONTAL_ALIGNMENT_LEFT,width,size,color)

func strip(rect: Rect2) -> void:
	draw_rect(rect, INK)
	draw_line(rect.position,rect.position + Vector2(rect.size.x,0),EDGE)
	draw_line(rect.end-Vector2(rect.size.x,0),rect.end,EDGE)

func crest(x: int, y: int, tint: Color) -> void:
	var p := Vector2(x,y)
	var pts := PackedVector2Array([p+Vector2(-11,-13),p+Vector2(11,-13),p+Vector2(10,4),p+Vector2(0,13),p+Vector2(-10,4)])
	draw_colored_polygon(pts,tint.darkened(0.45))
	pts.append(pts[0])
	draw_polyline(pts,tint,1.7,true)
	draw_line(p-Vector2(0,9),p+Vector2(0,6),IVORY,2,true)
	draw_line(p+Vector2(-5,-3),p+Vector2(5,-3),IVORY,2,true)

func draw_header(b: Battle) -> void:
	strip(Rect2(0,0,1280,64))
	words(Vector2(22,39),"王國邊境",22,GOLD)
	words(Vector2(133,39),"雙橋會戰",17,DIM)
	var left := CORAL if game.red else BLUE
	var right := BLUE if game.red else CORAL
	crest(257,32,left)
	words(Vector2(280,38),"赤牙氏族" if game.red else "星鐵王國",18,left)
	words(Vector2(362,39),str(b.friendly_count),22,IVORY,42)
	words(Vector2(421,38),"對",15,DIM)
	words(Vector2(453,39),str(b.enemy_count),22,IVORY,42)
	words(Vector2(501,38),"星鐵王國" if game.red else "赤牙氏族",18,right)
	crest(597,32,right)
	var seconds := floori(b.time * Battle.TICK)
	words(Vector2(635,39),"%02d:%02d" % [floori(seconds/60.0),seconds % 60],18,IVORY)

func draw_selection(b: Battle) -> void:
	if game.selected.is_empty():
		words(Vector2(26,661),"尚未選取部隊",20,GOLD)
		words(Vector2(26,691),"左鍵點選或拖曳框選",16,DIM)
		return
	var id: int = game.selected[0]
	var u := b.troops[id]
	var frame: AtlasTexture = game.assets[u.sprite].get_frame_texture("idle_se",0)
	var ratio := 68.0 / maxf(frame.region.size.x, frame.region.size.y)
	var size := frame.region.size * ratio
	draw_style_box(style(Color("263d42"),Color("a69060")),Rect2(19,630,76,76))
	draw_texture_rect_region(frame.atlas,Rect2(Vector2(57,668) - size*0.5,size),frame.region)
	var title: String = game.title_of(id) if game.selected.size() == 1 else "已選取  %d 人" % game.selected.size()
	words(Vector2(109,652),title,18,GOLD)
	var hp := 0
	var maximum := 0
	for member in game.selected:
		hp += b.troops[member].hp
		maximum += b.troops[member].max_hp
	var detail := "攻擊 %d   射程 %d" % [u.damage,u.reach] if game.selected.size() == 1 else ("赤牙氏族" if game.red else "星鐵王國")
	words(Vector2(109,675),detail,15,DIM)
	draw_rect(Rect2(109,687,168,5),Color("34504c"))
	draw_rect(Rect2(109,687,168.0*hp/maximum,5),MINT)
	words(Vector2(109,709),"%d / %d" % [hp,maximum],13,IVORY)

func draw_footer(b: Battle) -> void:
	strip(Rect2(0,616,1280,104))
	draw_selection(b)
	words(Vector2(305,643),"編隊",16,GOLD)
	words(Vector2(353,643),"Ctrl + 數字儲存   ·   數字選取   ·   連按定位",15,DIM)
	words(Vector2(739,643),"左鍵框選   ·   右鍵移動或集火   ·   Shift 加選   ·   F 流場",15,DIM)

func draw_units(b: Battle, unit: float) -> void:
	var target := -1
	for id in game.selected:
		var cmd := b.troops[id].command
		if cmd.mode == Battle.Mode.FOCUS and b.valid(cmd.target,false):
			target = cmd.target
			break
	for u in b.troops:
		if u.hp <= 0:
			continue
		var hot: bool = game.hovered == u.id or target == u.id
		var chosen: bool = u.ally and game.selected.has(u.id)
		var p: Vector2 = game.screen(u.id)
		var color := MINT if u.ally else CORAL
		if hot or chosen:
			draw_set_transform(p,0,Vector2(1,0.51))
			# Leave the rear arc open so the ring does not cross boots or riders.
			draw_arc(Vector2.ZERO,unit*0.42,-0.55,PI+0.55,24,Color("0a1f2299"),3.6,true)
			draw_arc(Vector2.ZERO,unit*0.42,-0.55,PI+0.55,24,IVORY if hot and u.ally else color,1.8,true)
			draw_set_transform(Vector2.ZERO)
		if hot or (chosen and game.selected.size() <= 16) or u.hp < u.max_hp:
			var width := clampf(unit*0.67,18,48)
			var pos := (p - Vector2(width*0.5,unit*(1.54 if u.role in [2,3] else 1.31)+4)).round()
			draw_rect(Rect2(pos-Vector2.ONE,Vector2(width+2,5)),Color("0d1a1ede"))
			draw_rect(Rect2(pos,Vector2(maxf(1,width*u.hp/u.max_hp),3)),color)
			if u.id == target:
				draw_colored_polygon([pos+Vector2(width/2,-4),pos+Vector2(width/2-5,-11),pos+Vector2(width/2+5,-11)],CORAL)

func draw_effects(b: Battle, unit: float) -> void:
	var now: float = b.time + (game.elapsed + game.after_end) / Battle.TICK
	for shot in b.shots:
		var start: Vector2 = game.camera.unproject_position(game.ground(shot.from)) - Vector2(0,unit*0.72)
		var finish: Vector2 = game.screen(shot.target) - Vector2(0,unit*0.52)
		var progress := clampf((now - shot.start) / (shot.end - shot.start),0,1)
		var arc := unit * (1.7 if shot.role == 7 else 0.55)
		var pos := start.lerp(finish,progress) - Vector2(0,sin(progress*PI)*arc)
		var dir := (finish - start - Vector2(0,cos(progress*PI)*arc*PI)).normalized()
		var tint := Color("8af7ff") if shot.role == 5 else GOLD
		draw_line(pos - dir*unit*0.48,pos,Color("4e331b"),3.5,true)
		draw_line(pos - dir*unit*0.46,pos,tint,1.5,true)
		draw_circle(pos,unit*0.13 if shot.role == 7 else 2.4,tint)
	for hit in b.hits:
		var t: float = (now - hit.tick) / 12.0
		if t > 1:
			continue
		var point: Vector2 = game.screen(hit.id) - Vector2(0,unit*0.62)
		if t < 0.33:
			for i in 6:
				var ray := Vector2.RIGHT.rotated(i*PI/3)
				draw_line(point+ray*t*unit*0.8,point+ray*(t+0.15)*unit,IVORY,2,true)
		if unit > 40 or game.squad_size == 12:
			point -= Vector2(12,unit*(0.58+t*0.63))
			var label := "−%d" % hit.damage
			draw_string_outline(font,point,label,HORIZONTAL_ALIGNMENT_LEFT,-1,15,3,Color(0.1,0,0,1-t))
			words(point,label,15,Color(1,0.94,0.71,1-t))

func draw_orders(b: Battle) -> void:
	if game.mark_time > 0:
		var p: Vector2 = game.camera.unproject_position(game.ground(game.mark))
		var tint := CORAL if game.mark_attack else GOLD
		draw_arc(p,12+game.mark_time*5,0,TAU,40,tint,2.5,true)
		draw_circle(p,3,tint)
		if b.last_order:
			for slot in b.last_order.slots:
				draw_circle(game.camera.unproject_position(game.ground(slot)),2.3,tint)
	if game.aiming:
		draw_arc(game.pointer,12,0,TAU,30,CORAL,2.5,true)
		for i in 4:
			var dir := Vector2.RIGHT.rotated(i*PI/2)
			draw_line(game.pointer+dir*6,game.pointer+dir*18,CORAL,2,true)
	if game.dragging:
		var box := Rect2(game.anchor,game.pointer-game.anchor).abs()
		draw_rect(box,Color("5bf3bc32"))
		draw_rect(box,MINT,false,1.8)

func banner(y: float, text: String, tint: Color) -> void:
	var width := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x + 40
	var x := (1280-width)*0.5
	draw_style_box(style(INK,EDGE,17),Rect2(x,y,width,34))
	words(Vector2(x,y+23),text,16,tint,width)

func _draw() -> void:
	if not game or not game.battle:
		return
	var b: Battle = game.battle
	var unit: float = game.scale_factor()
	draw_units(b,unit)
	draw_effects(b,unit)
	draw_orders(b)
	draw_header(b)
	draw_footer(b)
	if b.result != Battle.Outcome.PLAYING:
		draw_rect(Rect2(0,64,1280,552),Color("07121a68"))
		draw_style_box(style(INK,GOLD,10),Rect2(440,258,400,193))
		var title: String = ["","戰役勝利","戰役失利","雙方全滅"][b.result]
		words(Vector2(440,316),title,32,GOLD,400)
		words(Vector2(440,357),"我軍存活 %d    ·    擊敗敵軍 %d" % [b.friendly_count,game.squad_size-b.enemy_count],18,IVORY,400)
		return
	if game.paused:
		banner(77,"戰術暫停    ·    可下令，按空白鍵繼續",GOLD)
	if game.aiming:
		banner(568,"點地面攻擊移動，點敵軍集火    ·    Esc 取消",CORAL)
	elif game.notice_time > 0:
		banner(568,game.message,IVORY)
	elif not b.started:
		banner(568,"殲滅對岸敵軍    ·    按 C 渡河或右鍵下令",GOLD)
	elif b.time < 60:
		banner(568,"敵軍即將出擊",CORAL)
	elif b.valid(game.hovered,false):
		var enemy := b.troops[game.hovered]
		banner(568,"%s    ·    生命 %d / %d    ·    右鍵集火" % [game.title_of(enemy.id),enemy.hp,enemy.max_hp],CORAL)
