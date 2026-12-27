//+------------------------------------------------------------------+
//| 02-20261216-14050925-Ind-EMA-v03-01.mq5                          |
//| بازسازی کامل اندیکاتور فیلتر روند بر پایه فاصله از میانگین و ATR  |
//| مسیر MQL5 Indicators EMA , نسخه 03 : هم تراز کردن تاریخ انقضا      |
//+------------------------------------------------------------------+
#property copyright "RM"
#property link      ""
#property version   "3.00"
#property description "فیلتر روند بر پایه فاصله قیمت از میانگین متحرک بر حسب ATR"
#property description "خطوط خرید و فروش و داشبورد متنی قابل تنظیم کامل"
#property description "ساخت دیتاست CSV از خروجی اندیکاتور"

#property indicator_chart_window
#property indicator_buffers 7
#property indicator_plots   7

#property indicator_label1  "Signal"
#property indicator_type1   DRAW_LINE
#property indicator_color1  clrDodgerBlue
#property indicator_width1  2

#property indicator_label2  "Distance ATR"
#property indicator_type2   DRAW_LINE
#property indicator_color2  clrSilver
#property indicator_width2  2

#property indicator_label3  "Moving Average"
#property indicator_type3   DRAW_LINE
#property indicator_color3  clrGold
#property indicator_width3  2

#property indicator_label4  "Buy Level"
#property indicator_type4   DRAW_LINE
#property indicator_color4  clrLimeGreen
#property indicator_style4  STYLE_DOT
#property indicator_width4  2

#property indicator_label5  "Sell Level"
#property indicator_type5   DRAW_LINE
#property indicator_color5  clrTomato
#property indicator_style5  STYLE_DOT
#property indicator_width5  2

#property indicator_label6  "Buy Start"
#property indicator_type6   DRAW_ARROW
#property indicator_color6  clrGreen
#property indicator_width6  4

#property indicator_label7  "Sell Start"
#property indicator_type7   DRAW_ARROW
#property indicator_color7  clrRed
#property indicator_width7  3

//+------------------------------------------------------------------+
//| ثابت های داخلی برنامه                                           |
//+------------------------------------------------------------------+
#define EMA_PREFIX          "EMA_FILTER_"
#define EMA_PANEL_LINES     12
#define EMA_STATE_BUY       1.0
#define EMA_STATE_SELL      (-1.0)
#define EMA_STATE_NONE      0.0
#define EMA_TAG             "[EMA]"
#define EMA_DS_HEADER       "Date and Time,Open,High,Low,Close,Volume,Tick Volume,Spread,EMA_Signal,EMA_DistanceATR,EMA_MA,EMA_BuyLevel,EMA_SellLevel,EMA_ATR,EMA_EntryBuy,EMA_EntrySell"

//--- قفل های مجوز : پنج حساب مجاز و تاریخ انقضا
const long     RM_LIC_ACCOUNT  = 52910396;
const long     RM_LIC_ACCOUNT2 = 80191267;
const long     RM_LIC_ACCOUNT3 = 80201612;
const long     RM_LIC_ACCOUNT4 = 53345588;   // حساب چهارم مجاز , افزوده برای تست روی وی پی اس
const long     RM_LIC_ACCOUNT5 = 228075692;  // حساب پنجم مجاز , افزوده برای تست روی وی پی اس
const long     RM_LIC_ACCOUNT6 = 53351643;   // حساب ششم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT7 = 53351671;   // حساب هفتم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT8 = 53351673;   // حساب هشتم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT9 = 53351676;   // حساب نهم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT10= 53351679;   // حساب دهم مجاز , شماره تازه هفته 2026.12.21
//--- v03 : تاریخ انقضا هم تراز با اکسپرت و مارکوف شد , نسخه 02 در 2026.12.31 منقضی می شد و اکسپرت را از کار می انداخت
const datetime RM_LIC_EXPIRY   = D'2027.11.30 23:59:59';

//+------------------------------------------------------------------+
//| ورودی ها بخش محاسبه                                             |
//+------------------------------------------------------------------+
input group "A Calculation"
input ENUM_TIMEFRAMES      InpTF              = PERIOD_CURRENT;      // تایم فریم محاسبه میانگین و ATR
input int                  InpEMAPeriod       = 200;            // دوره میانگین متحرک
input ENUM_MA_METHOD       InpMAMethod        = MODE_EMA;       // روش میانگین متحرک
input ENUM_APPLIED_PRICE   InpMAPrice         = PRICE_CLOSE;    // قیمت پایه میانگین متحرک
input int                  InpATRPeriod       = 14;             // دوره ATR
input double               InpMinDistATR      = 2.70;           // حداقل فاصله از میانگین بر حسب ATR
input int                  InpMaxBars         = 5000;           // حداکثر کندل محاسبه صفر یعنی همه
input double               InpMinATRPoints    = 0.0;            // حداقل مقدار مجاز ATR بر حسب پوینت صفر یعنی بدون محدودیت

//+------------------------------------------------------------------+
//| ورودی ها بخش داشبورد متنی                                       |
//+------------------------------------------------------------------+
input group "B Dashboard"
input bool                 InpShowPanel       = true;           // نمایش داشبورد متنی
input ENUM_BASE_CORNER     InpPanelCorner     = CORNER_LEFT_UPPER; // گوشه مرجع داشبورد
input int                  InpPanelX          = 12;             // فاصله افقی از گوشه
input int                  InpPanelY          = 20;             // فاصله عمودی از گوشه
input int                  InpPanelWidth      = 550;              // عرض داشبورد صفر یعنی خودکار
input int                  InpPanelHeight     = 0;              // ارتفاع داشبورد صفر یعنی خودکار
input int                  InpPanelShift      = 1;              // شیفت کندل مرجع صفر یعنی کندل جاری
input int                  InpPanelPadding    = 8;              // حاشیه داخلی داشبورد
input int                  InpPanelLineGap    = 12;              // فاصله بین سطرها
input string               InpFontName        = "Consolas";     // نام فونت داشبورد
input int                  InpFontSize        = 9;              // اندازه فونت سطرهای داشبورد
input int                  InpTitleFontSize   = 11;             // اندازه فونت عنوان داشبورد
input color                InpPanelBgColor    = clrBlack;       // رنگ پس زمینه داشبورد
input color                InpPanelBorderColor= clrDimGray;     // رنگ حاشیه داشبورد
input color                InpTitleColor      = clrWhite;       // رنگ فونت عنوان
input color                InpTextColor       = clrGainsboro;   // رنگ فونت متن عادی
input color                InpBuyColor        = clrLime;        // رنگ فونت حالت خرید
input color                InpSellColor       = clrTomato;      // رنگ فونت حالت فروش
input color                InpNeutralColor    = clrKhaki;       // رنگ فونت حالت بدون معامله
input bool                 InpShowVerdict     = true;           // نمایش سطر نتیجه در داشبورد
input string               InpPanelTitle      = "Trend Filter EMA"; // عنوان داشبورد

