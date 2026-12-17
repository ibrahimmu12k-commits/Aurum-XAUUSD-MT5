// Each scenario runs in a fresh process. All prices in these tests are synthetic.
constexpr long day0=1704067200; // Monday 2024-01-01
void seed(){
   for(int i=0;i<240;i++){
      double px=2000+i*.2;
      bars.push_back({day0+i*300,px,px+1.0,px-.8,px+.2});
   }
   cursor=96;
   double bid=bars[cursor].open;
   quote={day0+28800,bid,bid+.3,(day0+28800)*1000};
}
void advance(long seconds){
   quote.time+=seconds;
   quote.time_msc+=seconds*1000;
   cursor=(quote.time-day0)/300;
}
void newTrade(int side){
   Context c={1.8,.5,.61,1.0,1,side,true};
   Plan p{};
   string r=Prepare(quote,c,quote.time,p);
   assert(r=="ready" && p.risk<=250 && p.lots>0);
   Enter(p,c,quote.time);
   assert(Intact() && dir==side && active.distance>0);
   seen=quote.time;
   lastQuote=quote.time_msc;
}
void gain(double d){
   advance(1);
   double px=fill+dir*active.distance*d;
   quote.bid=dir>0?px:px-.3;
   quote.ask=quote.bid+.3;
   OnTick();
}
void checks(string name){
   seed();
   if(name=="flat"){assert(Model==Flat && OnInit()==INIT_SUCCEEDED);OnTick();assert(!sends);return;}
   Model=ClockLong;
   if(name=="not_tester"){tester=false;assert(OnInit()!=INIT_SUCCEEDED);OnTick();assert(!sends);return;}
   if(name=="wrong_period"){_Period=60;assert(OnInit()!=INIT_SUCCEEDED);return;}
   if(name=="symbol"){
      _Symbol="GOLDMAN";baseAsset="USD";assert(!ValidInputs());
      _Symbol="GOLD.m";assert(ValidInputs());
      baseAsset="EUR";_Symbol="XAUUSD";assert(!ValidInputs());return;
   }
   if(name=="date_gate"){
      assert(Development(1735689599L) && !Development(1735689600L));
      assert(Development(1420070400L) && !Development(1420070399L));return;
   }
   if(name=="bad_cap"){AggressivePct=1;assert(OnInit()!=INIT_SUCCEEDED);return;}
   if(name=="netting"){hedge=false;Model=Partial;assert(OnInit()!=INIT_SUCCEEDED);return;}
   if(name=="preexisting"){position=5;assert(OnInit()!=INIT_SUCCEEDED);return;}
   if(name=="signal_time"){
      Snapshot s;
      assert(ReadHistory(quote.time,s));
      assert(s.m[95].time+300==quote.time && s.h[7].time+3600==quote.time);
      s.m[1].low=NAN;assert(!Synchronized(quote.time,s));
      assert(ReadHistory(quote.time,s));s.m[50].time+=300;
      assert(!Synchronized(quote.time,s));
      assert(ReadHistory(quote.time,s));s.m[0].high=s.m[0].low;
      assert(!Synchronized(quote.time,s));return;
   }
   if(name=="invalidation"){
      Context c={1,-1.2,.7,1,1,1,true};
      assert(Invalidation(c,1,1,0,2)=="weakness");
      assert(Invalidation(c,1,-1,0,2)=="");
      assert(Invalidation(c,1,1,1,2)=="");
      assert(Invalidation(c,2,1,1,2)=="regime");return;
   }
   if(name=="calendar"){
      long event=1706727600;
      assert(Blocked(event-4500) && Blocked(event+1800));
      assert(!Blocked(event-4501) && !Blocked(event+1801));
      ServerMinusUTCMinutes=120;
      assert(Blocked(event+7200) && Window(day0+36000) && !Window(day0+35999));return;
   }
   if(name=="screen"){
      Screen p{};
      Sample sample{};
      for(int i=1;i<=8;i++){
         assert(!Prior(Hypothesis(i),day0-1,p));
         assert(Prior(Hypothesis(i),day0,p) && !Passed(p));
      }
      p={250,1.3,100,40};
      for(int i=0;i<39;i++)Append(sample,(i%2)?1.1:.9);
      assert(Strength(p,sample)==0);
      Append(sample,1.1);
      double good=Strength(p,sample);
      assert(good>0 && good<=1);
      double hi=Allocation(Aggressive,good,100,100,false);
      assert(hi>.0035 && hi<=.005);
      assert(std::abs(Allocation(Balanced,1,100,100,false)-.0035)<1e-12);
      assert(Allocation(Aggressive,1,99,100,false)==.0025);
      assert(Allocation(Aggressive,1,90,100,true)==.000625);
      for(int i=0;i<40;i++)Append(sample,-2);
      assert(Strength(p,sample)==0);return;
   }
   if(name=="limits"){
      assert(Safe(day0));balance=98500;assert(!Safe(day0+1) && dayStop);
      balance=100000;assert(!Safe(day0+2));assert(Safe(day0+86400));
      balance=97000;assert(!Safe(day0+86401) && weekStop);
      balance=100000;assert(!Safe(day0+2*86400));assert(Safe(day0+7*86400));
      balance=89999;assert(!Safe(day0+7*86400) && halted);return;
   }
   if(name=="budget"){
      assert(Safe(quote.time));
      assert(RiskBudget(98575,98575,.0025)<=1e-8);
      for(double step:{.01,.1,.25,1.}){
         stepLot=step;minLot=step;
         for(double d:{.2,.5,1.,4.,100.,2000.}){
            Context c={d,.5,.9,1,1,1,true};Plan p={1,2000,2000-d,2100,0,0};
            if(Size(c,quote.time,.1,p)){
               assert(p.lots>=minLot && p.lots<=5 && p.risk<=250.00001);
               assert(std::abs(std::round(p.lots/step)-p.lots/step)<1e-8);
               assert(p.lots*2000.05*100/30<=25000);
            }else assert((100*(d+.1)+7)*minLot>250);
         }
      }
      return;
   }
   if(name=="partial_long" || name=="partial_short" || name=="freeze"){
      Model=Partial;TickProtection=true;
      assert(OnInit()==INIT_SUCCEEDED && Safe(quote.time));
      newTrade(name=="partial_short"?-1:1);
      double old=slPrice;
      if(name=="freeze"){freeze=5000;gain(1.1);assert(!mods && !partials && old==slPrice);return;}
      swapFee=-1;
      gain(1.1);assert(mods==1 && partials==1 && active.scaled && Intact());
      assert(dir*(slPrice-fill)>=.12);
      double kept=slPrice;
      gain(1.6);assert(mods==2 && partials==1 && dir*(slPrice-kept)>0);
      kept=slPrice;gain(1.4);assert(slPrice==kept && partials==1 && Intact());return;
   }
   assert(OnInit()==INIT_SUCCEEDED);
   if(name=="misaligned"){breakH1=true;OnTick();assert(!sends);return;}
   if(name=="calc_error"){calcError=true;OnTick();assert(!sends);return;}
   if(name=="spread"){quote.ask+=1;OnTick();assert(!sends);return;}
   if(name=="delay"){advance(15);quote.time_msc++;OnTick();assert(!sends);return;}
   if(name=="duplicate"){
      OnTick();assert(sends==1);CloseTicket(position,"unit");OnTick();OnTick();
      assert(!position && sends==1 && historyAll.used==1);return;
   }
   if(name=="slippage"){slip=.11;OnTick();assert(halted && !position);return;}
   if(name=="volume_cap"){limitLot=.2;OnTick();assert(position && sizeLots==.2);return;}
   if(name=="daily_cap"){assert(Safe(quote.time));today=MaxTradesDay;OnTick();assert(!sends);return;}
   if(name=="low_margin"){
      position=45;fill=2000;sizeLots=5;dir=1;
      assert(!Safe(quote.time) && halted);return;
   }
   if(name=="rejection"){failed=true;OnTick();assert(halted && !position && sends==1);return;}
   if(name=="broken_stop"){badStop=true;OnTick();assert(halted && !position && closed==1);return;}
   if(name=="partial_fill"){shortFill=true;OnTick();assert(halted && !position && closed==1);return;}
   if(name=="lost_ack"){lost=true;OnTick();assert(halted && !position && closed==1);return;}
   if(name=="late_fill"){
      failed=true;OnTick();position=10;dir=1;sizeLots=.1;fill=quote.ask;pending=1;
      advance(1);OnTick();assert(!position && halted && !pending);return;
   }
   if(name=="foreign"){
      position=90;foreign=true;pending=1;OnTick();assert(halted && position==90 && pending==1);return;
   }
   if(name=="transaction"){
      OnTradeTransaction({TRADE_TRANSACTION_REQUEST,_Symbol,0,0,0},{Magic,_Symbol},{10010});
      OnTick();assert(halted && !sends);return;
   }
   OnTick();assert(position && !halted);
   if(name=="tamper"){slPrice-=.5;advance(1);OnTick();assert(halted && !position);return;}
   if(name=="kill_retry"){
      closeError=true;KillSwitch=true;advance(1);OnTick();assert(position && halted);
      closeError=false;OnTick();assert(position);advance(1);OnTick();assert(!position);return;
   }
   if(name=="bad_tick"){
      advance(-1);OnTick();assert(halted);advance(2);OnTick();assert(!position);return;
   }
   if(name=="gap"){advance(602);OnTick();assert(!position && !halted);return;}
   if(name=="timeout"){
      for(int i=1;i<=12;i++){advance(300);OnTick();assert(bool(position)==(i<12));}
      assert(!halted && closed==1 && sends==1);return;
   }
   if(name=="stop_gap"){quote.bid=slPrice-3;server();OnTick();assert(!position && stops==1 && historyAll.used==1);return;}
   std::abort();
}
