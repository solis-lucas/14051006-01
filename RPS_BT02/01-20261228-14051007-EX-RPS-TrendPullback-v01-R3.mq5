//+------------------------------------------------------------------+
//| RPS_EURUSD_TrendPullback_v1.mq5                                  |
//| Risk Process System — simple trend + pullback for EURUSD         |
//| Risk block locked to RPS 30-day rules (0.5% risk, 1 position)     |
//| No profit guarantee. Requires backtest with real costs.          |
//+------------------------------------------------------------------+
#property copyright "RPS"
#property link      ""
#property version   "1.00"
#property description "RPS EURUSD trend+pullback EA. Risk-locked 0.5%. One position."
#property description "Idea: trade only with H1 trend; enter on pullback toward MA; SL beyond pullback; TP by RR."

#include <Trade/Trade.mqh>
#include <Trade/PositionInfo.mqh>
#include <Trade/OrderInfo.mqh>

//--- identity
input long   InpMagic            = 20261228;   // Magic number
input string InpComment          = "RPS_EURUSD"; // Order comment
input int    InpDeviationPoints  = 20;         // Max slippage (points)
input bool   InpAllowTrade       = true;       // Master trade switch

//--- licence lock: allowed accounts and expiry date (no exception, no bypass)
const long     RPS_LIC_ACCOUNT   = 52910396;
const long     RPS_LIC_ACCOUNT2  = 80191267;
const long     RPS_LIC_ACCOUNT3  = 80201612;
const long     RPS_LIC_ACCOUNT4  = 53345588;
const long     RPS_LIC_ACCOUNT5  = 228075692;
const long     RPS_LIC_ACCOUNT6  = 53351643;
const long     RPS_LIC_ACCOUNT7  = 53351671;
const long     RPS_LIC_ACCOUNT8  = 53351673;
const long     RPS_LIC_ACCOUNT9  = 53351676;
const long     RPS_LIC_ACCOUNT10 = 53351679;
const datetime RPS_LIC_EXPIRY    = D'2027.04.30 23:59:59';

//--- defect fixes: consecutive-loss pause is temporary, BE retry is rate limited
#define RPS_CONSEC_PAUSE_HOURS   24   // pause length after N losses, then resume
#define RPS_BE_RETRY_SEC         60   // minimum seconds between two BE modify attempts
#define RPS_DD_PAUSE_HOURS       24   // pause length after max-DD cap, then re-arm peak

//==================== RISK BLOCK (RPS LOCKED) ====================
input double InpRiskPercent      = 0.5;        // Risk per trade % (LOCKED)
input double InpMaxRiskPercent   = 0.5;        // Hard risk cap % (LOCKED)
input double InpFixedLot         = 0.01;       // Used only if risk sizing fails fallback off
input double InpMaxOpenRiskPct   = 1.0;        // Max open risk % of equity
input double InpMaxDailyLossPct  = 1.5;        // Max daily loss %
input double InpMaxDrawdownPct   = 8.0;        // Max equity DD from peak % in session life
input int    InpMaxPositions     = 1;          // Max concurrent positions (LOCKED)
input int    InpMaxConsecLosses  = 4;          // Pause after N consecutive losses
input double InpMarginBufferPct  = 30.0;       // Free margin buffer %
//===============================================================

//--- session / cost filters
input bool   InpUseSpreadFilter  = true;
input int    InpMaxSpreadPoints  = 20;         // Max spread in points
input bool   InpUseHourFilter    = true;
input int    InpHourStart        = 8;          // Server hour start
input int    InpHourEnd          = 20;         // Server hour end (exclusive-ish: hour < end)
input bool   InpCloseBeforeWeekend = true;
input int    InpFridayCloseHour  = 20;