//+------------------------------------------------------------------+
//| ورودی ها بخش هشدار                                              |
//+------------------------------------------------------------------+
input group "C Alerts"
input bool                 InpAlertOnZone     = false;          // هشدار هنگام ورود به محدوده
input bool                 InpAlertOnlyClosed = true;           // هشدار فقط بر پایه کندل بسته شده
input bool                 InpPlaySound       = false;          // پخش صدا هنگام هشدار
input string               InpSoundFile       = "alert.wav";    // نام فایل صدا
input bool                 InpSendPush        = false;          // ارسال نوتیفیکیشن موبایل
input int                  InpAlertCooldownSec= 60;             // فاصله زمانی مجاز بین دو هشدار به ثانیه

//+------------------------------------------------------------------+
//| ورودی ها بخش نمایش گرافیکی                                      |
//+------------------------------------------------------------------+
input group "D Plots"
input bool                 InpShowSignalLine  = true;           // نمایش خط وضعیت سیگنال
input bool                 InpShowDistLine    = false;          // نمایش خط فاصله بر حسب ATR
input color                InpSignalColor     = clrDeepSkyBlue; // رنگ خط سیگنال
input int                  InpSignalWidth     = 3;              // ضخامت خط سیگنال
input color                InpDistColor       = clrGainsboro;   // رنگ خط فاصله ATR
input int                  InpDistWidth       = 2;              // ضخامت خط فاصله ATR
input color                InpMAColor         = clrGold;        // رنگ خط میانگین متحرک
input int                  InpMAWidth         = 3;              // ضخامت خط میانگین متحرک
input color                InpBuyLineColor    = clrLime;        // رنگ خط حد خرید
input int                  InpBuyLineWidth    = 2;              // ضخامت خط حد خرید
input color                InpSellLineColor   = clrOrangeRed;   // رنگ خط حد فروش
input int                  InpSellLineWidth   = 2;              // ضخامت خط حد فروش
input color                InpBuyArrowColor   = clrGreen;       // رنگ فلش ورود به محدوده خرید
input int                  InpBuyArrowWidth   = 4;              // ضخامت فلش خرید
input color                InpSellArrowColor  = clrRed;         // رنگ فلش ورود به محدوده فروش
input int                  InpSellArrowWidth  = 3;              // ضخامت فلش فروش
input int                  InpBuyArrowCode    = 233;            // کد فونت فلش خرید
input int                  InpSellArrowCode   = 234;            // کد فونت فلش فروش
input int                  InpArrowOffsetPoints = 8;            // فاصله فلش از سایه کندل بر حسب پوینت

//+------------------------------------------------------------------+
//| ورودی ها بخش ساخت دیتاست                                        |
//+------------------------------------------------------------------+
input group "E Dataset"
input bool                 InpSaveDataset    = false;          // ساخت دیتاست CSV هنگام بارگذاری
input string               InpDsOutName      = "02-20261216-14050925-Ind-EMA-v03-01"; // نام پایه فایل دیتاست
input string               InpDsSuffix       = "";             // پسوند نام فایل خالی یعنی تاریخ و ساعت ساخت
input datetime             InpDsFrom         = D'2026.01.01 00:00:00'; // شروع بازه ساخت دیتاست
input datetime             InpDsTo           = D'2026.12.31 23:59:59'; // پایان بازه ساخت دیتاست
input bool                 InpDsWriteHeader  = true;           // نوشتن سطر عنوان ستون ها
input bool                 InpDsAllowRebuild = false;          // اجازه ساخت مجدد اگر فایل باشد
input bool                 InpDsCommonFolder = false;          // ذخیره در پوشه مشترک Common Files
input int                  InpDsFlushRows    = 500;            // تعداد ردیف برای هر تخلیه و پیام پیشرفت

//+------------------------------------------------------------------+
//| بافرهای اندیکاتور                                               |
//+------------------------------------------------------------------+
double BufSignal[];
double BufDist[];
double BufMA[];
double BufBuy[];
double BufSell[];
double BufBuyStart[];
double BufSellStart[];

//+------------------------------------------------------------------+
//| متغیرهای سراسری برنامه                                          |
//+------------------------------------------------------------------+
ENUM_TIMEFRAMES g_tf        = PERIOD_CURRENT;
int             g_maHandle  = INVALID_HANDLE;
int             g_atrHandle = INVALID_HANDLE;
int             g_minBars   = 0;
bool            g_firstDone = false;

double          g_maArr[];
double          g_atrArr[];
int             g_maCount   = 0;
int             g_atrCount  = 0;

int             g_dsFile    = INVALID_HANDLE;
string          g_dsName    = "";
int             g_dsRows    = 0;
datetime        g_dsProg    = 0;
bool            g_dsDone    = false;
datetime        g_dsLastBar = 0;
bool            g_dsDoneMsg = false;
datetime        g_dsFirstRow  = 0;
datetime        g_dsFirstSeen = 0;
int             g_dsTries     = 0;
bool            g_dsWaitMsg   = false;
bool            g_dsLimitMsg  = false;
bool            g_dsRangeMsg  = false;
bool            g_dsFirstPass = true;

