extends Node
## Real time limits stay constant at double game speed. Combat and work sounds
## share the visible field, while orders, horns and the end cadence have their own voices.
const S=preload("res://settlement.gd")
var pans:Array[AudioEffectPanner]=[]
const FIGHT=["arcane","bolt","debris","stone","blade","block","siege","arrow","shield","pierce","ward","spell","draw","timber"]
const CLIPS:={
	"arcane":[3,-13,.32],"bolt":[3,-11,.19],"debris":[3,-11,.38],"stone":[3,-10,.32],
	"shield":[3,-11,.24],"pierce":[3,-12,.21],"draw":[3,-15,.3],
	"spell":[3,-14,.35],"ward":[3,-16,.56],"timber":[3,-12,.43],
	"arrow":[3,-12,.18],"hooves":[3,-16,.40],
	"blade":[4,-9,.18], "block":[4,-12,.22], "siege":[4,-9,.24],
	"axe":[3,-15,.42], "pick":[3,-16,.41], "mallet":[3,-14,.38],
	"logs":[3,-16,.60], "coins":[3,-15,.65], "march":[3,-21,.42],
	"order":[3,-11,.11], "select":[1,-14,.13], "ready":[1,-10,.8],
	"build":[1,-10,.18], "done":[1,-9,.7], "crash":[1,-8,.45],
	"flag":[1,-11,1.], "supply":[1,-11,1.], "warning":[1,-6,1.8],
	"won":[1,-5,0.], "lost":[1,-5,0.]
}
var samples:={}
var channels:Array[AudioStreamPlayer]=[]
var cooldown:={}
var cursor:={}
var levels:=[80,75,80,85]
var combat_time:=0.
var clan:=false
var speaker:=-1
var last_line:=""
const LINES=[
	["盾陣就緒","誓守城門","向前推進","緊隨王旗","舉盾迎敵","守住陣線"],
	["箭已上弦","弓手待命","移往高地","保持距離","齊射","瞄準後排"],
	["長槍就位","槍陣待命","列隊前進","跟緊前排","架槍","攔住騎兵"],
	["騎隊聽令","準備出擊","策馬前行","繞過側翼","衝鋒","突破防線"],
	["車組就緒","投石車待命","收起支架","向前推車","校準距離","發射"],
	["願光照耀","聽見召喚","跟隨傷員","我會趕上","守護同伴","治療傷員"],
	["魔力充盈","法陣已備","即刻前往","越過河谷","釋放法術","風暴降臨"],
	["誓護同袍","聖騎士就緒","隨我前進","守住同袍","以光之名","突破敵陣"],
	["重弩就緒","弩手待命","佔領高地","掩護前排","破甲","放箭"],
	["雙斧聽令","渴望戰鬥","跟緊我","進軍","劈開防線","開戰"],
	["巨獸就緒","大地在響","重步前進","靠近城門","撞碎城牆","衝破城門"],
	["有何吩咐","工具帶齊了","馬上動工","這就過去","保護村莊","快來幫忙"],
	["航向已定","全員待命","保持高度","順風前進","瞄準目標","從空中掩護"]]
func gain(index:int)->float:
	return linear_to_db(maxf(.0001,levels[index]*.01))
var music:=true
var ambience:=true
var speech:=false
var answering:=false
var reply:=""
var response_time:=0.
var tracks:Array[AudioStreamPlayer]=[]

func respond(key:String) -> void:
	if response_time>0 or not speech or levels[2]==0: return
	reply={"select":"聽候指令","order":"立即出發","build":"開始準備","done":"工程完成","ready":"部隊就緒","warning":"我方遭到攻擊"}.get(key,"")
	if key=="hurt": reply=["需要支援","我受傷了","請求掩護"].pick_random()
	if speaker in range(LINES.size()) and key in ["select","order","attack"]:
		var index:int=["select","order","attack"].find(key)*2
		var coin:=randi_range(0,1)
		reply=LINES[speaker][index+coin]
		if last_line.ends_with(reply): reply=LINES[speaker][index+1-coin]
	if reply=="": return
	if clan and key in ["attack","order","select"]:
		reply=("赤牙！" if key=="attack" else "遵命，酋長！")+reply
	last_line=reply
	response_time=2.6
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices:=DisplayServer.tts_get_voices_for_language("zh")
		if voices.size()>0:
			var k:=maxi(0,speaker)
			DisplayServer.tts_speak(reply,voices[(k+int(clan))%voices.size()],levels[2],[.86,1.14,.97,.92,.78,1.08,.89,.91,1.07,.85,.77,1.03,.94][k]*(.8 if clan else 1.),1.)
			answering=true

