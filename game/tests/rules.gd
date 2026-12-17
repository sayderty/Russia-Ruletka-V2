extends SceneTree

const Shift=preload("res://Shift.gd")
var r=Shift.new()

func check_pairs():
	r.start(1)
	var s=r.s
	s.r=1
	s.old=r.letter(true,-1)
	s.old.room=0
	var fresh=r.letter(true,-1)
	for a in range(1,11):
		for b in range(1,11):
			s.old.k=a
			fresh.k=b
			for hp in range(1,5):
				s.h=hp
				for same in [false,true]:
					var result=r.preview(fresh,same)
					var two=mini(a,b) if same else 0
					var one=a+b-two*2
					var lethal=(one if hp==1 else 0)+(two if hp<=2 else 0)
					assert(result==[(20-one-two)*5,one*5,two*5,lethal*5])
	s.h=2
	fresh.item=6
	assert(r.preview(fresh,true)[3]==0)
	s.h=1
	assert(r.preview(fresh,true)[3]==50)
	s.t=75
	assert(r.letter(false,1).k==2)
	assert(r.letter(false,-1).k==3)
	s.i=0
	s.r=1
	s.old.u=0
	s.bag=[7]
	s.phase="plan"
	r.commit(false,false,0,false)
	assert(s.h==1 and s.q==1 and s.bag.is_empty())
	var after=s.duplicate(true)
	r.commit(true,false,-1,false)
	assert(s==after)

func simulate(code,style):
	r.start(code,code%5-1)
	var s=r.s
	var steps=0
	while s.phase!="grade":
		steps+=1
		assert(steps<100)
		match s.phase:
			"story": r.next_story(true)
			"event": r.event(style==2 and r.event_ok())
			"plan":
				var bold=r.forced() or style==1 or (style==2 and s.i%2==1)
				var send=style==2 and s.i==5 and r.can_send()
				var same=s.h!=2
				var slot=0 if s.bag.size() and r.allowed(s.bag[0],bold,same) else -1
				var item=s.bag[slot] if slot>=0 else -1
				var odds=r.preview(r.letter(bold,item),same)
				r.commit(bold,same,slot,send)
				if not send: assert(odds[s.receipt.damage]>0)
			"receipt": r.advance()
			"draft": r.upgrade(s.draft[0])
			"shop":
				if style==2:
					for g in [-2,-1]:
						if r.buyable(g) and s.cash>=15: r.buy(g)
				r.travel()
			"choice": r.finish(5 if r.unlock() else 4)
		assert(s.cash>=0 and s.h>=0 and s.h<=4 and s.t>=0 and s.t<=100)
	assert(s.done==4 or s.h==0)
	assert(r.grade().points<=100)
	return s.ending

func _init():
	check_pairs()
	var ends=[0,0,0]
	var examples={}
	for code in range(100001,100301):
		for style in 3:
			var n=simulate(code,style)
			ends[n-3]+=1
			if not examples.has(n): examples[n]=[code,style]
	assert(ends.min()>0)
	print("PASS | 800 paired previews | 900 shifts | endings ",ends," | examples ",examples)
	quit()
