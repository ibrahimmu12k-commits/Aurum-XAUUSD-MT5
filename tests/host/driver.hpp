#include "checks.hpp"

void loadBars(const char *name){
   static_assert(sizeof(MqlRates)==40);
   std::ifstream file(name,std::ios::binary);
   MqlRates b{};
   while(file.read(reinterpret_cast<char*>(&b),sizeof(b))){
      assert(Development(b.time) && (bars.empty() || bars.back().time<b.time));
      bars.push_back(b);
   }
   assert(file.eof() && !bars.empty());
}
void decisions(){
   for(cursor=0;cursor<long(bars.size());cursor++){
      long stamp=bars[cursor].time;
      quote.time=stamp;
      Snapshot s;
      Context c{};
      Candidates a{};
      bool ready=ReadHistory(stamp,s);
      if(ready)Measure(s,c,a);
      double out[15]={double(ready),double(c.normal),double(c.regime),c.atr,c.eff,c.ratio,c.delta};
      for(int j=1;j<=8;j++)out[6+j]=Signal(Hypothesis(j),stamp,c,a);
      std::cout.write(reinterpret_cast<char*>(out),sizeof(out));
   }
}
void replay(const char *ticks,const char *trace){
   if(TraceDecisions)traceFile.open(trace);
   assert(OnInit()==INIT_SUCCEEDED);
   struct Row {long ms;double bid,ask;};
   std::ifstream input(ticks,std::ios::binary);
   Row rows[4096];
   long n=0,previous=0;
   while(input){
      input.read(reinterpret_cast<char*>(rows),sizeof(rows));
      assert(input.gcount()%sizeof(Row)==0);
      for(long j=0;j<long(input.gcount()/sizeof(Row));j++){
         auto &r=rows[j];
         assert(r.ms>=previous && r.ask>r.bid && r.bid>0);
         previous=r.ms;
         quote={r.ms/1000,r.bid,r.ask,r.ms};
         while(cursor+1<long(bars.size()) && bars[cursor+1].time<=quote.time)cursor++;
         assert(quote.time/300*300==bars[cursor].time);
         server();
         OnTick();
         mark();
         if(halted){
            std::cerr<<lastReason<<" at "<<r.ms<<"\n";
            std::abort();
         }
         n++;
      }
   }
   OnDeinit(0);
   assert(n>0 && closed==sends && closed==historyAll.used && !position && !pending);
   std::cout<<std::fixed<<std::setprecision(8)<<n<<","<<sends<<","<<balance-100000<<","
            <<worstDD<<","<<largestLot<<","<<stops<<","<<targets<<","<<mods<<","<<partials<<"\n";
}
int main(int argc,char **argv){
   std::ios::sync_with_stdio(false);
   if(argc==2){checks(argv[1]);return 0;}
   loadBars(argv[2]);
   if(string(argv[1])=="signals"){decisions();return 0;}
   assert(argc==9 && string(argv[1])=="replay");
   Model=Hypothesis(std::stoi(argv[4]));Mode=RiskMode(std::stoi(argv[5]));
   TickProtection=std::stoi(argv[6]);BlockFOMC=std::stoi(argv[7]);
   TraceDecisions=string(argv[8])!="-";
   replay(argv[3],argv[8]);
}
