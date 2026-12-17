extends RefCounted
const C = preload("res://Content.gd")
var s: Dictionary = {}

func start(code:int, benefit:int=-1, practice:=false):
	var rng=RandomNumberGenerator.new()
	rng.seed=code
	var rooms=[]
	for r in 4:
		var letters=[]
		var pool=range(6)
		for j in 6:
			letters.append({id=pool.pop_at(rng.randi_range(0,pool.size()-1)),u=rng.randi_range(0,19)})
		var goods=[rng.randi_range(0,3)]
		while goods.size()<4:
			var p=rng.randi_range(1,100)
			var g=rng.randi_range(0,3) if p<=55 else (rng.randi_range(4,6) if p<=85 else rng.randi_range(7,9))
			if not goods.has(g): goods.append(g)
		rooms.append({letters=letters,event=r*2+rng.randi_range(0,1),goods=goods,draft_seed=rng.randi()})
	s={code=code,benefit=benefit,practice=practice,rooms=rooms,r=0,i=0,h=4,t=0,cash=3,q=0,b=0,done=0,
		bag=[0] if benefit==3 else [],perks=[],ticket=benefit==2,old={},history=[],phase="story",scene=0,
		step=0,ending=-1,receipt={},draft=[],buys=0}
	reset_room()

func reset_room():
	s.event=-1
	s.sent=false
	s.silent=false
	s.hurt=false
	s.urgent=false
	s.buys=0
	if 7 in s.perks and s.h<=2: s.t=maxi(0,s.t-12)

func capacity():
	return 3 if s.benefit==0 else 2

func event_ok():
	var e=s.rooms[s.r].event
	return (e not in [0,2,4] or s.bag.size()<capacity()) and (e!=7 or s.h<4)

func event(take:bool):
	if take and not event_ok(): return
	if take:
		s.event=s.rooms[s.r].event
		s.t=clampi(s.t+[10,8,18,-20,8,-25,-30,0][s.event],0,100)
		match s.event:
			0: s.bag.append(1)
			2: s.bag.append(6)
			4: s.bag.append(0)
			7: s.h+=1
	s.phase="plan"

func paired():
	return not s.old.is_empty() and s.old.room<s.r

func can_send():
	return s.r<3 and not s.sent and not paired()

func forced():
	return s.event==5 and s.i==0

func allowed(item:int, bold:bool, same:bool):
	if item==-1: return true
	if s.event==6 and s.i<2: return false
	match item:
		3,4: return bold
		5: return paired() and not same
		6: return paired()
		7: return s.h<4
	return true

func stress(item:int):
	return maxi(0,s.t-(14 if item==1 else (35 if item==9 else 0)))

func letter(bold:bool,item:int):
	var k=2+3*int(bold)+int(s.r>=2)+int(stress(item)>=75)
	if s.event==1 and s.i==0: k-=1
	if s.event==3 and s.i==0: k+=1
	if s.event==7 and s.i<2: k+=2
	if 6 in s.perks and bold and not s.urgent: k-=1
	k-=1 if item==0 else (3 if item==4 else 0)
	return {k=clampi(k,1,10),bold=bold,item=item,room=s.r,id=s.rooms[s.r].letters[s.i].id}

# Preview and commit use the same resolver. Preview never reads the sealed index.
func resolve(fresh:Dictionary, same:bool, u:int):
	var pair=paired()
	var pages=[s.old,fresh] if pair else [fresh]
	var damage=0
	var hits=0
	var money=0
	var urgent=0
	var dt=-18 if fresh.item==5 else 0
	var marks=[]
	for j in pages.size():
		var p=pages[j]
		var hit=u>=20-p.k if j==1 and not same else u<p.k
		marks.append(hit)
		if hit:
			if p.item!=8: damage+=1
			if p.item!=2: dt+=10 if hits==0 and not s.hurt and 5 in s.perks else 18
			hits+=1
		else:
			if p.item!=8: money+=3 if p.bold else 1
			if p.bold:
				urgent+=1
				dt+=-10 if p.item==3 else 4
			else: dt-=5 if 4 in s.perks else 3
	if pair and same and hits==0: money+=2
	if fresh.item==6: damage=mini(damage,1)
	var health=maxi(0,s.h+int(fresh.item==7)-damage)
	return {h=health,damage=damage,hits=hits,money=money if health else 0,b=urgent if health else 0,
		t=clampi(stress(fresh.item)+dt,0,100) if health else stress(fresh.item),marks=marks}

