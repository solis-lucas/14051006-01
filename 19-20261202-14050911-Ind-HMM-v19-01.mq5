//+------------------------------------------------------------------+
#property copyright "mSo / RM"
#property link      ""
#property version   "1.19"
#property description "Gaussian HMM: state posterior, switch probability and expected state duration."
#property description "Buffers for EA: 5 state, 6 confidence, 7 switch, 8 life, 9 age,"
#property description "10 smoothed verdict, 11 raw verdict, 12 direction deviation,"
#property description "13 confidence floor, 14 switch ceiling, 15 direction boundary,"
#property description "16 signed direction strength, return sign guard."
#property strict

#property indicator_chart_window
#property indicator_buffers 17
#property indicator_plots   1

//--- v11 : جمع بندی جهت از خود مدل , خط جمع بندی در داشبورد و رنگ کندل دو حالته

//--- license lock : both account and expiry are mandatory
const long     RM_LIC_ACCOUNT = 52910396;
const long     RM_LIC_ACCOUNT2 = 80191267;   // حساب دوم مجاز , افزوده در نسخه 18.02
const long     RM_LIC_ACCOUNT3 = 80201612;
const long     RM_LIC_ACCOUNT4 = 53345588;   // حساب چهارم مجاز , هم خوان با اکسپرت
const long     RM_LIC_ACCOUNT5 = 228075692;  // حساب پنجم مجاز , هم خوان با اکسپرت
const long     RM_LIC_ACCOUNT6 = 53351643;   // حساب ششم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT7 = 53351671;   // حساب هفتم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT8 = 53351673;   // حساب هشتم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT9 = 53351676;   // حساب نهم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT10= 53351679;   // حساب دهم مجاز , شماره تازه هفته 2026.12.21
const datetime RM_LIC_EXPIRY  = D'2027.11.30 23:59:59';

//--- کلید اصلی ساخت دیتاست : ترو یعنی ساخت دیتاست مجاز است و فالز یعنی هیچ دیتاستی ساخته نمی شود
//--- این کلید از ورودی ها مقدم است , با فالز شدن همین خط , ورودی فعال بودن ساخت دیتاست هم بی اثر می شود
const bool     RM_DATASET_ENABLED = true;                        // فعال بودن ساخت دیتاست از خود کد , پیش فرض روشن

//--- نام کد , در پیام های ژورنال همین نام چاپ می شود , مانند کد نهایی پروژه رژیم مارکت
#define RM_CODE_NAME "19-20261202-14050911-Ind-HMM-v19-01"
#define RM_TAG       RM_CODE_NAME
//--- تعداد ردیف بین دو تخلیه بافر فایل دیتاست
#define RM_DS_FLUSH_ROWS 500

//--- A. مدل
input group "=== A. مدل مارکوف ==="
input int      InpStates        = 5;      // تعداد حالت پنهان , دو تا ده , پیش فرض پنج
input int      InpTrainBars     = 600;    // طول پنجره آموزش به کندل
input int      InpMaxIter       = 60;     // حداکثر تکرار آموزش باوم ولش
input double   InpTol           = 1e-6;   // دقت توقف آموزش
input int      InpStarts        = 1;      // تعداد شروع آموزش , چارکی خالص و چارکی با نویز (1)
input double   InpStartJitter   = 0.35;   // دامنه نویز شروع های بعدی , نسبت به انحراف بازده (0.35)
input int      InpPatience      = 5;      // دورهای بی بهبود برای توقف زودهنگام آموزش (5)
input double   InpGainFloor     = 1e-4;   // کف بهبود نسبی هر دور , کمتر از این بی بهبود شمرده می شود (1e-4)
input int      InpRetrainBars   = 1000;   // بازآموزی هر چند کندل، صفر یعنی یک بار
input int      InpMaxBars       = 6000;   // بیشترین کندل محاسبه از انتها , صفر یعنی همه تاریخ (6000)
input double   InpMinVarPips    = 0.5;    // کف واریانس به پیپ مربع
input double   InpMinStayProb   = 0.01;   // کف احتمال ماندن در ماتریس گذار

//--- B. داشبورد متنی، همان سبک داشبورد اندیکاتور برنده
input group "=== B. داشبورد متنی ==="
input bool     InpShowPanel   = true;              // نمایش داشبورد متنی
input bool     InpShowFullInfo= true;              // نمایش همه خطوط، خاموش یعنی فقط حالت جاری
input bool     InpShowLabelMap = true;             // نمایش نقشه برچسب حالت ها , سه محور مدل
input ENUM_BASE_CORNER InpLabelCorner = CORNER_LEFT_UPPER; // گوشه متن داشبورد
input int      InpLabelX      = -1;                // فاصله افقی از لبه، منفی یعنی وسط چارت
input int      InpLabelY      = 30;                // فاصله عمودی از لبه به پیکسل
input string   InpLabelFont   = "Tahoma";          // فونت داشبورد
input int      InpLabelFontSize = 10;              // اندازه قلم داشبورد
input int      InpLineSpacing = 30;                // فاصله خطوط داشبورد به پیکسل
input color    InpLabelColor  = clrBlack;          // رنگ متن داشبورد

//--- C. ستون توضیح فارسی، راست چین، اندازه قلم مستقل
input group "=== C. توضیح فارسی ==="
input bool     InpShowPersian     = true;          // نمایش ستون توضیح فارسی
input int      InpPersianFontSize = 10;             // اندازه قلم توضیح فارسی
input int      InpPersianGap      = 600;            // فاصله ستون فارسی از انتهای ستون انگلیسی

//--- حالت رنگ آمیزی کندل , یا از شماره حالت پنهان یا از جمع بندی جهت مدل
enum ENUM_RM_COLORMODE
  {
   RM_COLOR_BY_STATE = 0,   // بر اساس حالت پنهان , پنج خانواده رنگ
   RM_COLOR_BY_BIAS  = 1    // بر اساس جمع بندی جهت , چهار خانواده رنگ
  };

//--- D. رنگ کندل , دو سایه برای هر خانواده , روشن کندل صعودی و تیره کندل نزولی
input group "=== D. رنگ کندل بر اساس حالت ==="
input bool     InpColorCandles = true;                    // رنگ کردن کندل ها بر اساس حالت، پیش فرض روشن
input ENUM_RM_COLORMODE InpColorMode = RM_COLOR_BY_STATE; // مبنای رنگ کندل , حالت پنهان یا جمع بندی جهت (حالت پنهان)
input double   InpBearShade    = 0.55;                    // ضریب تیرگی سایه کندل نزولی , یک یعنی هم رنگ با صعودی (0.55)
input bool     InpStateShade   = false;                   // سایه روشن و تیره در حالت رنگ بر اساس حالت , خاموش یعنی پنج رنگ یکتا
input color    InpColorState1  = clrRoyalBlue;            // رنگ حالت یک
input color    InpColorState2  = clrLimeGreen;            // رنگ حالت دو
input color    InpColorState3  = clrOrangeRed;            // رنگ حالت سه
input color    InpColorState4  = clrGold;                 // رنگ حالت چهار
input color    InpColorState5  = clrMagenta;              // رنگ حالت پنج
input color    InpColorState6  = clrTurquoise;            // رنگ حالت شش
input color    InpColorState7  = clrSienna;               // رنگ حالت هفت
input color    InpColorState8  = clrBlueViolet;           // رنگ حالت هشت
input color    InpColorState9  = clrYellowGreen;          // رنگ حالت نه
input color    InpColorState10 = clrDeepPink;             // رنگ حالت ده
//--- رنگ چهار خانواده جمع بندی , فقط در حالت بر اساس جمع بندی به کار می رود
input color    InpColorBiasDown    = clrCrimson;          // رنگ جمع بندی نزولی (Crimson)
input color    InpColorBiasUp      = clrSeaGreen;         // رنگ جمع بندی صعودی (SeaGreen)
input color    InpColorBiasFlat    = clrDodgerBlue;       // رنگ جمع بندی خنثی (DodgerBlue)
input color    InpColorBiasUnclear = clrDarkOrange;       // رنگ جمع بندی نامعلوم (DarkOrange)

//--- E. ساخت دیتاست , الگوی نام و مسیر و هدر برابر کد نهایی پروژه رژیم مارکت
input group "=== E. ساخت دیتاست ==="
input bool     InpSaveDataset     = false;   // فعال بودن ساخت دیتاست CSV
input datetime InpRangeFrom       = D'2026.01.01 00:00:00'; // تاریخ شروع ساخت دیتاست
input datetime InpRangeTo         = D'2026.12.30 00:00:00'; // تاریخ پایان ساخت دیتاست
input bool     InpAllowRebuild    = false;  // اجازه ساخت مجدد دیتاست
input bool     InpUseCommonFolder = false;  // ذخیره در پوشه مشترک Terminal\Common\Files
input string   InpOutName         = "19-20261202-14050911-Ind-HMM-v19-01"; // نام پایه خروجی
input string   InpOutSuffix       = "";     // پسوند دلخواه نام خروجی , خالی یعنی خودکار زمان ساخت
input bool     InpWriteHeader     = true;   // نوشتن هدر ستون ها برای فایل دیتاست تازه

//--- F. آستانه های برچسب , عدد پیش فرض جلوی هر عنوان در پرانتز نوشته شده است
input group "=== F. آستانه برچسب حالت ==="
input double   InpLabelFlatSnr   = 0.25;   // مرز بی جهت , نسبت میانگین بازده به پراکندگی (0.25)
input double   InpLabelVolLo     = 0.80;   // مرز پایین نوسان , پراکندگی حالت به میانگین (0.80)
input double   InpLabelVolHi     = 1.25;   // مرز بالای نوسان , پراکندگی حالت به میانگین (1.25)
input double   InpLabelTrendLife = 8.0;    // عمر لازم برای ساختار روند به کندل (8.0)
input double   InpLabelBurstLife = 3.0;    // عمر کمتر از این یعنی حالت گذرا به کندل (3.0)
input double   InpBiasMinConf    = 60.0;   // کمترین اطمینان برای جمع بندی , کمتر از این نامعلوم (60.0)
input double   InpBiasMaxSwitch  = 20.0;   // بیشترین احتمال تغییر برای جمع بندی , بیشتر از این نامعلوم (20.0)

//--- G. هماهنگی آستانه ها با تایم فریم , از نسخه دوازده
//--- در حالت هماهنگ , پنجره آموزش از یک بازه تقویمی ساخته می شود و بین کف و سقف محدود می ماند
//--- و محور جهت و نوسان نسبت به پراکندگی خود حالت ها سنجیده می شود , پس در تایم بالا یکنواخت نمی شود
enum ENUM_RM_AUTOSCALE
  {
   RM_SCALE_MANUAL    = 0,   // آستانه ثابت , همان اعداد گروه اف
   RM_SCALE_TIMEFRAME = 1    // آستانه هماهنگ با تایم فریم و خود مدل
  };

//--- سقف احتمال تغییر , یا فرمول ثابت نسبت به تعداد حالت ها یا از خود ماتریس گذار
enum ENUM_RM_SWITCHGATE
  {
   RM_SWITCH_RIGID = 0,    // فرمول ثابت , نسبت به تعداد حالت ها
   RM_SWITCH_MODEL = 1     // سقف از خود مدل , چند برابر میانه تغییر حالت ها
  };

//--- مرز بی جهت , عدد ثابت گروه جی یا صدک قدر مطلق انحراف جهت خود حالت ها , از نسخه هفده
enum ENUM_RM_DIRZMODE
  {
   RM_DIRZ_FIXED = 0,   // مرز ثابت , همان عدد گروه جی
   RM_DIRZ_MODEL = 1    // مرز از خود مدل , صدک قدر مطلق انحراف جهت حالت ها
  };

input group "=== G. هماهنگی آستانه با تایم فریم ==="
input ENUM_RM_AUTOSCALE InpAutoScale = RM_SCALE_TIMEFRAME; // حالت آستانه , ثابت یا هماهنگ با تایم فریم (هماهنگ)
input int      InpTrainDays     = 400;   // بازه تقویمی پنجره آموزش به روز , فقط حالت هماهنگ (400)
input int      InpTrainBarsMin  = 120;   // کف تعداد کندل پنجره آموزش , فقط حالت هماهنگ (120)
input double   InpDirZMin       = 0.30;  // مرز بی جهت , واحد انحراف نسبت هر حالت از میانگین حالت ها (0.30)
input double   InpVolZMin       = 0.70;  // مرز نوسان , واحد انحراف پراکندگی هر حالت از میانگین حالت ها (0.70)
input double   InpZSpreadFloor  = 0.05;  // کف پراکندگی بین حالت ها , تا انحراف حالت های شبیه هم بزرگ نشود (0.05)

//--- H. جمع بندی جهت , وزن ساختار هر حالت و آستانه های زنده , از نسخه سیزده
//--- امتیاز جهت از پسین همه حالت ها ساخته می شود , هر حالت با نسبت جهت خودش وزن می گیرد
//--- کمینه اطمینان و بیشینه تغییر نسبت به تعداد حالت ها سنجیده می شوند , نه با یک عدد ثابت
input group "=== H. جمع بندی جهت , وزن و آستانه ==="
input double   InpBiasTrendWeight  = 1.60;  // وزن حالت روند در امتیاز جهت (1.00)
input double   InpBiasRangeWeight  = 0.25;  // وزن حالت رِنج در امتیاز جهت (0.50)
input double   InpBiasBurstWeight  = 0.10;  // وزن حالت گذرا در امتیاز جهت (0.25)
input double   InpBiasConfFactor   = 0.95;  // ضریب کمینه اطمینان , برابر یک تقسیم بر تعداد حالت (1.00)
input double   InpBiasSwitchFactor = 0.90;  // ضریب بیشینه تغییر , برابر یک منهای یک تقسیم بر تعداد حالت (0.75)
input double   InpBiasScoreMin     = 0.08;  // کمترین امتیاز برای اعلام جهت , واحد انحراف حالت ها (0.35)
input int      InpBiasSmoothBars   = 1;     // پنجره هموارسازی جمع بندی به کندل , یک یعنی خاموش (3)
//--- هموارسازی وابسته به تایم فریم , از نسخه هفده , پیش فرض خاموش است تا عدد کاربر دست نخورد
input bool     InpBiasSmoothAuto   = false; // پنجره هموارسازی خودکار بر اساس تایم فریم (خاموش)
input int      InpBiasSmoothHigh   = 1;     // پنجره هموارسازی در تایم یک ساعته و بالاتر (1)
input int      InpBiasSmoothLow    = 3;     // پنجره هموارسازی در تایم پایین تر از یک ساعته (3)
//--- سقف احتمال تغییر , از خود ماتریس گذار , برای تایم هایی که حالت های پایدار ندارند
input ENUM_RM_SWITCHGATE InpSwitchGate = RM_SWITCH_MODEL; // مبنای سقف احتمال تغییر , ثابت یا از خود مدل (مدل)
input double   InpSwitchGateFactor = 1.30;   // ضریب میانه احتمال تغییر حالت ها , کالیبره نسخه هجده (1.30)
input double   InpSwitchGateMin    = 15.0;   // کف سقف احتمال تغییر به درصد (15.0)
input double   InpSwitchGateMax    = 90.0;   // سقف سقف احتمال تغییر به درصد (90.0)

