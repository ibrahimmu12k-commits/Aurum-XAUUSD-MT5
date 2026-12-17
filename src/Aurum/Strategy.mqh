struct Candidates
{
   int impulse,br,fade,pb,adaptive;
};
void Measure(const Snapshot &s,Context &c,Candidates &a)
{
   DetectRegime(s,c);
   int j=s.count-1;
   double hi=s.m[j-1].high,lo=s.m[j-1].low;
   Terms closes,tr;
   for(int k=0;k<12;k++)
   {
      int i=j-11+k;
      hi=MathMax(hi,s.m[i-1].high);
      lo=MathMin(lo,s.m[i-1].low);
      closes.x[k]=s.m[i-1].close;
      tr.x[k]=MathMax(s.m[i].high,closes.x[k])-MathMin(s.m[i].low,closes.x[k]);
   }
   double mean=Mean12(closes),last=s.m[j].close,before=s.m[j-1].close;
   c.atr=Mean12(tr);
   c.delta=last-s.m[j-3].close;
   c.normal=Positive(c.atr) && c.ratio>=0.5 && c.ratio<=2 && s.m[j].high-s.m[j].low<=3*c.atr;
   int trend=(c.regime==2?0:c.regime);
   a.impulse=(c.delta>c.atr?1:(c.delta<-c.atr?-1:0));
   a.br=(last>hi?1:(last<lo?-1:0));
   a.fade=0;
   if(c.regime==2 && last>lo && last<hi)
      a.fade=(s.m[j].low<lo?1:0)-(s.m[j].high>hi?1:0);
   a.pb=0;
   if(trend==1 && before<=mean && last>mean) a.pb=1;
   if(trend==-1 && before>=mean && last<mean) a.pb=-1;
   a.adaptive=(c.regime==2?a.fade:(a.br==trend?a.br:a.pb));
}
int Signal(Hypothesis model,datetime bar,const Context &c,const Candidates &a)
{
   if(!c.normal || !Window(bar)) return 0;
   switch(model)
   {
      case ClockLong: return (bar%3600==0?1:0);
      case Momentum: return a.impulse;
      case Breakout: return a.br;
      case Fade: return a.fade;
      case Pullback: return a.pb;
      case SwitchModel:
      case Managed:
      case Partial: return a.adaptive;
      default: return 0;
   }
}
bool Analyze(datetime bar,Context &c)
{
   Snapshot s;
   if(!ReadHistory(bar,s)) return false;
   Candidates a;
   Measure(s,c,a);
   c.signal=Signal(Model,bar,c,a);
   return true;
}
