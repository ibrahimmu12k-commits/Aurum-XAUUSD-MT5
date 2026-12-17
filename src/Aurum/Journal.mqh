int traceHandle=INVALID_HANDLE;
void Log(string action,string detail)
{
   PrintFormat("Aurum | %s | %s | %s | %s",TimeToString(TimeCurrent(),TIME_DATE|TIME_SECONDS),
               _Symbol,action,detail);
}
bool StartTrace()
{
   if(!TraceDecisions) return true;
   if(MQLInfoInteger(MQL_OPTIMIZATION)) return false;
   string name=StringFormat("Aurum_%I64u_%d.csv",Magic,(int)Model);
   traceHandle=FileOpen(name,FILE_WRITE|FILE_CSV|FILE_ANSI,',');
   if(traceHandle==INVALID_HANDLE) return false;
   return FileWrite(traceHandle,"utc","model","regime","normal","atr","delta","eff","ratio","signal",
                    "spread","decision","lots","sl","tp","risk_usd")>0;
}
void EndTrace()
{
   if(traceHandle!=INVALID_HANDLE) { FileClose(traceHandle); traceHandle=INVALID_HANDLE; }
}
