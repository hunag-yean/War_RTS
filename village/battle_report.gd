extends RefCounted
## The live report uses only the player's information. Reveal enemy sorties at the end.
const S=preload("res://settlement.gd")
const CARD:=Color("142d42")
const RULE:=Color("355166")
const SOFT:=Color("b7cfe1")
const LINE:=Color("81e6bc")

static func events(v,g:S):
	v.panel(Rect2(609,188,370,209),CARD,RULE)
	v.text(Vector2(798,222),"最近五筆",15,SOFT,158)
	if g.journal.is_empty(): v.text(Vector2(609,310),"目前沒有紀錄",17,SOFT,370)
	for i in g.journal.size():
		var item:Vector2i=g.journal[-i-1]
		var y:=258+i*29
		v.text(Vector2(626,y),v.clock_text(item.x),15,SOFT)
		var tint:Color=v.RED if item.y in [2,7,8,10] else LINE
		v.draw_circle(Vector2(698,y-6),3,tint)
		v.text(Vector2(715,y),S.EVENTS[item.y],16,tint)

static func resources(v,g:S):
	var now:=g.income()
	var samples:=g.income_history.duplicate()
	if not samples or samples[-1].x<g.tick: samples.append(Vector3i(g.tick,now.x,now.y))
	if samples.size()==1: samples.push_front(Vector3i.ZERO)
	var peak:=100
	for entry in samples: peak=maxi(peak,maxi(entry.y,entry.z))
	var graph:=Rect2(659,255,290,96)
	var begin:int=samples[0].x
	v.panel(Rect2(609,188,370,209),CARD,RULE)
	v.text(Vector2(795,223),"金 %d"%now.x,15,v.GOLD)
	v.text(Vector2(879,223),"木 %d"%now.y,15,LINE)
	for i in 3:
		var pos:=graph.position+Vector2(0,graph.size.y*i*.5)
		v.draw_line(pos,pos+Vector2(graph.size.x,0),RULE,1)
		v.text(pos+Vector2(-45,5),str(peak-i*peak/2),13,SOFT,40)
	for k in [1,2]:
		var path:=PackedVector2Array()
		for entry in samples:
			path.append(Vector2(graph.position.x+graph.size.x*(entry.x-begin)/maxi(1,g.tick-begin),graph.end.y-graph.size.y*entry[k]/peak))
		v.draw_polyline(path,v.GOLD if k==1 else LINE,2,true)
		v.draw_circle(path[-1],3,v.GOLD if k==1 else LINE)
	v.text(Vector2(646,378),v.clock_text(begin),13,SOFT)
	v.text(Vector2(910,378),v.clock_text(g.tick),13,SOFT)

static func trend(v,g:S) -> void:
	var history:=g.guard_history
	var first:int=history.front().x
	var peak:int=history.back().y
	for sample:Vector2i in history: peak=maxi(peak,sample.y)
	var scale:=maxi(8,ceili(peak/4.)*4)
	var graph:=Rect2(659,255,290,96)
	v.panel(Rect2(609,188,370,209),CARD,RULE)
	v.text(Vector2(790,223),"最高 %d    現有 %d"%[peak,history.back().y],15,LINE,176)
	for i in 3:
		var start:=graph.position+Vector2(0,graph.size.y*i*.5)
		v.draw_line(start,start+Vector2(graph.size.x,0),RULE,1)
		v.text(start+Vector2(-34,5),str(scale-i*scale/2),13,SOFT,24)
	var point:=graph.position
	var path:=PackedVector2Array()
	var span:=maxi(g.tick-first,1)
	for sample:Vector2i in history:
		var x:=graph.position.x+graph.size.x*(sample.x-first)/span
		if not path.is_empty():
			v.draw_rect(Rect2(point,Vector2(x-point.x,graph.end.y-point.y)),Color("478e9f55"))
			path.append(Vector2(x,point.y))
		point=Vector2(x,graph.end.y-graph.size.y*sample.y/scale)
		path.append(point)
	v.draw_rect(Rect2(point,graph.end-point),Color("478e9f55"))
	path.append(Vector2(graph.end.x,point.y))
	v.draw_polyline(path,LINE,2.5,true)
	v.draw_circle(path[-1],4,LINE)
	v.text(Vector2(646,378),v.clock_text(first),13,SOFT)
	v.text(Vector2(910,378),v.clock_text(g.tick),13,SOFT)

