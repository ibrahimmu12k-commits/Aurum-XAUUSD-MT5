import math

def volume(c,equity,peak,day,week,price,distance):
    # Risk of proposed stop, plus closing slippage and round-trip fees.
    dd=1-equity/peak
    if not (price>0 and distance>0 and 0<=dd<c['drawdown']):
        return 0.
    factor=0.5 if dd>=c['drawdown']/2 else 1.
    budget=min(equity*c['risk']*factor,equity-day*(1-c['daily']),
               equity-week*(1-c['weekly']),equity-peak*(1-c['drawdown']))
    risk=(distance+c['slip'])*c['contract']+c['commission']
    margin=price*c['contract']/c['leverage']
    cap=min(c['max_lots'],budget/risk,equity*c['max_margin']/margin)
    return max(0,math.floor(cap/c['step'])*c['step'])
