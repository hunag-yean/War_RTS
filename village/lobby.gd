extends RefCounted
## Separate manual records never replace the automatic pair.
const Store=preload("res://checkpoint.gd")
const BG=preload("res://art/sunset.webp")
const OPTIONS=["music","ambience","speech","muted","enhanced","classic"]
const LABELS=["背景音樂","林間環境音","英文角色回應","全部靜音","光影與打擊特效","左側指令欄"]
var page:=""
var previous:=""
var slots:Array=[]
var groups:Array=[]
var chosen:=-1
var focus:=0
var note:=""
var config:="user://preferences_27.cfg"

func prefs(v,write:=false) -> void:
	var f:=ConfigFile.new()
	if not write and f.load(config)!=OK: return
	for field in ["drag_speed","wheel_speed"]:
		if write: f.set_value("camera",field,v.get(field))
		else:
			var value=f.get_value("camera",field,100)
			if value is int: v.set(field,clampi(value,50,200))
	if write:
		f.set_value("camera","labels",v.label_scale)
		f.set_value("camera","guides",v.show_guide)
	else:
		var scale=f.get_value("camera","labels",100)
		var guides=f.get_value("camera","guides",true)
		if scale is int: v.label_scale=clampi(scale,85,115)
		if guides is bool: v.show_guide=guides
	for key in OPTIONS:
		var holder=v.audio if key in ["music","ambience","speech"] else v
		# Before recorded voices, "speech" defaulted to off and was saved even
		# when only camera settings changed. Persist the new choice separately.
		var setting:String="unit_voices" if key=="speech" else key
		if write: f.set_value("game",setting,holder.get(key))
		else:
			var value=f.get_value("game",setting,true if key=="speech" else holder.get(key))
			if value is bool: holder.set(key,value)
	if write: f.set_value("game","volumes",v.audio.levels)
	else:
		var levels=f.get_value("game","volumes",[])
		if levels is Array and levels.size()==4:
			for i in 4:
				if levels[i] is int: v.audio.levels[i]=clampi(levels[i],0,100)
	if write:
		if f.save(config)!=OK: note="無法寫入偏好設定"
	else: v.layout(v.classic)

func enter(v):
	v.cancel()
	v.audio.stop_all()
	if v.started:
		v.save_game()
	if v.started or not v.pending_save:
		v.pending_save=v.saves.latest(v)
	previous=""
	home("title")
	note=""
	chosen=-1

func records(v,source:String):
	page="records"
	previous=source
	chosen=-1
	note=""
	slots.clear()
	groups.clear()
	for i in 3:
		var store:=Store.new()
		store.enabled=v.saves.enabled
		store.prefix=v.saves.prefix+"manual"+str(i)+"_"
		groups.append(store)
		var data:=store.latest(v)
		slots.append(data)

func home(section:String):
	page=section
	focus=0

func entries(v) -> Array:
	if page=="games":
		return [
			["快速對戰","title_duel","標準主堡戰與 6 種 AI 挑戰"],
			["自訂遭遇戰","title_custom","地圖、種子、陣營與起始資源"],
			["自由練習","title_practice","富足資源　·　不存檔"],
			["返回　Esc","title_back",""]]
	var items:=[["單人戰役","title_campaign",""],["自訂遊戲","title_games",""],
		["讀取存檔","title_records",""],["遊戲設定","title_preferences",""]]
	if v.pending_save:
		items.push_front(["繼續遊戲　"+v.clock_text(v.pending_save.simulation.tick),"title_continue",""])
	if not OS.has_feature("web"): items.append(["離開遊戲","title_quit",""])
	return items