//--- I. کالیبره کردن مرز بی جهت , از نسخه هفده
//--- حالت ثابت همان عدد مرز گروه جی است , حالت مدل مرز را از توزیع جهت خود حالت ها می آورد
input group "=== I. کالیبره کردن مرز بی جهت ==="
input ENUM_RM_DIRZMODE InpDirZMode = RM_DIRZ_MODEL; // مبنای مرز بی جهت , ثابت یا صدک خود مدل (مدل)
input double   InpDirZPct          = 28.0;   // صدک قدر مطلق انحراف جهت حالت ها , فقط حالت مدل (60.0)
input double   InpDirZFloor        = 0.04;   // کف مرز بی جهت در حالت مدل , واحد انحراف (0.10)
input double   InpDirZCeil         = 2.00;   // سقف مرز بی جهت در حالت مدل , واحد انحراف (1.50)

//--- J. اصلاح تشخیص جهت , از نسخه هجده
//--- انحراف جهت تنها می گوید نسبت جهت یک حالت از میانگین حالت ها بالا یا پایین است
//--- و به تنهایی معنی صعود یا نزول نمی دهد , پس علامت بازده خود حالت هم شرط می شود
input group "=== J. اصلاح تشخیص جهت ==="
input bool     InpDirSignGuard     = true;   // شرط علامت بازده حالت در حکم جهت (روشن)

//--- buffers, plot buffers first, calculation buffers after
double BufCandleO[];
double BufCandleH[];
double BufCandleL[];
double BufCandleC[];
double BufCandleClr[];
double BufState[];
double BufConf[];
double BufSwitch[];
double BufDur[];
double BufAge[];
//--- شش بافر خواندنی برای اکسپرت , از نسخه هفده , تا اکسپرت عدد بخواند و به حدس وابسته نباشد
double BufBias[];      // کد جمع بندی هموار شده , صفر نزولی , یک صعودی , دو خنثی , سه نامعلوم
double BufBiasRaw[];   // کد جمع بندی خام همین کندل , پیش از هموارسازی
double BufDirZ[];      // انحراف جهت حالت برنده , واحد انحراف معیار حالت ها
double BufConfMin[];   // کمینه اطمینان اعمال شده در همین برازش , درصد
double BufSwCap[];     // سقف احتمال تغییر اعمال شده در همین برازش , درصد
double BufDirZMin[];   // مرز بی جهت اعمال شده در همین برازش , واحد انحراف
double BufDirS[];      // جهت علامت دار , قدر مطلق انحراف جهت با علامت بازده خود حالت

//--- model state
#define RM_MAX_STATES 10
//--- بیشترین تعداد شروع آموزش و بیشترین پنجره هموارسازی جمع بندی
#define RM_MAX_STARTS 4
#define RM_SMOOTH_MAX 5
//--- کدهای جمع بندی جهت , صفر نزولی , یک صعودی , دو خنثی , سه نامعلوم
#define RM_BIAS_DOWN    0
#define RM_BIAS_UP      1
#define RM_BIAS_FLAT    2
#define RM_BIAS_UNCLEAR 3
double   g_A[RM_MAX_STATES][RM_MAX_STATES];
double   g_mu[RM_MAX_STATES];
double   g_var[RM_MAX_STATES];
double   g_pi[RM_MAX_STATES];
double   g_post[RM_MAX_STATES];
double   g_tmp[RM_MAX_STATES];
double   g_occ[RM_MAX_STATES];   // سهم زمانی هر حالت در پنجره آموزش , درصد , از گامای آخرین دور

int      g_n          = 0;
bool     g_trained    = false;
int      g_trainEnd   = 0;
double   g_loglik     = 0.0;
double   g_pip        = 0.0;
int      g_nextBar    = 0;
int      g_lastState  = 0;
int      g_age        = 0;
int      g_updates    = 0;

//--- بهترین پارامترها در میان شروع های آموزش , انتخاب با بیشترین درست نمایی
double   g_A_best[RM_MAX_STATES][RM_MAX_STATES];
double   g_mu_best[RM_MAX_STATES];
double   g_var_best[RM_MAX_STATES];
double   g_pi_best[RM_MAX_STATES];
double   g_occ_best[RM_MAX_STATES];
double   g_ll_best    = 0.0;
int      g_bestStart  = 0;
int      g_bestIter   = 0;
int      g_startsUsed = 1;

//--- آرایه های کاری آموزش , سراسری و یک بار ساخته می شوند , نه در هر بازآموزی
double   g_logB[];
double   g_alpha[];
double   g_beta[];
double   g_gamma[];
double   g_logA[];
double   g_obsSrt[];

//--- پنجره کوتاه هموارسازی جمع بندی جهت , کد خام و کد هموار و میانگین امتیاز
int      g_biasRing[RM_SMOOTH_MAX];
double   g_scoreRing[RM_SMOOTH_MAX];
int      g_biasRingN   = 0;
int      g_biasRingPos = 0;
int      g_biasNowRaw  = RM_BIAS_UNCLEAR;
int      g_biasNow     = RM_BIAS_UNCLEAR;
double   g_scoreNowAvg = 0.0;

//--- وضعیت دیتاست , همان ساختار کد نهایی پروژه رژیم مارکت
int      g_fileH      = -1;      // هندل فایل دیتاست
string   g_dsName     = "";      // نام فایل دیتاست
bool     g_dsStarted  = false;   // ساخت شروع شده است
bool     g_dsFinished = false;   // ساخت تمام شده است
bool     g_dsSkipped  = false;   // ساخت به دلیل وجود فایل رد شده است
int      g_dsRows     = 0;       // تعداد ردیف نوشته شده
datetime g_dsLastProg = 0;       // زمان آخرین پیام پیشرفت
datetime g_lastSaved  = 0;       // زمان آخرین ردیف نوشته شده , برای جلوگیری از تکرار
datetime g_rangeFrom  = 0;       // شروع بازه ساخت دیتاست
datetime g_rangeTo    = 0;       // پایان بازه ساخت دیتاست

//+------------------------------------------------------------------+
//| small helpers                                                    |
//+------------------------------------------------------------------+
double PipSize()
  {
   int    dg = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   double pt = SymbolInfoDouble(_Symbol, SYMBOL_POINT);
   if(dg == 3 || dg == 5)
      return pt * 10.0;
   return pt;
  }

//--- سایه تیره یک رنگ , برای کندل نزولی , هر کانال در ضریب تیرگی ضرب می شود
color BearShade(const color base)
  {
   double f = InpBearShade;
   if(f < 0.20)
      f = 0.20;
   if(f > 1.00)
      f = 1.00;
   int r = (int)MathRound((double)((int)(base & 0xFF)) * f);
   int g = (int)MathRound((double)((int)((base >> 8) & 0xFF)) * f);
   int b = (int)MathRound((double)((int)((base >> 16) & 0xFF)) * f);
   if(r < 20) r = 20;   // کف روشنایی , تا سایه نزولی کامل سیاه نشود
   if(g < 20) g = 20;
   if(b < 20) b = 20;
   if(r > 255) r = 255;
   if(g > 255) g = 255;
   if(b > 255) b = 255;
   return (color)(r | (g << 8) | (b << 16));
  }

bool LicenseOk()
  {
   long account = (long)AccountInfoInteger(ACCOUNT_LOGIN);
   if(account != RM_LIC_ACCOUNT && account != RM_LIC_ACCOUNT2 && account != RM_LIC_ACCOUNT3 &&
      account != RM_LIC_ACCOUNT4 && account != RM_LIC_ACCOUNT5 && account != RM_LIC_ACCOUNT6 &&
      account != RM_LIC_ACCOUNT7 && account != RM_LIC_ACCOUNT8 && account != RM_LIC_ACCOUNT9 &&
      account != RM_LIC_ACCOUNT10)
     {
      Print("LICENSE: wrong account ", AccountInfoInteger(ACCOUNT_LOGIN),
            " expected ", RM_LIC_ACCOUNT, " or ", RM_LIC_ACCOUNT2);
      return false;
     }
   if(TimeCurrent() > RM_LIC_EXPIRY)
     {
      Print("LICENSE: expired on ", TimeToString(RM_LIC_EXPIRY, TIME_DATE));
      return false;
     }
   return true;
  }

//--- log sum exp over a slice of a flat array
double LseFlat(const double &v[], const int off, const int n)
  {
   double mx = v[off];
   for(int k = 1; k < n; k++)
      if(v[off + k] > mx)
         mx = v[off + k];
   if(!MathIsValidNumber(mx))
      return -1e300;
   double s = 0.0;
   for(int k = 0; k < n; k++)
      s += MathExp(v[off + k] - mx);
   if(s <= 0.0)
      return mx;
   return mx + MathLog(s);
  }

//--- log gaussian density
double LogGauss(const double x, const double mu, const double var)
  {
   double v = (var > 1e-12 ? var : 1e-12);
   double d = x - mu;
   return -0.5 * (MathLog(2.0 * M_PI * v) + d * d / v);
  }

//+------------------------------------------------------------------+
//| Baum-Welch training on one window of returns                     |
//|  obs[] holds T observations, already built by the caller         |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| working arrays of the training, built once and reused            |
//| آرایه های کاری آموزش , یک بار ساخته می شوند و بین شروع ها مشترک اند |
//+------------------------------------------------------------------+
void EnsureWorkArrays(const int T, const int N)
  {
   int tn = T * N;
   if(ArraySize(g_logB)   != tn)
      ArrayResize(g_logB,   tn);
   if(ArraySize(g_alpha)  != tn)
      ArrayResize(g_alpha,  tn);
   if(ArraySize(g_beta)   != tn)
      ArrayResize(g_beta,   tn);
   if(ArraySize(g_gamma)  != tn)
      ArrayResize(g_gamma,  tn);
   int nn = N * N;
   if(ArraySize(g_logA)   != nn)
      ArrayResize(g_logA,   nn);
   if(ArraySize(g_obsSrt) != T)
      ArrayResize(g_obsSrt, T);
  }

//+------------------------------------------------------------------+
//| initial parameters of one start                                  |
//| شروع صفر چارکی خالص است و شروع های بعد همان چارکی با نویز کوچک   |
//| نویز با دانه ثابت ساخته می شود , پس نتیجه هر پنجره تکرارپذیر است  |
//+------------------------------------------------------------------+
void InitStart(const int T, const int N, const int startIdx)
  {
   double sum  = 0.0;
   double sum2 = 0.0;
   for(int t = 0; t < T; t++)
     {
      sum  += g_obsSrt[t];
      sum2 += g_obsSrt[t] * g_obsSrt[t];
     }
   double meanAll = sum / (double)T;
   double varAll  = sum2 / (double)T - meanAll * meanAll;
   if(varAll < InpMinVarPips)
      varAll = InpMinVarPips;
   double sdAll = MathSqrt(varAll);

   MathSrand((uint)(T * 7919 + startIdx * 104729 + 17));

   for(int i = 0; i < N; i++)
     {
      g_pi[i] = 1.0 / (double)N;
      for(int j = 0; j < N; j++)
         g_A[i][j] = (i == j) ? 0.75 : (0.25 / (double)(N - 1));

      int from = (int)((long)i * T / N);
      int to   = (int)((long)(i + 1) * T / N);
      if(to > T)
         to = T;
      if(to - from < 2)
        {
         from = 0;
         to   = T;
        }
      double s = 0.0;
      for(int t = from; t < to; t++)
         s += g_obsSrt[t];
      double m = s / (double)(to - from);
      double q = 0.0;
      for(int t = from; t < to; t++)
         q += (g_obsSrt[t] - m) * (g_obsSrt[t] - m);
      double vv = q / (double)(to - from);
      if(vv < InpMinVarPips)
         vv = InpMinVarPips;

      //--- شروع های بعدی , چارکی به علاوه نویز کوچک , تا از مینیمم محلی شروع اول بیرون بیایند
      if(startIdx > 0)
        {
         double jm = ((double)MathRand() / 32767.0 - 0.5) * 2.0 * InpStartJitter * sdAll;
         double jv = 1.0 + ((double)MathRand() / 32767.0 - 0.5) * 2.0 * InpStartJitter;
         if(jv < 0.25)
            jv = 0.25;
         m  += jm;
         vv *= jv;
         if(vv < InpMinVarPips)
            vv = InpMinVarPips;
        }

      g_mu[i]  = m;
      g_var[i] = vv;
     }
  }

//+------------------------------------------------------------------+
//| one full Baum-Welch run on the current parameters                |
//| درست نمایی پایانی برگردانده می شود و شمار دورها هم بیرون می آید    |
//+------------------------------------------------------------------+
double EmRun(const double &obs[], const int T, const int N, int &iters)
  {
   double prevLL = -1e300;
   double ll     = 0.0;
   int    small  = 0;
   int    pat    = InpPatience;
   if(pat < 1)
      pat = 1;
   iters = 0;

   for(int iter = 0; iter < InpMaxIter; iter++)
     {
      iters = iter + 1;
      //--- emission log densities , ثابت های هر حالت یک بار حساب می شود نه برای هر کندل
      double lcst[RM_MAX_STATES];
      double ivar[RM_MAX_STATES];
      for(int i = 0; i < N; i++)
        {
         double v = (g_var[i] > 1e-12 ? g_var[i] : 1e-12);
         lcst[i]  = MathLog(2.0 * M_PI * v);
         ivar[i]  = 1.0 / v;
        }
      for(int i = 0; i < N; i++)
         for(int t = 0; t < T; t++)
           {
            double dd = obs[t] - g_mu[i];
            g_logB[t * N + i] = -0.5 * (lcst[i] + dd * dd * ivar[i]);
           }

      for(int i = 0; i < N; i++)
        {
         double p = (g_pi[i] > 1e-12 ? g_pi[i] : 1e-12);
         g_tmp[i] = MathLog(p);
         for(int j = 0; j < N; j++)
            g_logA[i * N + j] = MathLog(g_A[i][j] > 1e-12 ? g_A[i][j] : 1e-12);
        }

      //--- forward pass
      for(int i = 0; i < N; i++)
         g_alpha[i] = g_tmp[i] + g_logB[i];

      for(int t = 1; t < T; t++)
        {
         for(int j = 0; j < N; j++)
           {
            for(int i = 0; i < N; i++)
               g_tmp[i] = g_alpha[(t - 1) * N + i] + g_logA[i * N + j];
            g_alpha[t * N + j] = LseFlat(g_tmp, 0, N) + g_logB[t * N + j];
           }
        }

      ll = LseFlat(g_alpha, (T - 1) * N, N);

      //--- backward pass
      for(int i = 0; i < N; i++)
         g_beta[(T - 1) * N + i] = 0.0;

      for(int t = T - 2; t >= 0; t--)
        {
         for(int i = 0; i < N; i++)
           {
            for(int j = 0; j < N; j++)
               g_tmp[j] = g_logA[i * N + j] + g_logB[(t + 1) * N + j] + g_beta[(t + 1) * N + j];
            g_beta[t * N + i] = LseFlat(g_tmp, 0, N);
           }
        }

      //--- posterior of the states
      for(int t = 0; t < T; t++)
         for(int i = 0; i < N; i++)
            g_gamma[t * N + i] = g_alpha[t * N + i] + g_beta[t * N + i] - ll;

      //--- M step : initial vector, transition matrix, means and variances
      double piNew[RM_MAX_STATES];
      double aNum[RM_MAX_STATES][RM_MAX_STATES];
      double aDen[RM_MAX_STATES];
      double muNew[RM_MAX_STATES];
      double varNew[RM_MAX_STATES];

      for(int i = 0; i < N; i++)
        {
         double w0 = MathExp(g_gamma[i]);
         piNew[i]  = (w0 > 1e-12 ? w0 : 1e-12);
         aDen[i]   = 0.0;
         for(int j = 0; j < N; j++)
            aNum[i][j] = 0.0;
         muNew[i]  = 0.0;
         varNew[i] = 0.0;
        }

      for(int t = 0; t < T - 1; t++)
        {
         for(int i = 0; i < N; i++)
           {
            double wi = MathExp(g_gamma[t * N + i]);
            aDen[i] += wi;
            for(int j = 0; j < N; j++)
              {
               double w = MathExp(g_alpha[t * N + i] + g_logA[i * N + j] +
                                  g_logB[(t + 1) * N + j] + g_beta[(t + 1) * N + j] - ll);
               aNum[i][j] += w;
              }
           }
        }

      for(int i = 0; i < N; i++)
        {
         double wsum = 0.0;
         for(int t = 0; t < T; t++)
           {
            double w = MathExp(g_gamma[t * N + i]);
            wsum     += w;
            muNew[i] += w * obs[t];
           }
         if(wsum > 1e-12)
            muNew[i] /= wsum;
         //--- v08 : سهم زمانی این حالت در پنجره آموزش , از گامای همین دور باوم ولش
         g_occ[i] = (wsum > 1e-12) ? (100.0 * wsum / (double)T) : 0.0;
         for(int t = 0; t < T; t++)
           {
            double w = MathExp(g_gamma[t * N + i]);
            double d = obs[t] - muNew[i];
            varNew[i] += w * d * d;
           }
         if(wsum > 1e-12)
            varNew[i] /= wsum;
         if(varNew[i] < InpMinVarPips)
            varNew[i] = InpMinVarPips;
        }

      //--- normalise and apply, with floors so the chain stays ergodic
      double pist = 0.0;
      for(int i = 0; i < N; i++)
         pist += piNew[i];
      if(pist > 1e-12)
         for(int i = 0; i < N; i++)
            g_pi[i] = piNew[i] / pist;

      for(int i = 0; i < N; i++)
        {
         double den = aDen[i];
         double row = 0.0;
         for(int j = 0; j < N; j++)
           {
            double val = (den > 1e-12) ? aNum[i][j] / den : 1.0 / (double)N;
            if(val < InpMinStayProb)
               val = InpMinStayProb;
            g_A[i][j] = val;
            row += val;
           }
         if(row > 0.0)
            for(int j = 0; j < N; j++)
               g_A[i][j] /= row;
        }

      for(int i = 0; i < N; i++)
        {
         g_mu[i]  = muNew[i];
         g_var[i] = varNew[i];
        }

      //--- توقف زودهنگام , از نسخه شانزده
      //--- همگرایی کامل همیشه آزموده می شود , و کف بهبود نسبی جدا از دقت آموزش است
      if(iter > 0)
        {
         double gain = ll - prevLL;
         if(MathAbs(gain) < InpTol)
            break;
         double rg = (MathAbs(ll) > 1e-12) ? (gain / MathAbs(ll)) : gain;
         if(rg < InpGainFloor)
            small++;
         else
            small = 0;
         if(small >= pat)
            break;
        }
      prevLL = ll;
     }
   return ll;
  }