string          g_panelKey  = "";
int             g_lastAlertState = 0;
datetime        g_lastAlertTime  = 0;

//+------------------------------------------------------------------+
//| مقدار عددی وضعیت بر پایه فاصله از میانگین                        |
//+------------------------------------------------------------------+
int EmaStateFromDistance(const double closePrice, const double maValue,
                         const double atrValue, const double minDistance,
                         const double minAtrPrice)
{
   if(atrValue <= 0.0)
      return 0;
   if(minAtrPrice > 0.0 && atrValue < minAtrPrice)
      return 0;
   if(maValue == EMPTY_VALUE || closePrice == EMPTY_VALUE)
      return 0;

   double distance = (closePrice - maValue) / atrValue;
   if(distance >= minDistance)
      return 1;
   if(distance <= -minDistance)
      return -1;
   return 0;
}

//+------------------------------------------------------------------+
//| خواندن مقدار میانگین و ATR در یک شیفت مشخص از تایم فریم محاسبه   |
//+------------------------------------------------------------------+
bool EmaValuesAtShift(const int shift,
                      const double &maArray[], const int maCount,
                      const double &atrArray[], const int atrCount,
                      double &maOut, double &atrOut)
{
   maOut  = EMPTY_VALUE;
   atrOut = 0.0;

   if(shift < 0)
      return false;

   int maIndex  = maCount  - 1 - shift;
   int atrIndex = atrCount - 1 - shift;

   if(maIndex < 0 || atrIndex < 0)
      return false;

   maOut  = maArray[maIndex];
   atrOut = atrArray[atrIndex];

   if(maOut == EMPTY_VALUE)
      return false;
   if(atrOut <= 0.0)
      return false;

   return true;
}

//+------------------------------------------------------------------+
//| تبدیل شیفت کندل محاسبه به شیفت تایم فریم محاسبه                  |
//+------------------------------------------------------------------+
int EmaTimeShift(const datetime barTime, const int barIndex,
                 const int ratesTotal, const bool sameTf)
{
   if(sameTf)
      return ratesTotal - 1 - barIndex;

   return iBarShift(_Symbol, g_tf, barTime, false);
}

//+------------------------------------------------------------------+
//| ساخت متن داشبورد                                                |
//+------------------------------------------------------------------+
void EmaBuildPanelText(string &texts[], color &colors[], int &count,
                       const datetime &timeArray[], const double &closeArray[],
                       const int ratesTotal, const bool sameTf,
                       const double minDistance, const double minAtrPrice)
{
   count = 0;

   int shift = InpPanelShift;
   if(shift < 0)
      shift = 0;

   int index = ratesTotal - 1 - shift;
   if(index < 0)
      index = 0;

   double maValue  = EMPTY_VALUE;
   double atrValue = 0.0;
   int    timeShift = EmaTimeShift(timeArray[index], index, ratesTotal, sameTf);
   bool   valuesOk  = EmaValuesAtShift(timeShift, g_maArr, g_maCount,
                                       g_atrArr, g_atrCount, maValue, atrValue);

   double closePrice = closeArray[index];
   double distance   = EMPTY_VALUE;
   int    state      = 0;
   double buyLevel   = EMPTY_VALUE;
   double sellLevel  = EMPTY_VALUE;

   if(valuesOk)
   {
      distance = (closePrice - maValue) / atrValue;
      state    = EmaStateFromDistance(closePrice, maValue, atrValue, minDistance, minAtrPrice);
      buyLevel  = maValue + minDistance * atrValue;
      sellLevel = maValue - minDistance * atrValue;
   }

   texts[count]  = InpPanelTitle;
   colors[count] = InpTitleColor;
   count++;

   texts[count]  = "Bar time      : " + TimeToString(timeArray[index], TIME_DATE | TIME_MINUTES);
   colors[count] = InpTextColor;
   count++;

   texts[count]  = "Bid / Ask     : " + DoubleToString(SymbolInfoDouble(_Symbol, SYMBOL_BID), _Digits)
                    + " / " + DoubleToString(SymbolInfoDouble(_Symbol, SYMBOL_ASK), _Digits);
   colors[count] = InpTextColor;
   count++;

   texts[count]  = "Close         : " + DoubleToString(closePrice, _Digits);
   colors[count] = InpTextColor;
   count++;

   if(valuesOk)
   {
      texts[count]  = "MA " + IntegerToString(InpEMAPeriod) + "         : " + DoubleToString(maValue, _Digits);
      colors[count] = InpMAColor;
      count++;

      texts[count]  = "ATR " + IntegerToString(InpATRPeriod) + "        : " + DoubleToString(atrValue, _Digits);
      colors[count] = InpTextColor;
      count++;

      texts[count]  = "Distance      : " + DoubleToString(distance, 2) + " ATR";
      colors[count] = (state > 0 ? InpBuyColor : (state < 0 ? InpSellColor : InpNeutralColor));
      count++;

      texts[count]  = "Buy level     : " + DoubleToString(buyLevel, _Digits);
      colors[count] = InpBuyColor;
      count++;

      texts[count]  = "Sell level    : " + DoubleToString(sellLevel, _Digits);
      colors[count] = InpSellColor;
      count++;
   }
   else
   {
      texts[count]  = "MA " + IntegerToString(InpEMAPeriod) + "         : n a";
      colors[count] = InpTextColor;
      count++;

      texts[count]  = "ATR " + IntegerToString(InpATRPeriod) + "        : n a";
      colors[count] = InpTextColor;
      count++;

      texts[count]  = "Distance      : n a";
      colors[count] = InpNeutralColor;
      count++;

      texts[count]  = "Buy level     : n a";
      colors[count] = InpBuyColor;
      count++;

      texts[count]  = "Sell level    : n a";
      colors[count] = InpSellColor;
      count++;
   }

   if(InpShowVerdict)
   {
      if(!valuesOk)
      {
         texts[count]  = "Verdict       : NO DATA";
         colors[count] = InpNeutralColor;
      }
      else if(state > 0)
      {
         texts[count]  = "Verdict       : BUY ZONE  dist >= " + DoubleToString(minDistance, 2);
         colors[count] = InpBuyColor;
      }
      else if(state < 0)
      {
         texts[count]  = "Verdict       : SELL ZONE dist <= -" + DoubleToString(minDistance, 2);
         colors[count] = InpSellColor;
      }
      else
      {
         texts[count]  = "Verdict       : NO TRADE  dist " + DoubleToString(distance, 2) + " ATR";
         colors[count] = InpNeutralColor;
      }
      count++;
   }

   if(count > EMA_PANEL_LINES)
      count = EMA_PANEL_LINES;
}