func draw_home(v):
	var games:=page=="games"
	var items:=entries(v)
	v.draw_string_outline(v.FACE,Vector2(0,119),"王 國 邊 境",HORIZONTAL_ALIGNMENT_CENTER,1280,72,10,Color("171627"))
	v.text(Vector2(0,119),"王 國 邊 境",72,Color("fff0c0"),1280)
	for side in [-1,1]:
		v.draw_line(Vector2(640+side*96,157),Vector2(640+side*218,157),v.GOLD,1.4,true)
		v.draw_circle(Vector2(640+side*96,157),3,v.GOLD)
	v.caption(Vector2(0,166),"自 訂 遊 戲" if games else "河 谷 守 望",25,v.GOLD,1280)

	# Keep the sunset and both faction portraits visible above the menu.
	var height:=3*70+45 if games else items.size()*47
	var y:=662-height
	var frame:=Rect2(444,y-12,392,height+24)
	v.panel(frame,Color("091422f2"),Color("d9ac67"),8)
	v.draw_rect(frame.grow(-5),Color("a8824d80"),false,1)
	for i in items.size():
		var item:Array=items[i]
		var detail:bool=item[2]!=""
		var row:=Rect2(456,y,368,70 if detail else (45 if games else 47))
		y+=int(row.size.y)
		v.zones.append([row,item[1]])
		var mid:=row.get_center()
		if i==focus:
			v.panel(row.grow(-2),Color("624122"),Color("ebbb6e"),4)
			for side in [-1,1]:
				var tip:=mid+Vector2(side*153,0)
				v.draw_colored_polygon(PackedVector2Array([tip+Vector2(0,-5),tip+Vector2(4,0),tip+Vector2(0,5),tip+Vector2(-4,0)]),v.GOLD)
		elif i>0 and i-1!=focus:
			v.draw_line(row.position+Vector2(25,0),row.position+Vector2(row.size.x-25,0),Color("ba98604d"),1)
		v.text(Vector2(row.position.x,mid.y+(-2 if detail else 7)),item[0],20,v.GOLD if i==focus else v.CREAM,row.size.x)
		if detail: v.text(Vector2(row.position.x,mid.y+21),item[2],14,v.CREAM if i==focus else v.MUTED,row.size.x)
	v.caption(Vector2(0,703),"V"+str(ProjectSettings.get_setting("application/config/version"))+"　·　單人即時戰略",14,v.CREAM,1280)