//--- strategy: trend + pullback
input int    InpTrendMAPeriod    = 50;         // Trend MA period (H1 or chart)
input ENUM_MA_METHOD InpMAMethod = MODE_EMA;
input ENUM_APPLIED_PRICE InpMAPrice = PRICE_CLOSE;
input int    InpATRPeriod        = 14;         // ATR period
input double InpPullbackATRMin   = 0.30;       // Min pullback depth toward MA (ATR)
input double InpPullbackATRMax   = 1.20;       // Max pullback depth (avoid deep chaos)
input double InpTouchATR         = 0.25;       // How close price must get to MA (ATR)
input double InpSlATRMult        = 1.50;       // SL distance in ATR
input double InpTpRR             = 1.50;       // Take profit = RR * risk
input double InpMinRR            = 1.00;       // Reject if effective RR below this
input int    InpSignalShift      = 1;          // 1 = last closed bar
input bool   InpAllowLong        = true;
input bool   InpAllowShort       = true;
//--- R3 optional higher-timeframe trend filter (default off = v01 behaviour)
input bool            InpUseHtfTrend   = false;    // Require HTF trend agreement
input ENUM_TIMEFRAMES InpHtfTF         = PERIOD_H1;
input int             InpHtfMAPeriod   = 50;
input bool   InpUseBreakeven     = true;
input double InpBreakevenR       = 0.80;       // Move SL to BE after this R
input int    InpBreakevenLockPts = 5;          // Lock points beyond BE
input bool   InpVerbose          = true;

//--- globals
CTrade         g_trade;
CPositionInfo  g_pos;
int            g_maH  = INVALID_HANDLE;
int            g_atrH = INVALID_HANDLE;
int            g_maHtf = INVALID_HANDLE;
datetime       g_lastBar = 0;
double         g_dayStartEquity = 0.0;
int            g_dayYMD = -1;
int            g_consecLoss = 0;
double         g_peakEquity = 0.0;
bool           g_blockNew = false;
bool           g_licenceOk = true;
datetime       g_consecBlockUntil = 0;
ulong          g_beRetryTicket = 0;
datetime       g_beRetryTime = 0;
datetime       g_ddBlockUntil = 0;

//+------------------------------------------------------------------+
int OnInit()
  {
   g_licenceOk = LicenseOk();
   if(!g_licenceOk)
     {
      Print("RPS: licence check failed, execution stopped");
      return(INIT_FAILED);
     }

   if(InpMinRR > 0.0 && InpTpRR < InpMinRR)
     {
      Print("RPS: invalid inputs, InpTpRR=", InpTpRR, " is below InpMinRR=", InpMinRR);
      return(INIT_PARAMETERS_INCORRECT);
     }

   if(_Symbol != "EURUSD" && InpVerbose)
      Print("RPS warning: designed for EURUSD, current symbol is ", _Symbol);

   if(InpRiskPercent > 0.0 && InpMaxOpenRiskPct > 0.0 && InpRiskPercent > InpMaxOpenRiskPct && InpVerbose)
      Print("RPS warning: InpRiskPercent ", DoubleToString(InpRiskPercent, 2),
            " is above InpMaxOpenRiskPct ", DoubleToString(InpMaxOpenRiskPct, 2),
            ", every entry will be rejected by the open-risk cap");

   g_trade.SetExpertMagicNumber(InpMagic);
   g_trade.SetDeviationInPoints(InpDeviationPoints);
   g_trade.SetTypeFillingBySymbol(_Symbol);

   g_maH = iMA(_Symbol, PERIOD_CURRENT, InpTrendMAPeriod, 0, InpMAMethod, InpMAPrice);
   g_atrH = iATR(_Symbol, PERIOD_CURRENT, InpATRPeriod);
   if(InpUseHtfTrend)
     {
      g_maHtf = iMA(_Symbol, InpHtfTF, InpHtfMAPeriod, 0, InpMAMethod, InpMAPrice);
      if(g_maHtf == INVALID_HANDLE)
        {
         Print("RPS: HTF trend MA handle failed");
         return(INIT_FAILED);
        }
     }
   if(g_maH == INVALID_HANDLE || g_atrH == INVALID_HANDLE)
     {
      Print("RPS: indicator handle failed");
      return(INIT_FAILED);
     }

   g_peakEquity = AccountInfoDouble(ACCOUNT_EQUITY);
   g_dayStartEquity = g_peakEquity;
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   g_dayYMD = dt.year * 10000 + dt.mon * 100 + dt.day;

   if(InpVerbose)
      Print("RPS_EURUSD_TrendPullback_v1 init OK | risk%=", InpRiskPercent,
            " maxPos=", InpMaxPositions, " MA=", InpTrendMAPeriod, " RR=", InpTpRR);
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| Licence lock: allowed account and expiry date                    |
//+------------------------------------------------------------------+
bool LicenseOk()
  {
   long account = (long)AccountInfoInteger(ACCOUNT_LOGIN);
   if(account != RPS_LIC_ACCOUNT  && account != RPS_LIC_ACCOUNT2 && account != RPS_LIC_ACCOUNT3 &&
      account != RPS_LIC_ACCOUNT4 && account != RPS_LIC_ACCOUNT5 && account != RPS_LIC_ACCOUNT6 &&
      account != RPS_LIC_ACCOUNT7 && account != RPS_LIC_ACCOUNT8 && account != RPS_LIC_ACCOUNT9 &&
      account != RPS_LIC_ACCOUNT10)
     {
      Print("RPS licence error: account not allowed, number=", account);
      return(false);
     }
   if(TimeCurrent() > RPS_LIC_EXPIRY)
     {
      Print("RPS licence error: expiry passed, end=", TimeToString(RPS_LIC_EXPIRY, TIME_DATE));
      return(false);
     }
   return(true);
  }

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   if(g_maH != INVALID_HANDLE) IndicatorRelease(g_maH);
   if(g_atrH != INVALID_HANDLE) IndicatorRelease(g_atrH);
   if(g_maHtf != INVALID_HANDLE) IndicatorRelease(g_maHtf);
  }