//+------------------------------------------------------------------+
//| تخمین عرض متن بر حسب پیکسل                                      |
//+------------------------------------------------------------------+
int EmaTextPixels(const string text, const int fontSize)
{
   double factor = 0.62;
   double pixels = (double)StringLen(text) * (double)fontSize * factor;
   return (int)MathRound(pixels);
}

//+------------------------------------------------------------------+
//| رسم داشبورد متنی                                                |
//+------------------------------------------------------------------+
void EmaDrawPanel(const string &texts[], const color &colors[], const int count)
{
   if(count <= 0)
      return;

   int padding  = InpPanelPadding;
   int lineGap  = InpPanelLineGap;
   int titleH   = InpTitleFontSize + 6;
   int lineH    = InpFontSize + lineGap;

   if(padding < 0)
      padding = 0;
   if(lineGap < 0)
      lineGap = 0;

   int maxPixels = 0;
   for(int i = 0; i < count; i++)
   {
      int pixels = EmaTextPixels(texts[i], (i == 0 ? InpTitleFontSize : InpFontSize));
      if(pixels > maxPixels)
         maxPixels = pixels;
   }

   int width = InpPanelWidth;
   if(width <= 0)
      width = padding * 2 + maxPixels + 12;
   if(width < 120)
      width = 120;

   int height = InpPanelHeight;
   if(height <= 0)
      height = padding * 2 + titleH + (count - 1) * lineH;
   if(height < 40)
      height = 40;

   string bgName = EMA_PREFIX + "bg";
   if(ObjectFind(0, bgName) < 0)
      ObjectCreate(0, bgName, OBJ_RECTANGLE_LABEL, 0, 0, 0);

   ObjectSetInteger(0, bgName, OBJPROP_CORNER, InpPanelCorner);
   ObjectSetInteger(0, bgName, OBJPROP_XDISTANCE, InpPanelX);
   ObjectSetInteger(0, bgName, OBJPROP_YDISTANCE, InpPanelY);
   ObjectSetInteger(0, bgName, OBJPROP_XSIZE, width);
   ObjectSetInteger(0, bgName, OBJPROP_YSIZE, height);
   ObjectSetInteger(0, bgName, OBJPROP_BGCOLOR, InpPanelBgColor);
   ObjectSetInteger(0, bgName, OBJPROP_BORDER_TYPE, BORDER_FLAT);
   ObjectSetInteger(0, bgName, OBJPROP_COLOR, InpPanelBorderColor);
   ObjectSetInteger(0, bgName, OBJPROP_BACK, false);
   ObjectSetInteger(0, bgName, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, bgName, OBJPROP_HIDDEN, true);
   ObjectSetInteger(0, bgName, OBJPROP_ZORDER, 0);

   for(int i = 0; i < count; i++)
   {
      string name = EMA_PREFIX + "t" + IntegerToString(i);
      if(ObjectFind(0, name) < 0)
         ObjectCreate(0, name, OBJ_LABEL, 0, 0, 0);

      int fontSize = (i == 0 ? InpTitleFontSize : InpFontSize);
      int y = InpPanelY + padding;
      if(i > 0)
         y = InpPanelY + padding + titleH + (i - 1) * lineH;

      ObjectSetInteger(0, name, OBJPROP_CORNER, InpPanelCorner);
      ObjectSetInteger(0, name, OBJPROP_XDISTANCE, InpPanelX + padding);
      ObjectSetInteger(0, name, OBJPROP_YDISTANCE, y);
      ObjectSetInteger(0, name, OBJPROP_FONTSIZE, fontSize);
      ObjectSetString(0, name, OBJPROP_FONT, InpFontName);
      ObjectSetInteger(0, name, OBJPROP_COLOR, colors[i]);
      ObjectSetInteger(0, name, OBJPROP_ANCHOR, ANCHOR_LEFT_UPPER);
      ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
      ObjectSetInteger(0, name, OBJPROP_BACK, false);
      ObjectSetInteger(0, name, OBJPROP_ZORDER, 1);
      ObjectSetString(0, name, OBJPROP_TEXT, texts[i]);
   }

   for(int j = count; j < EMA_PANEL_LINES; j++)
   {
      string extra = EMA_PREFIX + "t" + IntegerToString(j);
      if(ObjectFind(0, extra) >= 0)
         ObjectDelete(0, extra);
   }
}

//+------------------------------------------------------------------+
//| حذف کامل اجزای داشبورد                                          |
//+------------------------------------------------------------------+
void EmaDeletePanel(void)
{
   for(int i = 0; i < EMA_PANEL_LINES; i++)
   {
      string name = EMA_PREFIX + "t" + IntegerToString(i);
      if(ObjectFind(0, name) >= 0)
         ObjectDelete(0, name);
   }

   string bgName = EMA_PREFIX + "bg";
   if(ObjectFind(0, bgName) >= 0)
      ObjectDelete(0, bgName);

   g_panelKey = "";
}