func preview(fresh:Dictionary,same:bool):
	var odds=[0,0,0,0]
	for u in 20:
		var out=resolve(fresh,same,u)
		odds[out.damage]+=5
		if not out.h: odds[3]+=5
	return odds

func commit(bold:bool,same:bool,slot:int,send:bool):
	if s.phase!="plan" or (send and not can_send()) or (forced() and not bold): return
	if slot>=s.bag.size(): return
	var item=s.bag[slot] if slot>=0 else -1
	if not allowed(item,bold,same): return
	var fresh=letter(bold,item)
	var pair=paired()
	var info={sent=send,pair=pair,same=same,newer=fresh,prior=s.old if pair else {},u=-1,damage=0,money=0,before=s.h,dt=0}
	var t0=s.t
	if slot>=0: s.bag.remove_at(slot)
	if item==9: s.silent=true
	if bold: s.urgent=true
	if send:
		fresh.u=s.rooms[s.r].letters[s.i].u
		s.old=fresh
		s.sent=true
		s.t=stress(item)
		s.h+=int(item==7)
	else:
		var u=s.old.u if pair else s.rooms[s.r].letters[s.i].u
		var out=resolve(fresh,same,u)
		info.merge(out,true)
		info.u=u
		if pair:
			info.alt=resolve(fresh,not same,u).damage
			s.history.append(info)
			s.old={}
			if out.h: s.q+=1
		s.h=out.h
		s.t=out.t
		s.cash+=out.money
		s.b+=out.b
		s.hurt=s.hurt or out.hits>0
	info.dt=s.t-t0
	s.receipt=info
	if s.h and s.i==5: s.done+=1
	s.phase="receipt"

func story(n:int):
	s.scene=n
	s.step=0
	s.phase="story"

func next_story(skip:=false):
	s.step+=1
	if not skip and s.step<C.SCENES[s.scene].size()-1: return
	if s.scene==0: s.phase="event"
	elif s.scene<3: draft()
	else: s.phase="grade"

func advance():
	if s.phase!="receipt": return
	if not s.h: finish(3)
	elif s.i<5:
		s.i+=1
		s.phase="plan"
	elif s.r==3: s.phase="choice"
	elif s.r==1: draft()
	else: story(1 if s.r==0 else 2)

func draft():
	var pool=[4,5,6,7]
	for p in s.perks: pool.erase(p)
	var rng=RandomNumberGenerator.new()
	rng.seed=s.rooms[s.r].draft_seed
	s.draft=[]
	for j in 2: s.draft.append(pool.pop_at(rng.randi_range(0,pool.size()-1)))
	s.phase="draft"

func upgrade(p:int):
	if s.phase!="draft": return
	if p in s.draft: s.perks.append(p)
	s.phase="shop"
	s.goods=[-2,-1]+s.rooms[s.r].goods.slice(0,4 if s.benefit==1 else 3)

func price(g:int):
	return 10 if g==-2 else (5 if g==-1 else C.ITEMS[g][1])

func buyable(g:int):
	if s.phase!="shop" or g not in s.goods or s.buys>=2+int(s.ticket) or s.cash<price(g): return false
	if g==-2: return s.h<4
	if g==-1: return s.t>0
	return s.bag.size()<capacity()

func buy(g:int):
	if not buyable(g): return
	s.goods.erase(g)
	s.cash-=price(g)
	s.buys+=1
	if s.buys==3: s.ticket=false
	if g==-2: s.h+=1
	elif g==-1: s.t=maxi(0,s.t-22)
	else: s.bag.append(g)

func travel():
	if s.phase!="shop": return
	s.r+=1
	s.i=0
	reset_room()
	s.phase="event"

func unlock():
	return s.q==3 and s.b>=6 and s.cash>=26

func finish(n:int):
	if s.ending>=0 or (n==5 and not unlock()): return
	if n==5: s.cash-=26
	s.ending=n
	story(n)

func grade():
	var parts=[s.done*10,mini(24,s.b*2),3*s.q,4*s.h,11 if s.t<=40 else (6 if s.t<70 else 0)]
	var total=mini(parts.reduce(func(a,b):return a+b),100 if s.h else 59)
	var idx=int(total>=40)+int(total>=60)+int(total>=75)+int(total>=90)
	return {points=total,parts=parts,rank="DCBAS"[idx],reward=idx+1 if s.done and not s.practice else 0}