//+------------------------------------------------------------------+
void OnTick()
  {
   RefreshDay();
   ManageOpen();

   datetime t = iTime(_Symbol, PERIOD_CURRENT, 0);
   if(t == 0 || t == g_lastBar)
      return;
   g_lastBar = t;

   // re-verify licence on each new bar (account switch or expiry)
   if(g_licenceOk && !LicenseOk())
      g_licenceOk = false;
   if(!g_licenceOk)
      return;

   if(!InpAllowTrade || g_blockNew)
      return;
   if(!SessionOK())
      return;
   if(!SpreadOK())
      return;
   if(CountOurPositions() >= InpMaxPositions)
      return;
   if(!RiskCapsOK())
      return;
   // consecutive-loss pause is temporary, never a permanent lock
   if(g_consecLoss >= InpMaxConsecLosses && InpMaxConsecLosses > 0)
     {
      if(g_consecBlockUntil == 0)
         g_consecBlockUntil = TimeCurrent() + RPS_CONSEC_PAUSE_HOURS * 3600;
      if(TimeCurrent() < g_consecBlockUntil)
         return;
      g_consecLoss = 0;
      g_consecBlockUntil = 0;
      if(InpVerbose)
         Print("RPS: consecutive-loss pause finished, trading resumed");
     }

   TryEntry();
  }

//+------------------------------------------------------------------+
void RefreshDay()
  {
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   int ymd = dt.year * 10000 + dt.mon * 100 + dt.day;
   double eq = AccountInfoDouble(ACCOUNT_EQUITY);
   if(eq > g_peakEquity)
      g_peakEquity = eq;

   if(ymd != g_dayYMD)
     {
      g_dayYMD = ymd;
      g_dayStartEquity = eq;
      g_blockNew = false;
     }
  }