//+------------------------------------------------------------------+
//| Baum-Welch training on one window of returns, several starts     |
//|  obs[] holds T observations, already built by the caller         |
//|  بازده ها یک بار مرتب می شوند و همه شروع ها از همان چارکی می آیند |
//|  شروعی که بیشترین درست نمایی را بدهد نگه داشته می شود             |
//+------------------------------------------------------------------+
void TrainHMM(const double &obs[], const int T)
  {
   int N = g_n;
   if(N < 2 || T < N * 2)
      return;

   //--- مقداردهی چارکی , بازده ها یک بار مرتب می شوند و هر حالت روی یک سطح بازده می نشیند
   if(ArraySize(g_obsSrt) != T)
      ArrayResize(g_obsSrt, T);
   for(int t = 0; t < T; t++)
      g_obsSrt[t] = obs[t];
   ArraySort(g_obsSrt);

   EnsureWorkArrays(T, N);

   int starts = InpStarts;
   if(starts < 1)
      starts = 1;
   if(starts > RM_MAX_STARTS)
      starts = RM_MAX_STARTS;
   if(T < N * 4)
      starts = 1;

   g_ll_best   = -1e300;
   g_bestStart = 0;
   g_bestIter  = 0;

   for(int s = 0; s < starts; s++)
     {
      InitStart(T, N, s);
      int    iters = 0;
      double ll    = EmRun(obs, T, N, iters);
      if(ll > g_ll_best)
        {
         g_ll_best   = ll;
         g_bestStart = s;
         g_bestIter  = iters;
         for(int i = 0; i < N; i++)
           {
            g_mu_best[i]  = g_mu[i];
            g_var_best[i] = g_var[i];
            g_pi_best[i]  = g_pi[i];
            g_occ_best[i] = g_occ[i];
            for(int j = 0; j < N; j++)
               g_A_best[i][j] = g_A[i][j];
           }
        }
     }

   //--- بازگرداندن بهترین شروع , همان مدلی که فیلتر پیشرو از آن استفاده می کند
   for(int i = 0; i < N; i++)
     {
      g_mu[i]  = g_mu_best[i];
      g_var[i] = g_var_best[i];
      g_pi[i]  = g_pi_best[i];
      g_occ[i] = g_occ_best[i];
      for(int j = 0; j < N; j++)
         g_A[i][j] = g_A_best[i][j];
     }

   g_loglik     = g_ll_best;
   g_startsUsed = starts;
   g_trained    = true;
  }


//+------------------------------------------------------------------+
//| build the observation window and train on it                     |
//+------------------------------------------------------------------+
bool TrainWindow(const double &close[], const int from, const int to)
  {
   int T = to - from;
   if(T < 3)
      return false;

   double obs[];
   ArrayResize(obs, T);
   for(int k = 0; k < T; k++)
      obs[k] = (close[from + k] - close[from + k - 1]) / g_pip;

   TrainHMM(obs, T);
   return true;
  }

//+------------------------------------------------------------------+
//| one forward filter step with the current parameters              |
//+------------------------------------------------------------------+
void FilterStep(const double x)
  {
   int N = g_n;
   double pred[RM_MAX_STATES];
   double sum = 0.0;

   for(int j = 0; j < N; j++)
     {
      double acc = 0.0;
      for(int i = 0; i < N; i++)
         acc += g_post[i] * g_A[i][j];
      double lik = MathExp(LogGauss(x, g_mu[j], g_var[j]));
      pred[j] = acc * lik;
      sum    += pred[j];
     }

   if(sum > 1e-300)
     {
      for(int j = 0; j < N; j++)
         g_post[j] = pred[j] / sum;
     }
   else
     {
      double mxl = -1e300;
      for(int j = 0; j < N; j++)
        {
         g_tmp[j] = LogGauss(x, g_mu[j], g_var[j]);
         if(g_tmp[j] > mxl)
            mxl = g_tmp[j];
        }
      double s = 0.0;
      for(int j = 0; j < N; j++)
        {
         g_tmp[j] = MathExp(g_tmp[j] - mxl);
         s += g_tmp[j];
        }
      for(int j = 0; j < N; j++)
         g_post[j] = (s > 0.0) ? g_tmp[j] / s : 1.0 / (double)N;
     }
  }

//+------------------------------------------------------------------+
//| hard reset of the model and of the filter                        |
//+------------------------------------------------------------------+
void ResetModel()
  {
   g_n        = InpStates;
   g_trained  = false;
   g_trainEnd = 0;
   g_loglik   = 0.0;
   g_nextBar  = 0;
   g_lastState= 0;
   g_age      = 0;
   for(int i = 0; i < RM_MAX_STATES; i++)
     {
      g_post[i] = 0.0;
      g_occ[i]  = 0.0;
      g_pi[i]   = 1.0 / (double)g_n;
      g_mu[i]   = 0.0;
      g_var[i]  = InpMinVarPips;
      for(int j = 0; j < RM_MAX_STATES; j++)
         g_A[i][j] = (i == j) ? 0.75 : 0.25 / (double)(g_n - 1);
     }
   g_post[0] = 1.0;
   BiasSmoothReset();
  }

//+------------------------------------------------------------------+
//| candle of one bar is empty when that bar has no hidden state      |
//+------------------------------------------------------------------+
void BarEmpty(const int i)
  {
   BufCandleO[i]   = EMPTY_VALUE;
   BufCandleH[i]   = EMPTY_VALUE;
   BufCandleL[i]   = EMPTY_VALUE;
   BufCandleC[i]   = EMPTY_VALUE;
   BufCandleClr[i] = 0.0;
  }

//+------------------------------------------------------------------+
//| یک کندل بی حالت , کندل و همه بافرهای محاسباتی خالی می شوند        |
//| خالی بودن با EMPTY_VALUE نوشته می شود , پس خواننده صفر را با       |
//| نبود عدد اشتباه نمی گیرد                                          |
//+------------------------------------------------------------------+
void BarNoState(const int i)
  {
   BarEmpty(i);
   BufState[i]   = EMPTY_VALUE;
   BufConf[i]    = EMPTY_VALUE;
   BufSwitch[i]  = EMPTY_VALUE;
   BufDur[i]     = EMPTY_VALUE;
   BufAge[i]     = EMPTY_VALUE;
   BufBias[i]    = EMPTY_VALUE;
   BufBiasRaw[i] = EMPTY_VALUE;
   BufDirZ[i]    = EMPTY_VALUE;
   BufConfMin[i] = EMPTY_VALUE;
   BufSwCap[i]   = EMPTY_VALUE;
   BufDirZMin[i] = EMPTY_VALUE;
   BufDirS[i]    = EMPTY_VALUE;
  }

//+------------------------------------------------------------------+
//| candle of one bar carries the colour index of its state          |
//| the price comes from the chart, only the colour is from the model |
//+------------------------------------------------------------------+
void BarColour(const int i, const int fam,
               const double o, const double h, const double l, const double c)
  {
   BufCandleO[i] = o;
   BufCandleH[i] = h;
   BufCandleL[i] = l;
   BufCandleC[i] = c;
   int idx = fam;
   if(InpColorMode == RM_COLOR_BY_STATE)
     {
      //--- حالت پنهان , دو خانه رنگ برای هر حالت , فرد کندل صعودی و زوج کندل نزولی
      if(idx < 0)
         idx = 0;
      if(idx > RM_MAX_STATES - 1)
         idx = RM_MAX_STATES - 1;
      //--- سایه روشن و تیره فقط وقتی روشن باشد , وگرنه هر حالت یک رنگ یکتا دارد
      if(InpStateShade)
         idx = idx * 2 + (c >= o ? 1 : 0);
     }
   else
     {
      //--- جمع بندی جهت , چهار خانه رنگ , هر حکم یک رنگ یکتا و بدون سایه روشن
      if(idx < 0)
         idx = 0;
      if(idx > 3)
         idx = 3;
     }
   BufCandleClr[i] = (double)idx;
  }

//+------------------------------------------------------------------+
//| dashboard v04 : one English label and one Persian label per line |
//| every value below is read from the hidden Markov model itself     |
//+------------------------------------------------------------------+
#define RM_HMM_PFX   "RMHMM11_"
#define RM_MAX_LINES 90

//--- how many bars of state path are written into the text panel
#define RM_HIST_BARS 90

//--- object names carry the chart id and the subwindow of this very copy,
//--- so two copies of this indicator, or any other program, never collide
string  g_objPfx = "";

string  g_dash[RM_MAX_LINES];
string  g_dashFa[RM_MAX_LINES];
color   g_dashColor[RM_MAX_LINES];   // رنگ اختیاری هر سطر , منفی یعنی رنگ پیش فرض ورودی
int     g_dashFs[RM_MAX_LINES];      // اندازه قلم اختیاری هر سطر , صفر یعنی اندازه پیش فرض
int     g_dashCount = 0;

//--- last model snapshot, so the timer and a chart resize can redraw
int     g_dState = 0;
double  g_dConf  = 0.0;
double  g_dSw    = 0.0;
double  g_dDur   = 0.0;
int     g_dAge   = 0;

string TfName()
  {
   string s = EnumToString((ENUM_TIMEFRAMES)_Period);
   if(StringFind(s, "PERIOD_") == 0)
      s = StringSubstr(s, 7);
   return s;
  }

//--- the price unit used by the emission, pip for 3 and 5 digits, else point
string UnitName()
  {
   int dg = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   return ((dg == 3 || dg == 5) ? "pip" : "point");
  }

//--- unique object prefix of this instance, built once
string ObjPfx()
  {
   if(g_objPfx == "")
     {
      int w = ChartWindowFind();
      if(w < 0)
         w = 0;
      g_objPfx = RM_HMM_PFX + IntegerToString(ChartID()) + "_" + IntegerToString(w) + "_";
     }
   return g_objPfx;
  }

//--- true only for a label that belongs to this indicator
bool OwnLabel(const string nm)
  {
   if(ObjectFind(0, nm) < 0)
      return false;
   return (ObjectGetInteger(0, nm, OBJPROP_TYPE) == OBJ_LABEL);
  }

//--- one dashboard line, English text and its Persian explanation
void DashAdd(const string s, const string fa = "")
  {
   if(g_dashCount < RM_MAX_LINES)
     {
      g_dash[g_dashCount]   = s;
      g_dashFa[g_dashCount] = fa;
      g_dashCount++;
     }
  }

void DashClear()
  {
   g_dashCount = 0;
   for(int i = 0; i < RM_MAX_LINES; i++)
     {
      g_dashColor[i] = clrNONE;
      g_dashFs[i]    = 0;
     }
  }

//--- یک سطر داشبورد با رنگ دلخواه , برای خط حالت فعلی
void DashAddClr(const string s, const string fa, const color cl)
  {
   int idx = g_dashCount;
   DashAdd(s, fa);
   if(idx < RM_MAX_LINES && idx < g_dashCount)
      g_dashColor[idx] = cl;
  }

//--- بزرگتر کردن قلم آخرین سطر , برای خط خلاصه
void DashStyle(const int fs)
  {
   int idx = g_dashCount - 1;
   if(idx < 0 || idx >= RM_MAX_LINES)
      return;
   g_dashFs[idx] = fs;
  }

string DashName(const int i)
  {
   return ObjPfx() + "D" + IntegerToString(i);
  }

//--- the Persian explanation of line i lives in its own label
string DashFaName(const int i)
  {
   return ObjPfx() + "F" + IntegerToString(i);
  }

string DashF1(const double v)
  {
   return DoubleToString(v, 1);
  }

string DashF2(const double v)
  {
   return DoubleToString(v, 2);
  }

//--- the panel is anchored on the left side of the chart by default
bool LeftCorner()
  {
   return (InpLabelCorner == CORNER_LEFT_UPPER || InpLabelCorner == CORNER_LEFT_LOWER);
  }

//--- rough text width in pixels, Latin 0.55 and Persian 0.68 per point
//--- این تخمین فقط پشتیبان است , اندازه اصلی با فونت واقعی گرفته می شود
int TextWidthPx(const string s, const int fs, const double perChar)
  {
   int w = (int)MathRound(StringLen(s) * fs * perChar);
   if(w < 1)
      w = 1;
   return w;
  }