static func advice(g:S) -> String:
	if g.front.objective_won():
		if g.conquered: return "王國守住兩座烽火臺，赤牙已撤退。你可以繼續建造村莊。"
		return "赤牙已控制雙臺 60 秒。再戰時按 Z 分兵，按 Q 或 W 集中搶回一座。"
	if g.result=="won" or g.conquered: return "赤牙主堡已陷落。你可以留在河谷，繼續建造村莊。"
	if g.result=="lost": return "主城失守且無法重建。再戰時可留一隊盾衛，按 U 巡邏主城後方。"
	if g.rules.beacons:
		if g.front.control<0: return "赤牙正在控制雙臺。派盾衛前往任一座，進圈中斷倒數。"
		if g.front.control>0: return "守住兩座烽火臺。交戰時計時暫停，失去一座會重新計時。"
		return "按 Z 分兵。控制兩座烽火臺 60 秒，或摧毀赤牙主堡，就能獲勝。"
	if g.count(S.HALL)==0: return "按 3 選城鎮中心，派農民重建後才能繳交資源。"
	if g.count(S.WORKER)==0: return "選城鎮中心，按 T 訓練農民。"
	for site:S.Piece in g.things.values():
		if site.red or site.kind>S.BARRACKS or site.progress>=1: continue
		for id in g.jobs().build:
			if g.things[id].target==site.id:
				return S.NAMES[site.kind]+"施工中，可趁這段時間選盾衛按 U 設定巡邏路線。"
		return S.NAMES[site.kind]+"已停工。選農民後右鍵點工地，讓他繼續施工。"
	if not g.plans.is_empty():
		var reason:=g.plan_status()
		if reason=="": reason="即將動工"
		return "下一座工地為"+S.NAMES[g.plans[0].kind]+"，"+reason+"。"
	if g.count(S.BARRACKS)==0:
		if g.count(S.FARM)>0: return "按 F 選農民，按 2 放置兵營。完工後可訓練盾衛。"
		return "按 F 選農民，預排農舍和兵營。工地開工才會扣除資源。"
	if g.count(S.GUARD)<8: return "點選兵營，按 T 訓練盾衛。留一隊保護採集中的農民。"
	if not g.keep_found: return "選一隊盾衛按 X 偵察進軍，其他部隊留守村莊。"
	return "已發現赤牙主堡。按 End 查看敵營，選擇攻擊方向。"

static func draw(v) -> void:
	var g:S=v.g
	var ended:=g.result!=""
	var won:=g.result=="won"
	var title:="攻下赤牙主堡" if won else ("村莊失守" if ended else "即時戰報")
	if ended and g.front.objective_won(): title="王國守住雙臺" if won else "赤牙控制雙臺"
	if g.rules.mission: title=g.chapter.NAMES[g.rules.mission]+("　"+("★".repeat(g.chapter.stars) if won else "失守") if ended else "")
	v.panel(Rect2(267,89,746,575),v.INK,v.GOLD,13)
	v.button(Rect2(519,610,242,39),"戰局時間軸","history")
	v.sprite(1,Rect2(296,102,68,69))
	v.text(Vector2(379,148),title,30,v.RED if ended and not won else v.GOLD)
	v.text(Vector2(668,155),g.rules.label(),14,SOFT,310)
	v.text(Vector2(668,130),"種子 %05d     ·     %s     ·     %s"%[g.land.number,S.Opponent.LEVELS[g.ai.level],v.clock_text(g.tick)],17,SOFT,310)
	v.draw_line(Vector2(302,170),Vector2(979,170),RULE,1)
	var names:=["擊敗敵軍","我軍陣亡","完成建築","訓練人數"]
	var totals:=[g.slain,g.losses,g.built,g.recruited]
	for i in 4:
		var at:=Vector2(302+(i%2)*149,188+floori(i*.5)*110)
		v.panel(Rect2(at,Vector2(138,99)),CARD,RULE)
		v.text(at+Vector2(0,33),names[i],16,SOFT,138)
		v.text(at+Vector2(0,77),str(totals[i]),32,LINE if i==0 else v.CREAM,138)
	if v.show_journal: events(v,g)
	elif v.show_income: resources(v,g)
	else: trend(v,g)
	v.button(Rect2(623,197,154,36),"戰場紀錄　⇄" if v.show_journal else ("每分鐘採集　⇄" if v.show_income else "軍隊人數　⇄"),"trend","切換兵力、每分鐘採集及戰場紀錄",false,15)
	var economy:="送回 %d 金　 %d 木"%[g.delivered_gold,g.delivered-g.delivered_gold]
	if g.delivered_gold<0: economy="金木送回合計 %d"%g.delivered
	var extra:="探索 %d%%"%g.sight.percent()
	if ended or g.conquered: extra="赤牙突襲 %d 次"%g.ai.attacks
	v.text(Vector2(302,440),"%s      ·      取得補給 %d 次      ·      %s"%[economy,g.front.supplies[0],extra],17,v.GOLD,677)
	v.draw_line(Vector2(302,463),Vector2(979,463),RULE,1)
	var review:=advice(g)
	if g.rules.mission:
		var n:int=g.rules.mission
		review="支線　%s %s　　　速戰　%d 分鐘 %s"%[g.chapter.BONUS[n],"✓" if g.chapter.bonus(g) else "—",g.chapter.LIMIT[n],"✓" if won and g.tick<=g.chapter.LIMIT[n]*300 else "—"]
		if ended:
			v.text(Vector2(300,505),review,17,v.CREAM,680)
			v.button(Rect2(305,545,209,53),"戰役地圖","story_map")
			v.button(Rect2(532,545,209,53),"重玩本關","rematch")
			if won and n not in [5,10]: v.button(Rect2(759,545,209,53),"下一關","story_next","",true)
			return
	v.text(Vector2(300,505),review,17,v.CREAM,680)
	if not ended:
		v.button(Rect2(516,545,248,53),"返回戰場    Tab","close","",true,18)
		return
	if won: v.button(Rect2(305,545,210,53),"繼續建造","close")
	var start:=535 if won else 419
	v.button(Rect2(start,545,210,53),"重選挑戰" if v.duel.active else "換圖再戰","next_map")
	v.button(Rect2(start+230,545,210,53),"同圖再戰","rematch","",true,18)