//+------------------------------------------------------------------+
bool RiskCapsOK()
  {
   double eq = AccountInfoDouble(ACCOUNT_EQUITY);
   if(g_dayStartEquity > 0.0)
     {
      double dayLossPct = (g_dayStartEquity - eq) / g_dayStartEquity * 100.0;
      if(dayLossPct >= InpMaxDailyLossPct)
        {
         g_blockNew = true;
         if(InpVerbose)
            Print("RPS: daily loss cap hit ", DoubleToString(dayLossPct, 2), "%");
         return(false);
        }
     }
   if(g_peakEquity > 0.0)
     {
      double dd = (g_peakEquity - eq) / g_peakEquity * 100.0;
      if(dd >= InpMaxDrawdownPct)
        {
         // hard DD cap, but only a temporary pause: without a re-arm the peak
         // would stay above equity forever and the EA could never trade again
         if(g_ddBlockUntil == 0)
           {
            g_ddBlockUntil = TimeCurrent() + RPS_DD_PAUSE_HOURS * 3600;
            if(InpVerbose)
               Print("RPS: max DD cap hit ", DoubleToString(dd, 2), "%, pause ",
                     RPS_DD_PAUSE_HOURS, "h");
           }
         if(TimeCurrent() < g_ddBlockUntil)
           {
            g_blockNew = true;
            return(false);
           }
         // pause finished: re-arm the peak from current equity and resume
         g_peakEquity   = eq;
         g_ddBlockUntil = 0;
         g_blockNew     = false;
         if(InpVerbose)
            Print("RPS: DD pause finished, peak re-armed at ", DoubleToString(eq, 2));
        }
     }
   return(true);
  }

//+------------------------------------------------------------------+
bool SessionOK()
  {
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   if(InpCloseBeforeWeekend && dt.day_of_week == 5 && dt.hour >= InpFridayCloseHour)
      return(false);
   if(dt.day_of_week == 0 || dt.day_of_week == 6)
      return(false);
   if(InpUseHourFilter)
     {
      if(InpHourStart <= InpHourEnd)
        {
         if(dt.hour < InpHourStart || dt.hour >= InpHourEnd)
            return(false);
        }
     }
   return(true);
  }

//+------------------------------------------------------------------+
bool SpreadOK()
  {
   if(!InpUseSpreadFilter)
      return(true);
   long spread = SymbolInfoInteger(_Symbol, SYMBOL_SPREAD);
   if(spread > InpMaxSpreadPoints)
     {
      if(InpVerbose)
         Print("RPS: spread too high ", spread);
      return(false);
     }
   return(true);
  }

//+------------------------------------------------------------------+
int CountOurPositions()
  {
   int n = 0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      if(!g_pos.SelectByIndex(i))
         continue;
      if(g_pos.Symbol() == _Symbol && g_pos.Magic() == InpMagic)
         n++;
     }
   return(n);
  }

//+------------------------------------------------------------------+
bool CopyMA(double &ma[], int cnt)
  {
   ArraySetAsSeries(ma, true);
   return(CopyBuffer(g_maH, 0, 0, cnt, ma) == cnt);
  }

//+------------------------------------------------------------------+
bool CopyATR(double &atr[], int cnt)
  {
   ArraySetAsSeries(atr, true);
   return(CopyBuffer(g_atrH, 0, 0, cnt, atr) == cnt);
  }

//+------------------------------------------------------------------+
bool HtfTrendOk(bool &bull, bool &bear)
  {
   bull = false;
   bear = false;
   if(g_maHtf == INVALID_HANDLE)
      return(false);
   double mh[];
   ArraySetAsSeries(mh, true);
   if(CopyBuffer(g_maHtf, 0, 0, 3, mh) != 3)
      return(false);
   double c = iClose(_Symbol, InpHtfTF, 1);   // last fully closed HTF bar
   if(c <= 0.0 || mh[1] <= 0.0)
      return(false);
   bull = (c > mh[1]);
   bear = (c < mh[1]);
   return(true);
  }