//--- اندازه واقعی عرض متن با همان فونت و اندازه قلم , از یک برچسب پنهان و کمکی
//--- اگر سیستم جواب نداد , تخمین قبلی با حاشیه اطمینان به کار می رود
int MeasurePx(const string s, const int fs)
  {
   if(s == "")
      return 0;
   string nm = ObjPfx() + "MEAS";
   if(ObjectFind(0, nm) < 0)
     {
      if(!ObjectCreate(0, nm, OBJ_LABEL, 0, 0, 0))
         return TextWidthPx(s, fs, 0.68);
      ObjectSetInteger(0, nm, OBJPROP_CORNER,     CORNER_LEFT_UPPER);
      ObjectSetInteger(0, nm, OBJPROP_XDISTANCE,  0);
      ObjectSetInteger(0, nm, OBJPROP_YDISTANCE,  0);
      ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
      ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
     }
   ObjectSetString (0, nm, OBJPROP_TEXT,     s);
   ObjectSetString (0, nm, OBJPROP_FONT,     InpLabelFont);
   ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, fs);
   uint w = 0;
   uint h = 0;
   int  px = 0;
   if(TextGetSize(nm, w, h) && w > 0)
      px = (int)w;
   else
      px = TextWidthPx(s, fs, 0.68);
   ObjectSetString(0, nm, OBJPROP_TEXT, "");
   if(px < 1)
      px = 1;
   return px;
  }

//--- کوتاه کردن متن تا در عرض داده شده جا شود , بریدن روی فاصله و سه نقطه در پایان
string FitText(const string s, const int fs, const int maxW)
  {
   if(maxW <= 8 || MeasurePx(s, fs) <= maxW)
      return s;
   int lo = 0;
   int hi = StringLen(s);
   while(lo < hi)
     {
      int mid = (lo + hi + 1) / 2;
      if(MeasurePx(StringSubstr(s, 0, mid) + "...", fs) <= maxW)
         lo = mid;
      else
         hi = mid - 1;
     }
   if(lo < 1)
      return "";
   string t  = StringSubstr(s, 0, lo);
   int    sp = StringLen(t) - 1;
   while(sp > 0 && StringGetCharacter(t, sp) != 32)
      sp--;
   if(sp > 0 && sp >= (int)(StringLen(t) * 0.6))
      t = StringSubstr(t, 0, sp);
   return t + "...";
  }

//--- put the left edge of a label at xLeft, measured from the chart left
void PlaceLabelLeft(const string nm, const int xLeft, const int yPix)
  {
   long cw = ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   if(cw <= 0)
      cw = 1280;
   ObjectSetInteger(0, nm, OBJPROP_CORNER,    InpLabelCorner);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR,    ANCHOR_LEFT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, LeftCorner() ? xLeft : (int)(cw - (long)xLeft));
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, yPix);
  }

//--- put the right edge of a label at xRight, measured from the chart left
void PlaceLabelRight(const string nm, const int xRight, const int yPix)
  {
   long cw = ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   if(cw <= 0)
      cw = 1280;
   ObjectSetInteger(0, nm, OBJPROP_CORNER,    InpLabelCorner);
   ObjectSetInteger(0, nm, OBJPROP_ANCHOR,    ANCHOR_RIGHT_UPPER);
   ObjectSetInteger(0, nm, OBJPROP_XDISTANCE, LeftCorner() ? xRight : (int)(cw - (long)xRight));
   ObjectSetInteger(0, nm, OBJPROP_YDISTANCE, yPix);
  }

//--- remove only the labels that carry the prefix of this instance
void DeleteDashboard()
  {
   for(int i = 0; i < RM_MAX_LINES; i++)
     {
      string nm   = DashName(i);
      string nmFa = DashFaName(i);
      if(OwnLabel(nm))
         ObjectDelete(0, nm);
      if(OwnLabel(nmFa))
         ObjectDelete(0, nmFa);
     }
   string nmMeas = ObjPfx() + "MEAS";
   if(OwnLabel(nmMeas))
      ObjectDelete(0, nmMeas);
   ChartRedraw(0);
  }

//--- draw the collected lines, English column left, Persian column right
string g_shortName = "";

//--- آیا این نمونه روی چارت واقعی نشسته است یا با iCustom از برنامه دیگری ساخته شده
//--- نمونه iCustom در فهرست اندیکاتورهای چارت ثبت نمی شود , پس نام کوتاهش پیدا نمی شود
bool OnRealChart()
  {
   if(g_shortName == "")
      return (true);
   return (ChartWindowFind(0, g_shortName) >= 0);
  }

void DashRender()
  {
   //--- نمونه ساخته شده با iCustom در فهرست اندیکاتورهای چارت نیست , پس هیچ شیئی روی چارت صدا زننده نمی گذارد
   if(!OnRealChart())
      return;
   int step = InpLineSpacing;
   if(step < InpLabelFontSize + 2)
      step = InpLabelFontSize + 2;

   //--- no hard limit on the Persian inputs, the values are only clamped

   bool showFa = InpShowPersian;
   int  faFs   = InpPersianFontSize;
   if(faFs < 1)
      faFs = 1;
   if(faFs > 200)
      faFs = 200;
   int  gap    = (InpPersianGap > 0 ? InpPersianGap : 0);

   //--- عرض ستون انگلیسی با اندازه واقعی متن
   long cw    = ChartGetInteger(0, CHART_WIDTH_IN_PIXELS);
   int  avail = (cw > 0) ? (int)cw - 8 : 0;

   int engW = 1;
   for(int i = 0; i < g_dashCount; i++)
     {
      int w = MeasurePx(g_dash[i], InpLabelFontSize);
      if(w > engW)
         engW = w;
     }

   //--- ستون فارسی , هر سطر اندازه واقعی خودش را دارد و در صورت نیاز کوتاه می شود
   string faFit[RM_MAX_LINES];
   int    faW = 1;
   for(int i = 0; i < g_dashCount; i++)
     {
      faFit[i] = "";
      if(!showFa || g_dashFa[i] == "")
         continue;
      faFit[i] = g_dashFa[i];
      int fw = MeasurePx(faFit[i], faFs);
      if(fw > faW)
         faW = fw;
     }

   //--- اگر دو ستون با هم در عرض چارت جا نشوند , اول فاصله کم می شود و بعد خود متن کوتاه می شود
   if(avail > 0 && showFa && faW > 1 && engW + gap + faW > avail)
     {
      int minGap = 24;
      if(gap > minGap)
        {
         int fitGap = avail - engW - faW;
         gap = (fitGap > minGap) ? fitGap : minGap;
        }
      int maxFa = avail - engW - gap;
      if(maxFa < 40)
         maxFa = 40;
      faW = 1;
      for(int i = 0; i < g_dashCount; i++)
        {
         if(faFit[i] == "")
            continue;
         faFit[i] = FitText(faFit[i], faFs, maxFa);
         int fw = MeasurePx(faFit[i], faFs);
         if(fw > faW)
            faW = fw;
        }
     }

   int blockW = engW;
   if(showFa && faW > 1)
      blockW = engW + gap + faW;

   int x = InpLabelX;
   if(x < 0)
     {
      x = (cw > 0) ? (int)((cw - blockW) / 2) : 40;
      if(x < 4)
         x = 4;
     }

   int xFaRight = x + engW + gap + faW;

   for(int i = 0; i < RM_MAX_LINES; i++)
     {
      string nm   = DashName(i);
      string nmFa = DashFaName(i);

      if(i >= g_dashCount)
        {
         if(OwnLabel(nm))
            ObjectDelete(0, nm);
         if(OwnLabel(nmFa))
            ObjectDelete(0, nmFa);
         continue;
        }

      int y = InpLabelY + i * step;

      //--- English line, same font, size and colour as before
      if(ObjectFind(0, nm) < 0)
        {
         ObjectCreate(0, nm, OBJ_LABEL, 0, 0, 0);
         ObjectSetInteger(0, nm, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, nm, OBJPROP_HIDDEN,     true);
         ObjectSetInteger(0, nm, OBJPROP_BACK,       false);
        }
      PlaceLabelLeft(nm, x, y);
      ObjectSetString (0, nm, OBJPROP_TEXT,     g_dash[i]);
      ObjectSetString (0, nm, OBJPROP_FONT,     InpLabelFont);
      ObjectSetInteger(0, nm, OBJPROP_FONTSIZE, (g_dashFs[i] > 0 ? g_dashFs[i] : InpLabelFontSize));
      ObjectSetInteger(0, nm, OBJPROP_COLOR,    (g_dashColor[i] != clrNONE ? g_dashColor[i] : InpLabelColor));
      ObjectSetInteger(0, nm, OBJPROP_ZORDER,   0);

      //--- Persian explanation, its own label, its own font size
      if(!(showFa && faFit[i] != ""))
        {
         if(OwnLabel(nmFa))
            ObjectDelete(0, nmFa);
         continue;
        }

      if(ObjectFind(0, nmFa) < 0)
        {
         ObjectCreate(0, nmFa, OBJ_LABEL, 0, 0, 0);
         ObjectSetInteger(0, nmFa, OBJPROP_SELECTABLE, false);
         ObjectSetInteger(0, nmFa, OBJPROP_HIDDEN,     true);
         ObjectSetInteger(0, nmFa, OBJPROP_BACK,       false);
        }
      PlaceLabelRight(nmFa, xFaRight, y);
      ObjectSetString (0, nmFa, OBJPROP_TEXT,     faFit[i]);
      ObjectSetString (0, nmFa, OBJPROP_FONT,     InpLabelFont);
      ObjectSetInteger(0, nmFa, OBJPROP_FONTSIZE, faFs);
      ObjectSetInteger(0, nmFa, OBJPROP_COLOR,    InpLabelColor);
      ObjectSetInteger(0, nmFa, OBJPROP_ZORDER,   0);
     }
   ChartRedraw(0);
  }

//+------------------------------------------------------------------+
//| جمع بندی جهت , فقط از خود مدل , هیچ داده بیرونی در آن نیست        |
//| ورودی ها , برچسب ساختار , برچسب جهت , اطمینان و احتمال تغییر      |
//| خروجی , صفر نزولی , یک صعودی , دو خنثی , سه نامعلوم               |
//+------------------------------------------------------------------+
//--- وزن ساختار یک حالت در امتیاز جهت , روند کامل و رِنج نصف و گذرا یک چهارم
double BiasStructWeight(const int idx)
  {
   string st = StateStructEn(idx);
   if(st == "TREND")
      return InpBiasTrendWeight;
   if(st == "RANGE")
      return InpBiasRangeWeight;
   return InpBiasBurstWeight;
  }

//--- امتیاز جهت , میانگین وزنی نسبت جهت همه حالت ها با وزن پسین همان کندل
//--- نتیجه بی بعد است و به تایم فریم و به تعداد حالت ها بستگی ندارد
double BiasScore()
  {
   if(g_n <= 0)
      return 0.0;
   double num = 0.0;
   double den = 0.0;
   for(int i = 0; i < g_n; i++)
     {
      double w = BiasStructWeight(i);
      if(w <= 0.0)
         continue;
      num += g_post[i] * w * StateDirZ(i);
      den += g_post[i] * w;
     }
   return (den > 1e-12) ? (num / den) : 0.0;
  }

//--- کمینه اطمینان , در حالت هماهنگ نسبت به حالت یکنواخت سنجیده می شود , برای پنج حالت سی درصد
double BiasConfMin()
  {
   if(InpAutoScale != RM_SCALE_TIMEFRAME || g_n <= 0)
      return InpBiasMinConf;
   return (100.0 / (double)g_n) * InpBiasConfFactor;
  }

//--- احتمال تغییر یک حالت به درصد , همان یک منهای قطر ماتریس گذار
double StateSwitchPct(const int idx)
  {
   if(idx < 0 || idx >= g_n)
      return 0.0;
   double st = g_A[idx][idx];
   if(st > 0.9999)
      st = 0.9999;
   return (1.0 - st) * 100.0;
  }

//--- میانه احتمال تغییر همه حالت ها , سنجه ای از پایداری همین برازش , از نسخه شانزده
double SwitchMedian()
  {
   if(g_n <= 0)
      return 0.0;
   double v[RM_MAX_STATES];
   int    n = 0;
   for(int i = 0; i < g_n; i++)
     {
      v[n] = StateSwitchPct(i);
      n++;
     }
   //--- مرتب کردن درجی , تعداد حالت ها کوچک است
   for(int i = 1; i < n; i++)
     {
      double key = v[i];
      int    j   = i - 1;
      while(j >= 0 && v[j] > key)
        {
         v[j + 1] = v[j];
         j--;
        }
      v[j + 1] = key;
     }
   if((n % 2) == 0)
      return 0.5 * (v[n / 2 - 1] + v[n / 2]);
   return v[n / 2];
  }

//--- بیشینه احتمال تغییر
//--- حالت مدل , سقف از میانه تغییر خود حالت ها می آید , پس تایم بالا هم رنگ واقعی می گیرد
//--- حالت ثابت , همان فرمول قبلی , در حالت هماهنگ نسبت به تعداد حالت ها و در حالت دستی عدد گروه اف
double BiasSwitchMax()
  {
   if(InpSwitchGate == RM_SWITCH_MODEL && g_n > 0)
     {
      double cap = SwitchMedian() * InpSwitchGateFactor;
      if(cap < InpSwitchGateMin)
         cap = InpSwitchGateMin;
      if(cap > InpSwitchGateMax)
         cap = InpSwitchGateMax;
      return cap;
     }
   if(InpAutoScale != RM_SCALE_TIMEFRAME || g_n <= 0)
      return InpBiasMaxSwitch;
   return 100.0 * (1.0 - 1.0 / (double)g_n) * InpBiasSwitchFactor;
  }

//--- مرز بی جهت اعمال شده
//--- حالت ثابت همان عدد گروه جی است و حالت مدل صدک قدر مطلق انحراف جهت خود حالت ها
//--- صدک از همین برازش می آید , پس مرز با گستره واقعی جهت حالت ها هماهنگ می شود و به تایم فریم بسته نیست
double DirZMinEff()
  {
   if(InpDirZMode != RM_DIRZ_MODEL || g_n <= 1)
      return InpDirZMin;
   double v[RM_MAX_STATES];
   int    n = 0;
   for(int i = 0; i < g_n; i++)
     {
      v[n] = MathAbs(StateDirZ(i));
      n++;
     }
   //--- مرتب کردن درجی , تعداد حالت ها کوچک است
   for(int i = 1; i < n; i++)
     {
      double key = v[i];
      int    j   = i - 1;
      while(j >= 0 && v[j] > key)
        {
         v[j + 1] = v[j];
         j--;
        }
      v[j + 1] = key;
     }
   double pct = InpDirZPct;
   if(pct < 0.0)
      pct = 0.0;
   if(pct > 100.0)
      pct = 100.0;
   double pos = (pct / 100.0) * (double)(n - 1);
   int    lo  = (int)MathFloor(pos);
   int    hi  = lo + 1;
   if(hi > n - 1)
      hi = n - 1;
   double w   = pos - (double)lo;
   double lim = v[lo] * (1.0 - w) + v[hi] * w;
   if(lim < InpDirZFloor)
      lim = InpDirZFloor;
   if(lim > InpDirZCeil)
      lim = InpDirZCeil;
   return lim;
  }

//--- جهت علامت دار , قدر مطلق انحراف جهت با علامت بازده خود حالت , از نسخه هجده
//--- اگر تنها قدر مطلق انحراف شرط باشد , حالت برنده تقریبا همیشه انحراف مثبت دارد ,
//--- چون نسبت جهت آن از میانگین حالت ها بالاتر است , و همین باعث شد حکم صعودی غالب شود
double StateDirS(const int idx)
  {
   if(idx < 0 || idx >= g_n)
      return 0.0;
   double s = (StateSnr(idx) >= 0.0) ? 1.0 : -1.0;
   return s * MathAbs(StateDirZ(idx));
  }

