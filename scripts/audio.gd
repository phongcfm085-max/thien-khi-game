extends Node
## The soundtrack is a looped recording. Impacts, fire and UI sounds are short
## synthesized one-shots. Pitch randomization keeps repeated casts distinct.
const TRACK = preload("res://assets/grove.ogg")
const TIMBRES = {
	"tag":[0.26,364,1070,0.08,0.31], "punch":[0.19,156,52,0.48,0.41],
	"swoop":[0.31,327,71,0.72,0.44], "counter":[0.44,984,252,0.32,0.38],
	"kindle":[0.62,106,680,0.24,0.33], "wing":[0.28,680,388,0.4,0.28],
	"solar":[1.28,95,29,0.78,0.79],
	"charged":[0.30,534,1050,0.17,0.28], "burst":[0.91,118,26,0.78,0.86],
	"rain":[0.69,470,74,0.93,0.31], "stone":[0.37,169,41,0.79,0.43],
	"bolt":[0.20,740,99,0.37,0.34], "hit":[0.17,240,64,0.61,0.45],
	"dash":[0.25,475,124,0.86,0.30], "flare":[0.48,507,50,0.78,0.57],
	"blast":[0.53,136,29,0.71,0.68], "light":[0.28,248,556,0.38,0.28],
	"charge":[1.34,86,486,0.52,0.50], "boom":[1.63,108,27,0.74,0.96],
	"pickup":[0.34,711,1463,0.04,0.20], "warn":[0.71,241,88,0.27,0.35],
	"quake":[0.85,106,35,0.65,0.78], "hurt":[0.23,208,49,0.64,0.55],
	"win":[0.94,533,1366,0.12,0.36], "tap":[0.12,619,412,0.09,0.21],
	"break":[0.32,207,20,0.73,0.48], "thud":[0.20,126,31,0.63,0.45]
}
var music = AudioStreamPlayer.new()
var samples = {}
var voices = []
var cursor = 0
var enabled = true

func _ready():
	add_child(music)
	music.stream=TRACK
	music.stream.loop=true
	music.volume_db=-11.5
	for i in 10:
		var v=AudioStreamPlayer.new()
		add_child(v)
		voices.append(v)
	for key in TIMBRES:
		samples[key]=synthesize(key)

func synthesize(key:String) -> AudioStreamWAV:
	var q=TIMBRES[key]
	var snd=AudioStreamWAV.new()
	snd.format=AudioStreamWAV.FORMAT_16_BITS
	snd.mix_rate=22050
	var count=int(snd.mix_rate*q[0])
	var data=PackedByteArray()
	data.resize(count*2)
	var angle=0.0
	var noise=0.0
	for i in count:
		var u=float(i)/count
		var env=(1.0-u)*(1.0-u)*minf(1.0,i/52.0)
		if key=="charge":
			env=pow(u,1.2)*(1.0-smoothstep(0.91,1.0,u))
		var pitch=q[2]+(q[1]-q[2])*pow(1-u,4 if q[1]>q[2] else 0.71)
		angle+=TAU*pitch/22050.0
		noise=lerpf(noise,randf_range(-1,1),0.17 if q[2]<90 else 0.42)
		var value=env*q[4]*((sin(angle)+sin(angle*1.98)*0.31)*(1-q[3])+noise*2.35*q[3])
		data.encode_s16(i*2,int(clampf(value,-0.96,0.96)*31300))
	snd.data=data
	return snd

func enable(value:bool):
	enabled=value
	if enabled and not music.playing:
		music.play()
	if not enabled:
		music.stop()
		for v in voices:
			v.stop()

func play(key:String):
	if not enabled or not samples.has(key):
		return
	var v=voices[cursor]
	cursor=(cursor+1)%voices.size()
	v.stream=samples[key]
	v.pitch_scale=randf_range(0.94,1.06) if key!="charge" else 1.0
	v.volume_db=-2
	v.play()

func _exit_tree():
	enable(false)
	music.stream=null
	for v in voices:
		v.stream=null
	voices.clear()
	samples.clear()