func draw(v):
	v.zones.clear()
	v.hover=""
	v.draw_texture_rect(BG,Rect2(0,0,1280,720),false)
	v.draw_rect(Rect2(0,0,1280,720),Color("0d132626"))
	if page=="duel":
		v.duel.menu(v)
		return
	if page=="campaign":
		v.story.draw(v)
		return
	if page in ["title","games"]:
		draw_home(v)
		return
	if page=="exit":
		v.draw_rect(Rect2(0,0,1280,720),Color("0611278a"))
		v.panel(Rect2(392,268,496,184),Color("0b1929f8"),v.GOLD,9)
		v.text(Vector2(392,338),"確定要離開遊戲嗎？",25,v.CREAM,496)
		v.button(Rect2(428,372,202,49),"取消　Esc","title_back","",focus==0,18)
		v.button(Rect2(650,372,202,49),"離開遊戲","exit_confirm","",focus==1,18)
		return
	v.draw_rect(Rect2(0,0,1280,720),Color("0611278a"))
	v.panel(Rect2(282,91,716,538),Color("0c192af8"),v.GOLD,12)
	if page=="camera":
		v.text(Vector2(282,155),"鏡頭與選取",26,v.GOLD,716)
		for i in 3:
			var key:String=["drag_speed","wheel_speed","label_scale"][i]
			var y:=175+i*49
			v.text(Vector2(361,y+27),["中鍵拖曳與平移","滾輪縮放","介面字級"][i],18)
			v.button(Rect2(647,y,49,40),"－","slow_"+key)
			v.text(Vector2(704,y+27),str(v.get(key))+"%",18,v.MINT,107)
			v.button(Rect2(819,y,49,40),"＋","fast_"+key)
		v.button(Rect2(359,323,509,37),"隊形落點預覽　"+("開啟" if v.show_guide else "關閉"),"toggle_slots","",v.show_guide)
		v.text(Vector2(282,423),"編隊  Ctrl + 1 – 0　　　追加路線  Shift",17,v.MUTED,716)
		v.text(Vector2(282,466),"框選農民與軍隊  Alt　　　同類單位  Ctrl",17,v.MUTED,716)
	elif page=="volume":
		v.text(Vector2(282,150),"音量設定",27,v.GOLD,716)
		for i in 4:
			var y:=196+i*77
			v.text(Vector2(352,y+28),["背景音樂","自然環境","角色語音","遊戲音效"][i],18)
			v.button(Rect2(485,y,54,42),"－","quieter_"+str(i))
			v.draw_rect(Rect2(558,y+16,194,9),v.INK)
			v.draw_rect(Rect2(558,y+16,194*v.audio.levels[i]*.01,9),v.GOLD)
			v.text(Vector2(756,y+28),str(v.audio.levels[i])+"%",16,v.CREAM,70)
			v.button(Rect2(831,y,54,42),"＋","louder_"+str(i))
		v.text(Vector2(282,527),"戰鬥時配樂會自動切換，角色說話時降低音樂音量。",15,v.MUTED,716)
	elif page=="prefs":
		v.text(Vector2(282,148),"遊戲設定",27,v.GOLD,716)
		for i in OPTIONS.size():
			var k:String=OPTIONS[i]
			var holder=v.audio if i<3 else v
			v.text(Vector2(361,202+i*51),LABELS[i],18)
			v.button(Rect2(722,174+i*51,192,38),"開啟" if holder.get(k) else "關閉","pref_"+k,"",holder.get(k))
		v.text(Vector2(282,519),"英文配音搭配繁中字幕。多人選取時由第一位回應。F8 可開關。",15,v.MUTED,716)
	else:
		v.text(Vector2(282,148),"戰局存檔",27,v.GOLD,716)
		for i in 3:
			var y:=182+104*i
			var data:Dictionary=slots[i]
			var label:="空白欄位"
			var detail:="尚未儲存戰局"
			if data:
				var g=data.simulation
				label="種子 %d　·　%s　·　%s"%[g.land.number,g.rules.MODE,v.clock_text(g.tick)]
				detail="%s　·　%s　·　%s　·　%s"%[("赤牙" if g.rules.clan else "王國"),g.ai.LEVELS[g.ai.level],g.rules.STYLES[g.rules.style],["單挑","有盟軍","孤軍","聯軍"][g.rules.teams]]
			v.panel(Rect2(318,y,644,92),Color("12253a"),Color("48637b"))
			v.text(Vector2(343,y+55),str(i+1),24,v.GOLD)
			v.text(Vector2(383,y+37),label,16)
			v.text(Vector2(383,y+66),detail,14,v.MUTED)
			if v.started and not v.duel.active and not v.g.rules.practice and previous=="battle":
				v.button(Rect2(728,y+23,101,46),"確認覆寫" if chosen==i else "儲存","store_"+str(i),"",chosen==i,15)
			if data: v.button(Rect2(841,y+23,99,46),"讀取","load_"+str(i))
		v.text(Vector2(282,521),"讀取後暫停　·　自動存檔另行保留",15,v.MUTED,716)
	if note: v.text(Vector2(282,548),note,16,v.MINT,716)
	if page=="prefs":
		v.button(Rect2(337,564,192,42),"音量設定","open_mix")
		v.button(Rect2(544,564,192,42),"鏡頭與選取","open_camera")
		v.button(Rect2(751,564,192,42),"返回　Esc","title_back")
	else: v.button(Rect2(403,564,474,42),"返回　Esc","title_back")

