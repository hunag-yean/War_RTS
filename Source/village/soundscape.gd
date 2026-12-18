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

func _ready() -> void:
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
	for ch in channels: ch.stop()
	cooldown.clear()

func play(key:String) -> void:
	if cooldown.get(key,0.)>0: return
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
	for key in cooldown: cooldown[key]=maxf(0.,cooldown[key]-dt)
	if not muted:
		for key in g.cues:
			if g.result!="" and key!=g.result: continue
			for at:Vector2i in g.cues[key]:
				if at==S.INVALID or (g.sight.visible(at) and view.has_point((Vector2(at)+Vector2(.5,.5))*Vector2(32,24))):
					play(key)
					break
	g.cues.clear()