int BiasCode(const int idx, const double conf, const double sw)
  {
   if(idx < 0 || idx >= g_n)
      return RM_BIAS_UNCLEAR;
   //--- اعتبار , اگر مدل خودش مطمئن نباشد یا احتمال تغییر بالا باشد , جمع بندی نامعلوم است
   if(conf < BiasConfMin() || sw > BiasSwitchMax())
      return RM_BIAS_UNCLEAR;
   //--- حالت هماهنگ , جهت از نسبت جهت خود همین حالت در میان خود حالت ها می آید
   //--- هر رژیم رنگ خودش را می گیرد و رنگ به یک برچسب ثابت و به یک عدد مطلق وابسته نیست
   if(InpAutoScale == RM_SCALE_TIMEFRAME)
     {
      double z   = StateDirZ(idx);
      double lim = DirZMinEff();
      if(InpDirSignGuard)
        {
         //--- جهت تازه , علامت بازده خود حالت شرط است و انحراف فقط شدت را می سنجد
         //--- نتیجه , حکم صعودی و نزولی متقارن می شود و دیگر یک طرفه نیست
         double v = StateDirS(idx);
         if(v >= lim)
            return RM_BIAS_UP;
         if(v <= -lim)
            return RM_BIAS_DOWN;
         return RM_BIAS_FLAT;
        }
      if(z >= lim)
         return RM_BIAS_UP;
      if(z <= -lim)
         return RM_BIAS_DOWN;
      return RM_BIAS_FLAT;
     }
   //--- حالت ثابت , همان قاعده نسخه یازده , جهت فقط از حالت روند
   string st = StateStructEn(idx);
   string dr = StateDirEn(idx);
   if(st == "TREND" && dr == "UP")
      return RM_BIAS_UP;
   if(st == "TREND" && dr == "DOWN")
      return RM_BIAS_DOWN;
   return RM_BIAS_FLAT;
  }

//--- پنجره هموارسازی جمع بندی , محدود به یک تا پنج کندل , یک یعنی خاموش
int BiasSmoothWindow()
  {
   int win = InpBiasSmoothBars;
   //--- حالت خودکار , پنجره از تایم فریم می آید , تایم بالا تاخیر کم و تایم پایین هموارسازی بیشتر
   if(InpBiasSmoothAuto)
      win = (PeriodSeconds(_Period) >= PeriodSeconds(PERIOD_H1)) ? InpBiasSmoothHigh : InpBiasSmoothLow;
   if(win < 1)
      win = 1;
   if(win > RM_SMOOTH_MAX)
      win = RM_SMOOTH_MAX;
   return win;
  }

//--- صفر کردن پنجره هموارسازی , در هر پاس محاسبه و در ریست مدل
void BiasSmoothReset()
  {
   g_biasRingN   = 0;
   g_biasRingPos = 0;
   g_biasNowRaw  = RM_BIAS_UNCLEAR;
   g_biasNow     = RM_BIAS_UNCLEAR;
   g_scoreNowAvg = 0.0;
   for(int k = 0; k < RM_SMOOTH_MAX; k++)
     {
      g_biasRing[k]  = RM_BIAS_UNCLEAR;
      g_scoreRing[k] = 0.0;
     }
  }

//--- هموارسازی کوتاه جمع بندی , رأی اکثریت کدهای خام همین پنجره
//--- میانگین امتیاز جهت همان پنجره هم به عنوان قدرت نگه داشته می شود
//--- اگر رأی ها مساوی بود , کد همین کندل برنده است , پس رنگ بی دلیل نمی پرد
int BiasSmoothPush(const int raw, const double score)
  {
   int win = BiasSmoothWindow();
   if(g_biasRingPos >= win || g_biasRingN > win)
     {
      g_biasRingPos = 0;
      g_biasRingN   = 0;
     }

   int code = raw;
   if(code < RM_BIAS_DOWN || code > RM_BIAS_UNCLEAR)
      code = RM_BIAS_UNCLEAR;

   g_biasRing[g_biasRingPos]  = code;
   g_scoreRing[g_biasRingPos] = score;
   g_biasRingPos = (g_biasRingPos + 1) % win;
   if(g_biasRingN < win)
      g_biasRingN++;

   g_biasNowRaw = code;

   double s = 0.0;
   for(int k = 0; k < g_biasRingN; k++)
      s += g_scoreRing[k];
   g_scoreNowAvg = (g_biasRingN > 0) ? (s / (double)g_biasRingN) : 0.0;

   if(g_biasRingN <= 1)
     {
      g_biasNow = code;
      return code;
     }

   int cnt[4];
   for(int k = 0; k < 4; k++)
      cnt[k] = 0;
   for(int k = 0; k < g_biasRingN; k++)
     {
      int c = g_biasRing[k];
      if(c < RM_BIAS_DOWN || c > RM_BIAS_UNCLEAR)
         c = RM_BIAS_UNCLEAR;
      cnt[c]++;
     }
   int best  = code;
   int bestC = -1;
   for(int k = 0; k < 4; k++)
      if(cnt[k] > bestC)
        {
         bestC = cnt[k];
         best  = k;
        }
   if(cnt[code] >= bestC)
      best = code;
   g_biasNow = best;
   return best;
  }

string BiasTextEn(const int code)
  {
   if(code == RM_BIAS_UP)
      return "UP";
   if(code == RM_BIAS_DOWN)
      return "DOWN";
   if(code == RM_BIAS_FLAT)
      return "NEUTRAL";
   return "UNCLEAR";
  }

string BiasTextFa(const int code)
  {
   if(code == RM_BIAS_UP)
      return "صعودی";
   if(code == RM_BIAS_DOWN)
      return "نزولی";
   if(code == RM_BIAS_FLAT)
      return "خنثی";
   return "نامعلوم";
  }

color BiasColor(const int code)
  {
   if(code == RM_BIAS_UP)
      return InpColorBiasUp;
   if(code == RM_BIAS_DOWN)
      return InpColorBiasDown;
   if(code == RM_BIAS_FLAT)
      return InpColorBiasFlat;
   return InpColorBiasUnclear;
  }

//+------------------------------------------------------------------+
//| برچسب هر حالت , فقط از خود مدل , سه محور مستقل                   |
//| محور ساختار از قطر ماتریس گذار , محور جهت از میانگین بازده        |
//| تقسیم بر پراکندگی خود حالت , محور نوسان از پراکندگی حالت          |
//| نسبت به میانگین پراکندگی همه حالت ها . هیچ داده بیرونی دخیل نیست  |
//+------------------------------------------------------------------+
//--- آستانه های سه محور , از نسخه نه به بعد ورودی کاربر هستند , گروه اف , پیش فرض ها همان عددهای قبلی
//--- محور جهت , مرز بی جهت در نسبت میانگین بازده به انحراف معیار خود حالت
//--- محور نوسان , مرز پایین و بالای پراکندگی حالت نسبت به میانگین پراکندگی همه حالت ها
//--- محور ساختار , عمر لازم برای روند و عمر کمتر از آن برای حالت گذرا
//--- اگر آستانه ها جابجا وارد شوند , OnInit با پیام خطا جلوی اجرا را می گیرد

//--- میانگین انحراف معیار همه حالت ها
double AvgStateSd()
  {
   if(g_n <= 0)
      return 0.0;
   double sum = 0.0;
   for(int i = 0; i < g_n; i++)
      sum += MathSqrt(g_var[i]);
   return sum / (double)g_n;
  }

//--- عمر مورد انتظار یک حالت به کندل , فقط از قطر ماتریس گذار , یک تقسیم بر یک منهای A براکت آی آی
double StateLife(const int idx)
  {
   if(idx < 0 || idx >= g_n)
      return 0.0;
   double stay = g_A[idx][idx];
   return (stay < 0.9999) ? 1.0 / (1.0 - stay) : 9999.0;
  }

//--- نسبت سیگنال به نویز یک حالت , میانگین بازده تقسیم بر انحراف معیار خود همان حالت , عدد بی بعد
double StateSnr(const int idx)
  {
   if(idx < 0 || idx >= g_n)
      return 0.0;
   double sd = MathSqrt(g_var[idx]);
   if(sd < 1e-12)
      return 0.0;
   return g_mu[idx] / sd;
  }

//--- سهم زمانی یک حالت در پنجره آموزش , از گامای آخرین دور باوم ولش , درصد
double StateOcc(const int idx)
  {
   if(idx < 0 || idx >= g_n)
      return 0.0;
   return g_occ[idx];
  }

//--- پنجره آموزش موثر , در حالت هماهنگ از بازه تقویمی ساخته می شود
//--- سقف همان ورودی پنجره آموزش است , پس هرگز از عدد فعلی کاربر بیشتر نمی شود
int TrainBarsEff()
  {
   if(InpAutoScale != RM_SCALE_TIMEFRAME)
      return InpTrainBars;
   int sec = PeriodSeconds(_Period);
   if(sec <= 0)
      return InpTrainBars;
   long bars = ((long)InpTrainDays * 86400) / (long)sec;
   int  lo   = InpTrainBarsMin;
   if(lo < 50)
      lo = 50;
   int  hi   = InpTrainBars;
   if(hi < lo)
      hi = lo;
   if(bars < (long)lo)
      bars = lo;
   if(bars > (long)hi)
      bars = hi;
   return (int)bars;
  }

//--- میانگین نسبت سیگنال به نویز همه حالت ها , مقیاس نسبی محور جهت
double SnrMean()
  {
   if(g_n <= 0)
      return 0.0;
   double sum = 0.0;
   for(int i = 0; i < g_n; i++)
      sum += StateSnr(i);
   return sum / (double)g_n;
  }

//--- پراکندگی نسبت سیگنال به نویز بین حالت ها , فقط برای نرمال سازی
double SnrSd()
  {
   if(g_n <= 1)
      return 0.0;
   double m   = SnrMean();
   double sum = 0.0;
   for(int i = 0; i < g_n; i++)
     {
      double d = StateSnr(i) - m;
      sum += d * d;
     }
   return MathSqrt(sum / (double)(g_n - 1));
  }

//--- فاصله نسبی نسبت سیگنال به نویز یک حالت از میانگین همان حالت ها , بی بعد و بی تایم فریم
double StateDirZ(const int idx)
  {
   double sd = SnrSd();
   //--- کف پراکندگی , اگر همه حالت ها نسبت جهت نزدیک به هم داشته باشند , تقسیم بر صفر رخ نمی دهد
   //--- و انحراف مصنوعی هم ساخته نمی شود , پس برچسب ها روی نویز عددی نمی رقصند
   if(sd < InpZSpreadFloor)
      sd = InpZSpreadFloor;
   return (StateSnr(idx) - SnrMean()) / sd;
  }

//--- پراکندگی پراکندگی حالت ها , فقط برای نرمال سازی محور نوسان
double SdSpread()
  {
   if(g_n <= 1)
      return 0.0;
   double m   = AvgStateSd();
   double sum = 0.0;
   for(int i = 0; i < g_n; i++)
     {
      double d = MathSqrt(g_var[i]) - m;
      sum += d * d;
     }
   return MathSqrt(sum / (double)(g_n - 1));
  }

//--- فاصله نسبی پراکندگی یک حالت از میانگین پراکندگی حالت ها , بی بعد و بی تایم فریم
double StateVolZ(const int idx)
  {
   double sd = SdSpread();
   if(sd < InpZSpreadFloor)
      sd = InpZSpreadFloor;
   return (MathSqrt(g_var[idx]) - AvgStateSd()) / sd;
  }

//--- محور یک , ساختار , از عمر حالت که خودش از قطر ماتریس گذار می آید
string StateStructEn(const int idx)
  {
   double life = StateLife(idx);
   if(life >= InpLabelTrendLife)
      return "TREND";
   if(life < InpLabelBurstLife)
      return "BURST";
   return "RANGE";
  }

string StateStructFa(const int idx)
  {
   double life = StateLife(idx);
   if(life >= InpLabelTrendLife)
      return "روند";
   if(life < InpLabelBurstLife)
      return "گذرا";
   return "رِنج";
  }

//--- محور دو , جهت , از نسبت میانگین بازده به انحراف معیار خود همان حالت
string StateDirEn(const int idx)
  {
   double snr = StateSnr(idx);
   //--- در حالت هماهنگ , مرز از پراکندگی خود نسبتها می آید , نه از یک عدد ثابت برای همه تایم فریم ها
   if(InpAutoScale == RM_SCALE_TIMEFRAME)
     {
      double z = StateDirZ(idx);
      if(z >= InpDirZMin)
         return "UP";
      if(z <= -InpDirZMin)
         return "DOWN";
      return "FLAT";
     }
   if(snr >= InpLabelFlatSnr)
      return "UP";
   if(snr <= -InpLabelFlatSnr)
      return "DOWN";
   return "FLAT";
  }

string StateDirFa(const int idx)
  {
   double snr = StateSnr(idx);
   if(InpAutoScale == RM_SCALE_TIMEFRAME)
     {
      double z = StateDirZ(idx);
      if(z >= InpDirZMin)
         return "صعودی";
      if(z <= -InpDirZMin)
         return "نزولی";
      return "بی جهت";
     }
   if(snr >= InpLabelFlatSnr)
      return "صعودی";
   if(snr <= -InpLabelFlatSnr)
      return "نزولی";
   return "بی جهت";
  }

//--- محور سه , نوسان , از انحراف معیار حالت نسبت به میانگین انحراف معیار همه حالت ها
string StateVolEn(const int idx)
  {
   double sd  = MathSqrt(g_var[idx]);
   double avg = AvgStateSd();
   //--- در حالت هماهنگ , پراکندگی هر حالت نسبت به پراکندگی خود حالت ها سنجیده می شود
   if(InpAutoScale == RM_SCALE_TIMEFRAME)
     {
      double z = StateVolZ(idx);
      if(z <= -InpVolZMin)
         return "QUIET";
      if(z >= InpVolZMin)
         return "WILD";
      return "MID";
     }
   if(avg > 1e-12)
     {
      if(sd < InpLabelVolLo * avg)
         return "QUIET";
      if(sd > InpLabelVolHi * avg)
         return "WILD";
     }
   return "MID";
  }

string StateVolFa(const int idx)
  {
   double sd  = MathSqrt(g_var[idx]);
   double avg = AvgStateSd();
   if(InpAutoScale == RM_SCALE_TIMEFRAME)
     {
      double z = StateVolZ(idx);
      if(z <= -InpVolZMin)
         return "آرام";
      if(z >= InpVolZMin)
         return "پرنوسان";
      return "متوسط";
     }
   if(avg > 1e-12)
     {
      if(sd < InpLabelVolLo * avg)
         return "آرام";
      if(sd > InpLabelVolHi * avg)
         return "پرنوسان";
     }
   return "متوسط";
  }

//--- برچسب کامل سه کلمه ای , ساختار و جهت و نوسان , هر سه از خود مدل , مثال TREND UP WILD
string StateLabelEn(const int idx)
  {
   if(idx < 0 || idx >= g_n)
      return "";
   return StateStructEn(idx) + " " + StateDirEn(idx) + " " + StateVolEn(idx);
  }

//--- برچسب فارسی همان سه محور , در جای درست ستون فارسی , مثال روند صعودی پرنوسان
string StateLabelFa(const int idx)
  {
   if(idx < 0 || idx >= g_n)
      return "";
   return StateStructFa(idx) + " " + StateDirFa(idx) + " " + StateVolFa(idx);
  }

//--- نشانه تصویری هر حالت , فقط از جهت همان حالت , صعودی بالا و نزولی پایین و بی جهت لوزی
string StateGlyph(const int idx)
  {
   string d = StateDirEn(idx);
   if(d == "UP")
      return "▲";
   if(d == "DOWN")
      return "▼";
   return "◆";
  }

