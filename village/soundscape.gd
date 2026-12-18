extends Node
## Real time limits stay constant at double game speed. Combat and work sounds
## share the visible field, while orders, horns and the end cadence have their own voices.
const S=preload("res://settlement.gd")
const CLIPS:={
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
var music:=true
var ambience:=true
var speech:=false
var answering:=false
var reply:=""
var response_time:=0.
var tracks:Array[AudioStreamPlayer]=[]

func respond(key:String) -> void:
	if response_time>0 or not speech: return
	reply={"select":"聽候指令","order":"立即出發","build":"開始準備","done":"工程完成","ready":"部隊就緒","warning":"我方遭到攻擊"}.get(key,"")
	if reply=="": return
	response_time=2.6
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var voices:=DisplayServer.tts_get_voices_for_language("zh")
		if voices.size()>0:
			DisplayServer.tts_speak(reply,voices[0],72,.96,1.)
			answering=true

func silence():
	if answering:
		DisplayServer.tts_stop()
		answering=false
	response_time=0.
	reply=""

func layers(dt:float,quiet:bool):
	response_time=maxf(0,response_time-dt)
	for i in tracks.size():
		var ch:=tracks[i]
		var active:bool=not quiet and (music if i==0 else ambience)
		if active and not ch.playing: ch.play()
		ch.stream_paused=not active
		var target:float=(-20. if i==0 else -24.)-(6. if response_time>0 else 0.)
		ch.volume_db=move_toward(ch.volume_db,target,dt*20)


func _ready() -> void:
	for name in ["valley","woodlands"]:
		var layer:=AudioStreamPlayer.new()
		var loop:AudioStreamOggVorbis=load("res://art/sound/"+name+".ogg")
		loop.loop=true
		layer.stream=loop
		layer.volume_db=-35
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

func stop_all() -> void:
	silence()
	for layer in tracks: layer.stop()
	for ch in channels: ch.stop()
	cooldown.clear()

func play(key:String) -> void:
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
			var combat:=key in ["blade","block","siege"]
			voice=0 if combat else 4
			while voice<(4 if combat else 7) and channels[voice].playing: voice+=1
			if voice==(4 if combat else 7): return
	var ch:=channels[voice]
	var index:int=cursor.get(key,0)
	var count:int=CLIPS[key][0]
	ch.stream=samples[key][index]
	ch.volume_db=CLIPS[key][1]
	ch.pitch_scale=1.+(index-1)*.024 if count>1 else 1.
	ch.play()
	cursor[key]=(index+1)%count
	cooldown[key]=CLIPS[key][2]

func mix(g:S,view:Rect2,dt:float,muted:bool) -> void:
	layers(dt,muted or g.result!="")
	for key in cooldown: cooldown[key]=maxf(0.,cooldown[key]-dt)
	if not muted:
		for key in g.cues:
			if g.result!="" and key!=g.result: continue
			for at:Vector2i in g.cues[key]:
				if at==S.INVALID or (g.sight.visible(at) and view.has_point((Vector2(at)+Vector2(.5,.5))*Vector2(32,24))):
					play(key)
					break
	g.cues.clear()
