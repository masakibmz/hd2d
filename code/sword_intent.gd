extends RefCounted

## A single buffered intent for the next legal cancel, plus two physical
## latches. Key-up never creates an attack. This matters when a dialogue,
## a lost-focus notification or an evade consumed the corresponding press.
const TAP=.157
const QUEUE=.232
var primary=0
var secondary=0
var flight=false
var age=0.
var pending=""
var lifetime=0.

func reset():
	primary=0
	secondary=0
	flight=false
	age=0.
	clear()

func clear():
	pending=""
	lifetime=0.

func tick(dt:float):
	if primary:age+=dt
	if pending!="":
		lifetime-=dt
		if lifetime<=0.:clear()

func put(key:String,buffer_time=QUEUE):
	pending=key
	lifetime=buffer_time

func press(key:String,source:int):
	match key:
		"attack":
			var first=primary==0
			primary|=source
			if first:
				age=0.
				put(key)
		"guard":
			var first=secondary==0
			secondary|=source
			if first:
				put(key,.167)
		"flight":
			flight=true
			if pending!="ultimate":put(key)
		"ultimate":
			put(key)
		"dash","taiji","parry","execute","art":
			# Only a legal cancel releases a held sword. A dash that times
			# out on cooldown must not swallow the actual key-up.
			put(key,.181)
		"tap":
			put("attack")

func lift(key:String,source:int):
	if key=="attack":
		var before=primary
		primary&= ~source
		return before!=0 and primary==0
	secondary&= ~source
	return false
