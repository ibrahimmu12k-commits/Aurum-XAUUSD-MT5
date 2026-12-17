// Pairwise reduction matches the frozen NumPy calculation at threshold ties.
struct Terms
{
   double x[12];
};
double FirstEight(const Terms &v)
{
   return ((v.x[0]+v.x[1])+(v.x[2]+v.x[3]))+((v.x[4]+v.x[5])+(v.x[6]+v.x[7]));
}
double Mean12(const Terms &v)
{
   double sum=FirstEight(v);
   for(int k=8;k<12;k++) sum+=v.x[k];
   return sum/12.0;
}
void DetectRegime(const Snapshot &s,Context &c)
{
   Terms bodies;
   double recent=0,early=0;
   for(int i=0;i<8;i++)
   {
      bodies.x[i]=MathAbs(s.h[i].close-s.h[i].open);
      if(i>=6) recent+=s.h[i].high-s.h[i].low;
      else early+=s.h[i].high-s.h[i].low;
   }
   c.eff=(s.h[7].close-s.h[0].open)/MathMax(FirstEight(bodies),1e-9);
   c.ratio=(recent/2.0)/MathMax(early/6.0,1e-9);
   c.regime=(MathAbs(c.eff)<=0.30 ? 2 : (c.eff>=0.55 ? 1 : (c.eff<=-0.55 ? -1 : 0)));
}
