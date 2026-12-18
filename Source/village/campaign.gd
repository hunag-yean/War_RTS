extends RefCounted
const Ch=preload("res://chapter.gd")
const Save=preload("res://checkpoint.gd")
var best:=[0,0,0,0,0,0]
var chosen:=1
var archive=Save.new()
var resume:={}
var saved:=false

func path(v)->String:
	return v.lobby.config+".chronicle"

func open(v):
	v.cancel()
	v.lobby.page="campaign"
	v.lobby.previous="title"
	archive.enabled=v.saves.enabled
	archive.prefix="story_"+v.saves.prefix
	resume=archive.latest(v)
	if resume and (not resume.simulation.rules.mission or resume.simulation.result!=""): resume={}
	var file:=ConfigFile.new()
	if archive.enabled and file.load(path(v))==OK:
		for i in range(1,6): best[i]=clampi(int(file.get_value("stars",str(i),0)),0,3)
	chosen=1
	while chosen<5 and best[chosen]>0: chosen+=1

func record(v):
	var g=v.g
	if not g.rules.mission or saved or g.result!="won": return
	var n:int=g.rules.mission
	best[n]=maxi(best[n],g.chapter.stars)
	saved=true
	if not v.saves.enabled: return
	var file:=ConfigFile.new()
	for i in range(1,6): file.set_value("stars",str(i),best[i])
	if file.save(path(v))!=OK: v.g.alert("戰役進度儲存失敗")

func start(v,n:int):
	if n<1 or n>5 or (n>1 and best[n-1]==0): return
	var rules=v.Sim.Rules.new()
	rules.mission=n
	rules.biome=Ch.LAND[n]
	rules.stock=2
	rules.style=[0,0,5,2,3,4][n]
	rules.teams=int(n==5)
	v.lobby.page=""
	v.restart(Ch.SEEDS[n],null,rules,1 if n==5 else 0)
	v.activate("play")
	v.g.alert(Ch.MAIN[n],"flag")

func act(v,key:String):
	if key.begins_with("chapter_"):
		var n:=int(key.right(1))
		if n==1 or best[n-1]: chosen=n
	elif key=="story_start": start(v,chosen)
	elif key=="story_resume" and resume:
		v.pending_save=resume
		v.lobby.page=""
		v.resume_game()
	elif key=="title_back": v.lobby.page="title"

func draw(v):
	v.draw_rect(Rect2(0,0,1280,720),Color("0610239a"))
	v.panel(Rect2(128,65,1024,590),Color("0b1827ee"),v.GOLD,12)
	v.text(Vector2(177,131),"第一章　河谷守望",34,v.GOLD)
	v.text(Vector2(769,127),"星鐵王國　／　北境遠征",19,v.CREAM,333)
	v.draw_line(Vector2(174,157),Vector2(1106,157),Color("896a41"),2)
	for i in range(1,6):
		var y:=185+69*(i-1)
		var locked:bool=i>1 and not best[i-1]
		if i<5: v.draw_line(Vector2(185,y+31),Vector2(185,y+86),v.GOLD,2)
		v.draw_circle(Vector2(185,y+26),8,v.MUTED if locked else v.GOLD)
		v.button(Rect2(207,y,309,53),"%02d　%s　%s"%[i,Ch.NAMES[i],"未開放" if locked else "★".repeat(best[i])],"chapter_"+str(i) if not locked else "info","",i==chosen,17)
	v.panel(Rect2(544,185,548,330),Color("16293b"),Color("8a7653"),6)
	v.Ranks.site(v,chosen==5,[0,2,12,3,7,14][chosen],Rect2(950,194,116,108),Color.WHITE)
	v.text(Vector2(568,240),Ch.NAMES[chosen],28,v.GOLD)
	var story:String=Ch.LORE[chosen]
	var split:=story.find("。")+1
	v.text(Vector2(568,278),story.left(split),17,v.CREAM)
	v.text(Vector2(568,307),story.substr(split),17,v.CREAM)
	for i in 3:
		var goal:String=[Ch.MAIN[chosen],Ch.BONUS[chosen],"%d 分鐘內完成"%Ch.LIMIT[chosen]][i]
		v.text(Vector2(570,369+i*52),["主線","支線","速戰"][i],16,v.GOLD)
		v.text(Vector2(627,369+i*52),goal,17,v.CREAM)
	v.button(Rect2(175,554,173,51),"返回　Esc","title_back")
	if resume: v.button(Rect2(367,554,351,51),"續玩　"+Ch.NAMES[resume.simulation.rules.mission],"story_resume")
	v.button(Rect2(775,554,317,51),"出征　"+Ch.NAMES[chosen],"story_start","",true,19)
	v.caption(Vector2(174,634),"出征會更新戰役自動存檔，遭遇戰進度另存。",14,v.MUTED,920)