//+------------------------------------------------------------------+
void TryEntry()
  {
   const int need = 5;
   double ma[], atr[];
   if(!CopyMA(ma, need) || !CopyATR(atr, need))
      return;

   int s = InpSignalShift;
   if(s < 1) s = 1;

   double close1 = iClose(_Symbol, PERIOD_CURRENT, s);
   double high1  = iHigh(_Symbol, PERIOD_CURRENT, s);
   double low1   = iLow(_Symbol, PERIOD_CURRENT, s);
   double close2 = iClose(_Symbol, PERIOD_CURRENT, s + 1);
   if(close1 <= 0.0 || atr[s] <= 0.0)
      return;

   double ma1 = ma[s];
   double a1  = atr[s];
   double dist = MathAbs(close1 - ma1);

   // Trend: close vs MA on signal bar
   bool bullTrend = (close1 > ma1);
   bool bearTrend = (close1 < ma1);

   // Pullback depth: distance from MA in ATR units should be within band,
   // and price should have approached MA (touch zone)
   double distATR = dist / a1;
   // Prefer pullback: previous bar farther from MA than current (approaching)
   double dist2 = MathAbs(close2 - ma[s + 1]) / atr[s + 1];
   bool approaching = (distATR < dist2 - 0.05);

   // pullback zone in ATR units, exactly as the inputs describe it:
   // InpPullbackATRMin..InpPullbackATRMax is the band around the MA,
   // InpTouchATR is the tight touch zone that is always accepted.
   bool inZone  = (distATR >= InpPullbackATRMin && distATR <= InpPullbackATRMax);
   bool atTouch = (distATR <= InpTouchATR);
   if(!inZone && !atTouch)
      return;
   if(!approaching && !atTouch)
      return;

   bool longSetup  = InpAllowLong && bullTrend && approaching;
   bool shortSetup = InpAllowShort && bearTrend && approaching;

   // R3: optional higher-timeframe trend agreement gate (no-op when disabled)
   if(InpUseHtfTrend && (longSetup || shortSetup))
     {
      bool htfBull = false, htfBear = false;
      if(!HtfTrendOk(htfBull, htfBear))
         return;
      if(longSetup && !htfBull)
         longSetup = false;
      if(shortSetup && !htfBear)
         shortSetup = false;
     }

   // Candle confirmation: bullish close for long, bearish for short
   if(longSetup)
      longSetup = (close1 > iOpen(_Symbol, PERIOD_CURRENT, s));
   if(shortSetup)
      shortSetup = (close1 < iOpen(_Symbol, PERIOD_CURRENT, s));

   if(!longSetup && !shortSetup)
      return;

   bool isBuy = longSetup;
   double entry = SymbolInfoDouble(_Symbol, isBuy ? SYMBOL_ASK : SYMBOL_BID);
   double slDist = InpSlATRMult * a1;
   double sl, tp;
   if(isBuy)
     {
      sl = entry - slDist;
      // structural: below signal low
      double structSL = low1 - 0.1 * a1;
      if(structSL < sl)
         sl = structSL;
      double risk = entry - sl;
      if(risk <= 0.0)
         return;
      tp = entry + InpTpRR * risk;
     }
   else
     {
      sl = entry + slDist;
      double structSL = high1 + 0.1 * a1;
      if(structSL > sl)
         sl = structSL;
      double risk = sl - entry;
      if(risk <= 0.0)
         return;
      tp = entry - InpTpRR * risk;
     }

   double rr = MathAbs(tp - entry) / MathAbs(entry - sl);
   if(rr < InpMinRR)
      return;

   double riskMoney = 0.0;
   double vol = CalcVolume(isBuy, entry, sl, riskMoney);
   if(vol <= 0.0)
      return;

   if(!MarginOK(isBuy, vol, entry))
      return;

   sl = NormalizeDouble(sl, _Digits);
   tp = NormalizeDouble(tp, _Digits);

   bool ok = false;
   if(isBuy)
      ok = g_trade.Buy(vol, _Symbol, entry, sl, tp, InpComment);
   else
      ok = g_trade.Sell(vol, _Symbol, entry, sl, tp, InpComment);

   if(ok)
     {
      if(InpVerbose)
         Print("RPS entry ", (isBuy ? "BUY" : "SELL"),
               " vol=", DoubleToString(vol, 2),
               " sl=", DoubleToString(sl, _Digits),
               " tp=", DoubleToString(tp, _Digits),
               " risk$=", DoubleToString(riskMoney, 2));
     }
   else if(InpVerbose)
      Print("RPS OrderSend failed ", g_trade.ResultRetcode(), " ", g_trade.ResultRetcodeDescription());
  }