//+------------------------------------------------------------------+
//| تنظیم ویژگی نمایش گرافیکی خطوط                                  |
//+------------------------------------------------------------------+
void EmaSetupPlots(void)
{
   PlotIndexSetInteger(0, PLOT_LINE_COLOR, InpSignalColor);
   PlotIndexSetInteger(0, PLOT_LINE_WIDTH, (int)InpSignalWidth);
   PlotIndexSetInteger(0, PLOT_DRAW_TYPE, (InpShowSignalLine ? DRAW_LINE : DRAW_NONE));

   PlotIndexSetInteger(1, PLOT_LINE_COLOR, InpDistColor);
   PlotIndexSetInteger(1, PLOT_LINE_WIDTH, InpDistWidth);
   PlotIndexSetInteger(1, PLOT_DRAW_TYPE, (InpShowDistLine ? DRAW_LINE : DRAW_NONE));

   PlotIndexSetInteger(2, PLOT_LINE_COLOR, InpMAColor);
   PlotIndexSetInteger(2, PLOT_LINE_WIDTH, (int)InpMAWidth);

   PlotIndexSetInteger(3, PLOT_LINE_COLOR, InpBuyLineColor);
   PlotIndexSetInteger(3, PLOT_LINE_WIDTH, InpBuyLineWidth);
   PlotIndexSetInteger(4, PLOT_LINE_COLOR, InpSellLineColor);
   PlotIndexSetInteger(4, PLOT_LINE_WIDTH, InpSellLineWidth);

   PlotIndexSetInteger(5, PLOT_LINE_COLOR, InpBuyArrowColor);
   PlotIndexSetInteger(5, PLOT_LINE_WIDTH, InpBuyArrowWidth);
   PlotIndexSetInteger(5, PLOT_ARROW, InpBuyArrowCode);

   PlotIndexSetInteger(6, PLOT_LINE_COLOR, InpSellArrowColor);
   PlotIndexSetInteger(6, PLOT_LINE_WIDTH, InpSellArrowWidth);
   PlotIndexSetInteger(6, PLOT_ARROW, InpSellArrowCode);

   for(int i = 0; i < 7; i++)
   {
      PlotIndexSetDouble(i, PLOT_EMPTY_VALUE, EMPTY_VALUE);
      PlotIndexSetInteger(i, PLOT_DRAW_BEGIN, g_minBars);
   }
}

//+------------------------------------------------------------------+
//| نشانه تایم فریم برای نام فایل دیتاست                             |
//+------------------------------------------------------------------+
string EmaDsTfToken(ENUM_TIMEFRAMES tf)
{
   string name = EnumToString(tf);
   string head = "PERIOD_";
   if(StringFind(name, head) == 0)
      return StringSubstr(name, StringLen(head));
   return name;
}

//+------------------------------------------------------------------+
//| پسوند نام فایل : دلخواه کاربر یا تاریخ و ساعت ساخت               |
//+------------------------------------------------------------------+
string EmaDsSuffix(void)
{
   string suffix = InpDsSuffix;
   StringTrimLeft(suffix);
   StringTrimRight(suffix);
   if(StringLen(suffix) > 0)
      return "_" + suffix;

   MqlDateTime tm;
   TimeToStruct(TimeCurrent(), tm);
   return StringFormat("_%04d%02d%02d_%02d%02d%02d", tm.year, tm.mon, tm.day, tm.hour, tm.min, tm.sec);
}

//+------------------------------------------------------------------+
//| نام کامل فایل دیتاست                                             |
//+------------------------------------------------------------------+
string EmaDsFileName(void)
{
   return InpDsOutName + "_" + _Symbol + "_" + EmaDsTfToken(g_tf) + EmaDsSuffix() + ".csv";
}

//+------------------------------------------------------------------+
//| مسیر کوتاه فایل دیتاست برای پیام ژورنال                          |
//+------------------------------------------------------------------+
string EmaDsShortPath(void)
{
   if(InpDsCommonFolder)
      return "Common\\Files\\" + g_dsName;
   return "MQL5\\Files\\" + g_dsName;
}

//+------------------------------------------------------------------+
//| اطمینان از دانلود شدن داده تاریخی بازه دیتاست                    |
//+------------------------------------------------------------------+
bool EmaDsHistoryReady(void)
{
   if(InpDsFrom <= 0)
      return(true);

   datetime firstTime = (datetime)SeriesInfoInteger(_Symbol, PERIOD_CURRENT, SERIES_FIRSTDATE);

   if(firstTime > 0 && firstTime <= InpDsFrom)
   {
      g_dsWaitMsg = false;
      return(true);
   }

   //--- درخواست داده قدیمی تر از سرور
   datetime probe[];
   int secs = PeriodSeconds(PERIOD_CURRENT);
   if(secs <= 0)
      secs = 60;
   CopyTime(_Symbol, PERIOD_CURRENT, InpDsFrom, InpDsFrom + secs - 1, probe);

   //--- سنجش پیشرفت دانلود تا انتظار بی پایان نشود
   if(firstTime == g_dsFirstSeen)
      g_dsTries++;
   else
   {
      g_dsFirstSeen = firstTime;
      g_dsTries = 1;
   }

   if(g_dsTries >= 8)
   {
      if(!g_dsLimitMsg)
      {
         g_dsLimitMsg = true;
         Print(EMA_TAG, " داده از ", TimeToString(firstTime, TIME_DATE), " موجود است");
      }
      g_dsWaitMsg = false;
      return(true);
   }

   if(!g_dsWaitMsg)
   {
      g_dsWaitMsg = true;
      Print(EMA_TAG, " دانلود داده , از ", TimeToString(InpDsFrom, TIME_DATE));
   }

   return(false);
}

//+------------------------------------------------------------------+
//| باز کردن فایل دیتاست و نوشتن سطر عنوان                           |
//+------------------------------------------------------------------+
bool EmaDsOpen(void)
{
   if(g_dsName == "")
      g_dsName = EmaDsFileName();

   int commonFlag = (InpDsCommonFolder ? FILE_COMMON : 0);
   bool exists = FileIsExist(g_dsName, commonFlag);

   if(exists && !InpDsAllowRebuild)
   {
      Print(EMA_TAG, " دیتاست موجود است , ساخت انجام نشد");
      g_dsDone = true;
      return(false);
   }

   if(exists && InpDsAllowRebuild)
      FileDelete(g_dsName, commonFlag);

   int flags = FILE_READ | FILE_WRITE | FILE_CSV | FILE_TXT | FILE_SHARE_READ | FILE_SHARE_WRITE;
   if(InpDsCommonFolder)
      flags |= FILE_COMMON;

   g_dsFile = FileOpen(g_dsName, flags, "\r\n");
   if(g_dsFile == INVALID_HANDLE)
   {
      Print(EMA_TAG, " خطای فایل دیتاست , کد = ", GetLastError());
      g_dsDone = true;
      return(false);
   }

   if(InpDsWriteHeader)
   {
      FileWriteString(g_dsFile, EMA_DS_HEADER + "\r\n");
      FileFlush(g_dsFile);
   }

   g_dsRows = 0;
   g_dsProg = 0;
   g_dsFirstPass = true;
   Print(EMA_TAG, " ساخت دیتاست , شروع");
   return(true);
}