func act(v,key:String):
	if page=="exit":
		if key=="title_back": home("title")
		elif key=="exit_confirm" and not OS.has_feature("web"):
			v.audio.stop_all()
			v.get_tree().quit()
		return
	if key=="title_quit" and page=="title" and not OS.has_feature("web"):
		home("exit")
		return
	if key=="title_games":
		home("games")
		return
	if key=="title_back" and page in ["games","duel"]:
		home("games" if page=="duel" else "title")
		return
	if page=="duel":
		v.duel.choose(v,key)
		return
	if key=="title_duel":
		v.duel.scenario=v.duel.STANDARD
		page="duel"
		return
	if key=="title_campaign":
		v.story.open(v)
		return
	if page=="campaign":
		v.story.act(v,key)
		return
	if key=="open_camera":
		page="camera"
		return
	if key=="toggle_slots":
		v.show_guide=not v.show_guide
		prefs(v,true)
		return
	if key in ["fast_label_scale","slow_label_scale"]:
		v.label_scale=clampi(v.label_scale+(5 if key=="fast_label_scale" else -5),85,115)
		prefs(v,true)
		return
	if key.begins_with("fast_") or key.begins_with("slow_"):
		var field:=key.substr(5)
		v.set(field,clampi(v.get(field)+(25 if key.begins_with("fast_") else -25),50,200))
		prefs(v,true)
		return
	if key=="open_mix":
		page="volume"
		return
	if key=="title_back" and page in ["camera","volume"]:
		page="prefs"
		return
	if key.begins_with("louder_") or key.begins_with("quieter_"):
		var i:=int(key.right(1))
		v.audio.levels[i]=clampi(v.audio.levels[i]+(5 if key.begins_with("louder") else -5),0,100)
		prefs(v,true)
		return
	if key.begins_with("pref_"):
		var k:=key.trim_prefix("pref_")
		var holder=v.audio if k in ["music","ambience","speech"] else v
		holder.set(k,not holder.get(k))
		if k=="classic": v.layout(v.classic)
		prefs(v,true)
		return
	if key.begins_with("store_"):
		if v.g.rules.practice or v.duel.active: return
		var i:=int(key.right(1))
		if slots[i] and chosen!=i:
			chosen=i
			note="再按一次確認覆寫第 %d 格"%(i+1)
			return
		chosen=-1
		if groups[i].write(v):
			slots[i]=groups[i].latest(v)
			note="已儲存到第 %d 格"%(i+1)
		else: note="無法儲存，請檢查本機儲存空間"
		return
	if key.begins_with("load_"):
		v.pending_save=slots[int(key.right(1))]
		key="title_continue"
	match key:
		"title_back":
			if previous=="battle":
				page=""
				v.confirm="options"
			else: home("title")
			slots.clear()
		"title_records": records(v,"title")
		"title_preferences":
			page="prefs"
			note=""
			previous="title"
		"title_continue":
			if not v.pending_save: return
			page=""
			v.resume_game()
			slots.clear()
		"title_practice":
			page=""
			var options=v.Sim.Rules.new()
			options.practice=true
			options.stock=2
			v.restart(v.Sim.Map.DEMO,null,options,0)
			v.activate("play")
		"title_custom":
			var source:=page
			page=""
			v.restart(v.Sim.Map.DEMO,null,v.Sim.Rules.new(),1)
			v.activate("setup")
			v.setup.return_page=source

func input(v,e:InputEvent):
	if e is InputEventMouseMotion:
		v.point=e.position
		if page in ["title","games","exit"]:
			var count:int=2 if page=="exit" else entries(v).size()
			if count!=v.zones.size(): return
			for i in count:
				if v.zones[i][0].has_point(e.position):
					focus=i
					break
	elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		for zone in v.zones:
			if zone[0].has_point(e.position):
				act(v,zone[1])
				break
	elif e is InputEventKey and e.pressed and not e.echo:
		var accept:bool=e.keycode in [KEY_ENTER,KEY_KP_ENTER]
		if e.keycode==KEY_ESCAPE and page!="title": act(v,"title_back")
		elif page=="exit":
			if e.keycode in [KEY_LEFT,KEY_RIGHT,KEY_TAB]: focus=1-focus
			elif accept: act(v,"title_back" if focus==0 else "exit_confirm")
		elif page=="campaign" and accept: act(v,"story_start")
		elif page=="duel" and accept: act(v,"challenge")
		elif page in ["title","games"]:
			var items:=entries(v)
			if e.keycode in [KEY_UP,KEY_DOWN]:
				focus=posmod(focus+(1 if e.keycode==KEY_DOWN else -1),items.size())
			elif accept and focus<items.size(): act(v,items[focus][1])
			elif e.keycode==KEY_O: act(v,"title_custom")