//--- رنگ همان نشانه , سبز برای صعودی و قرمز برای نزولی و خاکستری برای بی جهت
color StateGlyphColor(const int idx)
  {
   string d = StateDirEn(idx);
   if(d == "UP")
      return clrSeaGreen;
   if(d == "DOWN")
      return clrCrimson;
   return clrDodgerBlue;   // بی جهت , آبی , هیچ حالتی خاکستری نمی شود
  }

//+------------------------------------------------------------------+
//| build the panel text from the model values, then draw it          |
//+------------------------------------------------------------------+
void DrawDashboard(const int state, const double conf, const double sw,
                   const double dur, const int age)
  {
   if(!InpShowPanel)
     {
      DashClear();
      DeleteDashboard();
      return;
     }

   g_dState = state;
   g_dConf  = conf;
   g_dSw    = sw;
   g_dDur   = dur;
   g_dAge   = age;

   DashClear();

   DashAdd("[H] HIDDEN MARKOV MODEL v17 | GAUSSIAN EMISSIONS | BAUM-WELCH");
   DashAdd("================================================================");
   DashAdd("[*] " + _Symbol + " " + TfName() + " | HIDDEN STATES: " + IntegerToString(g_n),
           "نماد , تایم فریم و تعداد حالت");
   //--- جمع بندی جهت , خط کامل بعد از نام نماد , فقط از خود مدل
   int bias = g_biasNow;
   DashAddClr("[B] BIAS NOW: " + BiasTextEn(bias) + " " + StateGlyph(state - 1) +
              " | " + StateLabelEn(state - 1) +
              " | Z " + DashF2(StateDirZ(state - 1)) +
              " | SCORE " + DashF2(BiasScore()) +
              " | MIN " + DashF2(BiasConfMin()) + "% / MAX " + DashF2(BiasSwitchMax()) + "%" +
              " | CONF " + DashF1(conf) + "% | SWITCH " + DashF1(sw) + "%",
              "جمع بندی از مدل , " + BiasTextFa(bias) +
              " , انحراف جهت حالت " + DashF2(StateDirZ(state - 1)) +
              " , برچسب حالت " + StateLabelFa(state - 1),
              BiasColor(bias));
   DashStyle(InpLabelFontSize + 1);
   //--- هموارسازی کوتاه جمع بندی , کد خام و کد هموار و پنجره و میانگین امتیاز
   DashAdd("[K] BIAS SMOOTH: " + IntegerToString(BiasSmoothWindow()) + " bar | RAW " +
           BiasTextEn(g_biasNowRaw) + " | SMOOTH " + BiasTextEn(bias) +
           " | AVG SCORE " + DashF2(g_scoreNowAvg),
           "هموارسازی کوتاه جمع بندی , رأی اکثریت کندل های اخیر");
   //--- سقف احتمال تغییر , ثابت یا از میانه خود حالت ها , و کف اطمینان
   DashAdd("[G] SWITCH GATE: " + ((InpSwitchGate == RM_SWITCH_MODEL) ? "MODEL" : "RIGID") +
           " | MEDIAN " + DashF1(SwitchMedian()) + "% | CAP " + DashF1(BiasSwitchMax()) +
           "% | CONF MIN " + DashF1(BiasConfMin()) + "%",
           "سقف احتمال تغییر , از میانه خود حالت ها یا فرمول ثابت , و کف اطمینان");
   //--- برچسب سه کلمه ای حالت فعلی , بالاترین خط بعد از معرفی نماد , نشانه و رنگ از جهت همان حالت
   DashAddClr("[X] REGIME LABEL NOW: s" + IntegerToString(state) + "  " + StateLabelEn(state - 1) +
              " " + StateGlyph(state - 1) + " | POSTERIOR " + DashF1(conf) + "%",
              "برچسب سه محور همین حالت , ساختار و جهت و نوسان , همه از مدل",
              StateGlyphColor(state - 1));
   DashStyle(InpLabelFontSize + 2);   // خط خلاصه یک پله بزرگتر از بقیه سطرها
   if(InpShowLabelMap)
     {
      DashAdd("      axis 1 structure : life = 1 / (1 - Aii) , TREND >= " +
              DashF1(InpLabelTrendLife) + " bar , BURST < " + DashF1(InpLabelBurstLife) +
              " bar , else RANGE",
              "محور ساختار , عمر از قطر ماتریس گذار");
      if(InpAutoScale == RM_SCALE_TIMEFRAME)
        {
         DashAdd("      axis 2 direction : signed z of the state >= +" + DashF2(DirZMinEff()) +
                 " UP , <= -" + DashF2(DirZMinEff()) + " DOWN , else FLAT",
                 "محور جهت , فاصله نسبت هر حالت از میانگین حالت ها");
         DashAdd("      axis 3 volatility: sd z of the state <= -" + DashF2(InpVolZMin) +
                 " QUIET , >= +" + DashF2(InpVolZMin) + " WILD , else MID",
                 "محور نوسان , فاصله پراکندگی هر حالت از میانگین حالت ها");
        }
      else
        {
         DashAdd("      axis 2 direction : snr = mean / sd , UP >= +" + DashF2(InpLabelFlatSnr) +
                 " , DOWN <= -" + DashF2(InpLabelFlatSnr) + " , else FLAT",
                 "محور جهت , نسبت میانگین بازده به پراکندگی حالت");
         DashAdd("      axis 3 volatility: sd / average sd , QUIET < " + DashF2(InpLabelVolLo) +
                 " , WILD > " + DashF2(InpLabelVolHi) + " , else MID",
                 "محور نوسان , پراکندگی حالت به میانگین همه حالت ها");
        }
      for(int i = 0; i < g_n && g_dashCount < RM_MAX_LINES - 8; i++)
         DashAddClr("      s" + IntegerToString(i + 1) + "  " + StateLabelEn(i) +
                    " " + StateGlyph(i) +
                    " | snr " + DashF2(StateSnr(i)) +
                    " | life " + DashF1(StateLife(i)) + " bar" +
                    " | occ " + DashF1(StateOcc(i)) + "%",
                    "حالت " + IntegerToString(i + 1) + " , " + StateLabelFa(i),
                    StateGlyphColor(i));
     }
   DashAdd("[>] STATE NOW: s" + IntegerToString(state) + " " + StateLabelEn(state - 1) +
           " | POSTERIOR: " + DashF1(conf) + "%",
           "حالت فعلی و احتمال آن");
   DashAdd("[!] SWITCH NEXT BAR: " + DashF1(sw) + "% | STAY: " + DashF1(100.0 - sw) + "%",
           "احتمال تغییر و ماندن در کندل بعد");
   DashAdd("[T] AGE IN THIS STATE: " + IntegerToString(age) + " bar | EXPECTED DURATION: " +
           DashF1(dur) + " bar",
           "سن حالت و عمر مورد انتظار");
   //--- ردیف رنگ کندل حذف شد , چون مقدار ورودی بود نه مقدار مدل , و رنگ ها روی خود کندل دیده می شود
   //--- ردیف دیتاست فقط وقتی نوشته می شود که ساخت دیتاست واقعا در جریان باشد
   if(DsActive())
      DashAdd("[D] DATASET BUILD: ROWS " + IntegerToString(g_dsRows) +
              (g_dsFinished ? " | DONE" : " | BUILDING"),
              "پیشرفت ساخت دیتاست");

   //--- state path of the last bars, it replaces the old step line
   string seq   = "";
   int    total = ArraySize(BufState);
   int    from  = total - RM_HIST_BARS;
   if(from < 1)
      from = 1;
   for(int i = from; i < total; i++)
     {
      double v = BufState[i];
      seq += (v == EMPTY_VALUE || v < 1.0) ? "." : IntegerToString((int)v);
     }
   DashAdd("[S] STATE PATH, LAST " + IntegerToString(RM_HIST_BARS) + " BAR, OLDEST FIRST:",
           "مسیر حالت ها , نقطه یعنی کندل بی حالت");
   DashAdd("      " + seq);

   if(!InpShowFullInfo)
     {
      DashRender();
      return;
     }

   DashAdd("----------------------------------------------------------------");
   DashAdd("[M] MEMORY, TRANSITION MATRIX A, ROW = FROM, COL = TO:",
           "ماتریس گذار , سطر مبدا و ستون مقصد");
   for(int i = 0; i < g_n && g_dashCount < RM_MAX_LINES - 8; i++)
     {
      string s = "      s" + IntegerToString(i + 1) + " ->";
      for(int j = 0; j < g_n; j++)
         s += "  s" + IntegerToString(j + 1) + " " + DashF1(g_A[i][j] * 100.0) + "%";
      //--- مفهوم فارسی هر سطر حافظه , برچسب همان حالت و محتمل ترین مقصد انتقال
      int    nb    = -1;
      double bestP = -1.0;
      for(int j = 0; j < g_n; j++)
         if(j != i && g_A[i][j] > bestP)
           {
            bestP = g_A[i][j];
            nb    = j;
           }
      string fa = "حالت " + IntegerToString(i + 1) + " , " + StateLabelFa(i);
      if(nb >= 0)
         fa += " , انتقال به حالت " + IntegerToString(nb + 1);
      DashAdd(s, fa);
     }

   DashAdd("----------------------------------------------------------------");
   DashAdd("[E] STATE PROFILE, MEAN RETURN, ITS SPREAD, TYPICAL LIFE:",
           "میانگین و پراکندگی و عمر هر حالت");
   for(int i = 0; i < g_n && g_dashCount < RM_MAX_LINES - 4; i++)
      DashAdd("      s" + IntegerToString(i + 1) + "  " + StateLabelEn(i) +
              " | mean " + DashF2(g_mu[i]) + " " + UnitName() +
              " | sd " + DashF2(MathSqrt(g_var[i])) + " " + UnitName() +
              " | life " + DashF1(StateLife(i)) + " bar",
              "حالت " + IntegerToString(i + 1) + " , " + StateLabelFa(i));

   DashAdd("----------------------------------------------------------------");
   string post = "[P] POSTERIOR NOW:";
   for(int i = 0; i < g_n; i++)
      post += "  s" + IntegerToString(i + 1) + " " + DashF1(g_post[i] * 100.0) + "%";
   DashAdd(post, "احتمال حالت ها در همین کندل");

   DashAdd("[L] LOGLIK " + DashF2(g_loglik) + " | WINDOW " + IntegerToString(TrainBarsEff()) +
           " bar | " + (InpAutoScale == RM_SCALE_TIMEFRAME ? "SCALE AUTO" : "SCALE MANUAL") +
           " | TRAINED TO BAR " + IntegerToString(g_trainEnd),
           "کیفیت برازش و پنجره آموزش");
   DashAdd("[R] TRAIN: STARTS " + IntegerToString(g_startsUsed) +
           " | BEST START " + IntegerToString(g_bestStart + 1) +
           " | ITER " + IntegerToString(g_bestIter),
           "چند شروع آموزش و شروعی که بهترین درست نمایی را داد");
   DashAdd("[i] UPDATED: " + TimeToString(TimeLocal(), TIME_DATE | TIME_MINUTES) +
           " | BARS ON CHART: " + IntegerToString(Bars(_Symbol, _Period)));
   DashAdd("[n] MODEL VALUES ONLY, NO PRICE FORECAST, NO TRADE SIGNAL",
           "این اعداد پیش بینی قیمت نیست");

   DashRender();
  }

//+------------------------------------------------------------------+
//| دیتاست , بخش یک : کلید فعال بودن , نام و مسیر فایل               |
//| نام و مسیر و هدر دقیقا مانند کد نهایی پروژه رژیم مارکت است        |
//+------------------------------------------------------------------+
string D6(const double x)
  {
   return DoubleToString(x, 6);
  }

//--- آیا ساخت دیتاست همین حالا مجاز است , کلید کد و ورودی هر دو باید روشن باشند
bool DsActive()
  {
   return (RM_DATASET_ENABLED && InpSaveDataset && g_dsName != "");
  }

//--- پسوند نام : دلخواه کاربر یا خودکار تاریخ و ساعت میلادی
string EffectiveSuffix()
  {
   string sfx = InpOutSuffix;
   StringTrimLeft(sfx);
   StringTrimRight(sfx);
   if(StringLen(sfx) > 0)
      return sfx;
   MqlDateTime tm;
   TimeToStruct(TimeCurrent(), tm);
   return "_" + StringFormat("%04d%02d%02d_%02d%02d%02d",
                             tm.year, tm.mon, tm.day, tm.hour, tm.min, tm.sec);
  }

//--- نشانه تایم فریم برای نام فایل دیتاست
string DsTfToken(const ENUM_TIMEFRAMES tf)
  {
   string s = EnumToString(tf);
   if(StringFind(s, "PERIOD_") == 0)
      s = StringSubstr(s, 7);
   return s;
  }

//--- نشانه تاریخ برای نام فایل , از خود بازه ساخت , صفر یعنی همه تاریخ
string DsDateToken(const datetime t)
  {
   if(t <= 0)
      return "ALL";
   MqlDateTime tm;
   TimeToStruct(t, tm);
   //--- در نام فایل فقط تاریخ بازه می آید , ساعت بازه در نام تکرار نمی شود
   return StringFormat("%04d%02d%02d", tm.year, tm.mon, tm.day);
  }

//--- نام فایل دیتاست : نام پایه , نماد , تایم فریم , تاریخ شروع بازه , تاریخ پایان بازه , پسوند
string DsFileName()
  {
   return InpOutName + "_" + _Symbol + "_" + DsTfToken((ENUM_TIMEFRAMES)_Period)
          + "_" + DsDateToken(InpRangeFrom) + "_" + DsDateToken(InpRangeTo)
          + EffectiveSuffix() + ".csv";
  }

//--- مسیر کامل فایل دیتاست روی دیسک , فقط برای چاپ در ژورنال
string DsFullPath()
  {
   if(InpUseCommonFolder)
      return TerminalInfoString(TERMINAL_COMMONDATA_PATH) + "\\Files\\" + g_dsName;
   return TerminalInfoString(TERMINAL_DATA_PATH) + "\\MQL5\\Files\\" + g_dsName;
  }

//--- مسیر کوتاه پوشه دیتاست , فقط برای یک خط پیام کوتاه در ژورنال
string DsShortPath()
  {
   if(InpUseCommonFolder)
      return "Terminal\\Common\\Files";
   return "MQL5\\Files";
  }

//--- آیا فایل دیتاست با این نام وجود دارد و محتوا دارد
bool DsFileHasData(const string name)
  {
   if(name == "")
      return false;
   int cf = InpUseCommonFolder ? FILE_COMMON : 0;
   if(!FileIsExist(name, cf))
      return false;
   int flags = FILE_READ | FILE_BIN | FILE_SHARE_READ | FILE_SHARE_WRITE;
   if(InpUseCommonFolder)
      flags |= FILE_COMMON;
   int h = FileOpen(name, flags);
   if(h < 0)
      return true;
   ulong sz = FileSize(h);
   FileClose(h);
   return (sz > 0);
  }

//--- یافتن فایل دیتاست موجود برای همین نام پایه و نماد و تایم فریم
bool DsFindExisting(string &found)
  {
   found = "";
   string prefix = InpOutName + "_" + _Symbol + "_" + DsTfToken((ENUM_TIMEFRAMES)_Period) + "_";
   int cf = InpUseCommonFolder ? FILE_COMMON : 0;
   string nm = "";
   long h = FileFindFirst("*", nm, cf);
   if(h == INVALID_HANDLE)
      return false;
   bool ok = false;
   do
     {
      if(StringFind(nm, prefix) == 0)
        {
         found = nm;
         ok    = true;
         break;
        }
     }
   while(FileFindNext(h, nm));
   FileFindClose(h);
   return ok;
  }