//+------------------------------------------------------------------+
//| ساخت ردیف های دیتاست برای کندل های بسته شده                      |
//+------------------------------------------------------------------+
void EmaDsBuild(const datetime &timeArray[], const double &openArray[],
                const double &highArray[], const double &lowArray[],
                const double &closeArray[], const long &volumeArray[],
                const long &tickArray[], const int &spreadArray[],
                const int ratesTotal, const int startIndex)
{
   if(!InpSaveDataset || g_dsDone)
      return;

   if(g_dsFile == INVALID_HANDLE)
   {
      if(!EmaDsHistoryReady())
         return;
      if(!EmaDsOpen())
         return;
   }

   int rowsPerFlush = InpDsFlushRows;
   if(rowsPerFlush < 1)
      rowsPerFlush = 1;

   int lastIndex = ratesTotal - 2;
   int wrote = 0;

   //--- اگر فایل تازه باز شده باشد یک بار از قدیمی ترین کندل محاسبه شده نوشته می شود
   int firstIndex = startIndex;
   if(g_dsFirstPass)
   {
      int limitBars = InpMaxBars;
      if(limitBars <= 0 || limitBars > ratesTotal)
         limitBars = ratesTotal;
      firstIndex = ratesTotal - limitBars;
      if(firstIndex < 0)
         firstIndex = 0;
      if(firstIndex > startIndex)
         firstIndex = startIndex;
      g_dsFirstPass = false;
   }

   for(int i = firstIndex; i <= lastIndex; i++)
   {
      if(g_dsLastBar > 0 && timeArray[i] <= g_dsLastBar)
         continue;

      if(InpDsFrom > 0 && timeArray[i] < InpDsFrom)
      {
         g_dsLastBar = timeArray[i];
         continue;
      }

      if(InpDsTo > 0 && timeArray[i] > InpDsTo)
      {
         g_dsLastBar = timeArray[i];
         continue;
      }

      if(BufMA[i] == EMPTY_VALUE)
         continue;

      double atrRow = 0.0;
      if(InpMinDistATR > 0.0)
         atrRow = (BufBuy[i] - BufMA[i]) / InpMinDistATR;

      string row = TimeToString(timeArray[i], TIME_DATE | TIME_MINUTES) + ",";
      row = row + DoubleToString(openArray[i], _Digits) + ",";
      row = row + DoubleToString(highArray[i], _Digits) + ",";
      row = row + DoubleToString(lowArray[i], _Digits) + ",";
      row = row + DoubleToString(closeArray[i], _Digits) + ",";
      row = row + IntegerToString(volumeArray[i]) + ",";
      row = row + IntegerToString(tickArray[i]) + ",";
      row = row + IntegerToString((long)spreadArray[i]) + ",";
      row = row + IntegerToString((int)BufSignal[i]) + ",";
      row = row + DoubleToString(BufDist[i], 5) + ",";
      row = row + DoubleToString(BufMA[i], _Digits) + ",";
      row = row + DoubleToString(BufBuy[i], _Digits) + ",";
      row = row + DoubleToString(BufSell[i], _Digits) + ",";
      row = row + DoubleToString(atrRow, 5) + ",";
      row = row + (BufBuyStart[i] == EMPTY_VALUE ? "0" : "1") + ",";
      row = row + (BufSellStart[i] == EMPTY_VALUE ? "0" : "1");

      FileWriteString(g_dsFile, row + "\r\n");
      if(g_dsFirstRow == 0)
         g_dsFirstRow = timeArray[i];
      g_dsLastBar = timeArray[i];
      g_dsRows++;
      wrote++;

      if((g_dsRows % rowsPerFlush) == 0)
      {
         FileFlush(g_dsFile);
         datetime nowTime = TimeLocal();
         if(g_dsProg == 0 || (long)g_dsProg + 2 <= (long)nowTime)
         {
            g_dsProg = nowTime;
            Print(EMA_TAG, " ساخت دیتاست , ردیف = ", g_dsRows);
         }
      }
   }

   FileFlush(g_dsFile);

   if(wrote > 0 && !g_dsDoneMsg)
   {
      g_dsDoneMsg = true;
      Print(EMA_TAG, " ساخت دیتاست , پایان , ردیف = ", g_dsRows);
      Print(EMA_TAG, " دیتاست , ", EmaDsShortPath());
      if(InpDsFrom > 0 && g_dsFirstRow > 0 && g_dsFirstRow > InpDsFrom && !g_dsRangeMsg)
      {
         g_dsRangeMsg = true;
         Print(EMA_TAG, " بازه از ", TimeToString(g_dsFirstRow, TIME_DATE), " شروع شد , InpMaxBars را زیاد کنید");
      }
   }
}