func silence():
	if answering:
		DisplayServer.tts_stop()
		answering=false
	response_time=0.
	reply=""

func layers(dt:float,quiet:bool):
	response_time=maxf(0,response_time-dt)
	combat_time=maxf(0,combat_time-dt)
	for i in tracks.size():
		var ch:=tracks[i]
		var active:bool=not quiet and (ambience if i==1 else music) and levels[1 if i==1 else 0]>0
		if active and not ch.playing: ch.play()
		ch.stream_paused=not active
		var target:float=(-23. if i==1 else -18.)+gain(1 if i==1 else 0)-(6. if response_time>0 else 0.)
		if i!=1 and (i==0)==(combat_time>0): target=-60.
		ch.volume_db=move_toward(ch.volume_db,target,dt*20)


func _ready() -> void:
	for name in ["valley","woodlands","battle"]:
		var layer:=AudioStreamPlayer.new()
		var loop:AudioStreamOggVorbis=load("res://art/sound/"+name+".ogg")
		loop.loop=true
		layer.stream=loop
		layer.volume_db=-60 if name=="battle" else -35
		add_child(layer)
		tracks.append(layer)
	for key in CLIPS:
		samples[key]=[]
		var count:int=CLIPS[key][0]
		for i in count:
			var suffix:=str(i) if count>1 else ""
			samples[key].append(load("res://art/sound/%s%s.ogg"%[key,suffix]))
	for i in 12:
		var ch:=AudioStreamPlayer.new()
		add_child(ch)
		channels.append(ch)
		if i<7:
			var pan:=AudioEffectPanner.new()
			pans.append(pan)
			var bus:=AudioServer.bus_count
			AudioServer.add_bus()
			AudioServer.set_bus_name(bus,"Field%d_%d"%[get_instance_id(),i])
			AudioServer.add_bus_effect(bus,pan)
			ch.bus=AudioServer.get_bus_name(bus)
			ch.playback_type=AudioServer.PLAYBACK_TYPE_STREAM

func _exit_tree():
	for i in pans.size():
		var bus:=AudioServer.get_bus_index("Field%d_%d"%[get_instance_id(),i])
		if bus>0: AudioServer.remove_bus(bus)
	pans.clear()

func stop_all() -> void:
	silence()
	combat_time=0.
	for layer in tracks: layer.stop()
	for ch in channels: ch.stop()
	cooldown.clear()

func play(key:String,distance:=0.,balance:=0.) -> void:
	if key in ["attack","hurt"]:
		respond(key)
		return
	if key in FIGHT: combat_time=7.
	if levels[3]==0:
		respond(key)
		return
	if cooldown.get(key,0.)>0: return
	respond(key)
	var voice:=0
	match key:
		"won","lost":
			stop_all()
			voice=11
		"warning": voice=10
		"select","order": voice=9
		"ready","build","done","crash","flag","supply": voice=8 if channels[7].playing else 7
		_:
			var combat:=key in FIGHT
			voice=0 if combat else 4
			while voice<(4 if combat else 7) and channels[voice].playing: voice+=1
			if voice==(4 if combat else 7): return
	var ch:=channels[voice]
	if voice<pans.size(): pans[voice].pan=clampf(balance,-.78,.78)
	var index:int=cursor.get(key,0)
	var count:int=CLIPS[key][0]
	ch.stream=samples[key][index]
	ch.volume_db=CLIPS[key][1]+gain(3)-clampf(distance,0.,1.)*10.
	ch.pitch_scale=1.+(index-1)*.024-clampf(distance,0.,1.)*.055 if count>1 else 1.
	if key in FIGHT and response_time>0: ch.volume_db-=3.
	ch.play()
	cursor[key]=(index+1)%count
	cooldown[key]=CLIPS[key][2]

func mix(g:S,view:Rect2,dt:float,muted:bool) -> void:
	layers(dt,muted or g.result!="")
	for key in cooldown: cooldown[key]=maxf(0.,cooldown[key]-dt)
	if not muted:
		for key in g.cues:
			if g.result!="" and key!=g.result: continue
			var best:=INF
			var balance:=0.
			for at:Vector2i in g.cues[key]:
				if at==S.INVALID:
					best=0.
					balance=0.
					break
				var pos:=(Vector2(at)+Vector2(.5,.5))*Vector2(32,24)
				if not view.has_point(pos) or not g.sight.visible(at): continue
				var offset:=pos-view.get_center()
				var distance:=offset.length()/maxf(1.,view.size.length()*.5)
				if distance<best:
					best=distance
					balance=offset.x/maxf(1.,view.size.x*.5)
			if best<INF: play(key,best,balance)
	g.cues.clear()