//+------------------------------------------------------------------+
//| Risk-locked volume: never silently bump lot above risk target    |
//+------------------------------------------------------------------+
double CalcVolume(const bool isBuy, const double entry, const double sl, double &riskMoney)
  {
   riskMoney = 0.0;
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   if(equity <= 0.0)
      return(0.0);

   // explicit fixed-lot mode, only when percent risk is deliberately disabled
   if(InpRiskPercent <= 0.0)
     {
      double perLotF = RiskPerLot(entry, sl);
      double volF    = NormalizeVolume(InpFixedLot);
      double vminF   = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
      double capF    = equity * InpMaxRiskPercent / 100.0;
      if(perLotF <= 0.0 || volF < vminF)
         return(0.0);
      if(capF > 0.0 && volF * perLotF > capF + MathMax(0.01, capF * 0.01))
        {
         if(InpVerbose)
            Print("RPS: fixed lot rejected by hard risk cap");
         return(0.0);
        }
      riskMoney = volF * perLotF;
      return(volF);
     }

   double riskPct = InpRiskPercent;
   if(InpMaxRiskPercent > 0.0 && riskPct > InpMaxRiskPercent)
      riskPct = InpMaxRiskPercent;
   if(riskPct <= 0.0)
      return(0.0);

   double perLot = RiskPerLot(entry, sl);
   if(perLot <= 0.0)
     {
      Print("RPS: RiskPerLot zero");
      return(0.0);
     }

   double targetMoney = equity * riskPct / 100.0;
   double hardCap = equity * InpMaxRiskPercent / 100.0;
   double rawVol = targetMoney / perLot;
   double vol = NormalizeVolume(rawVol);
   double vmin = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double actualRisk = vol * perLot;
   double minLotRisk = vmin * perLot;
   double tol = MathMax(0.01, targetMoney * 0.005);

   // RPS hard rule: do not raise volume to min lot if that exceeds target risk
   if(vol < vmin || actualRisk > targetMoney + tol || actualRisk > hardCap + tol || minLotRisk > targetMoney + tol)
     {
      if(InpVerbose)
         Print("RPS: lot rejected | minLotRisk=", DoubleToString(minLotRisk, 2),
               " target=", DoubleToString(targetMoney, 2),
               " equity=", DoubleToString(equity, 2));
      return(0.0);
     }

   // optional open risk cap
   double openRisk = OpenRiskMoney();
   if(InpMaxOpenRiskPct > 0.0 && (openRisk + actualRisk) > equity * InpMaxOpenRiskPct / 100.0)
     {
      if(InpVerbose)
         Print("RPS: open risk cap");
      return(0.0);
     }

   riskMoney = actualRisk;
   return(vol);
  }

//+------------------------------------------------------------------+
double RiskPerLot(const double entry, const double sl)
  {
   double tickSize  = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   double tickValue = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   if(tickSize <= 0.0 || tickValue <= 0.0)
      return(0.0);
   double dist = MathAbs(entry - sl);
   return((dist / tickSize) * tickValue);
  }

//+------------------------------------------------------------------+
double NormalizeVolume(double vol)
  {
   double vmin  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double vmax  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double step  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(step <= 0.0)
      step = 0.01;
   vol = MathFloor(vol / step) * step;
   if(vol > vmax)
      vol = vmax;
   // do NOT force up to vmin here — caller rejects if below vmin
   int digits = 2;
   if(step < 0.01)
      digits = 3;
   return(NormalizeDouble(vol, digits));
  }

//+------------------------------------------------------------------+
double OpenRiskMoney()
  {
   double sum = 0.0;
   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      if(!g_pos.SelectByIndex(i))
         continue;
      if(g_pos.Symbol() != _Symbol || g_pos.Magic() != InpMagic)
         continue;
      double sl = g_pos.StopLoss();
      double open = g_pos.PriceOpen();
      if(sl <= 0.0)
         continue;
      double perLot = RiskPerLot(open, sl);
      sum += perLot * g_pos.Volume();
     }
   return(sum);
  }

