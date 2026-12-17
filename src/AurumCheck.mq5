#property strict
#property version "2.00"
#property description "Deterministic MQL5 signal checks in Strategy Tester. No trade functions."
#include "Aurum\Config.mqh"
#include "Aurum\Market.mqh"
#include "Aurum\Regime.mqh"
#include "Aurum\Strategy.mqh"
#include "Aurum\Vectors.mqh"

bool Reference(int index)
{
   int end=(index/120)*288+96+index%120;
   datetime stamp=D'2024.01.02'+end*300;
   Snapshot s;
   s.count=96+end%12;
   for(int i=0;i<s.count;i++)
   {
      int k=end-s.count+i;
      s.m[i].time=D'2024.01.02'+k*300;
      s.m[i].open=prices[k][0];
      s.m[i].high=prices[k][1];
      s.m[i].low=prices[k][2];
      s.m[i].close=prices[k][3];
   }
   for(int h=0;h<8;h++)
   {
      int j=h*12;
      s.h[h]=s.m[j];
      for(int n=j+1;n<j+12;n++)
      {
         s.h[h].high=MathMax(s.h[h].high,s.m[n].high);
         s.h[h].low=MathMin(s.h[h].low,s.m[n].low);
         s.h[h].close=s.m[n].close;
      }
   }
   if(!Synchronized(stamp,s)) return false;
   Context c;
   Candidates a;
   Measure(s,c,a);
   if(c.regime!=expected[index][0] || (int)c.normal!=expected[index][1] ||
      MathAbs(c.atr-expected[index][2])>1e-9 || MathAbs(c.delta-expected[index][3])>1e-9 ||
      MathAbs(c.eff-expected[index][4])>1e-9 || MathAbs(c.ratio-expected[index][5])>1e-9)
      return false;
   for(int model=1;model<=8;model++)
      if(Signal((Hypothesis)model,stamp,c,a)!=expected[index][5+model]) return false;
   s.h[7].time+=3600;
   return !Synchronized(stamp,s);
}
int OnInit()
{
   if(!Laboratory() || ServerMinusUTCMinutes!=0) return INIT_PARAMETERS_INCORRECT;
   for(int i=0;i<240;i++)
      if(!Reference(i))
      {
         PrintFormat("AurumCheck FAIL row=%d",i);
         return INIT_FAILED;
      }
   PrintFormat("AurumCheck PASS rows=%d signals=%d",240,1920);
   return INIT_SUCCEEDED;
}
void OnTick() {}