//+------------------------------------------------------------------+
//| مقدار اولیه                                                     |
//+------------------------------------------------------------------+
int OnInit(void)
{
   long account = (long)AccountInfoInteger(ACCOUNT_LOGIN);

   if(account != RM_LIC_ACCOUNT  && account != RM_LIC_ACCOUNT2 && account != RM_LIC_ACCOUNT3 &&
      account != RM_LIC_ACCOUNT4 && account != RM_LIC_ACCOUNT5 && account != RM_LIC_ACCOUNT6 &&
      account != RM_LIC_ACCOUNT7 && account != RM_LIC_ACCOUNT8 && account != RM_LIC_ACCOUNT9 &&
      account != RM_LIC_ACCOUNT10)
   {
      Print("[EMA] License error: account not allowed: ", account);
      return(INIT_FAILED);
   }

   if(TimeCurrent() > RM_LIC_EXPIRY)
   {
      Print("[EMA] License expired: ", TimeToString(RM_LIC_EXPIRY, TIME_DATE));
      return(INIT_FAILED);
   }

   if(InpEMAPeriod < 1 || InpATRPeriod < 1)
   {
      Print("[EMA] Bad input: period");
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpMinDistATR <= 0.0 || InpMinDistATR > 50.0)
   {
      Print("[EMA] Bad input: threshold");
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpFontSize < 6 || InpFontSize > 40 || InpTitleFontSize < 6 || InpTitleFontSize > 40)
   {
      Print("[EMA] Bad input: font size");
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpPanelShift < 0 || InpPanelShift > 500)
   {
      Print("[EMA] Bad input: panel shift");
      return(INIT_PARAMETERS_INCORRECT);
   }

   if(InpAlertCooldownSec < 0)
   {
      Print("[EMA] Bad input: cooldown");
      return(INIT_PARAMETERS_INCORRECT);
   }

   g_tf = InpTF;
   if(g_tf == PERIOD_CURRENT)
      g_tf = (ENUM_TIMEFRAMES)Period();

   g_minBars = InpEMAPeriod + InpATRPeriod + 2;

   SetIndexBuffer(0, BufSignal, INDICATOR_DATA);
   SetIndexBuffer(1, BufDist, INDICATOR_DATA);
   SetIndexBuffer(2, BufMA, INDICATOR_DATA);
   SetIndexBuffer(3, BufBuy, INDICATOR_DATA);
   SetIndexBuffer(4, BufSell, INDICATOR_DATA);
   SetIndexBuffer(5, BufBuyStart, INDICATOR_DATA);
   SetIndexBuffer(6, BufSellStart, INDICATOR_DATA);

   g_maHandle = iMA(_Symbol, g_tf, InpEMAPeriod, 0, InpMAMethod, InpMAPrice);
   if(g_maHandle == INVALID_HANDLE)
   {
      Print("[EMA] Handle error: MA");
      return(INIT_FAILED);
   }

   g_atrHandle = iATR(_Symbol, g_tf, InpATRPeriod);
   if(g_atrHandle == INVALID_HANDLE)
   {
      Print("[EMA] Handle error: ATR");
      return(INIT_FAILED);
   }

   EmaSetupPlots();

   IndicatorSetString(INDICATOR_SHORTNAME,
                      StringFormat("EmaFilter %s %d/%d min %.2f",
                                   EnumToString(g_tf), InpEMAPeriod, InpATRPeriod, InpMinDistATR));
   IndicatorSetInteger(INDICATOR_DIGITS, _Digits);

   g_firstDone     = false;
   g_dsFile        = INVALID_HANDLE;
   g_dsName        = "";
   g_dsRows        = 0;
   g_dsProg        = 0;
   g_dsDone        = false;
   g_dsLastBar     = 0;
   g_dsDoneMsg     = false;
   g_panelKey      = "";
   g_lastAlertState = 0;
   g_lastAlertTime  = 0;

   return(INIT_SUCCEEDED);
}

//+------------------------------------------------------------------+
//| آزادسازی منابع                                                  |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   if(g_maHandle != INVALID_HANDLE)
   {
      IndicatorRelease(g_maHandle);
      g_maHandle = INVALID_HANDLE;
   }

   if(g_atrHandle != INVALID_HANDLE)
   {
      IndicatorRelease(g_atrHandle);
      g_atrHandle = INVALID_HANDLE;
   }

   if(g_dsFile != INVALID_HANDLE)
   {
      FileFlush(g_dsFile);
      FileClose(g_dsFile);
      g_dsFile = INVALID_HANDLE;
   }

   ObjectsDeleteAll(0, EMA_PREFIX);

   ChartRedraw();

}

