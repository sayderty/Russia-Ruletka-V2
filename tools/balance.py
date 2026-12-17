"""Живым не вручать. Python 3.10+, без зависимостей. Базовые правила."""
import random
from collections import Counter

def odds(room, bold, anxiety):
    return 2 + 3 * bold + (room >= 3) + (anxiety >= 75)

def stamp(u, first, second=0, overlap=True):
    return u < first, (u < second if overlap else u >= 20 - second)

def play(seed, policy, mode, shop):
    rng = random.Random(seed)
    hp, cash, stress = 4, 3, 0
    earned = spent = brave = receipts = completed = 0
    pending = None
    for room in range(1, 5):
        for slot in range(1, 7):
            bold = policy == 'bold' or (policy == 'mixed' and hp >= 3 and stress < 60 and slot % 2 == 0)
            k = odds(room, bold, stress)
            u = rng.randrange(20)
            if mode != 'solo' and room < 4 and slot == 6:
                pending = u, k, bold
                continue
            bets = [bold]
            if pending:
                u, old_k, old_bold = pending
                pending = None
                bets.insert(0, old_bold)
                hits = stamp(u, old_k, k, mode in ('same','reserve'))
                receipts += 1
            else:
                hits = stamp(u, k)[:1]
            hp -= sum(hits)
            if hp <= 0:
                hp = 0
                break
            pay = 2 if len(bets) == 2 and mode in ('same','reserve') and not any(hits) else 0
            delta = 0
            for b, hit in zip(bets, hits):
                if hit:
                    delta += 18
                else:
                    pay += 3 if b else 1
                    brave += b
                    delta += 4 if b else -3
            stress = min(100, max(0, stress + delta))
            earned += pay
            cash += pay
        if not hp:
            break
        completed += 1
        if shop and room < 4:
            if hp < 4 and cash >= 10 and (mode != 'reserve' or hp <= 2):
                cash -= 10
                spent += 10
                hp += 1
            if stress >= (75 if mode == 'reserve' else 45) and cash >= 5:
                cash -= 5
                spent += 5
                stress = max(0, stress - 22)
    assert cash == 3 + earned - spent and cash >= 0
    points = 10*completed + min(24, 2*brave) + 3*receipts + 4*hp + (11 if stress <= 40 else 6 if stress < 70 else 0)
    if not hp:
        points = min(59, points)
    return bool(hp), earned, spent, cash, points >= 90, bool(hp and receipts == 3 and brave >= 6 and cash >= 26)

if __name__ == '__main__':
    for a in range(1, 11):
        for b in range(1, 11):
            for same in (True, False):
                counts = Counter(sum(stamp(u,a,b,same)) for u in range(20))
                assert counts[2] == (min(a,b) if same else 0)
                assert counts[1] == (abs(a-b) if same else a+b)
    n = 20000
    print('policy mode shop | win% earned spent wallet S% finale% (all attempts, before redemption)')
    for p in ['safe','mixed','bold']:
        for m, s in [('same',True), ('split',True), ('solo',True), ('same',False), ('reserve',True)]:
            runs = [play(i,p,m,s) for i in range(n)]
            print(p,m,s,*(f'{sum(x)*scale/n:.2f}' for x,scale in zip(zip(*runs),[100,1,1,1,100,100])))