//+------------------------------------------------------------------+
//| دیتاست , بخش دو : دروازه ساخت و پیام های شروع و پایان             |
//+------------------------------------------------------------------+
bool DsBuildGate()
  {
   if(!DsActive())
      return false;
   if(g_dsFinished || g_dsSkipped)
      return false;
   if(InpAllowRebuild)
     {
      //--- ساخت مجدد درخواست شده , فایل همین نام از ابتدا ساخته می شود
      if(DsFileHasData(g_dsName))
        {
         int cf = InpUseCommonFolder ? FILE_COMMON : 0;
         FileDelete(g_dsName, cf);
        }
      return true;
     }
   //--- یک , فایل دیتاست با همین نام از قبل وجود دارد
   if(DsFileHasData(g_dsName))
     {
      g_dsSkipped = true;
      Print(RM_TAG, " : dataset already exists , build skipped = ", DsFullPath());
      return false;
     }
   //--- دو , فایل دیتاست قبلی برای همین نماد و تایم فریم وجود دارد
   string prevName = "";
   if(DsFindExisting(prevName))
     {
      g_dsSkipped = true;
      Print(RM_TAG, " : dataset already built for this symbol and timeframe = ", prevName);
      return false;
     }
   return true;
  }

//--- آماده سازی وضعیت دیتاست , در تابع OnInit خوانده می شود
void DsInit()
  {
   g_fileH      = -1;
   g_dsStarted  = false;
   g_dsFinished = false;
   g_dsSkipped  = false;
   g_dsRows     = 0;
   g_dsLastProg = 0;
   g_lastSaved  = 0;
   g_rangeFrom  = InpRangeFrom;
   g_rangeTo    = InpRangeTo;
   g_dsName     = "";
   if(!RM_DATASET_ENABLED)
     {
      //--- دیتاست داخلی اندیکاتور خاموش است , پیام آن بی صدا می شود
      return;
     }
   if(!InpSaveDataset)
     {
      //--- دیتاست اصلی را اکسپرت می سازد و پیام آن در تب کارشناسان جداگانه چاپ می شود ,
      //--- پس این پیام در تب کارشناسان تکرار نمی شود
      return;
     }
   g_dsName = DsFileName();
   Print(RM_TAG, " : ساخت دیتاست فعال است , نام فایل = ", g_dsName);
  }

//--- نوشتن یک ردیف , با تخلیه بافر هر پانصد ردیف و پیام پیشرفت هر دو ثانیه
bool DsWriteRow(const string row)
  {
   if(g_fileH < 0)
      return false;
   FileWriteString(g_fileH, row + "\r\n");
   g_dsRows++;
   if((g_dsRows % RM_DS_FLUSH_ROWS) == 0)
     {
      FileFlush(g_fileH);
      datetime now = TimeLocal();
      if(g_dsLastProg == 0 || now - g_dsLastProg >= 2)
        {
         g_dsLastProg = now;
         Print(RM_TAG, " : ساخت دیتاست در جریان است , ردیف نوشته شده = ", g_dsRows,
               " , فایل = ", g_dsName);
        }
     }
   return true;
  }

//+------------------------------------------------------------------+
//| دیتاست , بخش سه : هدر ستون ها , باز کردن فایل و بستن آن           |
//+------------------------------------------------------------------+
string DsHeader()
  {
   //--- ستون های پایه , هشت ستون قیمت و حجم و اسپرد و نه ستون مدل
   string h = "Date and Time,Open,High,Low,Close,Volume,Tick Volume,Spread,"
              "HMM_States,HMM_State,HMM_Posterior,HMM_SwitchNext,HMM_StayNow,"
              "HMM_ExpectedDuration,HMM_StateAge,HMM_TrainLogLik,HMM_StateLabel";

   //--- ده گروه ستون حالت , به تعداد سقف حالت ها , ترتیب دقیقا برابر ترتیب نوشتن ردیف
   string g1[10];
   g1[0] = "HMM_Post_";
   g1[1] = "HMM_Mean_";
   g1[2] = "HMM_Sd_";
   g1[3] = "HMM_Snr_";
   g1[4] = "HMM_Life_";
   g1[5] = "HMM_Occ_";
   g1[6] = "HMM_Label_";
   g1[7] = "HMM_Struct_";
   g1[8] = "HMM_Dir_";
   g1[9] = "HMM_Vol_";
   for(int g = 0; g < 10; g++)
      for(int st = 0; st < RM_MAX_STATES; st++)
         h += "," + g1[g] + IntegerToString(st + 1);

   //--- ستون های میانی , انتقال محتمل و جمع بندی و پنجره آموزش و رنگ و امتیاز
   h += ",HMM_NextLikely,HMM_NextProbPct,HMM_BiasCode,HMM_Bias,"
        "HMM_TrainBarsEff,HMM_ColorIdx,HMM_ColorSrc,"
        "HMM_BiasScore,HMM_ConfMin,HMM_SwitchMax,HMM_ScaleMode";

   //--- سه گروه ستون حالت , انحراف جهت و نوسان و قطر ماتریس گذار
   string g2[3];
   g2[0] = "HMM_DirZ_";
   g2[1] = "HMM_VolZ_";
   g2[2] = "HMM_Aii_";
   for(int g = 0; g < 3; g++)
      for(int st = 0; st < RM_MAX_STATES; st++)
         h += "," + g2[g] + IntegerToString(st + 1);

   //--- ستون های تازه نسخه پانزده , جمع بندی خام و هموار و شمار شروع ها و دورها
   h += ",HMM_BiasCodeRaw,HMM_BiasRaw,HMM_BiasSmoothBars,HMM_BiasScoreAvg,"
        "HMM_TrainStarts,HMM_TrainBestStart,HMM_TrainIter,"
        "HMM_SwitchMedian,HMM_SwitchGate";
   return h;
  }


void EnsureDsFile()
  {
   if(g_fileH >= 0)
      return;
   int cf = InpUseCommonFolder ? FILE_COMMON : 0;
   bool fresh = !FileIsExist(g_dsName, cf);   // فایل پیش از باز شدن وجود نداشت
   int flags = FILE_READ | FILE_WRITE | FILE_CSV | FILE_TXT | FILE_SHARE_READ | FILE_SHARE_WRITE;
   if(InpUseCommonFolder)
      flags |= FILE_COMMON;
   g_fileH = FileOpen(g_dsName, flags, "\r\n");
   if(g_fileH < 0)
     {
      Print(RM_TAG, " : dataset file open error , code = ", GetLastError(), " name = ", g_dsName);
      g_dsFinished = true;
      return;
     }
   //--- فایل متن یونیکد با دو بایت نشانه ترتیب بایت ساخته می شود پس شرط اندازه صفر معتبر نیست
   ulong fsz = FileSize(g_fileH);
   if(InpWriteHeader && (fresh || fsz <= 2))
     {
      FileWriteString(g_fileH, DsHeader() + "\r\n");
      FileFlush(g_fileH);
     }
   FileSeek(g_fileH, 0, SEEK_END);
  }

void DsCloseFile()
  {
   if(g_fileH >= 0)
     {
      FileFlush(g_fileH);
      FileClose(g_fileH);
      g_fileH = -1;
     }
  }

//--- پایان ساخت : بستن فایل و چاپ دو پیام پایانی , همان متن کد نهایی رژیم مارکت
void DsFinishAfterPass()
  {
   if(!DsActive() || g_dsFinished)
      return;
   if(!g_dsStarted)
     {
      if(!g_dsSkipped)
         Print(RM_TAG, " : هیچ ردیفی در بازه انتخاب شده نوشته نشد , ساخت دیتاست انجام نشد");
      g_dsFinished = true;
      return;
     }
   DsCloseFile();
   g_dsFinished = true;
   Print(RM_TAG, " : ساخت دیتاست تمام شد , مجموع ردیف نوشته شده = ", g_dsRows);
   Print("ساخته شد , نام فایل = ", g_dsName);
   Print("مسیر فایل = ", DsShortPath());
  }

//+------------------------------------------------------------------+
//| دیتاست , بخش چهار : یک ردیف برای هر کندل با مقدارهای مدل مارکوف   |
//+------------------------------------------------------------------+
void AppendHmmRow(const int i,
                  const datetime &time[],
                  const double &open[],
                  const double &high[],
                  const double &low[],
                  const double &close[],
                  const long &tick_volume[],
                  const long &volume[],
                  const int &spread[],
                  const int biasRaw,
                  const int biasSm)
  {
   if(!DsActive() || g_dsFinished || g_dsSkipped)
      return;
   if(i < 0 || i >= ArraySize(BufState))
      return;
   datetime bt = time[i];
   if(bt == 0 || bt == g_lastSaved)
      return;
   //--- فیلتر بازه زمانی , ردیف بیرون بازه ذخیره نمی شود
   if(g_rangeFrom > 0 && bt < g_rangeFrom)
      return;
   if(g_rangeTo > 0 && bt > g_rangeTo)
      return;
   //--- دروازه ساخت , یک بار در هر اجرا بررسی می شود
   if(!g_dsStarted)
     {
      if(!DsBuildGate())
         return;
      g_dsStarted  = true;
      g_dsRows     = 0;
      g_dsLastProg = 0;
      Print(RM_TAG, " : ساخت دیتاست شروع شد");
     }
   EnsureDsFile();
   if(g_fileH < 0)
      return;

   //--- هشت ستون قیمت و حجم و اسپرد , همان ترتیب کد نهایی رژیم مارکت
   string row = TimeToString(bt, TIME_DATE | TIME_SECONDS)
                + "," + D6(open[i])
                + "," + D6(high[i])
                + "," + D6(low[i])
                + "," + D6(close[i])
                + "," + IntegerToString((int)volume[i])
                + "," + IntegerToString((int)tick_volume[i])
                + "," + IntegerToString(spread[i])
                + "," + IntegerToString(g_n)
                + "," + IntegerToString((int)BufState[i])
                + "," + D6(BufConf[i])
                + "," + D6(BufSwitch[i])
                + "," + D6(100.0 - BufSwitch[i])
                + "," + D6(BufDur[i])
                + "," + IntegerToString((int)BufAge[i])
                + "," + D6(g_loglik);
   //--- برچسب سه کلمه ای حالت همین کندل , از همان تابعی که داشبورد استفاده می کند
   int lblIdx = (int)BufState[i] - 1;
   row += "," + StateLabelEn(lblIdx);
   //--- ستون های حالت ها , حالت بی استفاده خالی می ماند مانند ستون های خالی کد نهایی
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + D6(g_post[st] * 100.0)) : ",";
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + D6(g_mu[st])) : ",";
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + D6(MathSqrt(g_var[st]))) : ",";
   //--- ستون های تازه نسخه هشت , نسبت سیگنال به نویز و عمر و سهم زمانی و برچسب متن هر حالت
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + D6(StateSnr(st))) : ",";
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + D6(StateLife(st))) : ",";
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + D6(StateOcc(st))) : ",";
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + StateLabelEn(st)) : ",";
   //--- سه محور برچسب , جدا و انگلیسی , تا در تحلیل هم قابل گروه بندی باشد
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + StateStructEn(st)) : ",";
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + StateDirEn(st)) : ",";
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + StateVolEn(st)) : ",";
   //--- مقصد محتمل انتقال از حالت همین کندل , همان عددی که بخش حافظه نشان می دهد
   int nbSt = -1;
   double nbP = 0.0;
   if(lblIdx >= 0 && lblIdx < g_n)
     {
      for(int j = 0; j < g_n; j++)
         if(j != lblIdx && g_A[lblIdx][j] > nbP)
           {
            nbP  = g_A[lblIdx][j];
            nbSt = j;
           }
     }
   row += (nbSt >= 0) ? ("," + IntegerToString(nbSt + 1)) : ",";
   row += (nbSt >= 0) ? ("," + D6(nbP * 100.0)) : ",";
   //--- جمع بندی جهت همین کندل , کد هموار شده همان چیزی است که رنگ کندل و پنل نشان می دهند
   row += "," + IntegerToString(biasSm);
   row += "," + BiasTextEn(biasSm);
   //--- ستون های تازه نسخه دوازده , پنجره آموزش موثر و رنگ اعمال شده و منبع رنگ
   row += "," + IntegerToString(TrainBarsEff());
   row += "," + IntegerToString((int)BufCandleClr[i]);
   row += "," + ((InpColorMode == RM_COLOR_BY_STATE) ? "STATE" : "BIAS");
   //--- ستون های تازه نسخه سیزده , امتیاز جهت همین کندل و دو آستانه زنده آن
   row += "," + D6(BiasScore());
   row += "," + D6(BiasConfMin());
   row += "," + D6(BiasSwitchMax());
   //--- حالت مقیاس آستانه ها , همان واژه ای که پنل نشان می دهد
   row += "," + ((InpAutoScale == RM_SCALE_TIMEFRAME) ? "AUTO" : "MANUAL");
   //--- انحراف نسبی جهت و نوسان هر حالت , دقیقا همان عددی که در پنل دیده می شود
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + D6(StateDirZ(st))) : ",";
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + D6(StateVolZ(st))) : ",";
   //--- احتمال ماندن هر حالت , قطر ماتریس گذار , تا ماتریس از روی دیتاست بازسازی شود
   for(int st = 0; st < RM_MAX_STATES; st++)
      row += (st < g_n) ? ("," + D6(g_A[st][st])) : ",";
   //--- ستون های تازه نسخه پانزده , کد خام و کد هموار و پنجره و میانگین امتیاز
   row += "," + IntegerToString(biasRaw);
   row += "," + BiasTextEn(biasRaw);
   row += "," + IntegerToString(BiasSmoothWindow());
   row += "," + D6(g_scoreNowAvg);
   //--- شمار شروع های آموزش و شروعی که انتخاب شد و شمار دورهای آن
   row += "," + IntegerToString(g_startsUsed);
   row += "," + IntegerToString(g_bestStart + 1);
   row += "," + IntegerToString(g_bestIter);
   //--- ستون های تازه نسخه شانزده , میانه تغییر خود حالت ها و مبنای سقف
   row += "," + D6(SwitchMedian());
   row += "," + ((InpSwitchGate == RM_SWITCH_MODEL) ? "MODEL" : "RIGID");

   DsWriteRow(row);
   g_lastSaved = bt;
  }