//+------------------------------------------------------------------+
//| محاسبه اصلی                                                     |
//+------------------------------------------------------------------+
int OnCalculate(const int rates_total,
                const int prev_calculated,
                const datetime &time[],
                const double &open[],
                const double &high[],
                const double &low[],
                const double &close[],
                const long &tick_volume[],
                const long &volume[],
                const int &spread[])
{
   if(rates_total < g_minBars)
      return(0);

   int maReady  = BarsCalculated(g_maHandle);
   int atrReady = BarsCalculated(g_atrHandle);
   static int dataState = 0;

   if(maReady < g_minBars || atrReady < g_minBars)
   {
      if(dataState != 1)
      {
         Print(EMA_TAG, " دانلود داده ...");
         dataState = 1;
      }
      return(prev_calculated);
   }

   bool sameTf = (g_tf == (ENUM_TIMEFRAMES)Period());

   int limit = InpMaxBars;
   if(limit <= 0 || limit > rates_total)
      limit = rates_total;

   int oldest = rates_total - limit;
   if(oldest < 0)
      oldest = 0;

   int computeStart = 0;
   if(prev_calculated > 1)
   {
      computeStart = prev_calculated - 2;
      if(computeStart < 0)
         computeStart = 0;
   }

   bool fullReset = (prev_calculated <= 0);
   if(fullReset)
   {
      ArrayInitialize(BufSignal, EMPTY_VALUE);
      ArrayInitialize(BufDist, EMPTY_VALUE);
      ArrayInitialize(BufMA, EMPTY_VALUE);
      ArrayInitialize(BufBuy, EMPTY_VALUE);
      ArrayInitialize(BufSell, EMPTY_VALUE);
      ArrayInitialize(BufBuyStart, EMPTY_VALUE);
      ArrayInitialize(BufSellStart, EMPTY_VALUE);
   }

   if(computeStart < oldest)
      computeStart = oldest;

   if(computeStart > rates_total - 1)
   {
      computeStart = rates_total - 1;
   }

   //--- اطمینان از آماده بودن سری زمانی تایم فریم محاسبه
   if(!sameTf)
   {
      datetime probe[];
      if(CopyTime(_Symbol, g_tf, 0, 1, probe) <= 0)
         return(prev_calculated);
   }

   int maxShift = -1;
   while(computeStart < rates_total)
   {
      maxShift = EmaTimeShift(time[computeStart], computeStart, rates_total, sameTf);
      if(maxShift >= 0)
         break;
      computeStart++;
   }

   if(maxShift < 0)
   {
      if(dataState != 1)
      {
         Print(EMA_TAG, " دانلود داده ...");
         dataState = 1;
      }
      return(prev_calculated);
   }

   int need = maxShift + 1;
   if(need > maReady)
      need = maReady;
   if(need > atrReady)
      need = atrReady;
   if(need <= 0)
      return(prev_calculated);

   g_maCount  = CopyBuffer(g_maHandle, 0, 0, need, g_maArr);
   g_atrCount = CopyBuffer(g_atrHandle, 0, 0, need, g_atrArr);

   if(g_maCount <= 0 || g_atrCount <= 0)
   {
      Print("[EMA] Buffer copy error");
      return(prev_calculated);
   }

   double minDistance = InpMinDistATR;
   double minAtrPrice = 0.0;
   if(InpMinATRPoints > 0.0)
      minAtrPrice = InpMinATRPoints * _Point;
   double arrowGap = (double)InpArrowOffsetPoints * _Point;

   int    lastState = 0;
   bool   haveLast  = false;

   for(int i = computeStart; i < rates_total; i++)
   {
      int shift = EmaTimeShift(time[i], i, rates_total, sameTf);

      double maValue  = EMPTY_VALUE;
      double atrValue = 0.0;
      bool   valuesOk = EmaValuesAtShift(shift, g_maArr, g_maCount,
                                        g_atrArr, g_atrCount, maValue, atrValue);

      double distance = EMPTY_VALUE;
      int    state    = 0;

      if(valuesOk)
      {
         distance = (close[i] - maValue) / atrValue;
         state    = EmaStateFromDistance(close[i], maValue, atrValue, minDistance, minAtrPrice);

         BufMA[i]   = maValue;
         BufBuy[i]  = maValue + minDistance * atrValue;
         BufSell[i] = maValue - minDistance * atrValue;
      }
      else
      {
         BufMA[i]   = EMPTY_VALUE;
         BufBuy[i]  = EMPTY_VALUE;
         BufSell[i] = EMPTY_VALUE;
      }

      BufDist[i]   = distance;
      BufSignal[i] = (double)state;

      int prevState = 0;
      if(haveLast)
      {
         prevState = lastState;
      }
      else if(i > 0)
      {
         int prevShift = EmaTimeShift(time[i - 1], i - 1, rates_total, sameTf);
         double prevMa  = EMPTY_VALUE;
         double prevAtr = 0.0;
         if(EmaValuesAtShift(prevShift, g_maArr, g_maCount,
                             g_atrArr, g_atrCount, prevMa, prevAtr))
         {
            prevState = EmaStateFromDistance(close[i - 1], prevMa, prevAtr,
                                             minDistance, minAtrPrice);
         }
      }

      if(state == 1 && prevState != 1)
         BufBuyStart[i] = low[i] - arrowGap;
      else
         BufBuyStart[i] = EMPTY_VALUE;

      if(state == -1 && prevState != -1)
         BufSellStart[i] = high[i] + arrowGap;
      else
         BufSellStart[i] = EMPTY_VALUE;

      lastState = state;
      haveLast  = true;
   }

   //--- داشبورد متنی
   if(InpShowPanel)
   {
      string texts[EMA_PANEL_LINES];
      color  colors[EMA_PANEL_LINES];
      int    count = 0;

      EmaBuildPanelText(texts, colors, count, time, close, rates_total, sameTf,
                        minDistance, minAtrPrice);

      string key = "";
      for(int k = 0; k < count; k++)
         key = key + texts[k] + "|";

      if(key != g_panelKey)
      {
         EmaDrawPanel(texts, colors, count);
         g_panelKey = key;
         ChartRedraw();
      }
   }
   else
   {
      if(g_panelKey != "")
         EmaDeletePanel();
   }

   //--- هشدار ورود به محدوده
   if(InpAlertOnZone && g_firstDone)
   {
      int alertShift = (InpAlertOnlyClosed ? 1 : 0);
      int alertIndex = rates_total - 1 - alertShift;

      if(alertIndex >= 0 && alertIndex >= oldest)
      {
         int alertState = (int)BufSignal[alertIndex];

         if(alertState != 0 && alertState != g_lastAlertState &&
            (long)g_lastAlertTime + InpAlertCooldownSec <= (long)TimeCurrent())
         {
            string zoneName = (alertState > 0 ? "BUY zone" : "SELL zone");
            string message  = StringFormat("%s %s %s entry at %s price %s",
                                           _Symbol, EnumToString(g_tf), zoneName,
                                           DoubleToString(close[alertIndex], _Digits),
                                           DoubleToString(SymbolInfoDouble(_Symbol, SYMBOL_BID), _Digits));
            Alert(message);

            if(InpPlaySound)
               PlaySound(InpSoundFile);

            if(InpSendPush)
               SendNotification(message);

            g_lastAlertState = alertState;
            g_lastAlertTime  = TimeCurrent();
         }
         else if(alertState == 0)
         {
            g_lastAlertState = 0;
         }
      }
   }

   if(dataState != 2)
   {
      //--- پیام یک بار برای هر نمونه اندیکاتور , با تایم فریم , تا نمونه چارت و نمونه مرجع از هم جدا شوند
      string tfs = EnumToString(g_tf);
      StringReplace(tfs, "PERIOD_", "");
      Print(EMA_TAG, " آماده , تایم = ", tfs, " , دوره = ", InpEMAPeriod);
      dataState = 2;
   }

   EmaDsBuild(time, open, high, low, close, volume, tick_volume, spread, rates_total, computeStart);

   g_firstDone = true;

   return(rates_total);
}
//+------------------------------------------------------------------+