//+------------------------------------------------------------------+
bool MarginOK(const bool isBuy, const double volume, const double price)
  {
   double margin = 0.0;
   ENUM_ORDER_TYPE typ = isBuy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   if(!OrderCalcMargin(typ, _Symbol, volume, price, margin))
      return(false);
   double free = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   double need = margin * (1.0 + InpMarginBufferPct / 100.0);
   return(need <= free);
  }

//+------------------------------------------------------------------+
void ManageOpen()
  {
   if(!InpUseBreakeven)
      return;

   // broker minimum distance, so a modify is only sent when it can be accepted
   long stopsLvl  = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL);
   long freezeLvl = SymbolInfoInteger(_Symbol, SYMBOL_TRADE_FREEZE_LEVEL);
   double minDist = (double)MathMax(stopsLvl, freezeLvl) * _Point + _Point * 0.5;

   for(int i = PositionsTotal() - 1; i >= 0; i--)
     {
      if(!g_pos.SelectByIndex(i))
         continue;
      if(g_pos.Symbol() != _Symbol || g_pos.Magic() != InpMagic)
         continue;

      double open = g_pos.PriceOpen();
      double sl   = g_pos.StopLoss();
      double tp   = g_pos.TakeProfit();
      ulong  ticket = g_pos.Ticket();
      long   type = g_pos.PositionType();

      if(sl <= 0.0)
         continue;

      double risk = MathAbs(open - sl);
      if(risk <= 0.0)
         continue;

      double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
      double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);

      double favor = (type == POSITION_TYPE_BUY) ? (bid - open) : (open - ask);
      if(favor < InpBreakevenR * risk)
         continue;

      double newSL = (type == POSITION_TYPE_BUY)
                     ? open + InpBreakevenLockPts * _Point
                     : open - InpBreakevenLockPts * _Point;
      newSL = NormalizeDouble(newSL, _Digits);

      // only move the stop when it really improves protection, never for an equal value
      if(type == POSITION_TYPE_BUY)
        {
         if(newSL < sl + _Point * 0.5)
            continue;
         if((bid - newSL) < minDist)
            continue;
        }
      else
        {
         if(newSL > sl - _Point * 0.5)
            continue;
         if((newSL - ask) < minDist)
            continue;
        }

      // rate limit: one attempt per position per cooldown window, no per-tick spam
      if(ticket == g_beRetryTicket && (TimeCurrent() - g_beRetryTime) < RPS_BE_RETRY_SEC)
         continue;

      if(g_trade.PositionModify(ticket, newSL, tp))
        {
         g_beRetryTicket = 0;
         g_beRetryTime = 0;
        }
      else
        {
         g_beRetryTicket = ticket;
         g_beRetryTime = TimeCurrent();
         if(InpVerbose)
            Print("RPS: BE modify rejected ", g_trade.ResultRetcode(), " ",
                  g_trade.ResultRetcodeDescription(), " newSL=", DoubleToString(newSL, _Digits));
        }
     }
  }

//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction& trans,
                        const MqlTradeRequest& request,
                        const MqlTradeResult& result)
  {
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD)
      return;
   ulong deal = trans.deal;
   if(deal == 0)
      return;
   if(!HistoryDealSelect(deal))
      return;
   if(HistoryDealGetString(deal, DEAL_SYMBOL) != _Symbol)
      return;
   if((long)HistoryDealGetInteger(deal, DEAL_MAGIC) != InpMagic)
      return;
   long entry = HistoryDealGetInteger(deal, DEAL_ENTRY);
   if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_INOUT)
      return;
   double profit = HistoryDealGetDouble(deal, DEAL_PROFIT)
                 + HistoryDealGetDouble(deal, DEAL_SWAP)
                 + HistoryDealGetDouble(deal, DEAL_COMMISSION);
   if(profit < 0.0)
      g_consecLoss++;
   else if(profit > 0.0)
      g_consecLoss = 0;
  }
//+------------------------------------------------------------------+