//+------------------------------------------------------------------+
//| OnInit                                                           |
//+------------------------------------------------------------------+
int OnInit()
  {
   if(!LicenseOk())
      return INIT_FAILED;

   if(InpStates < 2 || InpStates > RM_MAX_STATES)
     {
      Print("INIT: InpStates must be between 2 and ", RM_MAX_STATES);
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpTrainBars < 50)
     {
      Print("INIT: InpTrainBars must be at least 50");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpMaxIter < 5 || InpMaxIter > 2000)
     {
      Print("INIT: InpMaxIter out of range");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpStarts < 1 || InpStarts > RM_MAX_STARTS)
     {
      Print("INIT: InpStarts out of range, 1 to ", RM_MAX_STARTS);
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpStartJitter < 0.0 || InpStartJitter > 2.0)
     {
      Print("INIT: InpStartJitter out of range, 0.0 to 2.0");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpPatience < 1 || InpPatience > 100)
     {
      Print("INIT: InpPatience out of range, 1 to 100");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpGainFloor <= 0.0 || InpGainFloor > 0.1)
     {
      Print("INIT: InpGainFloor out of range, above 0 and up to 0.1");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpSwitchGateFactor <= 0.0 || InpSwitchGateFactor > 10.0 ||
      InpSwitchGateMin < 0.0 || InpSwitchGateMax > 100.0 ||
      InpSwitchGateMin >= InpSwitchGateMax)
     {
      Print("INIT: switch gate inputs out of range, check input group H");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpMinVarPips <= 0.0 || InpMinStayProb <= 0.0 || InpMinStayProb >= 0.5)
     {
      Print("INIT: variance floor or stay floor out of range");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpBiasMinConf < 0.0 || InpBiasMinConf > 100.0 ||
      InpBiasMaxSwitch < 0.0 || InpBiasMaxSwitch > 100.0)
     {
      Print("INIT: bias thresholds out of range, 0 to 100 percent");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpBearShade < 0.20 || InpBearShade > 1.0)
     {
      Print("INIT: InpBearShade out of range, 0.20 to 1.00");
      return INIT_PARAMETERS_INCORRECT;
     }
   //--- آستانه های برچسب , گروه اف , باید مرتب و مثبت باشند
   if(InpLabelFlatSnr < 0.0 || InpLabelVolLo <= 0.0 || InpLabelVolHi <= InpLabelVolLo ||
      InpLabelBurstLife < 0.0 || InpLabelTrendLife <= InpLabelBurstLife)
     {
      Print("INIT: label thresholds out of range, check input group F");
      return INIT_PARAMETERS_INCORRECT;
     }
   //--- آستانه های هماهنگی , گروه جی , بازه تقویمی و کف کندل و مرزهای نسبی
   if(InpTrainDays < 30 || InpTrainBarsMin < 50 ||
      InpDirZMin < 0.0 || InpVolZMin < 0.0 || InpZSpreadFloor <= 0.0)
     {
      Print("INIT: autoscale inputs out of range, check input group G");
      return INIT_PARAMETERS_INCORRECT;
     }
   //--- وزن ساختار و آستانه های زنده جمع بندی , گروه اچ
   if(InpBiasTrendWeight < 0.0 || InpBiasRangeWeight < 0.0 || InpBiasBurstWeight < 0.0 ||
      InpBiasTrendWeight + InpBiasRangeWeight + InpBiasBurstWeight <= 0.0 ||
      InpBiasConfFactor <= 0.0 || InpBiasSwitchFactor <= 0.0 || InpBiasScoreMin <= 0.0 ||
      InpBiasSmoothBars < 1 || InpBiasSmoothBars > RM_SMOOTH_MAX)
     {
      Print("INIT: bias score inputs out of range, check input group H");
      return INIT_PARAMETERS_INCORRECT;
     }
   //--- هموارسازی خودکار و مرز بی جهت , گروه اچ و گروه آی
   if(InpBiasSmoothHigh < 1 || InpBiasSmoothHigh > RM_SMOOTH_MAX ||
      InpBiasSmoothLow < 1 || InpBiasSmoothLow > RM_SMOOTH_MAX)
     {
      Print("INIT: auto smoothing window out of range, one to ", RM_SMOOTH_MAX);
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpDirZPct < 0.0 || InpDirZPct > 100.0 ||
      InpDirZFloor <= 0.0 || InpDirZCeil <= InpDirZFloor)
     {
      Print("INIT: direction boundary inputs out of range, check input group I");
      return INIT_PARAMETERS_INCORRECT;
     }
   if(InpLabelFontSize < 5 || InpLabelFontSize > 20 ||
      InpLineSpacing < 8 || InpLineSpacing > 60)
     {
      Print("INIT: panel font size or spacing out of range");
      return INIT_PARAMETERS_INCORRECT;
     }

   g_pip = PipSize();
   if(g_pip <= 0.0)
     {
      Print("INIT: bad pip size");
      return INIT_PARAMETERS_INCORRECT;
     }

   //--- plot buffers : open high low close and the colour index of the state
   SetIndexBuffer(0, BufCandleO,   INDICATOR_DATA);
   SetIndexBuffer(1, BufCandleH,   INDICATOR_DATA);
   SetIndexBuffer(2, BufCandleL,   INDICATOR_DATA);
   SetIndexBuffer(3, BufCandleC,   INDICATOR_DATA);
   SetIndexBuffer(4, BufCandleClr, INDICATOR_COLOR_INDEX);

   //--- calculation buffers, same values as v05, new indices
   SetIndexBuffer(5, BufState,  INDICATOR_CALCULATIONS);
   SetIndexBuffer(6, BufConf,   INDICATOR_CALCULATIONS);
   SetIndexBuffer(7, BufSwitch, INDICATOR_CALCULATIONS);
   SetIndexBuffer(8, BufDur,    INDICATOR_CALCULATIONS);
   SetIndexBuffer(9, BufAge,    INDICATOR_CALCULATIONS);

   //--- بافرهای خواندنی اکسپرت , از نسخه هفده , شماره بافرهای پیشین دست نخورده ماند
   SetIndexBuffer(10, BufBias,    INDICATOR_CALCULATIONS);
   SetIndexBuffer(11, BufBiasRaw, INDICATOR_CALCULATIONS);
   SetIndexBuffer(12, BufDirZ,    INDICATOR_CALCULATIONS);
   SetIndexBuffer(13, BufConfMin, INDICATOR_CALCULATIONS);
   SetIndexBuffer(14, BufSwCap,   INDICATOR_CALCULATIONS);
   SetIndexBuffer(15, BufDirZMin, INDICATOR_CALCULATIONS);
   SetIndexBuffer(16, BufDirS,    INDICATOR_CALCULATIONS);

   ArraySetAsSeries(BufCandleO,   false);
   ArraySetAsSeries(BufCandleH,   false);
   ArraySetAsSeries(BufCandleL,   false);
   ArraySetAsSeries(BufCandleC,   false);
   ArraySetAsSeries(BufCandleClr, false);
   ArraySetAsSeries(BufState,  false);
   ArraySetAsSeries(BufConf,   false);
   ArraySetAsSeries(BufSwitch, false);
   ArraySetAsSeries(BufDur,    false);
   ArraySetAsSeries(BufAge,    false);
   ArraySetAsSeries(BufBias,    false);
   ArraySetAsSeries(BufBiasRaw, false);
   ArraySetAsSeries(BufDirZ,    false);
   ArraySetAsSeries(BufConfMin, false);
   ArraySetAsSeries(BufSwCap,   false);
   ArraySetAsSeries(BufDirZMin, false);
   ArraySetAsSeries(BufDirS,    false);

   //--- one candles plot, the colour of every bar comes from its state
   PlotIndexSetInteger(0, PLOT_DRAW_TYPE, InpColorCandles ? DRAW_COLOR_CANDLES : DRAW_NONE);
   //--- حالت پنهان , هر خانواده دو خانه , فرد کندل صعودی و زوج کندل نزولی
   //--- جمع بندی جهت , هر حکم یک خانه و یک رنگ یکتا , بدون سایه روشن , از نسخه دوازده
   color stCol[RM_MAX_STATES];
   int   famCount = (InpStates >= 2 && InpStates <= RM_MAX_STATES) ? InpStates : RM_MAX_STATES;
   if(InpColorMode == RM_COLOR_BY_STATE)
     {
      stCol[0] = InpColorState1;
      stCol[1] = InpColorState2;
      stCol[2] = InpColorState3;
      stCol[3] = InpColorState4;
      stCol[4] = InpColorState5;
      stCol[5] = InpColorState6;
      stCol[6] = InpColorState7;
      stCol[7] = InpColorState8;
      stCol[8] = InpColorState9;
      stCol[9] = InpColorState10;
      if(InpStateShade)
        {
         PlotIndexSetInteger(0, PLOT_COLOR_INDEXES, famCount * 2);
         for(int s = 0; s < famCount; s++)
           {
            PlotIndexSetInteger(0, PLOT_LINE_COLOR, s * 2 + 1, stCol[s]);            // کندل صعودی , رنگ خود کاربر
            PlotIndexSetInteger(0, PLOT_LINE_COLOR, s * 2,     BearShade(stCol[s])); // کندل نزولی , همان رنگ تیره تر
           }
        }
      else
        {
         //--- هر حالت یک رنگ یکتا , تا رژیم ها از هم جدا دیده شوند
         PlotIndexSetInteger(0, PLOT_COLOR_INDEXES, famCount);
         for(int s = 0; s < famCount; s++)
            PlotIndexSetInteger(0, PLOT_LINE_COLOR, s, stCol[s]);
        }
     }
   else
     {
      stCol[0] = InpColorBiasDown;
      stCol[1] = InpColorBiasUp;
      stCol[2] = InpColorBiasFlat;
      stCol[3] = InpColorBiasUnclear;
      famCount = 4;
      PlotIndexSetInteger(0, PLOT_COLOR_INDEXES, famCount);
      for(int s = 0; s < famCount; s++)
         PlotIndexSetInteger(0, PLOT_LINE_COLOR, s, stCol[s]);   // یک رنگ یکتا برای هر حکم
     }
   PlotIndexSetInteger(0, PLOT_SHOW_DATA, false);
   PlotIndexSetDouble(0, PLOT_EMPTY_VALUE, EMPTY_VALUE);
   PlotIndexSetString(0, PLOT_LABEL, "HMM bias or state colour");

   g_shortName = StringFormat("HMM v17 (چند حالت %d)", InpStates);
   IndicatorSetString(INDICATOR_SHORTNAME, g_shortName);
   IndicatorSetInteger(INDICATOR_DIGITS, 2);

   ResetModel();

   //--- وضعیت دیتاست , نام فایل و بازه در همین جا آماده می شود
   DsInit();

   EventSetTimer(1);

   return INIT_SUCCEEDED;
  }

//+------------------------------------------------------------------+
//| OnDeinit                                                         |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   EventKillTimer();
   DeleteDashboard();
   DsCloseFile();
   Comment("");
  }

//+------------------------------------------------------------------+
//| timer : rebuild the panel if another program removed the objects |
//+------------------------------------------------------------------+
void OnTimer()
  {
   if(!InpShowPanel || g_dashCount <= 0)
      return;
   //--- رسم دوباره فقط وقتی لازم است که یکی از آبجکت ها از بین رفته باشد
   if(ObjectFind(0, DashName(0)) < 0 || ObjectFind(0, DashName(g_dashCount - 1)) < 0)
      DashRender();
  }

//+------------------------------------------------------------------+
//| chart was resized or scrolled, centering must be recalculated    |
//+------------------------------------------------------------------+
void OnChartEvent(const int id, const long &lparam, const double &dparam, const string &sparam)
  {
   if(id == CHARTEVENT_CHART_CHANGE && InpShowPanel && g_dashCount > 0)
      DashRender();
  }

//+------------------------------------------------------------------+
//| OnCalculate                                                      |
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
   int N = InpStates;
   if(g_n != N)
      ResetModel();

   //--- پنجره آموزش موثر , در حالت هماهنگ از بازه تقویمی ساخته و بین کف و سقف محدود می شود
   int tb = TrainBarsEff();

   if(rates_total < tb + 3)
     {
      for(int i = 0; i < rates_total && i < ArraySize(BufState); i++)
        {
         BarNoState(i);
        }
      g_nextBar = 0;
      return 0;
     }

   //--- full recalculation, or the history was reloaded
   if(prev_calculated == 0 || rates_total < g_nextBar || !g_trained)
     {
      ResetModel();
      //--- پنجره محاسبه از انتهای تاریخ , برای سرعت تغییر تایم فریم , صفر یعنی همه تاریخ
      int firstBar = tb + 1;
      if(InpMaxBars > 0)
        {
         int cap = rates_total - InpMaxBars;
         if(cap > firstBar)
            firstBar = cap;
        }
      if(firstBar > rates_total - 2)
         firstBar = rates_total - 2;
      if(firstBar < 2)
         firstBar = 2;
      for(int i = 0; i < firstBar && i < rates_total; i++)
        {
         BarNoState(i);
        }
      //--- پنجره آموزش همیشه دقیقا پیش از اولین کندل محاسبه است
      if(!TrainWindow(close, firstBar - tb, firstBar - 1))
         return 0;
      g_trainEnd  = firstBar;
      for(int j = 0; j < g_n; j++)
         g_post[j] = g_pi[j];
      g_lastState = 0;
      g_age       = 0;
      g_nextBar   = firstBar;
     }

   int start = g_nextBar;
   if(start < 1)
      start = 1;
   if(start >= rates_total)
     {
      DsFinishAfterPass();
      return rates_total;
     }

   for(int i = start; i < rates_total; i++)
     {
      //--- scheduled retrain, always on data older than this bar
      if(InpRetrainBars > 0 && i >= tb &&
         (i % InpRetrainBars) == 0 && i != g_trainEnd)
        {
         if(TrainWindow(close, i - tb + 1, i - 1))
            g_trainEnd = i;
        }

      double x = (close[i] - close[i - 1]) / g_pip;
      if(!MathIsValidNumber(x))
        {
         BarNoState(i);
         continue;
        }

      FilterStep(x);

      int best = 0;
      for(int j = 1; j < g_n; j++)
         if(g_post[j] > g_post[best])
            best = j;

      int    state = best + 1;
      double conf  = g_post[best] * 100.0;
      double stay  = g_A[best][best];
      double sw    = (1.0 - stay) * 100.0;
      double dur   = (stay < 0.9999) ? 1.0 / (1.0 - stay) : 9999.0;

      if(state == g_lastState)
         g_age++;
      else
        {
         g_lastState = state;
         g_age       = 1;
        }

      BufState[i]  = state;
      BufConf[i]   = conf;
      BufSwitch[i] = sw;
      BufDur[i]    = dur;
      BufAge[i]    = g_age;

      //--- کد جمع بندی خام همین کندل , پیش از هموارسازی
      int biasRaw = BiasCode(state - 1, conf, sw);
      //--- هموارسازی کوتاه , رأی اکثریت کدهای خام پنجره , میانگین امتیاز جهت هم نگه داشته می شود
      int biasSm  = BiasSmoothPush(biasRaw, BiasScore());

      //--- عددهای خواندنی برای اکسپرت , همان چیزی که پنل و رنگ کندل از آن ساخته می شود
      BufBias[i]    = (double)biasSm;
      BufBiasRaw[i] = (double)biasRaw;
      BufDirZ[i]    = StateDirZ(state - 1);
      BufDirS[i]    = StateDirS(state - 1);
      BufConfMin[i] = BiasConfMin();
      BufSwCap[i]   = BiasSwitchMax();
      BufDirZMin[i] = DirZMinEff();

      //--- رنگ کندل , یا از شماره حالت پنهان یا از جمع بندی هموار شده , بسته به حالت رنگ آمیزی
      int fam = (InpColorMode == RM_COLOR_BY_STATE) ? (state - 1) : biasSm;
      BarColour(i, fam, open[i], high[i], low[i], close[i]);

      //--- یک ردیف دیتاست برای همین کندل , اگر ساخت دیتاست روشن باشد
      AppendHmmRow(i, time, open, high, low, close, tick_volume, volume, spread, biasRaw, biasSm);

      if(i == rates_total - 1)
         g_updates++;   // رسم داشبورد یک بار و پس از پایان همین حلقه انجام می شود
     }

   if(InpShowPanel && rates_total > 0)
     {
      int last = rates_total - 1;
      if(BufState[last] != EMPTY_VALUE)
         DrawDashboard((int)BufState[last], BufConf[last], BufSwitch[last],
                       BufDur[last], (int)BufAge[last]);
     }

   //--- پایان پاس ساخت دیتاست , فایل بسته و پیام پایانی چاپ می شود
   DsFinishAfterPass();

   g_nextBar = rates_total;
   return rates_total;
  }
//+------------------------------------------------------------------+
