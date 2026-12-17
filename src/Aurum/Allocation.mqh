// Net returns per unit of planned risk, realized earlier in this tester pass.
struct Sample
{
   double r[40];
   int used;
};
Sample historyAll,bySetup[8];
int Bucket(int regime,int side) { return 2*(regime+1)+(side>0?1:0); }
void Append(Sample &s,double value)
{
   s.r[s.used%40]=value;
   s.used++;
}
void Record(int regime,int side,double net,double planned)
{
   if(!Positive(planned) || !MathIsValidNumber(net)) return;
   Append(historyAll,net/planned);
   Append(bySetup[Bucket(regime,side)],net/planned);
}
double Total(const Sample &s)
{
   double sum=0;
   for(int i=0;i<40 && i<s.used;i++) sum+=s.r[i];
   return sum;
}
bool Passed(const Screen &p)
{
   return p.count>=100 && p.pf>1.10 && p.lower>0 && p.worst>0;
}
// Screening rule only. 2 standard errors is a haircut, not a guarantee.
double Strength(const Screen &p,const Sample &s)
{
   if(!Passed(p) || s.used<40) return 0;
   double mean=Total(s)/40.0,ss=0;
   for(int i=0;i<40;i++) ss+=(s.r[i]-mean)*(s.r[i]-mean);
   if(mean<=0 || ss<=0) return 0;
   return MathMax(0.0,MathMin(1.0,1.0-2*MathSqrt(ss/(39.0*40.0))/mean));
}
double Allocation(RiskMode mode,double quality,double eq,double high,bool adverse)
{
   double ceiling=(mode==Aggressive?AggressivePct:(mode==Balanced?BalancedPct:ConservativePct));
   if(adverse || eq<high) quality=0;
   double pct=ConservativePct+(ceiling-ConservativePct)*MathMax(0.0,MathMin(1.0,quality));
   if(eq<=high*(1-DrawdownPct/200)) pct*=0.5;
   if(adverse) pct*=0.5;
   return pct/100;
}
double Fraction(const Context &c,datetime bar,double eq,double high,double spread)
{
   Screen p;
   double quality=0,total=Total(historyAll);
   if(Mode!=Conservative && historyAll.used>=40 && total>0 && spread<=0.15*c.atr &&
      c.ratio<=1.5 && Prior(Model,UTC(bar),p))
      quality=Strength(p,bySetup[Bucket(c.regime,c.signal)]);
   return Allocation(Mode,quality,eq,high,historyAll.used>=40 && total<0);
}
