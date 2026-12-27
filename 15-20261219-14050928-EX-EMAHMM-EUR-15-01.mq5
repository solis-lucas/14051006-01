//+------------------------------------------------------------------+
//| 14-20261218-14050926-EX-EMAHMM-EUR-14-01.mq5
//| نسل چهارده , مارکوف به طور کامل حذف شد , ورودی ها و هندل و گیت و ستون های دیتاست و لاگر سایه
//| دلیل , 18 تست 11 ساله روی 6 جفت , ضریب سود همه زیر 1 و بهترین 0.9895 , گیت فقط تعداد را 68 درصد کم کرد
//| رفتار نسخه 14 دقیقا برابر نسخه 13 با گیت خاموش است , تایید , 972 معامله و سود 141.32 و ضریب سود 1.1987 در 2026
//| پیش فرض بهینه , جاروب و بهینه سازی ژنتیک روی یورو دلار و سپرده هزار دلار در 2026 , 27 پاس
//| سقف فاصله از میانگین از 3.00 به 10.00 , حد سود از 0.95 به 2.50 , سقف حد سود از 3.50 به 5.00 , ریسک از 1.00 به 0.75
//| نتیجه 2026 , سود 513.22 و ضریب سود 1.2156 و افت 6.06 درصد و 1896 معامله , سه سال مثبت 229.82 , پوند دلار 2026 مثبت 190.66
//| نسل سیزده , نتیجه آزمون بسته گیت مارکوف روی 2024 تا 2026 , سه سال و سپرده 500 و 1000
//| وتوی سخت سالانه علامت عوض می کند , آستانه اطمینان اثر ندارد ,
//| الزام هم جهتی افت را از 28.71 به 9.12 درصد رساند و سه سال را از منفی به مثبت برد
//| پس پیش فرض نسل سیزده رد کردن حکم خنثی است , این گیت کاهش ریسک است نه موتور سود
//| پروژه رژیم مارکت , اکسپرت نسل پنج , فیلتر روند EMA
//| افزوده های نسل سه , مسیر ورود زودهنگام با کراس و شیب میانگین , مسیر شکست فشردگی
//| حد سود ساختاری , بستن پله ای , خروج زمانی , و حالت وتوی تایم بالاتر
//| افزوده های نسل پنج , پیام کامل شرط ها , پیام پایان کار با متن دلیل , بررسی دوره ای شرط ها
//| رفع باگ حد ضرر اولیه پس از تغییر پارامتر , قفل سربه سر پویا , سقف اسپرد بالاتر برای طلا
//| افزوده های نسل شش , پیام های کوتاه و کد شناسه در نخستین خط گزارش , تعداد پوزیشن همزمان ,
//| سقف حد سود بر حسب ATR , کول داون ورود پس از استاپ , پر کردن اولیه دیتاست , سقف فاصله از میانگین ,
//| پیش فرض های پرمعامله , دیتاست همزمان روشن , حد ضرر و حد سود متعادل برای سود کوچک ولی قابل دسترس
//| این کد هیچ سوددهی را تضمین نمی کند و نیاز به بک تست و فوروارد تست دارد
//+------------------------------------------------------------------+
#property copyright "mSo / RM"
#property link      ""
#property description "نسل یازده,فیلتر رژیم نوسان,هم ترازی دیتاست با معامله"
#property description "کد نه و ده شکست محدوده,یازده و دوازده پولبک"
#property description "سرمایه آزمون پانصد دلار,یورو دلار"
#property version   "14.00"
#property description "اکسپرت نسل شش,فیلتر روند EMA"
#property description "دیتاست,محدوده تاریخی و همزمان با اجرا"
#property description "نسل سه,ورود زودهنگام,حد سود ساختاری,بستن پله ای,خروج زمانی"
#property description "سوددهی تضمین نمی شود,نیاز به بک تست و فوروارد تست دارد"
#property description "نسل هشت,ریسک حساب محور,فیلتر سخت"
#property description "نسل نه,خروج زمانی بدون آخر هفته"
#property description "توجه,نتایج نسخه هشت,نیاز به بک تست"
//--- افزوده های نسل هشت , تریلینگ پله ای فزاینده , خروج زمانی دقیقه ای دو مرحله ای , ثبت حد ضرر اولیه
//--- افزوده های نسل نه , 1 فیلتر جهت فقط کندل بسته را وارد فیلتر می کند
//---                    2 خروج زمانی ساعت های بسته بودن بازار آخر هفته را نمی شمارد , پوزیشن جمعه صبح دوشنبه فورا بسته نمی شد

//--- مجموعه های آزمون شده , برای مرجع و بازتولید نتیجه
//--- افزوده های نسل سه به صورت پیش فرض خاموش هستند تا رفتار نسخه دو بازتولید شود , سپس در بهینه سازی روشن می شوند

#include <Trade\Trade.mqh>

//+------------------------------------------------------------------+
//| حالت ساخت دیتاست , دو مدل مستقل و قابل تنظیم                     |
//+------------------------------------------------------------------+
enum ENUM_DS_MODE
  {
   DS_OFF         = 0,   // دیتاست خاموش , رفتار معاملاتی دست نخورده
   DS_BUILD_RANGE = 1,   // مدل یک , ساخت دیتاست از محدوده تاریخی داده شده
   DS_LIVE_APPEND = 2    // مدل دو , ساخت همزمان با اجرا و ذخیره دوره ای فایل
  };

//--- نام کد , در همه پیام های ژورنال همین نام چاپ می شود
#define RM_CODE_NAME  "15-20261219-14050928-EX-EMAHMM-EUR-15-01"
#define RM_VER_TAG    "15"          // برچسب دو کاراکتری نسخه در کامنت سفارش , برای تفکیک معاملات دو نسخه
#define RM_TAG        "[EMAHMM]"

//--- ظرفیت دفتر پوزیشن های خودمان , برای نگه داشتن حد ضرر اولیه هر پوزیشن
#define RM_MAX_POS    32

//--- قفل مجوز , شماره حساب و تاریخ انقضا , بدون استثنا و بدون دور زدن
const long     RM_LIC_ACCOUNT  = 52910396;
const long     RM_LIC_ACCOUNT2 = 80191267;
const long     RM_LIC_ACCOUNT3 = 80201612;   // حساب سوم مجاز , افزوده به درخواست کاربر
const long     RM_LIC_ACCOUNT4 = 53345588;   // حساب چهارم مجاز , افزوده برای تست روی وی پی اس
const long     RM_LIC_ACCOUNT5 = 228075692;  // حساب پنجم مجاز , افزوده برای تست روی وی پی اس
const long     RM_LIC_ACCOUNT6 = 53351643;   // حساب ششم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT7 = 53351671;   // حساب هفتم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT8 = 53351673;   // حساب هشتم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT9 = 53351676;   // حساب نهم مجاز , شماره تازه هفته 2026.12.21
const long     RM_LIC_ACCOUNT10= 53351679;   // حساب دهم مجاز , شماره تازه هفته 2026.12.21
const datetime RM_LIC_EXPIRY   = D'2027.11.30 23:59:59';

//--- مسیر پیش فرض اندیکاتور فیلتر روند , نسبی به پوشه MQL5\Indicators
//--- توجه , تابع iCustom نام را نسبت به پوشه Indicators حل می کند , پس پیشوند Indicators تکرار نمی شود
#define RM_EMA_PATH  "EMA\\03-20261215-14050924-Ind-EMA-v03-01"

//+------------------------------------------------------------------+
//| شماره های بافر اندیکاتور فیلتر روند                              |
//+------------------------------------------------------------------+
#define EMA_BUF_SIGNAL   0
#define EMA_BUF_DIST     1
#define EMA_BUF_MA       2
#define EMA_BUF_BUYLVL   3
#define EMA_BUF_SELLLVL  4

//+------------------------------------------------------------------+
//| حالت ورود , فقط در لحظه ورود به محدوده یا هر کندل داخل محدوده      |
//+------------------------------------------------------------------+
enum ENUM_ENTRY_MODE
  {
   ENTRY_ON_ZONE_CHANGE = 0,   // فقط تغییر وضعیت , ورود در لحظه ورود به محدوده
   ENTRY_ANY_IN_ZONE    = 1    // هر کندل داخل محدوده , با قید یک پوزیشن همزمان
  };

//+------------------------------------------------------------------+
//| روش تعیین حد ضرر                                                 |
//+------------------------------------------------------------------+
enum ENUM_SL_MODE
  {
   SL_BY_ATR   = 0,   // ضریب ATR از قیمت ورود
   SL_BY_SWING = 1,   // زیر یا بالای نوسان اخیر
   SL_BY_LEVEL = 2    // پشت خط حد فروش و میانگین اندیکاتور
  };

//+------------------------------------------------------------------+
//| روش تعیین حد سود                                                 |
//+------------------------------------------------------------------+
enum ENUM_TP_MODE
  {
   TP_BY_RR  = 0,   // ضریب نسبت پاداش به ریسک
   TP_BY_ATR = 1,      // ضریب ATR از قیمت ورود
   TP_BY_STRUCTURE = 2 // نزدیکترین سطح ساختاری با سقف نسبت پاداش به ریسک
  };

//+------------------------------------------------------------------+
//| حالت تایید تایم فریم بالاتر                                      |
//+------------------------------------------------------------------+
enum ENUM_MTF_MODE
  {
   MTF_OFF     = 0,   // تایید خاموش
   MTF_REQUIRE = 1,   // الزام هم جهتی , رفتار نسخه دو
   MTF_VETO    = 2    // فقط مخالفت کامل وتو می کند
  };

//+------------------------------------------------------------------+
//| روش تعیین حجم                                                   |
//+------------------------------------------------------------------+
enum ENUM_LOT_MODE
  {
   LOT_BY_RISK = 0,   // درصد ریسک از موجودی
   LOT_FIXED   = 1    // حجم ثابت
  };

//+------------------------------------------------------------------+
//| ورودی ها , گروه عمومی                                            |
//+------------------------------------------------------------------+
input group "===A. عمومی==="
input long     InpMagic            = 2026121915;   // شماره مجیک اکسپرت
input string   InpComment          = "EMAHMM";   // متن توضیح سفارش
input int      InpDeviationPoints  = 20;         // لغزش مجاز به پوینت
input bool     InpAllowTrade       = true;       // کلید اصلی اجازه ارسال سفارش
input string   InpCurrency         = "EUR";      // نام ارز پایه کد , پیش فرض یورو , برای تنظیمات اختصاصی هر ارز

//+------------------------------------------------------------------+
//| ورودی ها , گروه اندیکاتور مبنا                                   |
//+------------------------------------------------------------------+
input group "===B. اندیکاتور فیلتر روند==="
input string             InpEmaPath     = RM_EMA_PATH;   // مسیر اندیکاتور فیلتر روند
input ENUM_TIMEFRAMES    InpEmaTF       = PERIOD_CURRENT; // تایم فریم محاسبه , صفر یعنی تایم فریم چارت
input int                InpEmaPeriod   = 200;           // دوره میانگین متحرک
input ENUM_MA_METHOD     InpMAMethod    = MODE_EMA;      // روش میانگین متحرک
input ENUM_APPLIED_PRICE InpMAPrice     = PRICE_CLOSE;   // قیمت پایه میانگین متحرک
input int                InpAtrPeriod   = 14;            // دوره ATR
input double             InpMinDistATR  = 1.50;          // حداقل فاصله از میانگین بر حسب ATR
input double             InpMaxDistATR  = 10.00;          // بیشترین فاصله از میانگین بر حسب ATR , صفر یعنی بدون سقف
input int                InpEmaMaxBars  = 5000;          // سقف کندل محاسبه اندیکاتور , صفر یعنی همه
input double             InpMinATRPoints= 0.0;           // حداقل ATR به پوینت , صفر یعنی بدون محدودیت
input int                InpSignalShift = 1;             // شیفت کندل مرجع , یک یعنی آخرین کندل بسته شده

//+------------------------------------------------------------------+
//| ورودی ها , گروه منطق ورود و خروج                                 |
//+------------------------------------------------------------------+
input group "===C. منطق ورود و خروج==="
input ENUM_ENTRY_MODE InpEntryMode      = ENTRY_ANY_IN_ZONE; // حالت ورود به معامله
input bool            InpReverseSignal  = false;   // معکوس کردن جهت سیگنال
input bool            InpAllowLong      = true;    // اجازه معامله خرید
input bool            InpAllowShort     = true;    // اجازه معامله فروش
input int             InpMaxPositions   = 1;       // تعداد پوزیشن های همزمان مجاز , صفر یعنی بی شمار
input bool            InpCloseOnOpposite= true;    // بستن پوزیشن با برگشت سیگنال به جهت مخالف

//+------------------------------------------------------------------+
//| ورودی ها , گروه فیلترها                                          |
//+------------------------------------------------------------------+
input group "===D. فیلترها==="
input bool   InpUseSpreadFilter   = true;    // فعال بودن فیلتر اسپرد
input int    InpMaxSpreadPoints   = 70;      // بیشترین اسپرد مجاز به پوینت , برای طلا باید بالاتر از چهل باشد
input bool   InpUseHourFilter     = true;    // فعال بودن فیلتر ساعت معاملاتی
input int    InpHourStart         = 0;       // ساعت شروع مجاز به وقت سرور
input int    InpHourEnd           = 0;       // ساعت پایان مجاز به وقت سرور , صفر با شروع صفر یعنی بدون قید ساعت
input bool   InpCloseBeforeWeekend= false;   // بستن پوزیشن پیش از پایان هفته
input int    InpFridayCloseHour   = 21;      // ساعت بستن در روز جمعه
input bool   InpFilterStrict      = true;    // حالت سخت فیلتر , آماده نبودن داده یا هندل نامعتبر ورود را رد می کند
input bool   InpUseDayFilter      = false;   // فعال بودن فیلتر روز هفته
input int    InpDayMask           = 31;      // ماسک روزهای مجاز , بیت صفر دوشنبه تا بیت چهار جمعه
input bool   InpUseAtrCap         = true;    // فعال بودن سقف نوسان
input int    InpMaxAtrPoints      = 4000;    // بیشترین ATR مجاز به پوینت , صفر یعنی بدون سقف
input group "===D4. فیلتر رژیم نوسان==="
input bool   InpUseAtrRegime      = false;   // فعال بودن فیلتر رژیم نوسان بر پایه نسبت ATR کوتاه به ATR بلند
input int    InpAtrShortPeriod    = 14;      // دوره ATR کوتاه , پیش فرض برابر دوره ATR اصلی
input int    InpAtrLongPeriod     = 100;     // دوره ATR بلند , مرجع سنجش رژیم
input double InpAtrRegimeMaxRatio = 1.30;    // سقف نسبت رژیم , بالاتر از آن ورود رد می شود , صفر یعنی خاموش

//+------------------------------------------------------------------+
//| ورودی ها , گروه تایید چند تایم فریمی                              |
//+------------------------------------------------------------------+
input group "===D2. تایید چند تایم فریمی==="
input bool            InpUseMtfConfirm  = true;         // فعال بودن تایید جهت از تایم فریم مرجع
input ENUM_TIMEFRAMES InpHtfTF          = PERIOD_H12;    // تایم فریم مرجع جهت , باید بزرگتر از تایم فریم چارت باشد
input double          InpHtfMinDistATR  = 1.50;          // فاصله حداقلی محدوده در تایم فریم مرجع بر حسب ATR
input double          InpHtfVetoATR    = 4.00;          // آستانه وتوی تایم بالاتر بر حسب ATR , بزرگ تر یعنی وتوی کمتر
input bool            InpMtfRequireZone = false;         // الزام حضور قیمت در محدوده تایم فریم مرجع , خاموش یعنی فقط سمت میانگین
input ENUM_MTF_MODE   InpMtfMode       = MTF_VETO;        // حالت تایید تایم بالاتر

//+------------------------------------------------------------------+
//| ورودی ها , گروه مکمل ورود زودهنگام                               |
//+------------------------------------------------------------------+
input group "===D3. مکمل ورود زودهنگام==="
input bool            InpEntryZone      = true;    // مسیر ورود محدوده , رفتار نسخه دو
input bool            InpEntryEarly     = true;    // مسیر ورود زودهنگام با کراس تازه و شیب
input int             InpEarlyMaxBars   = 8;       // بیشترین فاصله کندلی از کراس میانگین
input double          InpEarlyDistFactor= 0.55;    // ضریب حد فاصله در مسیر زودهنگام
input int             InpEarlySlopeBars = 10;      // پنجره محاسبه شیب میانگین
input bool            InpEntryBreakout  = false;   // مسیر ورود شکست فشردگی با ریتست لبه
input int             InpBoxBars        = 20;      // تعداد کندل شناسایی فشردگی
input double          InpBoxAtrFactor   = 1.20;    // بیشترین عرض مجاز فشردگی بر حسب ATR
input int             InpRetestMaxBars  = 3;       // بیشترین کندل مجاز برای ریتست لبه
input bool            InpTrendPullback  = true;    // مسیر ورود پولبک در روند قوی , برای دوره های دور از میانگین
input double          InpTrendMinDistATR= 6.0;     // کمترین فاصله از میانگین که مسیر پولبک فعال می شود
input int             InpPullbackBars   = 6;       // پنجره شناسایی پولبک به کندل
input double          InpPullbackMinATR = 0.8;     // کمترین عمق پولبک بر حسب ATR
input bool            InpRangeBreakout  = false;   // مسیر شکست محدوده کوتاه , برای دوره های نزدیک میانگین
input int             InpRangeBars      = 20;      // تعداد کندل محدوده شکست
input double          InpRangeMinATR    = 0.3;     // کمترین عرض محدوده بر حسب ATR
input double          InpRangeMaxATR    = 0.0;     // بیشترین عرض محدوده بر حسب ATR , صفر یعنی بدون سقف
input bool            InpFadeEntry     = true;    // مسیر بازگشت به میانگین , پر کردن دوره های داخل نوار و بی سیگنال
input double          InpFadeMinATR    = 0.30;    // کمترین فاصله از میانگین برای مسیر بازگشت , کمتر از آستانه ناحیه
input double          InpFadeSlopeMaxATR = 0.60;  // بیشترین شیب مجاز میانگین در مسیر بازگشت , صفر یعنی بدون قید

//+------------------------------------------------------------------+
//| ورودی ها , گروه گیت جهت روند                                     |
//+------------------------------------------------------------------+
input group "===D5. گیت جهت روند==="
input bool            InpUseTrendGate     = false;  // فعال بودن گیت جهت روند , رد ورود خلاف روند قوی
input int             InpTrendGateBars    = 50;    // پنجره شیب میانگین برای تشخیص روند , به کندل
input double          InpTrendGateATR     = 1.20;  // کمترین شیب برای روند قوی , واحد ATR , صفر یعنی خاموش
input bool            InpTrendGateAllowCounter = false; // اجازه ورود خلاف روند قوی

//+------------------------------------------------------------------+
//| ورودی ها , گروه قفل تکرار هم جهت                                  |
//+------------------------------------------------------------------+
input group "===D6. قفل تکرار هم جهت==="
input bool            InpUseStopLock        = true; // فعال بودن قفل تکرار , ضد ورود دوباره هم جهت پس از استاپ
input int             InpStopLockCount      = 2;    // تعداد استاپ هم جهت در پنجره که قفل را فعال می کند , صفر یعنی خاموش
input int             InpStopLockBars       = 24;   // پنجره زمانی قفل به کندل


input group "===E. حد ضرر و حد سود==="
input ENUM_SL_MODE  InpSlMode        = SL_BY_ATR; // روش تعیین حد ضرر
input double        InpSlAtrMult     = 2.00;      // ضریب ATR برای حد ضرر
input int           InpSwingBars     = 8;         // تعداد کندل نوسان برای روش نوسان
input double        InpSlBufferATR   = 0.25;      // بافر پشت نوسان و خط , بر حسب ATR
input int           InpMinStopPoints = 0;         // حداقل فاصله حد ضرر به پوینت , صفر یعنی از خود نماد
input int           InpMaxSlPoints   = 0;         // سقف فاصله حد ضرر به پوینت , صفر یعنی بدون سقف
input ENUM_TP_MODE  InpTpMode        = TP_BY_RR;  // روش تعیین حد سود
input double        InpTpRR          = 2.50;      // نسبت پاداش به ریسک
input double        InpTpAtrMult     = 3.00;      // ضریب ATR برای حد سود
input double        InpTpMaxAtrMult  = 5.00;      // سقف فاصله حد سود بر حسب ATR , صفر یعنی بدون سقف
input double        InpMinRR         = 0.80;      // کمترین نسبت پاداش به ریسک مجاز , صفر یعنی بدون قید

//+------------------------------------------------------------------+
//| ورودی ها , گروه مدیریت پوزیشن باز                                |
//+------------------------------------------------------------------+
input group "===F. مدیریت پوزیشن==="
input bool   InpUseBreakeven     = true;   // انتقال حد ضرر به نقطه سربه سر
input double InpBreakevenR       = 0.45;   // سود لازم بر حسب واحد ریسک برای سربه سر
input int    InpBreakevenLockPts = 5;      // کف قفل سود به پوینت هنگام سربه سر , بیشینه با یک و نیم برابر اسپرد و یک دهم ریسک
input bool   InpUseTrailing      = true;   // فعال بودن تریلینگ استاپ
input double InpTrailStartR      = 0.30;   // سود لازم بر حسب واحد ریسک برای شروع تریلینگ
input double InpTrailAtrMult     = 1.10;   // فاصله تریلینگ از قیمت بر حسب ATR , مقدار آغازین
input int    InpTrailStepPoints  = 10;     // کمترین بهبود حد ضرر برای ارسال تغییر
input int    InpManageSec        = 5;      // فاصله زمانی بین دو بار مدیریت پوزیشن
input bool   InpPartialClose     = true;   // فعال بودن بستن پله ای
input double InpPartialAtR       = 0.55;   // سود لازم بر حسب واحد ریسک برای بستن پله ای
input double InpPartialPct       = 50.0;   // درصد حجمی که در بستن پله ای بسته می شود
input bool   InpPartialToBE      = true;   // انتقال حد ضرر به سربه سر پس از بستن پله ای
input bool   InpTimeExit         = true;   // فعال بودن خروج زمانی
input bool   InpTimeExitSkipWknd = true;   // نشمردن شنبه و یکشنبه در عمر پوزیشن برای خروج زمانی , خاموش یعنی رفتار نسخه هشت
input int    InpTimeExitBars     = 8;      // بیشترین عمر پوزیشن به کندل , صفر یعنی از دقیقه استفاده کن
input double InpTimeExitMinR     = 0.15;   // کمترین سود لازم بر حسب واحد ریسک برای ادامه
input int    InpTimeExitMinutes  = 480;    // عمر مجاز پوزیشن به دقیقه , صفر یعنی از کندل استفاده کن
input double InpTimeExitSoftPct  = 60.0;   // درصد عمر مجاز برای خروج نرم با سود
input double InpTrailLockGapR    = 0.40;   // فاصله قفل تریلینگ از سقف سود در آغاز , بر حسب واحد ریسک
input double InpTrailLockGapMinR = 0.20;   // فاصله قفل تریلینگ در پایان تنگ شدن , بر حسب واحد ریسک
input double InpTrailTightenAtR  = 1.20;   // سود لازم بر حسب واحد ریسک برای تنگ ترین قفل
input double InpTrailAtrMultMin  = 0.60;   // کمترین فاصله تریلینگ از قیمت بر حسب ATR
input double InpBreakevenLockR   = 0.10;   // کف قفل سربه سر بر حسب واحد ریسک
input double InpStructTpBufferATR= 0.20;   // بافر حد سود ساختاری بر حسب ATR
input double InpStructTpMaxRR    = 2.50;   // سقف نسبت حد سود ساختاری
input int    InpReentryCooldownBars = 2;   // کول داون ورود پس از استاپ به کندل , صفر یعنی بدون قید

//+------------------------------------------------------------------+
//| ورودی ها , گروه مدیریت سرمایه و ریسک                             |
//+------------------------------------------------------------------+
input group "===G. مدیریت سرمایه و ریسک==="
input ENUM_LOT_MODE InpLotMode          = LOT_BY_RISK; // روش تعیین حجم
input double        InpRiskPercent      = 0.75;  // درصد ریسک هر معامله
input double        InpMaxRiskPercent   = 3.0;   // سقف سخت درصد ریسک هر معامله
input double        InpFixedLot         = 0.01;  // حجم ثابت , فقط حالت حجم ثابت
input double        InpMaxOpenRiskPct   = 6.0;   // سقف ریسک باز همه پوزیشن ها به درصد
input double        InpMinLotRiskTolPct = 0.0;   // رواداری درصدی ریسک حداقل لات , صفر یعنی رد قطعی
input double        InpMaxDailyLossPct  = 4.5;   // سقف زیان روزانه به درصد
input int           InpMaxDailyTrades   = 0;     // بیشترین تعداد معامله در روز , صفر یعنی بدون سقف
input int           InpMaxConsecLosses  = 4;     // بیشترین ضرر پشت سر هم , صفر یعنی بدون سقف
input double        InpMaxDrawdownPct   = 20.0;  // سقف افت سرمایه از قله , صفر یعنی بدون سقف
input int           InpDdLockCooldownHours = 24; // ساعت انتظار پس از قفل افت سرمایه , صفر یعنی آزادسازی دستی
input double        InpMarginBufferPct  = 30.0;  // حاشیه آزاد لازم پس از باز کردن پوزیشن به درصد
input bool          InpAcctRiskCap      = true;  // سقف ریسک باز حساب محور بر پایه مجیک و بدون فیلتر نماد
input bool          InpAcctDailyCap     = true;  // شمارنده ریسک روزانه حساب محور و مشترک بین چارت ها
input bool          InpDupGuard         = true;  // رد ورود وقتی نمونه دیگری از همین اکسپرت روی همان نماد باز است

//+------------------------------------------------------------------+
//| ورودی ها , گروه گزارش                                           |
//+------------------------------------------------------------------+
input group "===H. گزارش==="
input bool InpVerbose        = true;  // چاپ پیام های تفصیلی در تب کارشناسان
input bool InpCondLog        = true;  // چاپ قبول یا رد هر شرط معامله در مسیر سیگنال
input int  InpCheckMinutes   = 15;     // بررسی دوره ای شرط ها به دقیقه , صفر یعنی خاموش
input bool InpTradeWasLogged = true;  // یادآوری خاموش بودن کلید اصلی اجازه معامله

//+------------------------------------------------------------------+
//| ورودی ها , گروه دیتاست                                           |
//| مدل یک , ساخت از محدوده تاریخی , مدل دو , ساخت همزمان با اجرا     |
//+------------------------------------------------------------------+
input group "===I. دیتاست==="
input ENUM_DS_MODE InpDsMode           = DS_OFF;                    // حالت ساخت دیتاست , پیش فرض خاموش , محدوده تاریخی , همزمان با اجرا
input datetime     InpDsRangeFrom      = D'2023.01.01 00:00:00';    // مدل یک , تاریخ شروع ساخت دیتاست
input datetime     InpDsRangeTo        = D'2026.12.01 00:00:00';    // مدل یک , تاریخ پایان ساخت دیتاست
input string       InpDsOutName        = "15-20261219-14050928-EX-EMAHMM-EUR-15-01"; // نام پایه فایل دیتاست
input string       InpDsOutSuffix      = "";                        // پسوند نام فایل , خالی یعنی پسوند خودکار
input bool         InpDsUseCommonFolder= false;                     // ساخت فایل در پوشه Common , برای اشتراک بین ترمینال ها
input bool         InpDsOverwrite      = false;                     // ساخت مجدد و بازنویسی فایل هم نام
input bool         InpDsWriteHeader    = true;                      // نوشتن سطر عنوان ستون ها در فایل تازه
input int          InpDsFlushMinutes   = 5;                         // مدل دو , فاصله ذخیره امن فایل به دقیقه
input bool         InpDsSafeSave       = true;                      // مدل دو , بستن فایل پس از هر ذخیره امن
input int          InpDsChunkBars      = 300;                       // بیشترین کندل پردازش دیتاست در هر نوبت , برای سبک ماندن اجرا
input bool         InpDsLabels         = true;                      // افزودن ستون های برچسب آینده نگر به دیتاست
input int          InpDsLabelBars      = 60;                        // افق برچسب آینده نگر به کندل , برای برخورد حد سود و حد ضرر

//+------------------------------------------------------------------+
//| متغیرهای عمومی                                                  |
//+------------------------------------------------------------------+
CTrade           g_trade;
ENUM_TIMEFRAMES  g_tf          = PERIOD_CURRENT;
int              g_emaH        = INVALID_HANDLE;
int              g_atrH        = INVALID_HANDLE;
int              g_atrShortH   = INVALID_HANDLE;   // هندل ATR کوتاه , برای فیلتر رژیم نوسان
int              g_atrLongH    = INVALID_HANDLE;   // هندل ATR بلند , برای فیلتر رژیم نوسان
int              g_htfH        = INVALID_HANDLE;
datetime         g_lastBarTime = 0;
int              g_dayIndex    = -1;
int              g_dayTrades    = 0;
double           g_dayPnL      = 0.0;
double           g_dayStartEq  = 0.0;
int              g_consecLoss  = 0;
double           g_peakEquity  = 0.0;
datetime         g_lastManage  = 0;
bool             g_htfWarned   = false;
bool             g_riskLocked  = false;
bool             g_initLogged  = false;
bool             g_ddLocked    = false;   // قفل افت سرمایه , مستقل از قفل روزانه و پایدار بین ری استارت ها
datetime         g_ddLockTime  = 0;       // زمان فعال شدن قفل افت سرمایه , برای آزادسازی خودکار پس از کول داون

//--- شمارنده و زمان بند گزارش , برای پیام های بیشتر و روشن تر در تب کارشناسان
int              g_barsProcessed = 0;
int              g_sigCount      = 0;
int              g_rejectCount   = 0;
int              g_entryCount    = 0;
datetime         g_lastBeat      = 0;
datetime         g_lastPermWarn  = 0;
datetime         g_lastWarnBar   = 0;
datetime         g_lastStopTime  = 0;
datetime         g_stopTime[8];
int              g_stopDir[8];
bool             g_silent        = false;

ulong            g_posTicket[RM_MAX_POS];
double           g_posInitSL[RM_MAX_POS];
int              g_posCount    = 0;

//--- دفتر مستقل پوزیشن ها برای بستن پله ای و خروج زمانی
ulong            g_ptTicket[RM_MAX_POS];
bool             g_ptPartial[RM_MAX_POS];
datetime         g_ptOpen[RM_MAX_POS];
int              g_ptNext      = 0;

//--- دیتاست , وضعیت داخلی , نام فایل , هندل فایل و شمارنده ها
//--- تعداد ردیف در هر تخلیه بافر , برای کم کردن تعداد نوشتن روی دیسک
#define RM_DS_FLUSH_ROWS 200

ENUM_DS_MODE     g_dsMode        = DS_OFF;
string           g_dsName        = "";
int              g_fileH         = -1;
int              g_dsRows        = 0;
int              g_dsTotalRows   = 0;
datetime         g_dsNextTime    = 0;
datetime         g_dsStopTime    = 0;
int              g_dsSaveCnt     = 0;
int              g_dsSkipRows    = 0;
bool             g_dsStarted     = false;
bool             g_dsFinished    = false;
bool             g_dsSkipped     = false;
bool             g_dsBulk        = false;
datetime         g_dsLastBar     = 0;
datetime         g_dsLastFlush   = 0;
datetime         g_dsLastWritten = 0;
datetime         g_dsLastRowTime  = 0;
datetime         g_dsLastProg    = 0;
string           g_dsBuf         = "";

//+------------------------------------------------------------------+
//| متن روشن و خاموش                                                 |
//+------------------------------------------------------------------+
string OnOff(const bool v)
  {
   return(v ? "روشن" : "خاموش");
  }

//+------------------------------------------------------------------+
//| متن کوتاه تایم فریم , بدون پیشوند PERIOD_                        |
//+------------------------------------------------------------------+
string PeriodTxt(const ENUM_TIMEFRAMES tf)
  {
   string s = EnumToString(tf);
   StringReplace(s, "PERIOD_", "");
   return(s);
  }

//+------------------------------------------------------------------+
//| متن کوتاه سقف تعداد پوزیشن همزمان                                |
//+------------------------------------------------------------------+
string PosLimitText(const int n)
  {
   if(n <= 0)
      return("بی شمار");
   return(IntegerToString(n));
  }

//+------------------------------------------------------------------+
//| متن وضعیت سیگنال اندیکاتور فیلتر روند                            |
//+------------------------------------------------------------------+
string StateText(const int s)
  {
   if(s > 0)
      return("بالای میانگین,خرید");
   if(s < 0)
      return("زیر میانگین,فروش");
   return("داخل محدوده");
  }

//+------------------------------------------------------------------+
//| متن دلیل پایان کار , جای کد خام در لاگ                            |
//+------------------------------------------------------------------+
string DeinitReasonText(const int reason)
  {
   if(reason == REASON_PROGRAM)
      return("پایان برنامه یا آزمون");
   if(reason == REASON_REMOVE)
      return("حذف از چارت");
   if(reason == REASON_RECOMPILE)
      return("کامپایل مجدد");
   if(reason == REASON_CHARTCHANGE)
      return("تغییر نماد یا تایم فریم");
   if(reason == REASON_CHARTCLOSE)
      return("بستن چارت");
   if(reason == REASON_PARAMETERS)
      return("تغییر پارامترها");
   if(reason == REASON_ACCOUNT)
      return("تغییر حساب یا اتصال");
   if(reason == REASON_TEMPLATE)
      return("بارگذاری قالب");
   if(reason == REASON_INITFAILED)
      return("خطای اجرای قبلی");
   if(reason == REASON_CLOSE)
      return("بستن ترمینال");
   return("دلیل ناشناخته");
  }

//+------------------------------------------------------------------+
//| خلاصه وضعیت نشست , برای پیام پایان کار و خطاهای بارگذاری         |
//+------------------------------------------------------------------+
string SessionInfo()
  {
   int open = 0;
   int total = PositionsTotal();
   for(int i = 0; i < total; i++)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) != (ulong)InpMagic)
         continue;
      open++;
     }
   string ds = "خاموش";
   if(g_dsMode == DS_BUILD_RANGE)
      ds = "بازه تاریخی";
   if(g_dsMode == DS_LIVE_APPEND)
      ds = "همزمان";
   return(StringFormat(",نماد=%s %s,کندل=%d,باز=%d,دیتاست=%s,ردیف=%d",
                       _Symbol, PeriodTxt(g_tf), g_barsProcessed, open, ds, g_dsRows));
  }

//+------------------------------------------------------------------+
//| پیام یکدست شرط معامله , قبول یا رد , با مقدار و حد               |
//| مقدار در val و حد در lim می آید و lim برچسب خود را همراه دارد     |
//+------------------------------------------------------------------+
void CondMsg(const string name, const bool ok, const string val, const string lim)
  {
   if(g_silent || !InpCondLog || !InpVerbose)
      return;
   //--- قالب فشرده , جداکننده فقط کاما و بدون فاصله , تا در عرض تب کارشناسان جا شود
   string line = RM_TAG + " شرط " + name + "," + (ok ? "قبول" : "رد");
   if(val != "")
      line += "," + val;
   if(lim != "")
      line += "," + lim;
   Print(line);
  }

//+------------------------------------------------------------------+
//| کلید حافظه حد ضرر اولیه , تا با تغییر پارامتر و اجرای مجدد نپرد  |
//+------------------------------------------------------------------+
string IslKey(const ulong ticket)
  {
   return("RMISL_" + IntegerToString((long)InpMagic) + "_" + IntegerToString((long)ticket));
  }

void IslSave(const ulong ticket, const double sl)
  {
   if(ticket == 0 || sl <= 0.0)
      return;
   GlobalVariableSet(IslKey(ticket), sl);
  }

double IslLoad(const ulong ticket)
  {
   string key = IslKey(ticket);
   if(!GlobalVariableCheck(key))
      return(0.0);
   return(GlobalVariableGet(key));
  }

void IslDelete(const ulong ticket)
  {
   string key = IslKey(ticket);
   if(GlobalVariableCheck(key))
      GlobalVariableDel(key);
  }

//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| تازه ترین تیکت پوزیشن این نماد و این مجیک , برای ثبت حد ضرر اولیه |
//+------------------------------------------------------------------+
ulong NewestTicket(const bool isBuy)
  {
   ulong    best = 0;
   datetime bt   = 0;
   int      total = PositionsTotal();
   for(int i = 0; i < total; i++)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) != (ulong)InpMagic)
         continue;
      ENUM_POSITION_TYPE pt = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      if(isBuy && pt != POSITION_TYPE_BUY)
         continue;
      if(!isBuy && pt != POSITION_TYPE_SELL)
         continue;
      datetime t = (datetime)PositionGetInteger(POSITION_TIME);
      if(t >= bt)
        {
         bt   = t;
         best = tk;
        }
     }
   return(best);
  }

//+------------------------------------------------------------------+
//| کلید گلوبال واریابل حساب محور , بر پایه شماره حساب و مجیک        |
//+------------------------------------------------------------------+
string AcctKey(const string tag)
  {
   return("RM08_" + tag + "_" +
          IntegerToString((long)AccountInfoInteger(ACCOUNT_LOGIN)) + "_" +
          IntegerToString(InpMagic));
  }

//+------------------------------------------------------------------+
//| خواندن گلوبال واریابل , با پیش فرض صفر                            |
//+------------------------------------------------------------------+
double GVGet(const string key)
  {
   if(!GlobalVariableCheck(key))
      return(0.0);
   return(GlobalVariableGet(key));
  }

//+------------------------------------------------------------------+
//| ریسک باز همه پوزیشن های این مجیک در همه نماد ها , حساب محور       |
//| پوزیشن بدون حد ضرر ریسک نامعلوم دارد , پس کل سقف مصرف شده حساب    |
//| می شود تا سقف سبد با حد ضرر گم شده دور زده نشود                   |
//+------------------------------------------------------------------+
double AcctRiskMoney(const ulong magic)
  {
   double total = 0.0;
   int    noSL  = 0;
   int    count = PositionsTotal();
   for(int i = 0; i < count; i++)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) != magic)
         continue;
      string sym = PositionGetString(POSITION_SYMBOL);
      double open = PositionGetDouble(POSITION_PRICE_OPEN);
      double sl   = PositionGetDouble(POSITION_SL);
      double vol  = PositionGetDouble(POSITION_VOLUME);
      if(sym == "" || vol <= 0.0)
         continue;
      if(sl <= 0.0)
        {
         noSL++;
         continue;
        }
      ENUM_POSITION_TYPE pt = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      ENUM_ORDER_TYPE type = (pt == POSITION_TYPE_BUY) ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
      double profit = 0.0;
      if(!OrderCalcProfit(type, sym, 1.0, open, sl, profit))
         continue;
      total += MathAbs(profit) * vol;
     }
   if(noSL > 0)
     {
      double eq = AccountInfoDouble(ACCOUNT_EQUITY);
      if(eq > total)
         total = eq;
     }
   return(total);
  }

//+------------------------------------------------------------------+
//| همگام سازی شمارنده های روزانه حساب محور                           |
//| با گذشت روز , تعداد معامله و زیان و ضرر پیوسته صفر می شوند        |
//+------------------------------------------------------------------+
void AcctDaySync()
  {
   string kDay  = AcctKey("DAY");
   long   today = (long)(TimeCurrent() / 86400);
   if(!GlobalVariableCheck(kDay))
     {
      GlobalVariableSet(kDay, (double)today);
      return;
     }
   if((long)GlobalVariableGet(kDay) == today)
      return;
   GlobalVariableSet(kDay, (double)today);
   GlobalVariableSet(AcctKey("TRD"), 0.0);
   GlobalVariableSet(AcctKey("PNL"), 0.0);
   GlobalVariableSet(AcctKey("CONS"), 0.0);
   GlobalVariableSet(AcctKey("LOCK"), 0.0);
  }

int AcctDayTrades()
  {
   AcctDaySync();
   return((int)GVGet(AcctKey("TRD")));
  }

void AcctTradeInc()
  {
   AcctDaySync();
   GlobalVariableSet(AcctKey("TRD"), GVGet(AcctKey("TRD")) + 1.0);
  }

double AcctDayPnL()
  {
   AcctDaySync();
   return(GVGet(AcctKey("PNL")));
  }

void AcctPnlAdd(const double net)
  {
   AcctDaySync();
   GlobalVariableSet(AcctKey("PNL"), GVGet(AcctKey("PNL")) + net);
  }

int AcctConsLosses()
  {
   AcctDaySync();
   return((int)GVGet(AcctKey("CONS")));
  }

void AcctConsSet(const int v)
  {
   AcctDaySync();
   GlobalVariableSet(AcctKey("CONS"), (double)v);
  }

bool AcctLocked()
  {
   AcctDaySync();
   return(GVGet(AcctKey("LOCK")) > 0.5);
  }

void AcctLockSet()
  {
   AcctDaySync();
   GlobalVariableSet(AcctKey("LOCK"), 1.0);
  }

//+------------------------------------------------------------------+
//| قله اکوییتی , پایدار بین ری استارت ها                             |
//+------------------------------------------------------------------+
void AcctPeakLoad()
  {
   double saved = GVGet(AcctKey("PEAK"));
   if(saved > g_peakEquity)
      g_peakEquity = saved;
  }

void AcctPeakSave(const double eq)
  {
   if(eq <= GVGet(AcctKey("PEAK")))
      return;
   GlobalVariableSet(AcctKey("PEAK"), eq);
  }

//+------------------------------------------------------------------+
//| نگهبان نمونه تکراری , همین نماد و همین اکسپرت روی چارت دیگر       |
//| دو نمونه روی یک نماد با یک مجیک , مدیریت پوزیشن را خراب می کند     |
//+------------------------------------------------------------------+
bool DupInstance()
  {
   if(!InpDupGuard)
      return(false);
   long   me     = ChartID();
   string myName = MQLInfoString(MQL_PROGRAM_NAME);
   if(myName == "")
      return(false);
   long cid = ChartFirst();
   while(cid >= 0)
     {
      if(cid != me)
        {
         if(ChartSymbol(cid) == _Symbol && ChartGetString(cid, CHART_EXPERT_NAME) == myName)
            return(true);
        }
      cid = ChartNext(cid);
     }
   return(false);
  }

//+------------------------------------------------------------------+
//| گرم کردن داده تایم فریم مرجع در بارگذاری                          |
//| تا در حالت سخت , نبود داده در بازگشایی بازار ورود سالم را نبندد   |
//+------------------------------------------------------------------+
void HtfWarmUp()
  {
   int need = InpSignalShift + 2;
   for(int i = 0; i < 100; i++)
     {
      if(BarsCalculated(g_htfH) >= need)
        {
         Print(RM_TAG, " گرم کردن داده مرجع انجام شد,تلاش=", i + 1);
         return;
        }
      Sleep(50);
     }
   Print(RM_TAG, " هشدار,داده مرجع در بارگذاری آماده نشد,در حالت سخت ورود تا آماده شدن داده بسته می ماند");
  }

//+------------------------------------------------------------------+
//| قفل مجوز , شماره حساب و تاریخ انقضا                              |
//+------------------------------------------------------------------+
bool LicenseOk()
  {
   long account = (long)AccountInfoInteger(ACCOUNT_LOGIN);
   if(account != RM_LIC_ACCOUNT  && account != RM_LIC_ACCOUNT2 && account != RM_LIC_ACCOUNT3 &&
      account != RM_LIC_ACCOUNT4 && account != RM_LIC_ACCOUNT5 && account != RM_LIC_ACCOUNT6 &&
      account != RM_LIC_ACCOUNT7 && account != RM_LIC_ACCOUNT8 && account != RM_LIC_ACCOUNT9 &&
      account != RM_LIC_ACCOUNT10)
     {
      Print(RM_TAG, " خطای مجوز,حساب غیرمجاز,شماره=", account);
      return(false);
     }
   if(TimeCurrent() > RM_LIC_EXPIRY)
     {
      Print(RM_TAG, " خطای مجوز,تاریخ انقضا گذشته است,پایان=",
            TimeToString(RM_LIC_EXPIRY, TIME_DATE));
      return(false);
     }
   return(true);
  }

//+------------------------------------------------------------------+
//| گِرد کردن قیمت به گام قیمت نماد                                  |
//+------------------------------------------------------------------+
double NormPrice(const double price)
  {
   double tick = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   if(tick <= 0.0)
      tick = _Point;
   double v = MathRound(price / tick) * tick;
   int digits = (int)SymbolInfoInteger(_Symbol, SYMBOL_DIGITS);
   return(NormalizeDouble(v, digits));
  }

//+------------------------------------------------------------------+
//| تعداد رقم مجاز حجم از روی گام حجم                                |
//+------------------------------------------------------------------+
int VolumeDigits(const double step)
  {
   for(int i = 0; i <= 3; i++)
     {
      double s = step * MathPow(10.0, (double)i);
      if(MathAbs(s - MathRound(s)) < 1e-8)
         return(i);
     }
   return(3);
  }

//+------------------------------------------------------------------+
//| گِرد کردن حجم به گام و کف و سقف مجاز نماد                        |
//+------------------------------------------------------------------+
double NormVolume(const double volume)
  {
   double vmin = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double vmax = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MAX);
   double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
   if(step <= 0.0)
      step = 0.01;
   double v = MathFloor(volume / step + 1e-8) * step;
   if(v < vmin)
      v = vmin;
   if(vmax > 0.0 && v > vmax)
      v = vmax;
   return(NormalizeDouble(v, VolumeDigits(step)));
  }

//+------------------------------------------------------------------+
//| اسپرد لحظه ای به پوینت                                           |
//+------------------------------------------------------------------+
double SpreadPoints()
  {
   double ask = SymbolInfoDouble(_Symbol, SYMBOL_ASK);
   double bid = SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(ask <= 0.0 || bid <= 0.0 || _Point <= 0.0)
      return(0.0);
   return((ask - bid) / _Point);
  }

//+------------------------------------------------------------------+
//| کمترین فاصله مجاز حد ضرر و حد سود از قیمت به قیمت                |
//+------------------------------------------------------------------+
double MinStopDistance()
  {
   double lvl  = (double)SymbolInfoInteger(_Symbol, SYMBOL_TRADE_STOPS_LEVEL) * _Point;
   double user = (double)InpMinStopPoints * _Point;
   double d    = MathMax(lvl, user);
   if(d < 2.0 * _Point)
      d = 2.0 * _Point;
   return(d);
  }

//+------------------------------------------------------------------+
//| ارزش یک کندل از اندیکاتور فیلتر روند                             |
//+------------------------------------------------------------------+
double EmaBuf(const int buffer, const int shift)
  {
   double a[1];
   if(CopyBuffer(g_emaH, buffer, shift, 1, a) != 1)
      return(EMPTY_VALUE);
   return(a[0]);
  }

//+------------------------------------------------------------------+
//| ارزش ATR از هندل داخلی اکسپرت                                    |
//+------------------------------------------------------------------+
double AtrAt(const int shift)
  {
   double a[1];
   if(CopyBuffer(g_atrH, 0, shift, 1, a) != 1)
      return(0.0);
   return(a[0]);
  }

//+------------------------------------------------------------------+
//| داده کندل کامل در یک شیفت                                        |
//+------------------------------------------------------------------+
bool BarRates(const int shift, MqlRates &rates)
  {
   MqlRates a[];
   ArraySetAsSeries(a, true);
   if(CopyRates(_Symbol, g_tf, shift, 1, a) != 1)
      return(false);
   rates = a[0];
   return(true);
  }

//+------------------------------------------------------------------+
//| کمینه کمترین ها در چند کندل اخیر                                 |
//+------------------------------------------------------------------+
double SwingLow(const int shift, const int count)
  {
   if(count < 1)
      return(EMPTY_VALUE);
   double a[];
   ArraySetAsSeries(a, true);
   if(CopyLow(_Symbol, g_tf, shift, count, a) != count)
      return(EMPTY_VALUE);
   int idx = ArrayMinimum(a, 0, count);
   if(idx < 0)
      return(EMPTY_VALUE);
   return(a[idx]);
  }

//+------------------------------------------------------------------+
//| بیشینه بیشترین ها در چند کندل اخیر                                |
//+------------------------------------------------------------------+
double SwingHigh(const int shift, const int count)
  {
   if(count < 1)
      return(EMPTY_VALUE);
   double a[];
   ArraySetAsSeries(a, true);
   if(CopyHigh(_Symbol, g_tf, shift, count, a) != count)
      return(EMPTY_VALUE);
   int idx = ArrayMaximum(a, 0, count);
   if(idx < 0)
      return(EMPTY_VALUE);
   return(a[idx]);
  }

//+------------------------------------------------------------------+
//| تایید جهت از تایم فریم مرجع                                      |
//| حالت محدوده , سیگنال تایم فریم مرجع باید با جهت یکی باشد          |
//| حالت ساده , فقط سمت قیمت نسبت به میانگین مرجع بررسی می شود         |
//+------------------------------------------------------------------+
bool HtfAllows(const int dir)
  {
   string mode = (InpMtfMode == MTF_VETO) ? "وتو" : "هم جهت";
   if(!InpUseMtfConfirm || InpMtfMode == MTF_OFF)
     {
      CondMsg("تایم مرجع", true, "", "خاموش");
      return(true);
     }
   string detail = "مرجع=" + PeriodTxt(InpHtfTF) + "," + mode;
   //--- حالت سخت , نبود هندل یا آماده نبودن داده , ورود را رد می کند
   if(InpFilterStrict)
     {
      if(g_htfH == INVALID_HANDLE)
        {
         CondMsg("تایم مرجع", false, detail + ",هندل در دسترس نیست,ورود در حالت سخت رد شد", "");
         return(false);
        }
      if(BarsCalculated(g_htfH) < (InpSignalShift + 2))
        {
         CondMsg("تایم مرجع", false, detail + ",داده آماده نیست,ورود در حالت سخت رد شد", "");
         return(false);
        }
     }
   if(dir == 0)
     {
      CondMsg("تایم مرجع", false, detail + ",جهت سیگنال صفر است", "");
      return(false);
     }
   if(g_htfH == INVALID_HANDLE)
     {
      CondMsg("تایم مرجع", true, detail + ",هندل در دسترس نیست,فیلتر نادیده گرفته شد", "");
      if(!g_htfWarned)
        {
         Print(RM_TAG," هشدار,هندل تایم فریم مرجع در دسترس نیست,تایید نادیده گرفته شد");
         g_htfWarned = true;
        }
      return(true);
     }
   int need = InpSignalShift + 2;
   if(BarsCalculated(g_htfH) < need)
     {
      CondMsg("تایم مرجع", true, detail + ",داده آماده نیست,فیلتر نادیده گرفته شد", "");
      return(true);
     }

   //--- حالت وتوی مخالف , فقط مخالفت کامل تایم بالاتر وتو می کند
   if(InpMtfMode == MTF_VETO)
     {
      if(InpMtfRequireZone)
        {
         double vsig[1];
         if(CopyBuffer(g_htfH, EMA_BUF_SIGNAL, InpSignalShift, 1, vsig) != 1)
           {
            CondMsg("تایم مرجع", !InpFilterStrict, detail + ",خواندن بافر ناموفق", "");
            return(!InpFilterStrict);
           }
         if(vsig[0] == EMPTY_VALUE)
           {
            CondMsg("تایم مرجع", !InpFilterStrict, detail + ",مقدار خالی", "");
            return(!InpFilterStrict);
           }
         int hsig = (int)vsig[0];
         if(InpReverseSignal)
            hsig = -hsig;
         bool ok = (hsig != -dir);
         CondMsg("تایم مرجع", ok, detail + ",وضعیت مرجع=" + IntegerToString(hsig), "");
         return(ok);
        }

      double vma[1];
      double vbuy[1];
      double vcl[1];
      if(CopyBuffer(g_htfH, EMA_BUF_MA, InpSignalShift, 1, vma) != 1 ||
         CopyBuffer(g_htfH, EMA_BUF_BUYLVL, InpSignalShift, 1, vbuy) != 1 ||
         CopyClose(_Symbol, InpHtfTF, InpSignalShift, 1, vcl) != 1)
        {
         CondMsg("تایم مرجع", !InpFilterStrict, detail + ",خواندن ناموفق", "");
         return(!InpFilterStrict);
        }
      if(vma[0] == EMPTY_VALUE || vbuy[0] == EMPTY_VALUE)
        {
         CondMsg("تایم مرجع", !InpFilterStrict, detail + ",مقدار خالی", "");
         return(!InpFilterStrict);
        }
      //--- فاصله تایم بالاتر بر حسب واحد ATR همان تایم فریم
      //--- خط حد خرید تایم بالاتر برابر میانگین به اضافه حداقل فاصله ضرب در ATR است
      double minDist = InpHtfMinDistATR;
      if(minDist <= 0.0)
         minDist = 1.0;
      double veto = (InpHtfVetoATR > 0.0) ? InpHtfVetoATR : minDist;
      double refAtr = (vbuy[0] - vma[0]) / minDist;
      if(refAtr <= 0.0)
        {
         CondMsg("تایم مرجع", !InpFilterStrict, detail + ",ATR مرجع نامعتبر", "");
         return(!InpFilterStrict);
        }
      double dist = (vcl[0] - vma[0]) / refAtr;
      bool ok = true;
      if(dir > 0 && dist <= -veto)
         ok = false;
      if(dir < 0 && dist >= veto)
         ok = false;
      CondMsg("تایم مرجع", ok, detail + StringFormat(",فاصله مرجع=%.2f ATR", dist), "");
      return(ok);
     }

   //--- حالت الزام هم جهتی , رفتار نسخه دو
   if(InpMtfRequireZone)
     {
      double sig[1];
      if(CopyBuffer(g_htfH, EMA_BUF_SIGNAL, InpSignalShift, 1, sig) != 1)
        {
         CondMsg("تایم مرجع", !InpFilterStrict, detail + ",خواندن بافر ناموفق", "");
         return(!InpFilterStrict);
        }
      if(sig[0] == EMPTY_VALUE)
        {
         CondMsg("تایم مرجع", !InpFilterStrict, detail + ",مقدار خالی", "");
         return(!InpFilterStrict);
        }
      int hsig = (int)sig[0];
      if(InpReverseSignal)
         hsig = -hsig;
      bool ok = (hsig == dir);
      CondMsg("تایم مرجع", ok, detail + ",وضعیت مرجع=" + IntegerToString(hsig), "");
      return(ok);
     }

   double ma[1];
   double cl[1];
   if(CopyBuffer(g_htfH, EMA_BUF_MA, InpSignalShift, 1, ma) != 1 ||
      CopyClose(_Symbol, InpHtfTF, InpSignalShift, 1, cl) != 1)
     {
      CondMsg("تایم مرجع", !InpFilterStrict, detail + ",خواندن ناموفق", "");
      return(!InpFilterStrict);
     }
   if(ma[0] == EMPTY_VALUE)
     {
      CondMsg("تایم مرجع", !InpFilterStrict, detail + ",میانگین مرجع خالی", "");
      return(!InpFilterStrict);
     }
   bool ok = (dir > 0) ? (cl[0] > ma[0]) : (cl[0] < ma[0]);
   CondMsg("تایم مرجع", ok, detail + ",قیمت " + (dir > 0 ? "بالای" : "زیر") + " میانگین مرجع", "");
   return(ok);
  }

bool SignalReady()
  {
   if(g_emaH == INVALID_HANDLE)
      return(false);
   int need = InpSignalShift + 2;
   if(BarsCalculated(g_emaH) < need)
      return(false);
   if(Bars(_Symbol, g_tf) < need + 1)
      return(false);
   return(true);
  }

//+------------------------------------------------------------------+
//| شمارش پوزیشن های خودمان بر پایه نماد و مجیک و نوع                |
//+------------------------------------------------------------------+
void CountOwn(const ulong magic, int &longs, int &shorts)
  {
   longs  = 0;
   shorts = 0;
   int total = PositionsTotal();
   for(int i = 0; i < total; i++)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) != magic)
         continue;
      if((ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE) == POSITION_TYPE_BUY)
         longs++;
      else
         shorts++;
     }
  }

//+------------------------------------------------------------------+
//| ریسک یک لات در فاصله ورود تا حد ضرر                              |
//+------------------------------------------------------------------+
double RiskPerLot(const bool isBuy, const double entry, const double stop)
  {
   if(entry <= 0.0 || stop <= 0.0 || entry == stop)
      return(0.0);
   double profit = 0.0;
   ENUM_ORDER_TYPE type = isBuy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   if(OrderCalcProfit(type, _Symbol, 1.0, entry, stop, profit))
     {
      double r = MathAbs(profit);
      if(r > 0.0)
         return(r);
     }
   double tickVal = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_VALUE);
   double tickSiz = SymbolInfoDouble(_Symbol, SYMBOL_TRADE_TICK_SIZE);
   if(tickVal > 0.0 && tickSiz > 0.0)
      return(MathAbs(entry - stop) / tickSiz * tickVal);
   return(0.0);
  }

//+------------------------------------------------------------------+
//| ریسک باز همه پوزیشن های خودمان به پول حساب                       |
//+------------------------------------------------------------------+
double OpenRiskMoney(const ulong magic)
  {
   double total = 0.0;
   int count = PositionsTotal();
   for(int i = 0; i < count; i++)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) != magic)
         continue;
      double open = PositionGetDouble(POSITION_PRICE_OPEN);
      double sl   = PositionGetDouble(POSITION_SL);
      double vol  = PositionGetDouble(POSITION_VOLUME);
      ENUM_POSITION_TYPE pt = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      if(sl <= 0.0)
         sl = pt == POSITION_TYPE_BUY ? BarRatesClose() - 0.0 : BarRatesClose() + 0.0;
      double perLot = RiskPerLot(pt == POSITION_TYPE_BUY, open, sl);
      if(perLot > 0.0)
         total += perLot * vol;
     }
   return(total);
  }

//+------------------------------------------------------------------+
//| قیمت بسته شدن آخرین کندل , میانبر                               |
//+------------------------------------------------------------------+
double BarRatesClose()
  {
   MqlRates r;
   if(!BarRates(0, r))
      return(0.0);
   return(r.close);
  }

//+------------------------------------------------------------------+
//| بازنشانی شمارنده های روزانه                                      |
//+------------------------------------------------------------------+
void RefreshDaily()
  {
   datetime now = TimeCurrent();
   int today = (int)(now / 86400);
   if(today != g_dayIndex)
     {
      g_dayIndex   = today;
      g_dayTrades  = 0;
      g_dayPnL     = 0.0;
      g_dayStartEq = AccountInfoDouble(ACCOUNT_EQUITY);
      g_riskLocked = false;
      g_consecLoss  = 0;
     }
  }

//+------------------------------------------------------------------+
//| کنترل مجوز معامله در ترمینال و حساب و نماد                       |
//+------------------------------------------------------------------+
bool TradePermitted()
  {
   string why = "";
   if(!TerminalInfoInteger(TERMINAL_TRADE_ALLOWED))
      why = "معامله در ترمینال مجاز نیست";
   else if(!AccountInfoInteger(ACCOUNT_TRADE_EXPERT))
      why = "معامله الگوریتمی در حساب مجاز نیست";
   else if(!AccountInfoInteger(ACCOUNT_TRADE_ALLOWED))
      why = "معامله در حساب مجاز نیست";
   else if(SymbolInfoInteger(_Symbol, SYMBOL_TRADE_MODE) != SYMBOL_TRADE_MODE_FULL)
      why = "حالت معامله نماد کامل نیست";
   if(why == "")
      return(true);

   CondMsg("اجازه ترمینال", false, why, "");
   if(InpVerbose)
     {
      datetime now = TimeCurrent();
      if(g_lastPermWarn == 0 || (now - g_lastPermWarn) >= 300)
        {
         g_lastPermWarn = now;
         Print(RM_TAG, " مانع معامله,", why, ",تا رفع مانع ورود انجام نمی شود");
        }
     }
   return(false);
  }

//+------------------------------------------------------------------+
//| کنترل فیلتر ساعت معاملاتی                                        |
//+------------------------------------------------------------------+
bool HourFilterOk()
  {
   if(!InpUseHourFilter)
     {
      CondMsg("ساعت", true, "", "خاموش");
      return(true);
     }
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   int start = InpHourStart;
   int end   = InpHourEnd;
   if(start == end)
     {
      CondMsg("ساعت", true, IntegerToString(dt.hour), "بازه صفر است,بدون قید");
      return(true);
     }
   bool ok = false;
   if(start < end)
      ok = (dt.hour >= start && dt.hour < end);
   else
      ok = (dt.hour >= start || dt.hour < end);
   CondMsg("ساعت", ok, IntegerToString(dt.hour), StringFormat("بازه=%d تا %d", start, end));
   return(ok);
  }

//+------------------------------------------------------------------+
//| کنترل فیلتر اسپرد                                                |
//+------------------------------------------------------------------+
bool DayFilterOk()
  {
   if(!InpUseDayFilter)
     {
      CondMsg("روز", true, "", "خاموش");
      return(true);
     }
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   int dow = dt.day_of_week;
   bool ok = false;
   if(dow >= 1 && dow <= 5)
     {
      int bit = 1 << (dow - 1);
      ok = ((InpDayMask & bit) != 0);
     }
   CondMsg("روز", ok, StringFormat("روز=%d", dow), StringFormat("ماسک=%d", InpDayMask));
   return(ok);
  }

//+------------------------------------------------------------------+
//| کنترل سقف نوسان , رد معامله در نوسان بسیار بالا                  |
//+------------------------------------------------------------------+
bool AtrCapOk()
  {
   if(!InpUseAtrCap || InpMaxAtrPoints <= 0)
     {
      CondMsg("ATR", true, "", "خاموش");
      return(true);
     }
   double atr = AtrAt(InpSignalShift);
   if(atr <= 0.0)
     {
      CondMsg("ATR", true, "نامعلوم", StringFormat("سقف=%d", InpMaxAtrPoints));
      return(true);
     }
   double atrPts = atr / _Point;
   bool ok = (atrPts <= (double)InpMaxAtrPoints);
   CondMsg("ATR", ok, DoubleToString(atrPts, 0),
           StringFormat("سقف=%d", InpMaxAtrPoints));
   return(ok);
  }

//+------------------------------------------------------------------+
//| کنترل فیلتر اسپرد                                                |
//+------------------------------------------------------------------+
bool SpreadOk()
  {
   if(!InpUseSpreadFilter)
     {
      CondMsg("اسپرد", true, "", "خاموش");
      return(true);
     }
   double sp = SpreadPoints();
   if(sp <= 0.0)
     {
      //--- اسپرد نامعلوم , در حالت سخت فیلتر رد می شود تا در شرایط نامطمئن ورود انجام نشود
      bool unknownOk = !InpFilterStrict;
      CondMsg("اسپرد", unknownOk, "نامعلوم", StringFormat("سقف=%d", InpMaxSpreadPoints));
      return(unknownOk);
     }
   bool ok = (sp <= (double)InpMaxSpreadPoints);
   CondMsg("اسپرد", ok, DoubleToString(sp, 0),
           StringFormat("سقف=%d", InpMaxSpreadPoints));
   return(ok);
  }

//+------------------------------------------------------------------+
//| کنترل بستن پیش از پایان هفته                                     |
//+------------------------------------------------------------------+
bool WeekendBlocked()
  {
   if(!InpCloseBeforeWeekend)
      return(false);
   MqlDateTime dt;
   TimeToStruct(TimeCurrent(), dt);
   if(dt.day_of_week == 5 && dt.hour >= InpFridayCloseHour)
      return(true);
   if(dt.day_of_week == 6)
      return(true);
   return(false);
  }

//+------------------------------------------------------------------+
//| کنترل سقف های ریسک روزانه و افت سرمایه                           |
//+------------------------------------------------------------------+
bool RiskLimitsOk()
  {
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   //--- شمارنده های روزانه , در حالت حساب محور از گلوبال واریابل خوانده می شود
   int    dayTrades = InpAcctDailyCap ? AcctDayTrades() : g_dayTrades;
   double dayPnL    = InpAcctDailyCap ? AcctDayPnL()    : g_dayPnL;
   int    consec    = InpAcctDailyCap ? AcctConsLosses() : g_consecLoss;
   bool   locked    = InpAcctDailyCap ? AcctLocked()     : g_riskLocked;
   if(equity <= 0.0)
     {
      CondMsg("ریسک روزانه", false, "موجودی حساب نامعتبر است", "");
      return(false);
     }

   //--- افت سرمایه از قله , قفل پایدار و مستقل از قفل روزانه
   if(g_ddLocked && InpDdLockCooldownHours > 0 && g_ddLockTime > 0 &&
      (TimeCurrent() - g_ddLockTime) >= (datetime)(InpDdLockCooldownHours * 3600))
     {
      g_ddLocked = false;
      g_peakEquity = equity;
      GlobalVariableSet(AcctKey("DDLOCK"), 0.0);
      GlobalVariableSet(AcctKey("DDTIME"), 0.0);
      GlobalVariableSet(AcctKey("PEAK"), equity);
      Print(RM_TAG, " آزادسازی قفل افت سرمایه,پس از ", InpDdLockCooldownHours,
            " ساعت,قله بازنشانی شد");
     }
   if(g_ddLocked)
     {
      CondMsg("ریسک روزانه", false, "قفل افت سرمایه از قله فعال است", "");
      return(false);
     }
   if(InpMaxDrawdownPct > 0.0 && g_peakEquity > 0.0)
     {
      double dd = (g_peakEquity - equity) / g_peakEquity * 100.0;
      if(dd >= InpMaxDrawdownPct)
        {
         CondMsg("ریسک روزانه", false, StringFormat("افت از قله=%.2f درصد", dd),
                 StringFormat("سقف=%.2f درصد", InpMaxDrawdownPct));
         Print(RM_TAG, " قفل ریسک,افت سرمایه از قله,مقدار=", DoubleToString(dd, 2),
               " درصد,سقف=", DoubleToString(InpMaxDrawdownPct, 2), " درصد");
         g_ddLocked = true;
         g_ddLockTime = TimeCurrent();
         GlobalVariableSet(AcctKey("DDTIME"), (double)g_ddLockTime);
         GlobalVariableSet(AcctKey("DDLOCK"), 1.0);
         return(false);
        }
     }

   //--- زیان روزانه
   if(InpMaxDailyLossPct > 0.0 && g_dayStartEq > 0.0 && dayPnL < 0.0)
     {
      double lossPct = (-dayPnL) / g_dayStartEq * 100.0;
      if(lossPct >= InpMaxDailyLossPct)
        {
         CondMsg("ریسک روزانه", false, StringFormat("زیان روزانه=%.2f درصد", lossPct),
                 StringFormat("سقف=%.2f درصد", InpMaxDailyLossPct));
         if(!locked)
            Print(RM_TAG, " قفل ریسک,زیان روزانه,مقدار=", DoubleToString(lossPct, 2),
                  " درصد,سقف=", DoubleToString(InpMaxDailyLossPct, 2), " درصد");
         if(InpAcctDailyCap)
            AcctLockSet();
         g_riskLocked = true;
         return(false);
        }
     }

   //--- سقف تعداد معامله روز
   if(InpMaxDailyTrades > 0 && dayTrades >= InpMaxDailyTrades)
     {
      CondMsg("ریسک روزانه", false, StringFormat("معامله امروز=%d", dayTrades),
              StringFormat("سقف=%d معامله", InpMaxDailyTrades));
      return(false);
     }

   //--- ضرر پشت سر هم
   if(InpMaxConsecLosses > 0 && consec >= InpMaxConsecLosses)
     {
      CondMsg("ریسک روزانه", false, StringFormat("ضرر پیوسته=%d", consec),
              StringFormat("سقف=%d ضرر", InpMaxConsecLosses));
      if(!locked)
         Print(RM_TAG, " قفل ریسک,ضرر پشت سر هم=", consec,
               ",سقف=", InpMaxConsecLosses);
      if(InpAcctDailyCap)
         AcctLockSet();
      g_riskLocked = true;
      return(false);
     }

   CondMsg("ریسک روزانه", true,
           StringFormat("معامله=%d,زیان=%.2f,پیوسته=%d",
                        dayTrades, dayPnL, consec),
           StringFormat("سقف=%d,%.2f%%,%d", InpMaxDailyTrades, InpMaxDailyLossPct, InpMaxConsecLosses));
   return(true);
  }

//+------------------------------------------------------------------+
//| نسبت رژیم نوسان , ATR کوتاه تقسیم بر ATR بلند , منفی یعنی نامعلوم  |
//+------------------------------------------------------------------+
double AtrRatioAt(const int shift)
  {
   if(g_atrShortH == INVALID_HANDLE || g_atrLongH == INVALID_HANDLE)
      return(-1.0);
   if(BarsCalculated(g_atrShortH) < shift + 2 || BarsCalculated(g_atrLongH) < shift + 2)
      return(-1.0);
   double a[1];
   double b[1];
   if(CopyBuffer(g_atrShortH, 0, shift, 1, a) != 1)
      return(-1.0);
   if(CopyBuffer(g_atrLongH, 0, shift, 1, b) != 1)
      return(-1.0);
   if(a[0] <= 0.0 || b[0] <= 0.0)
      return(-1.0);
   return(a[0] / b[0]);
  }

//+------------------------------------------------------------------+
//| کنترل فیلتر رژیم نوسان , رد ورود در نوسان بسیار بالاتر از معمول    |
//| منطق , نسبت ATR کوتاه به ATR بلند , بالاتر از سقف یعنی رژیم پرنوسان |
//+------------------------------------------------------------------+
bool RegimeOk()
  {
   if(!InpUseAtrRegime || InpAtrRegimeMaxRatio <= 0.0)
     {
      CondMsg("رژیم نوسان", true, "", "خاموش");
      return(true);
     }
   double ratio = AtrRatioAt(InpSignalShift);
   if(ratio < 0.0)
     {
      CondMsg("رژیم نوسان", !InpFilterStrict, "نامعلوم", "");
      return(!InpFilterStrict);
     }
   bool ok = (ratio <= InpAtrRegimeMaxRatio);
   CondMsg("رژیم نوسان", ok, StringFormat("%.2f", ratio),
           StringFormat("سقف=%.2f", InpAtrRegimeMaxRatio));
   return(ok);
  }


//+------------------------------------------------------------------+
//| شرط فاصله از میانگین , با پیام قبول یا رد و مقدار اندازه فاصله    |
//| در مسیر شکست فشردگی این شرط فقط گزارشی است و ورود را نمی بندد     |
//+------------------------------------------------------------------+
bool DistFilterOk(const int dir, const int shift, const double need, const bool soft, const bool allowLate)
  {
   double dist = EmaBuf(EMA_BUF_DIST, shift);
   if(dist == EMPTY_VALUE)
     {
      CondMsg("فاصله", !soft, "نامعلوم", StringFormat("حداقل=%.2f ATR", need));
      return(true);
     }
   double absDist = MathAbs(dist);
   bool   sideOk  = (dir > 0) ? (dist > 0.0) : (dist < 0.0);
   bool   ok      = (absDist >= need) && sideOk;
   //--- سقف فاصله , فیلتر ضد ورود دیرهنگام , در همه مسیرها بازدارنده است
   bool   late    = (InpMaxDistATR > 0.0 && absDist > InpMaxDistATR && !allowLate);
   CondMsg("فاصله", ok && !late,
           StringFormat("%.2f ATR,%s", absDist,
                        (dist > 0.0 ? "بالا" : "زیر")),
           (InpMaxDistATR > 0.0
            ? StringFormat("حداقل=%.2f,سقف=%.2f", need, InpMaxDistATR)
            : StringFormat("حداقل=%.2f", need)));
   if(late)
      return(false);
   if(soft)
      return(true);
   return(ok);
  }

//+------------------------------------------------------------------+
//| ساخت حد ضرر و حد سود , پیش از گِرد کردن نهایی                    |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| شیب میانگین بر حسب ATR , مثبت یعنی روند صعودی و منفی یعنی نزولی   |
//| مقدار خالی یعنی داده برای محاسبه کافی نیست                        |
//+------------------------------------------------------------------+
double TrendSlopeATR(const int shift, const int bars)
  {
   if(bars < 2)
      return(EMPTY_VALUE);
   double maNow  = EmaBuf(EMA_BUF_MA, shift);
   double maPast = EmaBuf(EMA_BUF_MA, shift + bars);
   double atr    = AtrAt(shift);
   if(maNow == EMPTY_VALUE || maPast == EMPTY_VALUE || atr <= 0.0)
      return(EMPTY_VALUE);
   return((maNow - maPast) / atr);
  }

//+------------------------------------------------------------------+
//| گیت جهت روند , در روند قوی فقط ورود هم جهت روند اجازه دارد        |
//| ریشه زیان ها , ورود خلاف روند صعودی از مسیر بازگشت به میانگین بود  |
//+------------------------------------------------------------------+
bool TrendGateOk(const int dir, const int shift)
  {
   if(!InpUseTrendGate || InpTrendGateATR <= 0.0)
     {
      CondMsg("گیت روند", true, "", "خاموش");
      return(true);
     }
   int bars = InpTrendGateBars;
   if(bars < 2)
      bars = 2;
   double slope = TrendSlopeATR(shift, bars);
   if(slope == EMPTY_VALUE)
     {
      CondMsg("گیت روند", !InpFilterStrict, "نامعلوم", "");
      return(!InpFilterStrict);
     }
   int trend = 0;
   if(slope >= InpTrendGateATR)
      trend = 1;
   else if(slope <= -InpTrendGateATR)
      trend = -1;
   bool ok = true;
   if(trend != 0 && !InpTrendGateAllowCounter && dir != trend)
      ok = false;
   CondMsg("گیت روند", ok,
           StringFormat("شیب=%.2f ATR,روند=%s,جهت=%s", slope,
                        (trend > 0 ? "صعودی" : (trend < 0 ? "نزولی" : "بی روند")),
                        (dir > 0 ? "خرید" : "فروش")),
           StringFormat("آستانه=%.2f,پنجره=%d", InpTrendGateATR, bars));
   return(ok);
  }

//+------------------------------------------------------------------+
//| ثبت استاپ در حافظه کوتاه , برای قفل تکرار هم جهت                  |
//+------------------------------------------------------------------+
void StopMemAdd(const int dir)
  {
   int n = ArraySize(g_stopTime);
   if(n <= 0 || dir == 0)
      return;
   for(int i = n - 1; i > 0; i--)
     {
      g_stopTime[i] = g_stopTime[i - 1];
      g_stopDir[i]  = g_stopDir[i - 1];
     }
   g_stopTime[0] = iTime(_Symbol, g_tf, 0);
   g_stopDir[0]  = dir;
  }

//+------------------------------------------------------------------+
//| قفل تکرار هم جهت , پس از چند استاپ هم جهت در پنجره زمانی          |
//| ورود دوباره در همان جهت بسته می شود تا موج مخالف تمام شود         |
//+------------------------------------------------------------------+
bool StopLockOk(const int dir)
  {
   if(!InpUseStopLock || InpStopLockCount <= 0)
     {
      CondMsg("قفل تکرار", true, "", "خاموش");
      return(true);
     }
   int bars = InpStopLockBars;
   if(bars < 1)
      bars = 1;
   int cnt = 0;
   int n   = ArraySize(g_stopTime);
   for(int i = 0; i < n; i++)
     {
      if(g_stopTime[i] <= 0 || g_stopDir[i] != dir)
         continue;
      int since = iBarShift(_Symbol, g_tf, g_stopTime[i], false);
      if(since >= 0 && since < bars)
         cnt++;
     }
   bool ok = (cnt < InpStopLockCount);
   CondMsg("قفل تکرار", ok,
           StringFormat("استاپ هم جهت=%d,جهت=%s", cnt, (dir > 0 ? "خرید" : "فروش")),
           StringFormat("سقف=%d,پنجره=%d", InpStopLockCount, bars));
   return(ok);
  }

bool BuildStops(const bool isBuy, const int shift, const double entry,
                double &sl, double &tp, double &atr)
  {
   atr = AtrAt(shift);
   if(atr <= 0.0)
     {
      if(InpVerbose)
         Print(RM_TAG, " ATR نامعتبر است,ورود انجام نشد");
      return(false);
     }

   sl = 0.0;
   if(InpSlMode == SL_BY_ATR)
      sl = isBuy ? entry - InpSlAtrMult * atr : entry + InpSlAtrMult * atr;
   else
      if(InpSlMode == SL_BY_SWING)
        {
         double sw = isBuy ? SwingLow(shift, InpSwingBars) : SwingHigh(shift, InpSwingBars);
         if(sw == EMPTY_VALUE)
            return(false);
         sl = isBuy ? sw - InpSlBufferATR * atr : sw + InpSlBufferATR * atr;
        }
      else
        {
         double lvl = isBuy ? EmaBuf(EMA_BUF_SELLLVL, shift) : EmaBuf(EMA_BUF_BUYLVL, shift);
         double ma  = EmaBuf(EMA_BUF_MA, shift);
         if(lvl == EMPTY_VALUE || ma == EMPTY_VALUE)
            return(false);
         sl = isBuy ? MathMin(lvl, ma) - InpSlBufferATR * atr
                     : MathMax(lvl, ma) + InpSlBufferATR * atr;
        }

   double dist = MathAbs(entry - sl);
   if(dist <= 0.0)
      return(false);

   if(InpMaxSlPoints > 0 && dist / _Point > (double)InpMaxSlPoints)
     {
      if(InpVerbose)
         Print(RM_TAG, " فاصله حد ضرر بیش از سقف است,فاصله=",
               DoubleToString(dist / _Point, 0), ",سقف=", InpMaxSlPoints);
      return(false);
     }

   //--- حد سود , سه روش , نسبت ثابت , ضریب ATR , سطح ساختاری
   if(InpTpMode == TP_BY_RR)
     {
      //--- کف نسبت پاداش به ریسک , تا حد سود از کف مجاز پایین تر نرود
      double rrFix = InpTpRR;
      if(InpMinRR > 0.0 && rrFix < InpMinRR)
         rrFix = InpMinRR;
      tp = isBuy ? entry + rrFix * dist : entry - rrFix * dist;
     }
   else
      if(InpTpMode == TP_BY_ATR)
         tp = isBuy ? entry + InpTpAtrMult * atr : entry - InpTpAtrMult * atr;
      else
        {
         //--- نزدیکترین سطح ساختاری , بیشینه یا کمینه نوسان اخیر
         int bars = InpBoxBars;
         if(bars < 10)
            bars = 10;
         double lvl = isBuy ? SwingHigh(shift + 1, bars) : SwingLow(shift + 1, bars);
         double rr  = InpTpRR;
         if(lvl != EMPTY_VALUE)
           {
            double target = isBuy ? lvl - InpStructTpBufferATR * atr
                                  : lvl + InpStructTpBufferATR * atr;
            double raw = (isBuy ? target - entry : entry - target) / dist;
            rr = raw;
           }
         if(rr > InpStructTpMaxRR)
            rr = InpStructTpMaxRR;
         if(InpMinRR > 0.0 && rr < InpMinRR)
            rr = InpMinRR;
         if(rr <= 0.0)
            rr = InpTpRR;
         tp = isBuy ? entry + rr * dist : entry - rr * dist;
        }

   //--- سقف فاصله حد سود بر حسب ATR , تا هدف از دسترس خارج نشود
   if(InpTpMaxAtrMult > 0.0 && atr > 0.0)
     {
      double capDist = InpTpMaxAtrMult * atr;
      double curDist = MathAbs(tp - entry);
      if(curDist > capDist)
         tp = isBuy ? entry + capDist : entry - capDist;
     }

   sl = NormPrice(sl);
   tp = NormPrice(tp);

   double minDist = MinStopDistance();
   if(isBuy)
     {
      if(entry - sl < minDist)
         sl = NormPrice(entry - minDist);
      if(tp - entry < minDist)
         tp = NormPrice(entry + minDist);
     }
   else
     {
      if(sl - entry < minDist)
         sl = NormPrice(entry + minDist);
      if(entry - tp < minDist)
         tp = NormPrice(entry - minDist);
     }

   return(true);
  }

//+------------------------------------------------------------------+
//| محاسبه حجم مجاز بر پایه ریسک                                     |
//+------------------------------------------------------------------+
double CalcVolume(const bool isBuy, const double entry, const double sl,
                  double &riskMoney, double &riskPerLotOut)
  {
   riskMoney     = 0.0;
   riskPerLotOut = 0.0;

   if(InpLotMode == LOT_FIXED)
     {
      double v = NormVolume(InpFixedLot);
      riskPerLotOut = RiskPerLot(isBuy, entry, sl);
      riskMoney = riskPerLotOut * v;
      return(v);
     }

   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   if(equity <= 0.0)
      return(0.0);

   double riskPct = InpRiskPercent;
   if(InpMaxRiskPercent > 0.0 && riskPct > InpMaxRiskPercent)
      riskPct = InpMaxRiskPercent;
   if(riskPct <= 0.0)
      return(0.0);

   double perLot = RiskPerLot(isBuy, entry, sl);
   if(perLot <= 0.0)
     {
      Print(RM_TAG, " خطا,ارزش ریسک هر لات صفر شد");
      return(0.0);
     }
   riskPerLotOut = perLot;

   double money = equity * riskPct / 100.0;
   double vol   = money / perLot;
   double volN  = NormVolume(vol);
   double vmin  = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
   double cap   = equity * InpMaxRiskPercent / 100.0;

   if(volN * perLot > cap && cap > 0.0 && vmin * perLot > cap)
     {
      double needEq = (InpMaxRiskPercent > 0.0) ? vmin * perLot * 100.0 / InpMaxRiskPercent : 0.0;
      //--- اگر رواداری مجاز باشد , حداقل لات با هشدار پذیرفته می شود , وگرنه مثل قبل رد می شود
      if(InpMinLotRiskTolPct > 0.0 && vmin * perLot <= cap * (1.0 + InpMinLotRiskTolPct / 100.0))
        {
         Print(RM_TAG, " هشدار,حداقل لات با رواداری پذیرفته شد,ریسک=", DoubleToString(vmin * perLot, 2),
               ",سقف=", DoubleToString(cap, 2),
               ",رواداری=", DoubleToString(InpMinLotRiskTolPct, 2), "%");
         riskMoney = vmin * perLot;
         return(NormVolume(vmin));
        }
      Print(RM_TAG, " رد لات,ریسک حداقل لات=", DoubleToString(vmin * perLot, 2),
            ",سقف=", DoubleToString(cap, 2),
            ",موجودی لازم=", DoubleToString(needEq, 0),
            ",موجودی=", DoubleToString(equity, 0));
      return(0.0);
     }

   riskMoney = volN * perLot;
   return(volN);
  }

//+------------------------------------------------------------------+
//| کنترل حاشیه آزاد پس از باز کردن پوزیشن                            |
//+------------------------------------------------------------------+
bool MarginOk(const bool isBuy, const double volume, const double price)
  {
   double margin = 0.0;
   ENUM_ORDER_TYPE type = isBuy ? ORDER_TYPE_BUY : ORDER_TYPE_SELL;
   if(!OrderCalcMargin(type, _Symbol, volume, price, margin))
     {
      CondMsg("حاشیه آزاد", false, "محاسبه مارجین ناموفق است", "");
      return(false);
     }
   double freeMargin = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   double buffer = freeMargin * InpMarginBufferPct / 100.0;
   bool   ok     = !(margin + buffer > freeMargin);
   CondMsg("حاشیه آزاد", ok,
           StringFormat("لازم=%.2f,آزاد=%.2f,حجم=%.2f", margin, freeMargin, volume),
           StringFormat("بافر=%.0f%%", InpMarginBufferPct));
   return(ok);
  }

//+------------------------------------------------------------------+
//| نتیجه موفق معامله                                                |
//+------------------------------------------------------------------+
bool ResultOk(const uint code)
  {
   return(code == TRADE_RETCODE_DONE || code == TRADE_RETCODE_PLACED ||
          code == TRADE_RETCODE_DONE_PARTIAL);
  }

//+------------------------------------------------------------------+
//| ارسال سفارش بازار با حد ضرر و حد سود                             |
//+------------------------------------------------------------------+
bool OpenTrade(const bool isBuy, const int shift, const string reason)
  {
   double atr = 0.0;
   double sl  = 0.0;
   double tp  = 0.0;
   double entry = isBuy ? SymbolInfoDouble(_Symbol, SYMBOL_ASK)
                        : SymbolInfoDouble(_Symbol, SYMBOL_BID);
   if(entry <= 0.0)
      return(false);

   if(!BuildStops(isBuy, shift, entry, sl, tp, atr))
      return(false);

   double rr = 0.0;
   double slDist = MathAbs(entry - sl);
   double tpDist = MathAbs(tp - entry);
   if(slDist > 0.0)
      rr = tpDist / slDist;
   bool rrOk = true;
   if(InpMinRR > 0.0 && rr < InpMinRR)
      rrOk = false;
   CondMsg("نسبت سود", rrOk,
           StringFormat("نسبت=%.2f,ضرر=%.0f,سود=%.0f",
                        rr, slDist / _Point, tpDist / _Point),
           StringFormat("حداقل=%.2f", InpMinRR));
   if(!rrOk)
      return(false);

   double riskMoney = 0.0;
   double perLot    = 0.0;
   double vol = CalcVolume(isBuy, entry, sl, riskMoney, perLot);
   if(vol <= 0.0)
      return(false);

   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   if(InpMaxOpenRiskPct > 0.0)
     {
      //--- در حالت حساب محور , ریسک همه پوزیشن های این مجیک در همه نماد ها جمع می شود
      double openRisk = InpAcctRiskCap ? AcctRiskMoney((ulong)InpMagic)
                                       : OpenRiskMoney((ulong)InpMagic);
      bool   riskOk   = ((openRisk + riskMoney) <= equity * InpMaxOpenRiskPct / 100.0);
      CondMsg("سقف ریسک باز", riskOk,
              StringFormat("ریسک باز=%.2f,ریسک تازه=%.2f", openRisk, riskMoney),
              StringFormat("سقف=%.2f", equity * InpMaxOpenRiskPct / 100.0));
      if(!riskOk)
         return(false);
     }

   if(!MarginOk(isBuy, vol, entry))
      return(false);

   g_trade.SetExpertMagicNumber((ulong)InpMagic);
   g_trade.SetDeviationInPoints((ulong)InpDeviationPoints);

   //--- کامنت سفارش انگلیسی و با برچسب نسخه , برای تفکیک معاملات نسخه شش و هشت در هیستوری حساب
   string note = InpComment + "-" + RM_VER_TAG + "-" + (isBuy ? "Buy" : "Sell");
   bool sent = isBuy ? g_trade.Buy(vol, _Symbol, 0.0, sl, tp, note)
                     : g_trade.Sell(vol, _Symbol, 0.0, sl, tp, note);

   uint code = g_trade.ResultRetcode();
   if(!sent || !ResultOk(code))
     {
      Print(RM_TAG, " خطای ارسال سفارش,کد=", code, ",توضیح=", g_trade.ResultComment());
      return(false);
     }

   g_dayTrades++;
   if(InpAcctDailyCap)
      AcctTradeInc();
   Print(RM_TAG, " ورود,جهت=", isBuy ? "خرید" : "فروش",
         ",حجم=", DoubleToString(vol, 2),
         ",قیمت=", DoubleToString(entry, _Digits),
         ",ضرر=", DoubleToString(sl, _Digits),
         ",سود=", DoubleToString(tp, _Digits),
         ",نسبت=", DoubleToString(rr, 2),
         ",ریسک=", DoubleToString(riskMoney, 2));

   //--- ثبت حد ضرر اولیه پوزیشن تازه , تا پس از ری استارت هم در دسترس باشد
   ulong ntk = NewestTicket(isBuy);
   if(ntk > 0)
      IslSave(ntk, sl);
   return(true);
  }

//+------------------------------------------------------------------+
//| بستن پوزیشن مشخص                                                 |
//+------------------------------------------------------------------+
bool ClosePosition(const ulong ticket, const string reason)
  {
   if(!g_trade.PositionClose(ticket))
     {
      Print(RM_TAG, " خطای بستن پوزیشن,تیکت=", ticket,
            ",کد=", g_trade.ResultRetcode(), ",توضیح=", g_trade.ResultComment());
      return(false);
     }
   Print(RM_TAG, " پوزیشن بسته شد,تیکت=", ticket, ",دلیل=", reason);
   return(true);
  }

//+------------------------------------------------------------------+
//| هنرپوش کردن دفتر حد ضرر اولیه پوزیشن ها                          |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| حد ضرر اولیه از تاریخچه سفارش ورود پوزیشن                         |
//| پس از پاک شدن دفتر و حافظه , این تنها منبع قطعی و بازتولیدپذیر است |
//+------------------------------------------------------------------+
double InitSlFromHistory(const ulong posTicket)
  {
   if(posTicket == 0)
      return(0.0);
   if(!HistorySelectByPosition(posTicket))
      return(0.0);
   double best = 0.0;
   int total = HistoryOrdersTotal();
   for(int i = 0; i < total; i++)
     {
      ulong ot = HistoryOrderGetTicket(i);
      if(ot == 0)
         continue;
      if((ulong)HistoryOrderGetInteger(ot, ORDER_POSITION_ID) != posTicket)
         continue;
      long st = HistoryOrderGetInteger(ot, ORDER_STATE);
      if(st != ORDER_STATE_FILLED && st != ORDER_STATE_PARTIAL)
         continue;
      double hsl = HistoryOrderGetDouble(ot, ORDER_SL);
      if(hsl > 0.0)
        {
         best = hsl;
         break;
        }
     }
   //--- بازگرداندن انتخاب تاریخچه به بازه باز , تا رفتار بقیه کد تغییر نکند
   HistorySelect(0, TimeCurrent() + 60);
   return(best);
  }

//+------------------------------------------------------------------+
//| هنرپوش کردن دفتر حد ضرر اولیه پوزیشن ها                          |
//+------------------------------------------------------------------+
void SyncRegistry()
  {
   ulong oldT[RM_MAX_POS];
   double oldSL[RM_MAX_POS];
   int oldN = g_posCount;
   for(int i = 0; i < oldN; i++)
     {
      oldT[i]  = g_posTicket[i];
      oldSL[i] = g_posInitSL[i];
     }

   int newN = 0;
   int total = PositionsTotal();
   for(int i = 0; i < total && newN < RM_MAX_POS; i++)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) != (ulong)InpMagic)
         continue;

      double open = PositionGetDouble(POSITION_PRICE_OPEN);
      double sl   = PositionGetDouble(POSITION_SL);

      //--- حد ضرر اولیه , نخست از دفتر قبلی , سپس از حافظه متغیر سراسری ترمینال
      double keep  = 0.0;
      bool   known = false;
      for(int j = 0; j < oldN; j++)
        {
         if(oldT[j] == tk && oldSL[j] > 0.0)
           {
            keep  = oldSL[j];
            known = true;
            break;
           }
        }
      if(!known)
        {
         keep = IslLoad(tk);
         if(keep > 0.0)
            known = true;
        }

      //--- اگر در دفتر و حافظه نبود , حد ضرر جاری پوزیشن مبنا گرفته می شود
      if(!known)
        {
         keep = InitSlFromHistory(tk);
         if(keep > 0.0)
           {
            known = true;
            Print(RM_TAG, " حد ضرر اولیه از تاریخچه بازیابی شد,تیکت=", tk,
                  ",ضرر=", DoubleToString(keep, _Digits));
           }
        }

      if(!known && sl > 0.0 && MathAbs(open - sl) > 0.0)
        {
         keep  = sl;
         known = true;
         if(InpVerbose)
            Print(RM_TAG, " هشدار,حد ضرر اولیه از حد ضرر جاری پوزیشن خوانده شد,تیکت=", tk);
        }

      //--- اگر حد ضرر اولیه در دسترس نبود , از فاصله ATR بازسازی می شود
      //--- این کار از صفر شدن فاصله ریسک و خاموش شدن دائمی مدیریت جلوگیری می کند
      if(!known)
        {
         double atr  = AtrAt(InpSignalShift);
         double dist = (atr > 0.0) ? InpSlAtrMult * atr : MathAbs(open - sl);
         if(dist <= 0.0)
            dist = MathAbs(open) * 0.001;
         if(dist > 0.0)
           {
            ENUM_POSITION_TYPE pt = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
            keep  = (pt == POSITION_TYPE_BUY) ? open - dist : open + dist;
            known = true;
            if(InpVerbose)
               Print(RM_TAG, " هشدار,حد ضرر اولیه نبود,از ATR بازسازی شد,تیکت=", tk,
                     ",فاصله=", DoubleToString(dist / _Point, 0));
           }
        }

      g_posTicket[newN] = tk;
      g_posInitSL[newN] = keep;
      if(keep > 0.0)
         IslSave(tk, keep);
      newN++;
     }
   g_posCount = newN;

   //--- پاک کردن حافظه تیکت هایی که دیگر باز نیستند
   for(int i = 0; i < oldN; i++)
     {
      bool alive = false;
      for(int j = 0; j < newN; j++)
         if(g_posTicket[j] == oldT[i])
           {
            alive = true;
            break;
           }
      if(!alive)
         IslDelete(oldT[i]);
     }
  }

//+------------------------------------------------------------------+
//| مدیریت پوزیشن باز , سربه سر و تریلینگ                            |
//+------------------------------------------------------------------+
int PtSlot(const ulong ticket, bool &isNew)
  {
   isNew = false;
   for(int i = 0; i < RM_MAX_POS; i++)
      if(g_ptTicket[i] == ticket)
         return(i);
   int slot = g_ptNext % RM_MAX_POS;
   g_ptNext++;
   g_ptTicket[slot]  = ticket;
   g_ptPartial[slot] = false;
   g_ptOpen[slot]    = TimeCurrent();
   isNew = true;
   return(slot);
  }

//+------------------------------------------------------------------+
//| عمر پوزیشن به ثانیه , با حذف شنبه و یکشنبه تقویمی سرور             |
//+------------------------------------------------------------------+
double HeldTradingSec(const datetime tFrom, const datetime tTo)
  {
   if(tTo <= tFrom)
      return(0.0);
   double total = (double)(tTo - tFrom);
   if(!InpTimeExitSkipWknd)
      return(total);
   datetime d = tFrom - (datetime)((long)tFrom % 86400);
   while(d < tTo)
     {
      MqlDateTime dt;
      TimeToStruct(d, dt);
      if(dt.day_of_week == 6 || dt.day_of_week == 0)
        {
         datetime a = (d > tFrom) ? d : tFrom;
         datetime b = (d + 86400 < tTo) ? (datetime)(d + 86400) : tTo;
         if(b > a)
            total -= (double)(b - a);
        }
      d += 86400;
     }
   if(total < 0.0)
      total = 0.0;
   return(total);
  }

//+------------------------------------------------------------------+
//| مدیریت پوزیشن باز , سربه سر و تریلینگ و بستن پله ای و خروج زمانی |
//+------------------------------------------------------------------+
void ManagePositions()
  {
   if(!InpUseBreakeven && !InpUseTrailing && !InpPartialClose && !InpTimeExit)
      return;

   datetime now = TimeCurrent();
   if(InpManageSec > 0 && (now - g_lastManage) < InpManageSec)
      return;
   g_lastManage = now;

   SyncRegistry();
   if(g_posCount <= 0)
      return;

   double atr = AtrAt(InpSignalShift);
   double minDist = MinStopDistance();

   for(int i = 0; i < g_posCount; i++)
     {
      ulong tk = g_posTicket[i];
      if(tk == 0)
         continue;
      if(!PositionSelectByTicket(tk))
         continue;

      ENUM_POSITION_TYPE pt = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      double open  = PositionGetDouble(POSITION_PRICE_OPEN);
      double sl    = PositionGetDouble(POSITION_SL);
      double tp    = PositionGetDouble(POSITION_TP);
      double initSL= g_posInitSL[i];
      double riskDist = 0.0;
      if(initSL > 0.0)
         riskDist = MathAbs(open - initSL);
      if(riskDist <= 0.0 && atr > 0.0)
        {
         //--- بازسازی فاصله ریسک از ATR , تا مدیریت پوزیشن هیچ گاه برای همیشه خاموش نشود
         riskDist = InpSlAtrMult * atr;
         initSL   = (pt == POSITION_TYPE_BUY) ? open - riskDist : open + riskDist;
         g_posInitSL[i] = initSL;
         IslSave(tk, initSL);
         if(InpVerbose)
            Print(RM_TAG, " هشدار,فاصله ریسک نامعتبر,از ATR بازسازی شد,تیکت=", tk,
                  ",فاصله=", DoubleToString(riskDist / _Point, 0));
        }
      if(riskDist <= 0.0)
         continue;

      bool isBuy = pt == POSITION_TYPE_BUY;
      double price = isBuy ? SymbolInfoDouble(_Symbol, SYMBOL_BID)
                           : SymbolInfoDouble(_Symbol, SYMBOL_ASK);
      if(price <= 0.0)
         continue;
      double gain = isBuy ? price - open : open - price;

      bool slotNew = false;
      int slot = PtSlot(tk, slotNew);
      if(slotNew)
        {
         g_ptOpen[slot]    = (datetime)PositionGetInteger(POSITION_TIME);
         g_ptPartial[slot] = false;
        }

      //--- خروج زمانی دو مرحله ای , پایه دقیقه یا کندل , بستن سریع تر در سود
      if(InpTimeExit)
        {
         double heldSec  = HeldTradingSec(g_ptOpen[slot], TimeCurrent());
         double limitSec = 0.0;
         if(InpTimeExitMinutes > 0)
            limitSec = (double)InpTimeExitMinutes * 60.0;
         else
            if(InpTimeExitBars > 0)
               limitSec = (double)InpTimeExitBars * (double)PeriodSeconds(g_tf);
         if(limitSec > 0.0 && heldSec > 0.0)
           {
            double softSec = limitSec * InpTimeExitSoftPct / 100.0;
            //--- خروج نرم , پیش از پایان عمر , وقتی سود در حد قابل قبول است
            if(heldSec >= softSec && gain >= InpTimeExitMinR * riskDist)
              {
               Print(RM_TAG, " خروج زمانی نرم,تیکت=", tk,
                     ",عمر=", (int)(heldSec / 60.0), " دقیقه",
                     ",سود=", DoubleToString(gain / riskDist, 2), "R");
               ClosePosition(tk, "خروج زمانی با سود");
               continue;
              }
            //--- خروج سخت , پایان عمر , اگر سود به حد نرم نرسیده باشد
            if(heldSec >= limitSec)
              {
               Print(RM_TAG, " خروج زمانی سخت,تیکت=", tk,
                     ",عمر=", (int)(heldSec / 60.0), " دقیقه",
                     ",سود=", DoubleToString(gain / riskDist, 2), "R");
               ClosePosition(tk, "خروج زمانی");
               continue;
              }
           }
        }

      //--- بستن پله ای در آستانه ریسک
      if(InpPartialClose && !g_ptPartial[slot] && gain >= InpPartialAtR * riskDist)
        {
         double vol  = PositionGetDouble(POSITION_VOLUME);
         double step = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_STEP);
         double vmin = SymbolInfoDouble(_Symbol, SYMBOL_VOLUME_MIN);
         if(step <= 0.0)
            step = 0.01;
         double part = MathFloor(vol * InpPartialPct / 100.0 / step + 1e-8) * step;
         if(part >= vmin && (vol - part) >= vmin)
           {
            if(g_trade.PositionClosePartial(tk, part))
              {
               g_ptPartial[slot] = true;
               Print(RM_TAG, " بستن پله ای انجام شد,تیکت=", tk,
                     ",حجم بسته شده=", DoubleToString(part, 2));
              }
           }
         else
            g_ptPartial[slot] = true;
        }

      double newSL = sl;

      bool beTrigger = InpUseBreakeven && gain >= InpBreakevenR * riskDist;
      if(InpPartialClose && InpPartialToBE && g_ptPartial[slot])
         beTrigger = true;

      if(beTrigger)
        {
         //--- قفل سربه سر , بیشینه سه مقدار , کف پوینتی , یک و نیم برابر اسپرد , و یک دهم ریسک
         double lockPts = (double)InpBreakevenLockPts;
         if(lockPts < 0.0)
            lockPts = 0.0;
         double lockSpread = 1.5 * SpreadPoints();
         double lockRisk   = InpBreakevenLockR * riskDist / _Point;
         double lockUse    = MathMax(lockPts, MathMax(lockSpread, lockRisk));
         double lockPrice  = lockUse * _Point;
         if(lockPrice < minDist)
            lockPrice = minDist;
         double be = isBuy ? open + lockPrice : open - lockPrice;
         if(isBuy && (sl <= 0.0 || be > sl + 1e-8))
            newSL = be;
         if(!isBuy && (sl <= 0.0 || be < sl - 1e-8))
            newSL = be;
        }

      if(InpUseTrailing && atr > 0.0 && gain >= InpTrailStartR * riskDist)
        {
         //--- تریلینگ پله ای فزاینده , هرچه سود بیشتر , فاصله قفل کمتر و استاپ تندتر
         double gainR = gain / riskDist;
         double span  = InpTrailTightenAtR - InpTrailStartR;
         double prog  = (span > 0.0) ? (gainR - InpTrailStartR) / span : 1.0;
         if(prog < 0.0)
            prog = 0.0;
         if(prog > 1.0)
            prog = 1.0;
         double gap   = InpTrailLockGapR - (InpTrailLockGapR - InpTrailLockGapMinR) * prog;
         double lockR = gainR - gap;
         double mult  = InpTrailAtrMult - (InpTrailAtrMult - InpTrailAtrMultMin) * prog;
         double candA = isBuy ? price - mult * atr : price + mult * atr;
         double tr    = candA;
         if(lockR > 0.0)
           {
            double candR = isBuy ? open + lockR * riskDist : open - lockR * riskDist;
            tr = isBuy ? MathMax(candR, candA) : MathMin(candR, candA);
           }
         if(isBuy && (newSL <= 0.0 || tr > newSL))
            newSL = tr;
         if(!isBuy && (newSL <= 0.0 || tr < newSL))
            newSL = tr;
        }

      if(newSL <= 0.0)
         continue;
      if(sl > 0.0 && MathAbs(newSL - sl) / _Point < (double)InpTrailStepPoints)
         continue;

      newSL = NormPrice(newSL);
      if(isBuy)
        {
         if(newSL >= price - minDist)
            continue;
         if(sl > 0.0 && newSL <= sl)
            continue;
        }
      else
        {
         if(newSL <= price + minDist)
            continue;
         if(sl > 0.0 && newSL >= sl)
            continue;
        }

      if(g_trade.PositionModify(tk, newSL, tp))
        {
         if(InpVerbose)
            Print(RM_TAG, " حد ضرر به روز شد,تیکت=", tk,
                  ",حد ضرر=", DoubleToString(newSL, _Digits));
        }
      else
        {
         if(InpVerbose)
            Print(RM_TAG, " خطای تغییر حد ضرر,تیکت=", tk,
                  ",کد=", g_trade.ResultRetcode(), ",توضیح=", g_trade.ResultComment());
        }
     }
  }

//+------------------------------------------------------------------+
//| بستن پوزیشن های مخالف جهت سیگنال                                 |
//+------------------------------------------------------------------+
void CloseOpposite(const int dir)
  {
   int total = PositionsTotal();
   for(int i = total - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) != (ulong)InpMagic)
         continue;
      ENUM_POSITION_TYPE pt = (ENUM_POSITION_TYPE)PositionGetInteger(POSITION_TYPE);
      bool isBuy = pt == POSITION_TYPE_BUY;
      if(dir > 0 && !isBuy)
         ClosePosition(tk, "برگشت سیگنال");
      if(dir < 0 && isBuy)
         ClosePosition(tk, "برگشت سیگنال");
     }
  }

//+------------------------------------------------------------------+
//| بستن همه پوزیشن های خودمان , برای پایان هفته                     |
//+------------------------------------------------------------------+
void CloseAllOwn(const string reason)
  {
   int total = PositionsTotal();
   for(int i = total - 1; i >= 0; i--)
     {
      ulong tk = PositionGetTicket(i);
      if(tk == 0)
         continue;
      if(PositionGetString(POSITION_SYMBOL) != _Symbol)
         continue;
      if((ulong)PositionGetInteger(POSITION_MAGIC) != (ulong)InpMagic)
         continue;
      ClosePosition(tk, reason);
     }
  }

//+------------------------------------------------------------------+
//| انتخاب روش پر کردن سفارش بر پایه مجوز نماد                       |
//+------------------------------------------------------------------+
void SetupFilling()
  {
   long modes = SymbolInfoInteger(_Symbol, SYMBOL_FILLING_MODE);
   if((modes & SYMBOL_FILLING_FOK) == SYMBOL_FILLING_FOK)
      g_trade.SetTypeFilling(ORDER_FILLING_FOK);
   else
      if((modes & SYMBOL_FILLING_IOC) == SYMBOL_FILLING_IOC)
         g_trade.SetTypeFilling(ORDER_FILLING_IOC);
      else
         g_trade.SetTypeFilling(ORDER_FILLING_RETURN);
  }

//+------------------------------------------------------------------+
//| دیتاست , بخش یک , توابع کمکی قالب بندی و نام فایل                 |
//+------------------------------------------------------------------+
#define RM_DS_NA -9

string DsB(const bool v)
  {
   return(v ? "1" : "0");
  }

string DsI(const int v)
  {
   if(v == RM_DS_NA)
      return("");
   return(IntegerToString(v));
  }

string DsD(const double v)
  {
   if(v == EMPTY_VALUE || !MathIsValidNumber(v))
      return("");
   return(DoubleToString(v, 6));
  }

string DsTfToken(const ENUM_TIMEFRAMES tf)
  {
   string s = EnumToString(tf);
   if(StringFind(s, "PERIOD_") == 0)
      s = StringSubstr(s, 7);
   return(s);
  }

//+------------------------------------------------------------------+
//| پسوند نام فایل , اگر کاربر خالی بگذارد پسوند خودکار می آید        |
//| مدل یک , نشان زمان ساخت , مدل دو , بی پسوند تا فایل یکی بماند     |
//+------------------------------------------------------------------+
string DsSuffix()
  {
   string s = InpDsOutSuffix;
   StringTrimLeft(s);
   StringTrimRight(s);
   if(s != "")
      return("_" + s);
   if(g_dsMode == DS_BUILD_RANGE)
     {
      MqlDateTime dt;
      TimeToStruct(TimeLocal(), dt);
      return(StringFormat("_%04d%02d%02d_%02d%02d%02d",
                          dt.year, dt.mon, dt.day, dt.hour, dt.min, dt.sec));
     }
   return("");
  }

string DsFileName()
  {
   return(InpDsOutName + "_" + _Symbol + "_" + DsTfToken(g_tf) + DsSuffix() + ".csv");
  }

string DsFullPath()
  {
   if(InpDsUseCommonFolder)
      return(TerminalInfoString(TERMINAL_COMMONDATA_PATH) + "\\Files\\" + g_dsName);
   return(TerminalInfoString(TERMINAL_DATA_PATH) + "\\MQL5\\Files\\" + g_dsName);
  }

bool DsFileHasData(const string name)
  {
   if(name == "")
      return(false);
   int cf = InpDsUseCommonFolder ? FILE_COMMON : 0;
   if(!FileIsExist(name, cf))
      return(false);
   int flags = FILE_READ | FILE_BIN | FILE_SHARE_READ | FILE_SHARE_WRITE;
   if(InpDsUseCommonFolder)
      flags |= FILE_COMMON;
   int h = FileOpen(name, flags);
   if(h < 0)
      return(true);
   ulong sz = FileSize(h);
   FileClose(h);
   return(sz > 0);
  }

//+------------------------------------------------------------------+
//| سطر عنوان ستون های دیتاست , همان ترتیب نوشتن ردیف                 |
//+------------------------------------------------------------------+
string DsHeader()
  {
   string h = "";
   h += "Time,Open,High,Low,Close,Volume,RealVolume,Spread,";
   h += "BarRangeATR,BodyATR,UpperWickATR,LowerWickATR,CandleDir,";
   h += "MA,ATR,DistATR,State,StatePrev,BuyLevel,SellLevel,BuyLevelDist,MaSlopeATR,BarsInState,ZoneActive,";
   h += "HTF_Signal,HTF_DistATR,HTF_PriceAboveMA,";
   h += "Sig_Zone,Sig_Early,Sig_Box,Sig_Range,Sig_Trend,Dir_Final,ReasonCode,Entered,";
   h += "HourOK,DayOK,SpreadOK,AtrCapOK,RegimeOK,HtfOK,PosBusy,RiskOK,";
   h += "Entry,SL,TP,SLDistATR,TPDistATR,RR,Lot,RiskMoney,";
   h += "Balance,Equity,FreeMargin,OpenLongs,OpenShorts,DayTrades,DayPnL,ConsecLoss,DD_Pct,OpenRiskPct";
   if(InpDsLabels)
     {
      h += ",FwdRetATR,MFE_LongATR,MAE_LongATR,Out_Long,Out_LongBars,";
      h += "MFE_ShortATR,MAE_ShortATR,Out_Short,Out_ShortBars,SL_Long,TP_Long,SL_Short,TP_Short";
     }
   return(h);
  }

//+------------------------------------------------------------------+
//| دیتاست , بخش دو , بازتولید فیلترها برای همان کندل تاریخی          |
//+------------------------------------------------------------------+
bool DsHourOk(const datetime t)
  {
   if(!InpUseHourFilter)
      return(true);
   MqlDateTime dt;
   TimeToStruct(t, dt);
   int start = InpHourStart;
   int end   = InpHourEnd;
   if(start == end)
      return(true);
   if(start < end)
      return(dt.hour >= start && dt.hour < end);
   return(dt.hour >= start || dt.hour < end);
  }

bool DsDayOk(const datetime t)
  {
   if(!InpUseDayFilter)
      return(true);
   MqlDateTime dt;
   TimeToStruct(t, dt);
   int dow = dt.day_of_week;
   if(dow < 1 || dow > 5)
      return(false);
   int bit = 1 << (dow - 1);
   return((InpDayMask & bit) != 0);
  }

//+------------------------------------------------------------------+
//| تایید تایم بالاتر برای یک ردیف دیتاست , هم ارز با تابع اکسپرت     |
//+------------------------------------------------------------------+
bool DsHtfOk(const int dir, const int htfSig, const double htfDist,
             const double htfMa, const double htfClose)
  {
   if(!InpUseMtfConfirm || InpMtfMode == MTF_OFF)
      return(true);
   if(dir == 0)
      return(true);
   if(htfMa == EMPTY_VALUE || htfClose <= 0.0)
      return(true);

   double minDist = InpHtfMinDistATR;
   if(minDist <= 0.0)
      minDist = 1.0;

   if(InpMtfMode == MTF_VETO)
     {
      if(InpMtfRequireZone)
        {
         if(htfSig == RM_DS_NA)
            return(true);
         return(htfSig != -dir);
        }
      if(htfDist == EMPTY_VALUE)
         return(true);
      double veto = (InpHtfVetoATR > 0.0) ? InpHtfVetoATR : minDist;
      if(dir > 0 && htfDist <= -veto)
         return(false);
      if(dir < 0 && htfDist >= veto)
         return(false);
      return(true);
     }

   if(InpMtfRequireZone)
     {
      if(htfSig == RM_DS_NA)
         return(true);
      return(htfSig == dir);
     }

   if(dir > 0)
      return(htfClose > htfMa);
   return(htfClose < htfMa);
  }

//+------------------------------------------------------------------+
//| حجم پیشنهادی برای ردیف دیتاست , بدون چاپ پیام                     |
//+------------------------------------------------------------------+
double DsVolume(const bool isBuy, const double entry, const double sl, double &riskMoney)
  {
   riskMoney = 0.0;
   if(entry <= 0.0 || sl <= 0.0 || entry == sl)
      return(0.0);
   double perLot = RiskPerLot(isBuy, entry, sl);
   if(perLot <= 0.0)
      return(0.0);
   if(InpLotMode == LOT_FIXED)
     {
      double volF = NormVolume(InpFixedLot);
      riskMoney = perLot * volF;
      return(volF);
     }
   double eq = AccountInfoDouble(ACCOUNT_EQUITY);
   if(eq <= 0.0)
      return(0.0);
   double pct = InpRiskPercent;
   if(InpMaxRiskPercent > 0.0 && pct > InpMaxRiskPercent)
      pct = InpMaxRiskPercent;
   if(pct <= 0.0)
      return(0.0);
   double volR = NormVolume(eq * pct / 100.0 / perLot);
   riskMoney = volR * perLot;
   return(volR);
  }

//+------------------------------------------------------------------+
//| پیمایش آینده یک ردیف , برخورد حد سود یا حد ضرر و بیشترین سود و زیان |
//| آرایه سری است , پس از قدیمی ترین عضو پنجره به جدیدترین پیمایش می شود |
//+------------------------------------------------------------------+
int DsScanSide(const MqlRates &f[], const int n, const bool isBuy,
               const double entry, const double sl, const double tp,
               const double atr, int &barsOut, double &mfe, double &mae)
  {
   barsOut = 0;
   mfe     = 0.0;
   mae     = 0.0;
   if(n < 1 || atr <= 0.0 || sl <= 0.0 || tp <= 0.0)
      return(0);
   for(int k = n - 1; k >= 0; k--)
     {
      double hi = f[k].high;
      double lo = f[k].low;
      if(hi <= 0.0 || lo <= 0.0)
         continue;
      int    age = k + 1;
      double fav = isBuy ? (hi - entry) / atr : (entry - lo) / atr;
      double adv = isBuy ? (entry - lo) / atr : (hi - entry) / atr;
      if(fav > mfe)
         mfe = fav;
      if(adv > mae)
         mae = adv;
      bool slHit = isBuy ? (lo <= sl) : (hi >= sl);
      bool tpHit = isBuy ? (hi >= tp) : (lo <= tp);
      //--- اگر یک کندل هر دو سطح را لمس کند , محافظه کارانه حد ضرر اول فرض می شود
      if(slHit)
        {
         barsOut = age;
         return(-1);
        }
      if(tpHit)
        {
         barsOut = age;
         return(1);
        }
     }
   return(0);
  }

//+------------------------------------------------------------------+
//| یک ردیف کامل دیتاست برای یک کندل بسته شده                         |
//+------------------------------------------------------------------+
bool DsBuildRow(const int shift, string &row)
  {
   row = "";
   if(shift < 1)
      return(false);

   MqlRates r;
   if(!BarRates(shift, r))
      return(false);

   double atr = AtrAt(shift);
   if(atr <= 0.0)
      return(false);

   double vMa   = EmaBuf(EMA_BUF_MA, shift);
   double vDist = EmaBuf(EMA_BUF_DIST, shift);
   double vSig  = EmaBuf(EMA_BUF_SIGNAL, shift);
   if(vMa == EMPTY_VALUE || vDist == EMPTY_VALUE || vSig == EMPTY_VALUE)
      return(false);

   int state = (int)vSig;
   int statePrev = RM_DS_NA;
   double vSigPrev = EmaBuf(EMA_BUF_SIGNAL, shift + 1);
   if(vSigPrev != EMPTY_VALUE)
      statePrev = (int)vSigPrev;

   double vBuy  = EmaBuf(EMA_BUF_BUYLVL, shift);
   double vSell = EmaBuf(EMA_BUF_SELLLVL, shift);

   //--- شیب میانگین بر حسب ATR در پنجره تنظیمی
   int slopeBars = InpEarlySlopeBars;
   if(slopeBars < 2)
      slopeBars = 2;
   double maPast = EmaBuf(EMA_BUF_MA, shift + slopeBars);
   double slope  = EMPTY_VALUE;
   if(maPast != EMPTY_VALUE)
      slope = (vMa - maPast) / atr;

   //--- عمر وضعیت , با یک فراخوانی کپی بافر و پیمایش حافظه
   int barsInState = 0;
   double sbuf[];
   ArraySetAsSeries(sbuf, true);
   int sn = CopyBuffer(g_emaH, EMA_BUF_SIGNAL, shift, 201, sbuf);
   if(sn > 1)
     {
      for(int k = 1; k < sn; k++)
        {
         if(sbuf[k] == EMPTY_VALUE || (int)sbuf[k] != state)
            break;
         barsInState++;
        }
     }

   //--- تایم فریم مرجع , نگاشت زمان کندل به شیفت همان تایم فریم
   int    htfSig   = RM_DS_NA;
   double htfDist  = EMPTY_VALUE;
   double htfMa    = EMPTY_VALUE;
   double htfClose = 0.0;
   if(InpUseMtfConfirm && g_htfH != INVALID_HANDLE)
     {
      ENUM_TIMEFRAMES htfTf = InpHtfTF;
      if(htfTf == PERIOD_CURRENT)
         htfTf = g_tf;
      int hshift = iBarShift(_Symbol, htfTf, r.time, false);
      if(hshift < 0)
         hshift = 0;
      if(BarsCalculated(g_htfH) >= hshift + 2)
        {
         double a[1];
         if(CopyBuffer(g_htfH, EMA_BUF_MA, hshift, 1, a) == 1 && a[0] != EMPTY_VALUE)
            htfMa = a[0];
         if(CopyBuffer(g_htfH, EMA_BUF_SIGNAL, hshift, 1, a) == 1 && a[0] != EMPTY_VALUE)
           {
            htfSig = (int)a[0];
            if(InpReverseSignal)
               htfSig = -htfSig;
           }
         double cl[1];
         if(CopyClose(_Symbol, htfTf, hshift, 1, cl) == 1)
            htfClose = cl[0];
         double bl[1];
         if(htfMa != EMPTY_VALUE && CopyBuffer(g_htfH, EMA_BUF_BUYLVL, hshift, 1, bl) == 1
            && bl[0] != EMPTY_VALUE)
           {
            double hMin = InpHtfMinDistATR;
            if(hMin <= 0.0)
               hMin = 1.0;
            double refAtr = (bl[0] - htfMa) / hMin;
            if(refAtr > 0.0 && htfClose > 0.0)
               htfDist = (htfClose - htfMa) / refAtr;
           }
        }
     }

   //--- سه مسیر سیگنال , مستقل از روشن بودن مسیر , برای داده آموزشی
   int earlyDir = 0;
   int boxDir   = 0;
   int fadeDir  = 0;
   int rangeDir = 0;
   int trendDir = 0;
   EarlySignal(earlyDir, shift);
   BoxSignal(boxDir, shift);
   FadeSignal(fadeDir, shift);
   RangeBreakoutSignal(rangeDir, shift);
   TrendPullbackSignal(trendDir, shift);

   int sig  = state;
   int prev = statePrev;
   if(InpReverseSignal)
     {
      sig = -sig;
      if(prev != RM_DS_NA)
         prev = -prev;
     }

   int dir        = 0;
   int reasonCode = 0;
   if(InpEntryZone && sig != 0)
     {
      bool same  = (prev != RM_DS_NA && prev == sig);
      bool fresh = true;
      if(InpEntryMode == ENTRY_ON_ZONE_CHANGE && same)
         fresh = false;
      if(fresh)
        {
         dir = sig;
         reasonCode = (sig > 0) ? 1 : 2;
        }
     }
   if(dir == 0 && earlyDir != 0)
     {
      dir = earlyDir;
      reasonCode = (earlyDir > 0) ? 3 : 4;
     }
   if(dir == 0 && rangeDir != 0)
     {
      dir = rangeDir;
      reasonCode = (rangeDir > 0) ? 9 : 10;
     }
   if(dir == 0 && trendDir != 0)
     {
      dir = trendDir;
      reasonCode = (trendDir > 0) ? 11 : 12;
     }
   if(dir == 0 && boxDir != 0)
     {
      dir = boxDir;
      reasonCode = (boxDir > 0) ? 5 : 6;
     }
   if(dir == 0 && fadeDir != 0)
     {
      dir = fadeDir;
      reasonCode = (fadeDir > 0) ? 7 : 8;
     }

   //--- وضعیت فیلترها برای همین کندل
   bool hourOK = DsHourOk(r.time);
   bool dayOK  = DsDayOk(r.time);
   bool spreadOK = true;
   if(InpUseSpreadFilter && r.spread > 0)
      spreadOK = (r.spread <= InpMaxSpreadPoints);
   bool atrOK = true;
   if(InpUseAtrCap && InpMaxAtrPoints > 0)
      atrOK = ((atr / _Point) <= (double)InpMaxAtrPoints);
   bool regimeOK = true;
   if(InpUseAtrRegime && InpAtrRegimeMaxRatio > 0.0)
     {
      double regime = AtrRatioAt(shift);
      if(regime < 0.0)
         regimeOK = !InpFilterStrict;
      else
         regimeOK = (regime <= InpAtrRegimeMaxRatio);
     }
   bool htfOK = DsHtfOk(dir, htfSig, htfDist, htfMa, htfClose);

   int lng = 0;
   int sht = 0;
   CountOwn((ulong)InpMagic, lng, sht);
   bool posBusy  = (InpMaxPositions > 0 && (lng + sht) >= InpMaxPositions);
   bool riskOK   = (!g_riskLocked);
   bool allowDir = ((dir > 0 && InpAllowLong) || (dir < 0 && InpAllowShort));
   bool entered  = (dir != 0 && allowDir && hourOK && dayOK && spreadOK && atrOK
                    && regimeOK && htfOK && !posBusy && riskOK);

   //--- پیشنهاد ورود و حد ضرر و حد سود و حجم برای همین کندل
   double entry     = r.close;
   double sl        = 0.0;
   double tp        = 0.0;
   double atrBuild  = 0.0;
   double slDistAtr = EMPTY_VALUE;
   double tpDistAtr = EMPTY_VALUE;
   double rr        = EMPTY_VALUE;
   double lot       = 0.0;
   double riskMoney = 0.0;
   if(dir != 0 && BuildStops(dir > 0, shift, entry, sl, tp, atrBuild))
     {
      double slDist = MathAbs(entry - sl);
      double tpDist = MathAbs(tp - entry);
      if(atrBuild > 0.0)
        {
         slDistAtr = slDist / atrBuild;
         tpDistAtr = tpDist / atrBuild;
        }
      if(slDist > 0.0)
         rr = tpDist / slDist;
      lot = DsVolume(dir > 0, entry, sl, riskMoney);
     }

   //--- برچسب آینده نگر , در مدل زنده با تاخیر نوشته می شود تا کامل باشد
   int    fwdBars = MathMax(1, InpDsLabelBars);
   double fwdRet  = EMPTY_VALUE;
   double mfeL = EMPTY_VALUE, maeL = EMPTY_VALUE;
   double mfeS = EMPTY_VALUE, maeS = EMPTY_VALUE;
   int    outL = RM_DS_NA, outS = RM_DS_NA;
   int    barsL = RM_DS_NA, barsS = RM_DS_NA;
   double slL = 0.0, tpL = 0.0, slS = 0.0, tpS = 0.0;
   if(InpDsLabels && shift >= 2)
     {
      MqlRates f[];
      ArraySetAsSeries(f, true);
      int fn = CopyRates(_Symbol, g_tf, shift - fwdBars, fwdBars, f);
      if(fn > 0)
        {
         fwdRet = (f[fn - 1].close - entry) / atr;
         double slx = 0.0, tpx = 0.0, atx = 0.0;
         if(BuildStops(true, shift, entry, slx, tpx, atx))
           {
            slL = slx;
            tpL = tpx;
            outL = DsScanSide(f, fn, true, entry, slL, tpL, atr, barsL, mfeL, maeL);
           }
         if(BuildStops(false, shift, entry, slx, tpx, atx))
           {
            slS = slx;
            tpS = tpx;
            outS = DsScanSide(f, fn, false, entry, slS, tpS, atr, barsS, mfeS, maeS);
           }
        }
     }

   double bal = 0.0, eq = 0.0, fm = 0.0, ddPct = 0.0, openRisk = 0.0;
   bal = AccountInfoDouble(ACCOUNT_BALANCE);
   eq  = AccountInfoDouble(ACCOUNT_EQUITY);
   fm  = AccountInfoDouble(ACCOUNT_MARGIN_FREE);
   if(g_peakEquity > 0.0)
      ddPct = (g_peakEquity - eq) / g_peakEquity * 100.0;
   if(eq > 0.0)
      openRisk = OpenRiskMoney((ulong)InpMagic) / eq * 100.0;

   double bodyHigh = MathMax(r.open, r.close);
   double bodyLow  = MathMin(r.open, r.close);

   row = TimeToString(r.time, TIME_DATE | TIME_SECONDS);
   row += "," + DsD(r.open);
   row += "," + DsD(r.high);
   row += "," + DsD(r.low);
   row += "," + DsD(r.close);
   row += "," + IntegerToString((int)r.tick_volume);
   row += "," + IntegerToString((int)r.real_volume);
   row += "," + IntegerToString((int)r.spread);
   row += "," + DsD((r.high - r.low) / atr);
   row += "," + DsD(MathAbs(r.close - r.open) / atr);
   row += "," + DsD((r.high - bodyHigh) / atr);
   row += "," + DsD((bodyLow - r.low) / atr);
   row += "," + IntegerToString(r.close > r.open ? 1 : (r.close < r.open ? -1 : 0));
   row += "," + DsD(vMa);
   row += "," + DsD(atr);
   row += "," + DsD(vDist);
   row += "," + IntegerToString(state);
   row += "," + DsI(statePrev);
   row += "," + DsD(vBuy);
   row += "," + DsD(vSell);
   row += "," + DsD(vBuy == EMPTY_VALUE ? EMPTY_VALUE : (vBuy - r.close) / atr);
   row += "," + DsD(slope);
   row += "," + IntegerToString(barsInState);
   row += "," + (state != 0 ? "1" : "0");
   row += "," + DsI(htfSig);
   row += "," + DsD(htfDist);
   row += "," + DsD((htfMa == EMPTY_VALUE || htfClose <= 0.0) ? EMPTY_VALUE
                                                        : (htfClose > htfMa ? 1.0 : -1.0));
   row += "," + IntegerToString(sig);
   row += "," + IntegerToString(earlyDir);
   row += "," + IntegerToString(boxDir);
   row += "," + IntegerToString(rangeDir);
   row += "," + IntegerToString(trendDir);
   row += "," + IntegerToString(dir);
   row += "," + IntegerToString(reasonCode);
   row += "," + DsB(entered);
   row += "," + DsB(hourOK);
   row += "," + DsB(dayOK);
   row += "," + DsB(spreadOK);
   row += "," + DsB(atrOK);
   row += "," + DsB(regimeOK);
   row += "," + DsB(htfOK);
   row += "," + DsB(posBusy);
   row += "," + DsB(riskOK);
   row += "," + DsD(entry);
   row += "," + DsD(sl);
   row += "," + DsD(tp);
   row += "," + DsD(slDistAtr);
   row += "," + DsD(tpDistAtr);
   row += "," + DsD(rr);
   row += "," + DsD(lot);
   row += "," + DsD(riskMoney);
   row += "," + DsD(bal);
   row += "," + DsD(eq);
   row += "," + DsD(fm);
   row += "," + IntegerToString(lng);
   row += "," + IntegerToString(sht);
   row += "," + IntegerToString(g_dayTrades);
   row += "," + DsD(g_dayPnL);
   row += "," + IntegerToString(g_consecLoss);
   row += "," + DsD(ddPct);
   row += "," + DsD(openRisk);

   if(InpDsLabels)
     {
      row += "," + DsD(fwdRet);
      row += "," + DsD(mfeL);
      row += "," + DsD(maeL);
      row += "," + DsI(outL);
      row += "," + DsI(barsL);
      row += "," + DsD(mfeS);
      row += "," + DsD(maeS);
      row += "," + DsI(outS);
      row += "," + DsI(barsS);
      row += "," + DsD(slL);
      row += "," + DsD(tpL);
      row += "," + DsD(slS);
      row += "," + DsD(tpS);
     }
   return(true);
  }

//+------------------------------------------------------------------+
//| دیتاست , بخش سه , مدیریت فایل                                    |
//+------------------------------------------------------------------+
bool DsBuildGate()
  {
   if(g_dsMode == DS_OFF || g_dsName == "")
      return(false);
   if(g_dsFinished || g_dsSkipped)
      return(false);
   int cf = InpDsUseCommonFolder ? FILE_COMMON : 0;
   if(InpDsOverwrite && DsFileHasData(g_dsName))
      FileDelete(g_dsName, cf);
   //--- مدل دو همیشه پیوست می کند تا اجرای چند روزه یک فایل پیوسته بدهد
   if(g_dsMode == DS_LIVE_APPEND)
      return(true);
   if(DsFileHasData(g_dsName))
     {
      g_dsSkipped = true;
      Print(RM_TAG, " دیتاست,فایل هم نام از قبل هست,ساخت رد شد=", g_dsName);
      return(false);
     }
   return(true);
  }

//+------------------------------------------------------------------+
//| مسیر کوتاه و نسبی فایل دیتاست , برای لاگ کوتاه و روشن            |
//+------------------------------------------------------------------+
string DsRelPath()
  {
   if(InpDsUseCommonFolder)
      return("Common\\" + g_dsName);
   return(g_dsName);
  }

//+------------------------------------------------------------------+
//| پیام شروع ساخت دیتاست , یک خط کوتاه با نام و مسیر در یک جا       |
//+------------------------------------------------------------------+
void DsLogStarted()
  {
   g_dsRows     = 0;
   g_dsSkipRows = 0;
   g_dsLastProg = 0;
   //--- پیام آماده بودن دیتاست یک بار و پیش از این تابع چاپ می شود , پس اینجا تکرار نمی شود
  }

//+------------------------------------------------------------------+
//| پیام پایان ساخت دیتاست , تعداد ردیف و نام فایل در یک خط          |
//+------------------------------------------------------------------+
void DsLogFinished()
  {
   Print(RM_TAG, " دیتاست,ساخت تمام شد,ردیف=", g_dsRows,
         ",مسیر و نام=", DsRelPath());
   if(g_dsSkipRows > 0)
      Print(RM_TAG, " دیتاست,توجه,ردیف رد شده=", g_dsSkipRows,
            ",دلیل=داده اندیکاتور در آن کندل آماده نبود");
  }

//+------------------------------------------------------------------+
//| تخلیه بافر نوشتن در فایل                                          |
//+------------------------------------------------------------------+
void RmDsFlushBuf()
  {
   if(g_fileH < 0)
     {
      g_dsBuf = "";
      return;
     }
   if(StringLen(g_dsBuf) > 0)
     {
      FileWriteString(g_fileH, g_dsBuf);
      g_dsBuf = "";
     }
  }

bool DsWriteRow(const string row)
  {
   if(g_fileH < 0)
      return(false);
   //--- ردیفی که زمانش از آخرین ردیف نوشته شده بزرگ تر نیست , دوباره نوشته نمی شود
   datetime rt = DsRowTime(row);
   if(rt > 0)
     {
      if(g_dsLastRowTime > 0 && rt <= g_dsLastRowTime)
        {
         g_dsSkipRows++;
         return(true);
        }
      g_dsLastRowTime = rt;
     }
   g_dsBuf += row + "\r\n";
   g_dsRows++;
   if((g_dsRows % RM_DS_FLUSH_ROWS) == 0 || StringLen(g_dsBuf) > 32000)
     {
      RmDsFlushBuf();
      FileFlush(g_fileH);
      datetime now = TimeLocal();
      if(g_dsMode == DS_BUILD_RANGE && g_dsTotalRows > 0)
        {
         if(g_dsLastProg == 0 || (now - g_dsLastProg) >= 5)
           {
            g_dsLastProg = now;
            Print(RM_TAG, " دیتاست,در جریان,ردیف=", g_dsRows, " از ", g_dsTotalRows,
                  ",درصد=", DoubleToString(100.0 * (double)g_dsRows / (double)g_dsTotalRows, 1));
           }
        }
      else
        {
         if(g_dsLastProg == 0 || (now - g_dsLastProg) >= 60)
           {
            g_dsLastProg = now;
            Print(RM_TAG, " دیتاست,در جریان,ردیف=", g_dsRows,
                  ",مسیر و نام=", DsRelPath());
           }
        }
     }
   return(true);
  }

//+------------------------------------------------------------------+
//| باز کردن و آماده سازی فایل , سطر عنوان فقط برای فایل تازه          |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| زمان ستون نخست یک ردیف دیتاست                                     |
//+------------------------------------------------------------------+
datetime DsRowTime(const string row)
  {
   int p = StringFind(row, ",");
   if(p <= 0)
      return(0);
   return(StringToTime(StringSubstr(row, 0, p)));
  }

//+------------------------------------------------------------------+
//| زمان آخرین ردیف موجود در فایل دیتاست                              |
//| برای جلوگیری از نوشتن دوباره ردیف های قدیمی پس از ری استارت        |
//+------------------------------------------------------------------+
datetime DsReadLastRowTime()
  {
   int cf = InpDsUseCommonFolder ? FILE_COMMON : 0;
   if(!FileIsExist(g_dsName, cf))
      return(0);
   int f = FileOpen(g_dsName, FILE_READ | FILE_TXT | FILE_ANSI | cf);
   if(f < 0)
      return(0);
   ulong sz = FileSize(f);
   ulong from = (sz > 32768) ? (sz - 32768) : 0;
   FileSeek(f, (long)from, SEEK_SET);
   string tail = "";
   while(!FileIsEnding(f))
      tail += FileReadString(f) + "\n";
   FileClose(f);
   string parts[];
   int cnt = StringSplit(tail, '\n', parts);
   for(int i = cnt - 1; i >= 0; i--)
     {
      string s = parts[i];
      StringTrimLeft(s);
      StringTrimRight(s);
      if(StringLen(s) < 8)
         continue;
      datetime t = DsRowTime(s);
      if(t > 0)
         return(t);
     }
   return(0);
  }

//+------------------------------------------------------------------+
//| باز کردن و آماده سازی فایل , سطر عنوان فقط برای فایل تازه          |
//+------------------------------------------------------------------+
bool EnsureDsFile()
  {
   if(g_dsMode == DS_OFF)
      return(false);
   if(g_fileH >= 0)
      return(true);
   int cf = InpDsUseCommonFolder ? FILE_COMMON : 0;
   bool fresh = !FileIsExist(g_dsName, cf);
   int flags = FILE_READ | FILE_WRITE | FILE_TXT | FILE_ANSI | FILE_SHARE_READ | FILE_SHARE_WRITE;
   if(InpDsUseCommonFolder)
      flags |= FILE_COMMON;
   g_fileH = FileOpen(g_dsName, flags);
   if(g_fileH < 0)
     {
      Print(RM_TAG, " دیتاست,خطای باز کردن فایل,کد=", GetLastError(), ",نام=", g_dsName);
      g_dsFinished = true;
      return(false);
     }
   ulong sz = FileSize(g_fileH);
   if(InpDsWriteHeader && (fresh || sz <= 2))
     {
      FileWriteString(g_fileH, DsHeader() + "\r\n");
      FileFlush(g_fileH);
     }
   //--- زمان آخرین ردیف فایل موجود خوانده می شود , تا ردیف تکراری نوشته نشود
   g_dsLastRowTime = fresh ? 0 : DsReadLastRowTime();
   FileSeek(g_fileH, 0, SEEK_END);
   return(true);
  }

void DsFinishBuild()
  {
   if(g_dsFinished || !g_dsStarted)
      return;
   g_dsFinished = true;
   if(g_fileH >= 0)
     {
      RmDsFlushBuf();
      FileFlush(g_fileH);
      FileClose(g_fileH);
      g_fileH = -1;
     }
   //--- زمان بند نمی بسته شود , چون بررسی دوره ای شرط ها هم روی همان تایمر کار می کند
   DsLogFinished();
  }

//+------------------------------------------------------------------+
//| دیتاست , بخش چهار , مدل یک , ساخت از محدوده تاریخی               |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| تبدیل زمان به شیفت کندل , محدود به کندل های موجود                 |
//+------------------------------------------------------------------+
int DsShiftForTime(const datetime t)
  {
   int total = Bars(_Symbol, g_tf);
   if(total < InpSignalShift + 4)
      return(-1);
   datetime tNew = iTime(_Symbol, g_tf, InpSignalShift);
   datetime tOld = iTime(_Symbol, g_tf, total - 2);
   if(tNew == 0 || tOld == 0)
      return(-1);
   if(t >= tNew)
      return(InpSignalShift);
   if(t <= tOld)
      return(total - 2);
   int sh = iBarShift(_Symbol, g_tf, t, false);
   if(sh < InpSignalShift)
      sh = InpSignalShift;
   if(sh > total - 2)
      sh = total - 2;
   return(sh);
  }

//+------------------------------------------------------------------+
//| تعیین بازه عملی دیتاست بر اساس داده موجود , مدل یک                |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| کرانه بالای بازه دیتاست را به جدیدترین کندل قابل ساخت می بندد      |
//| بدون این بستن , بازه ای که انتهایش در آینده است به یک کندل فرو می ریخت |
//+------------------------------------------------------------------+
datetime DsClampToNewest(const datetime t)
  {
   datetime newest = iTime(_Symbol, g_tf, InpSignalShift);
   if(newest <= 0)
      return(t);
   if(t <= 0 || t > newest)
      return(newest);
   return(t);
  }

bool DsResolveRange()
  {
   int shFrom = DsShiftForTime(DsClampToNewest(InpDsRangeFrom));
   int shTo   = DsShiftForTime(DsClampToNewest(InpDsRangeTo));
   if(shFrom < 0 || shTo < 0)
      return(false);
   //--- شیفت کوچکتر یعنی کندل جدیدتر , پس ساخت از شیفت بزرگتر آغاز می شود
   int shStart = MathMax(shFrom, shTo);
   int shEnd   = MathMin(shFrom, shTo);
   //--- اگر بازه درخواستی بیش از یک کندل است ولی داده کافی نیست , ساخت به تعویق می افتد
   //--- پیش از این , بازه به یک کندل فرو می ریخت و دیتاست یک ردیفی ساخته می شد
   if(shStart == shEnd && InpDsRangeFrom > 0 && InpDsRangeTo > InpDsRangeFrom)
     {
      datetime nowT = TimeLocal();
      if(g_dsLastProg == 0 || (nowT - g_dsLastProg) >= 60)
        {
         g_dsLastProg = nowT;
         Print(RM_TAG, " دیتاست,در انتظار داده,بازه هنوز ساخته نمی شود,جدیدترین کندل قابل ساخت=",
               TimeToString(iTime(_Symbol, g_tf, InpSignalShift), TIME_DATE | TIME_MINUTES));
        }
      return(false);
     }
   g_dsNextTime = iTime(_Symbol, g_tf, shStart);
   g_dsStopTime = iTime(_Symbol, g_tf, shEnd);
   if(g_dsNextTime <= 0 || g_dsStopTime <= 0)
      return(false);
   g_dsTotalRows = shStart - shEnd + 1;
   if(g_dsTotalRows < 1)
      g_dsTotalRows = 1;
   if(InpEmaMaxBars > 0 && g_dsTotalRows > InpEmaMaxBars)
      Print(RM_TAG, " دیتاست,توجه,سقف کندل اندیکاتور=", InpEmaMaxBars,
            ",ردیف های قدیمی تر ساخته نمی شوند,برای بازه کامل InpEmaMaxBars را صفر کنید");
   Print(RM_TAG, " دیتاست,بازه عملی,از ",
         TimeToString(g_dsNextTime, TIME_DATE | TIME_MINUTES),
         " تا ", TimeToString(g_dsStopTime, TIME_DATE | TIME_MINUTES),
         ",کندل قابل ساخت=", g_dsTotalRows, ",مسیر و نام=", DsRelPath());
   return(true);
  }

//+------------------------------------------------------------------+
//| ساخت تدریجی , از قدیمی ترین کندل بازه به سمت جدیدترین , مدل یک    |
//| شمارش با زمان انجام می شود تا با تشکیل کندل تازه جابه جا نشود      |
//+------------------------------------------------------------------+
void DsRangeBuildChunk(const int budget)
  {
   if(g_dsMode != DS_BUILD_RANGE || !g_dsStarted || g_dsFinished)
      return;
   if(g_dsNextTime <= 0)
     {
      if(!DsResolveRange())
         return;
     }
   int done = 0;
   while(done < budget && g_dsNextTime > 0 && g_dsNextTime <= g_dsStopTime)
     {
      int sh = iBarShift(_Symbol, g_tf, g_dsNextTime, false);
      if(sh < 0)
         return;
      if(BarsCalculated(g_emaH) < sh + 2)
         return;
      string row = "";
      if(DsBuildRow(sh, row))
         DsWriteRow(row);
      else
         g_dsSkipRows++;
      if(sh <= InpSignalShift)
        {
         g_dsNextTime = 0;
         break;
        }
      datetime nt = iTime(_Symbol, g_tf, sh - 1);
      if(nt <= g_dsNextTime)
        {
         g_dsNextTime = 0;
         break;
        }
      g_dsNextTime = nt;
      done++;
     }
   if(g_dsNextTime <= 0 || g_dsNextTime > g_dsStopTime)
      DsFinishBuild();
  }

//+------------------------------------------------------------------+
//| دیتاست , بخش پنج , مدل دو , ساخت همزمان با اجرا                  |
//| ردیف ها با تاخیر نوشته می شوند تا برچسب آینده کامل شود            |
//+------------------------------------------------------------------+
void DsLiveStep()
  {
   if(g_dsMode != DS_LIVE_APPEND || !g_dsStarted || g_dsFinished)
      return;
   datetime bt = iTime(_Symbol, g_tf, 0);
   if(bt == 0 || bt == g_dsLastBar)
      return;
   g_dsLastBar = bt;
   if(!EnsureDsFile())
      return;

   int lag = InpSignalShift;
   if(InpDsLabels)
      lag = InpSignalShift + MathMax(1, InpDsLabelBars);
   int total  = Bars(_Symbol, g_tf);
   int newest = lag;
   if(newest >= total - 1)
      return;

   int chunk   = MathMax(1, InpDsChunkBars);
   int missing = 0;
   if(g_dsLastWritten > 0)
     {
      while(missing < chunk && (newest + missing) < (total - 1))
        {
         datetime t = iTime(_Symbol, g_tf, newest + missing);
         if(t == 0 || t <= g_dsLastWritten)
            break;
         missing++;
        }
     }
   else
      missing = MathMax(1, MathMin(chunk, lag));

   for(int j = missing - 1; j >= 0; j--)
     {
      string row = "";
      if(DsBuildRow(newest + j, row))
         DsWriteRow(row);
      else
         g_dsSkipRows++;
     }
   datetime tNew = iTime(_Symbol, g_tf, newest);
   if(tNew > 0)
      g_dsLastWritten = tNew;
  }

//+------------------------------------------------------------------+
//| ذخیره امن دوره ای فایل , مهم برای اجرای چند روزه روی وی پی اس     |
//+------------------------------------------------------------------+
void DsHouseKeeping()
  {
   if(g_fileH < 0)
      return;
   int mins = MathMax(1, InpDsFlushMinutes);
   datetime now = TimeLocal();
   if(g_dsLastFlush > 0 && (now - g_dsLastFlush) < (mins * 60))
      return;
   g_dsLastFlush = now;
   RmDsFlushBuf();
   FileFlush(g_fileH);
   //--- فایل ساخت بازه ای تا پایان ساخت باز می ماند , چون نوشتن ادامه دارد
   if(g_dsMode == DS_BUILD_RANGE)
      return;
   if(!InpDsSafeSave)
      return;
   if(g_fileH >= 0)
     {
      FileClose(g_fileH);
      g_fileH = -1;
      g_dsSaveCnt++;
      Print(RM_TAG, " دیتاست,ذخیره شد,ردیف=", g_dsRows);
     }
  }

//+------------------------------------------------------------------+
//| سرویس دیتاست , از تیک و از تایمر فراخوانی می شود                  |
//+------------------------------------------------------------------+
void DsService()
  {
   if(g_dsMode == DS_OFF)
      return;
   if(g_dsMode == DS_BUILD_RANGE)
     {
      if(g_dsStarted && !g_dsFinished)
         DsRangeBuildChunk(MathMax(1, InpDsChunkBars));
     }
   else
      DsLiveStep();
   DsHouseKeeping();
  }

//+------------------------------------------------------------------+
//| راه اندازی دیتاست در OnInit                                      |
//+------------------------------------------------------------------+
void DsInit()
  {
   g_dsMode      = InpDsMode;
   g_dsName      = "";
   g_fileH       = -1;
   g_dsRows      = 0;
   g_dsTotalRows = 0;
   g_dsNextTime  = 0;
   g_dsStopTime  = 0;
   g_dsSaveCnt   = 0;
   g_dsStarted   = false;
   g_dsFinished  = false;
   g_dsSkipped   = false;
   g_dsBulk      = (InpDsMode == DS_BUILD_RANGE);
   g_dsLastBar     = 0;
   g_dsLastWritten = 0;
   g_dsLastProg    = 0;
   g_dsLastFlush   = TimeLocal();
   g_dsBuf         = "";

   if(g_dsMode == DS_OFF)
     {
      Print(RM_TAG, " دیتاست,خاموش است");
      return;
     }

   if(g_dsMode == DS_BUILD_RANGE && (InpDsRangeFrom <= 0 || InpDsRangeTo <= 0
                                     || InpDsRangeFrom >= InpDsRangeTo))
     {
      Print(RM_TAG, " دیتاست,بازه تاریخی نامعتبر است,ساخت خاموش شد");
      g_dsMode = DS_OFF;
      return;
     }

   g_dsName = DsFileName();
   if(!DsBuildGate())
     {
      g_dsMode = DS_OFF;
      return;
     }

   if(g_dsMode == DS_LIVE_APPEND)
      Print(RM_TAG, " دیتاست,مدل=همزمان,ذخیره ", InpDsFlushMinutes,
            " دقیقه,فایل=", DsRelPath());
   else
      Print(RM_TAG, " دیتاست,مدل=بازه تاریخی,از ",
            TimeToString(InpDsRangeFrom, TIME_DATE | TIME_MINUTES), " تا ",
            TimeToString(InpDsRangeTo, TIME_DATE | TIME_MINUTES),
            ",فایل=", DsRelPath());

   g_dsStarted = true;
   DsLogStarted();
   EnsureDsFile();
   EventSetTimer(5);
  }

//+------------------------------------------------------------------+
//| پایان کار دیتاست , ذخیره و بستن فایل                             |
//+------------------------------------------------------------------+
void DsShutdown()
  {
   EventKillTimer();
   if(g_dsMode == DS_OFF)
      return;
   if(g_fileH >= 0)
     {
      RmDsFlushBuf();
      FileFlush(g_fileH);
      FileClose(g_fileH);
      g_fileH = -1;
      Print(RM_TAG, " دیتاست,پایان,ذخیره شد,ردیف=", g_dsRows, ",فایل=", g_dsName);
     }
   if(g_dsMode == DS_BUILD_RANGE && !g_dsFinished)
      Print(RM_TAG, " دیتاست,ساخت کامل نشد,ردیف=", g_dsRows, ",فایل=", g_dsName);
  }

//+------------------------------------------------------------------+
//| OnInit                                                           |
//+------------------------------------------------------------------+
//+------------------------------------------------------------------+
//| توقف کامل برنامه , پیام خطای روشن و برداشتن اکسپرت از چارت       |
//+------------------------------------------------------------------+
void FatalStop(const string msg)
  {
   Print(RM_TAG, " اجرا متوقف شد,دلیل=خطای بارگذاری,توضیح=", msg, SessionInfo());
   if(g_emaH != INVALID_HANDLE)
     {
      IndicatorRelease(g_emaH);
      g_emaH = INVALID_HANDLE;
     }
   if(g_atrH != INVALID_HANDLE)
     {
      IndicatorRelease(g_atrH);
      g_atrH = INVALID_HANDLE;
     }
   if(g_htfH != INVALID_HANDLE)
     {
      IndicatorRelease(g_htfH);
      g_htfH = INVALID_HANDLE;
     }
   ExpertRemove();
  }

int OnInit()
  {
   //--- نخستین پیام تب کارشناسان , شناسه اکسپرت , پیش از ساخت هندل ها و پیش از هر پیام دیگر
   Print(RM_TAG, " آغاز,", RM_CODE_NAME, ",ارز=", InpCurrency, ",نماد=", _Symbol, " ",
         PeriodTxt((InpEmaTF == PERIOD_CURRENT) ? (ENUM_TIMEFRAMES)Period() : InpEmaTF),
         ",مجیک=", InpMagic);

   if(!LicenseOk())
     {
      Print(RM_TAG, " !!! خطای بارگذاری,مجوز معتبر نیست,اجرا متوقف شد !!!");
      ExpertRemove();
      return(INIT_FAILED);
     }

   //--- بررسی همخوانی نام ارز تنظیمی با نماد , فقط هشدار است و اجرا را نمی بندد
   if(StringLen(InpCurrency) > 0 && StringFind(_Symbol, InpCurrency) < 0)
      Print(RM_TAG, " هشدار,نام ارز تنظیمی با نماد همخوان نیست,ارز=", InpCurrency, ",نماد=", _Symbol,
            ",تنظیمات این کد برای همین ارز بهینه شده است");

   if(InpEmaPeriod < 1 || InpAtrPeriod < 1)
     {
      Print(RM_TAG, " ورودی نامعتبر,دوره میانگین و ATR باید بزرگتر از صفر باشد");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpMinDistATR <= 0.0 || InpMinDistATR > 50.0)
     {
      Print(RM_TAG, " ورودی نامعتبر,حداقل فاصله باید بین صفر و پنجاه باشد");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpSignalShift < 1 || InpSignalShift > 200)
     {
      Print(RM_TAG, " ورودی نامعتبر,شیفت سیگنال باید بین یک و دویست باشد");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpSlAtrMult <= 0.0 || InpTpRR <= 0.0 || InpTpAtrMult <= 0.0)
     {
      Print(RM_TAG, " ورودی نامعتبر,ضریب حد ضرر و حد سود باید بزرگتر از صفر باشد");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpRiskPercent <= 0.0 && InpLotMode == LOT_BY_RISK)
     {
      Print(RM_TAG, " ورودی نامعتبر,درصد ریسک باید بزرگتر از صفر باشد");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpFixedLot <= 0.0 && InpLotMode == LOT_FIXED)
     {
      Print(RM_TAG, " ورودی نامعتبر,حجم ثابت باید بزرگتر از صفر باشد");
      return(INIT_PARAMETERS_INCORRECT);
     }
   if(InpMaxPositions < 0)
     {
      Print(RM_TAG, " ورودی نامعتبر,تعداد پوزیشن همزمان نباید منفی باشد");
      return(INIT_PARAMETERS_INCORRECT);
     }

   g_tf = InpEmaTF;
   if(g_tf == PERIOD_CURRENT)
      g_tf = (ENUM_TIMEFRAMES)Period();

   g_trade.SetExpertMagicNumber((ulong)InpMagic);
   g_trade.SetDeviationInPoints((ulong)InpDeviationPoints);
   SetupFilling();

   //--- راه اندازی ماژول دیتاست , مستقل از هندل اندیکاتورها
   DsInit();

   //--- هندل اندیکاتور فیلتر روند , ترتیب ورودی ها برابر سورس اندیکاتور
   //--- نکته مهم , هر input group در اندیکاتور یک جایگاه پارامتر در iCustom می گیرد
   //--- پس نخست یک مقدار بی اثر برای جایگاه گروه می آید و بعد ورودی های واقعی به ترتیب
   g_emaH = iCustom(_Symbol, g_tf, InpEmaPath,
                    0, g_tf, InpEmaPeriod, InpMAMethod, InpMAPrice,
                    InpAtrPeriod, InpMinDistATR, InpEmaMaxBars, InpMinATRPoints);
   if(g_emaH == INVALID_HANDLE)
     {
      FatalStop(" خطای ساخت هندل اندیکاتور فیلتر روند,مسیر=" + InpEmaPath);
      return(INIT_FAILED);
     }

   //--- هندل ATR داخلی , برای حد ضرر و حد سود و تریلینگ
   g_atrH = iATR(_Symbol, g_tf, InpAtrPeriod);   if(g_atrH == INVALID_HANDLE)
     {
      FatalStop(" خطای ساخت هندل ATR");
      return(INIT_FAILED);
     }

//--- هندل های ATR رژیم نوسان , فقط وقتی فیلتر رژیم روشن است ساخته می شوند
   g_atrShortH = INVALID_HANDLE;
   g_atrLongH  = INVALID_HANDLE;
   if(InpUseAtrRegime)
     {
      int shortP = (InpAtrShortPeriod > 1) ? InpAtrShortPeriod : InpAtrPeriod;
      int longP  = InpAtrLongPeriod;
      if(longP <= shortP)
         longP = shortP + 1;
      g_atrShortH = iATR(_Symbol, g_tf, shortP);
      g_atrLongH  = iATR(_Symbol, g_tf, longP);
      if(g_atrShortH == INVALID_HANDLE || g_atrLongH == INVALID_HANDLE)
        {
         FatalStop(" خطای ساخت هندل ATR رژیم نوسان");
         return(INIT_FAILED);
        }
      Print(RM_TAG, " فیلتر رژیم نوسان,کوتاه=", shortP, ",بلند=", longP,
            ",سقف نسبت=", DoubleToString(InpAtrRegimeMaxRatio, 2));
     }
   
   //--- هندل اختیاری تایم فریم مرجع , برای تایید جهت ورود
   g_htfH = INVALID_HANDLE;
   g_htfWarned = false;
   if(InpUseMtfConfirm)
     {
      ENUM_TIMEFRAMES htf = InpHtfTF;
      if(htf == PERIOD_CURRENT)
         htf = g_tf;
      if(PeriodSeconds(htf) <= PeriodSeconds(g_tf))
        {
         FatalStop(" تایم فریم مرجع باید بزرگتر از تایم فریم چارت باشد,مقدار فعلی=" + EnumToString(htf));
         return(INIT_FAILED);
        }
      else
        {
         g_htfH = iCustom(_Symbol, htf, InpEmaPath,
                          0, htf, InpEmaPeriod, InpMAMethod, InpMAPrice,
                          InpAtrPeriod, InpHtfMinDistATR, InpEmaMaxBars, InpMinATRPoints);
         if(g_htfH == INVALID_HANDLE)
           {
            FatalStop(" خطای ساخت هندل تایم فریم مرجع,مسیر=" + InpEmaPath);
            return(INIT_FAILED);
           }
         else
            Print(RM_TAG," تایید مرجع,تایم=", PeriodTxt(htf),
                  ",فاصله=", DoubleToString(InpHtfMinDistATR, 2), "ATR");
        }
     }

   //--- گرم کردن داده مرجع , تا در حالت سخت , بارگذاری اولیه ورود سالم را رد نکند
   if(g_htfH != INVALID_HANDLE)
      HtfWarmUp();

   g_dayIndex    = -1;
   g_dayTrades   = 0;
   g_dayPnL      = 0.0;
   g_dayStartEq  = AccountInfoDouble(ACCOUNT_EQUITY);
   g_peakEquity  = g_dayStartEq;
   AcctDaySync();
   AcctPeakLoad();
   g_ddLocked = (GVGet(AcctKey("DDLOCK")) > 0.5);
   g_ddLockTime = (datetime)GVGet(AcctKey("DDTIME"));
   if(g_ddLocked)
     {
      if(g_ddLockTime <= 0)
         g_ddLockTime = TimeCurrent();
      Print(RM_TAG, " هشدار,قفل افت سرمایه از اجرای قبلی بازیابی شد,آزادسازی خودکار پس از ",
            InpDdLockCooldownHours, " ساعت");
     }
   g_consecLoss  = 0;
   g_riskLocked  = false;
   g_lastBarTime  = 0;
   g_lastManage   = 0;
   g_lastStopTime = 0;
   ArrayInitialize(g_stopTime, 0);
   ArrayInitialize(g_stopDir, 0);
   g_posCount     = 0;

   //--- زمان بند , هم برای سرویس دیتاست و هم برای بررسی دوره ای شرط ها
   EventSetTimer(5);

   Print(RM_TAG, " تنظیمات,فاصله=", DoubleToString(InpMinDistATR, 2), "ATR",
         ",ضرر=", DoubleToString(InpSlAtrMult, 2), "ATR",
         ",سود=", DoubleToString(InpTpRR, 2), "R",
         ",ریسک=", DoubleToString(InpRiskPercent, 2), "%",
         ",اسپرد=", InpMaxSpreadPoints);
   Print(RM_TAG, " وضعیت,ساعت=", OnOff(InpUseHourFilter),
         ",روز=", OnOff(InpUseDayFilter),
         ",مرجع=", OnOff(InpUseMtfConfirm),
         ",فیلتر سخت=", OnOff(InpFilterStrict),
         ",حساب محور=", OnOff(InpAcctRiskCap),
         ",نگهبان تکرار=", OnOff(InpDupGuard),
         ",پوزیشن همزمان=", PosLimitText(InpMaxPositions),
         ",دوره=", InpCheckMinutes, " دقیقه");
   Print(RM_TAG, " مدیریت,سربه سر=", DoubleToString(InpBreakevenR, 2), "R",
         ",پله ای=", DoubleToString(InpPartialAtR, 2), "R",
         ",تریلینگ=", DoubleToString(InpTrailStartR, 2), "R",
         ",قفل تریلینگ=", DoubleToString(InpTrailLockGapR, 2), " تا ", DoubleToString(InpTrailLockGapMinR, 2), "R",
         ",خروج زمانی=", (InpTimeExitMinutes > 0 ? IntegerToString(InpTimeExitMinutes) + " دقیقه" : IntegerToString(InpTimeExitBars) + " کندل"));
   g_initLogged = true;
   return(INIT_SUCCEEDED);
  }

//+------------------------------------------------------------------+
//| OnDeinit                                                         |
//+------------------------------------------------------------------+
void OnDeinit(const int reason)
  {
   if(g_emaH != INVALID_HANDLE)
     {
      IndicatorRelease(g_emaH);
      g_emaH = INVALID_HANDLE;
     }
   if(g_atrH != INVALID_HANDLE)
     {
      IndicatorRelease(g_atrH);
      g_atrH = INVALID_HANDLE;
     }
if(g_atrShortH != INVALID_HANDLE)
     {
      IndicatorRelease(g_atrShortH);
      g_atrShortH = INVALID_HANDLE;
     }
   if(g_atrLongH != INVALID_HANDLE)
     {
      IndicatorRelease(g_atrLongH);
      g_atrLongH = INVALID_HANDLE;
     }
   
   DsShutdown();
   if(g_htfH != INVALID_HANDLE)
     {
      IndicatorRelease(g_htfH);
      g_htfH = INVALID_HANDLE;
     }
   Print(RM_TAG, " متوقف,دلیل=", DeinitReasonText(reason), SessionInfo());
   if(InpVerbose)
      Print(RM_TAG, " خلاصه,کندل=", g_barsProcessed,
            ",بی سیگنال=", g_sigCount, ",رد=", g_rejectCount,
            ",ورود=", g_entryCount);
  }

//+------------------------------------------------------------------+
//| پیگیری نتیجه معاملات بسته شده برای شمارنده های ریسک              |
//+------------------------------------------------------------------+
void OnTradeTransaction(const MqlTradeTransaction &trans,
                        const MqlTradeRequest &request,
                        const MqlTradeResult &result)
  {
   if(trans.type != TRADE_TRANSACTION_DEAL_ADD)
      return;
   if(trans.symbol != _Symbol)
      return;
   if(!HistoryDealSelect(trans.deal))
      return;

   long magic = HistoryDealGetInteger(trans.deal, DEAL_MAGIC);
   if(magic != InpMagic)
      return;

   long entry = HistoryDealGetInteger(trans.deal, DEAL_ENTRY);
   if(entry != DEAL_ENTRY_OUT && entry != DEAL_ENTRY_OUT_BY)
      return;

   //--- سهم کارمزد معامله ورود , به نسبت حجم بسته شده , تا بستن پله ای هم درست شمرده شود
   double inComm = 0.0;
   double inVol  = 0.0;
   if(HistorySelectByPosition((long)trans.position))
     {
      int dn = HistoryDealsTotal();
      for(int i = 0; i < dn; i++)
        {
         ulong dtk = HistoryDealGetTicket(i);
         if(dtk == 0)
            continue;
         if(HistoryDealGetInteger(dtk, DEAL_ENTRY) != DEAL_ENTRY_IN)
            continue;
         inComm += HistoryDealGetDouble(dtk, DEAL_COMMISSION);
         inVol  += HistoryDealGetDouble(dtk, DEAL_VOLUME);
        }
     }
   double outVol = HistoryDealGetDouble(trans.deal, DEAL_VOLUME);
   double net = HistoryDealGetDouble(trans.deal, DEAL_PROFIT)
                + HistoryDealGetDouble(trans.deal, DEAL_SWAP)
                + HistoryDealGetDouble(trans.deal, DEAL_COMMISSION);
   if(inVol > 0.0 && outVol > 0.0)
      net += inComm * (outVol / inVol);
   RefreshDaily();
   g_dayPnL += net;
   if(net < 0.0)
     {
      g_consecLoss++;
      //--- ثبت زمان استاپ , برای کول داون ورود دوباره
      g_lastStopTime = iTime(_Symbol, g_tf, 0);
      //--- ثبت جهت استاپ , بستن خرید یعنی پوزیشن فروش بوده است
      int dType = (int)HistoryDealGetInteger(trans.deal, DEAL_TYPE);
      StopMemAdd((dType == DEAL_TYPE_BUY) ? -1 : 1);
     }
   else
      if(net > 0.0)
         g_consecLoss = 0;
   //--- شمارنده حساب محور , مشترک بین همه چارت ها با همین مجیک
   if(InpAcctDailyCap)
     {
      AcctPnlAdd(net);
      if(net < 0.0)
         AcctConsSet(AcctConsLosses() + 1);
      else
         if(net > 0.0)
            AcctConsSet(0);
     }

   if(InpVerbose)
      Print(RM_TAG, " نتیجه,خالص=", DoubleToString(net, 2),
            ",نتیجه روز=", DoubleToString(g_dayPnL, 2),
            ",ضرر پیوسته=", g_consecLoss);
  }

//+------------------------------------------------------------------+
//| قیمت های یک کندل در یک شیفت , میانبر مسیرهای ورود                 |
//+------------------------------------------------------------------+
double CloseAt(const int shift)
  {
   double a[1];
   if(CopyClose(_Symbol, g_tf, shift, 1, a) != 1)
      return(EMPTY_VALUE);
   return(a[0]);
  }

double HighAt(const int shift)
  {
   double a[1];
   if(CopyHigh(_Symbol, g_tf, shift, 1, a) != 1)
      return(EMPTY_VALUE);
   return(a[0]);
  }

double LowAt(const int shift)
  {
   double a[1];
   if(CopyLow(_Symbol, g_tf, shift, 1, a) != 1)
      return(EMPTY_VALUE);
   return(a[0]);
  }

//+------------------------------------------------------------------+
//| مسیر ورود زودهنگام , کراس تازه میانگین با شیب هم جهت               |
//| شرط , فاصله از کراس کمتر از سقف کندل , فاصله کسری از حد اصلی      |
//| و شیب میانگین در پنجره تنظیمی هم جهت با معامله                    |
//+------------------------------------------------------------------+
bool EarlySignal(int &dir, const int shift)
  {
   dir = 0;
   int maxBars = InpEarlyMaxBars;
   if(maxBars < 1)
      maxBars = 1;
   int slopeBars = InpEarlySlopeBars;
   if(slopeBars < 2)
      slopeBars = 2;

   double maNow  = EmaBuf(EMA_BUF_MA, shift);
   double maPast = EmaBuf(EMA_BUF_MA, shift + slopeBars);
   if(maNow == EMPTY_VALUE || maPast == EMPTY_VALUE)
      return(false);
   double slope = maNow - maPast;

   int found = -1;
   int foundDir = 0;
   for(int k = shift; k <= shift + maxBars; k++)
     {
      double c1 = CloseAt(k);
      double c2 = CloseAt(k + 1);
      double m1 = EmaBuf(EMA_BUF_MA, k);
      double m2 = EmaBuf(EMA_BUF_MA, k + 1);
      if(c1 == EMPTY_VALUE || c2 == EMPTY_VALUE)
         continue;
      if(m1 == EMPTY_VALUE || m2 == EMPTY_VALUE)
         continue;
      if(c1 > m1 && c2 <= m2)
        {
         found = k - shift;
         foundDir = 1;
         break;
        }
      if(c1 < m1 && c2 >= m2)
        {
         found = k - shift;
         foundDir = -1;
         break;
        }
     }

   if(found < 0 || found > maxBars)
      return(false);

   double distVal = EmaBuf(EMA_BUF_DIST, shift);
   if(distVal == EMPTY_VALUE)
      return(false);
   double need = InpEarlyDistFactor * InpMinDistATR;
   if(MathAbs(distVal) < need)
      return(false);

   if(foundDir > 0 && slope <= 0.0)
      return(false);
   if(foundDir < 0 && slope >= 0.0)
      return(false);

   dir = foundDir;
   if(InpReverseSignal)
      dir = -dir;
   return(true);
  }

//+------------------------------------------------------------------+
//| مسیر ورود شکست فشردگی , محدوده تنگ و بسته شدن بیرون لبه با ریتست  |
//+------------------------------------------------------------------+
bool RangeBreakoutSignal(int &dir, const int shift)
  {
   dir = 0;
   if(!InpRangeBreakout)
      return(false);
   double dist = EmaBuf(EMA_BUF_DIST, shift);
   if(dist == EMPTY_VALUE)
      return(false);
   if(MathAbs(dist) >= InpMinDistATR)
      return(false);
   double atr = AtrAt(shift);
   if(atr <= 0.0)
      return(false);

   int n = InpRangeBars;
   if(n < 3)
      n = 3;

   double hi = HighAt(shift + 1);
   double lo = LowAt(shift + 1);
   if(hi == EMPTY_VALUE || lo == EMPTY_VALUE)
      return(false);
   for(int k = 2; k <= n; k++)
     {
      double hh = HighAt(shift + k);
      double ll = LowAt(shift + k);
      if(hh == EMPTY_VALUE || ll == EMPTY_VALUE)
         return(false);
      if(hh > hi)
         hi = hh;
      if(ll < lo)
         lo = ll;
     }

   double width = hi - lo;
   if(width < InpRangeMinATR * atr)
      return(false);
   if(InpRangeMaxATR > 0.0 && width > InpRangeMaxATR * atr)
      return(false);

   double c = CloseAt(shift);
   if(c == EMPTY_VALUE)
      return(false);
   if(c > hi)
      dir = 1;
   else
      if(c < lo)
         dir = -1;
      else
         return(false);

   if(InpReverseSignal)
      dir = -dir;
   return(true);
  }

bool TrendPullbackSignal(int &dir, const int shift)
  {
   dir = 0;
   if(!InpTrendPullback)
      return(false);
   double dist = EmaBuf(EMA_BUF_DIST, shift);
   if(dist == EMPTY_VALUE)
      return(false);
   if(MathAbs(dist) < InpTrendMinDistATR)
      return(false);
   double atr = AtrAt(shift);
   if(atr <= 0.0)
      return(false);

   int n = InpPullbackBars;
   if(n < 2)
      n = 2;

   double c  = CloseAt(shift);
   double h1 = HighAt(shift + 1);
   double l1 = LowAt(shift + 1);
   if(c == EMPTY_VALUE || h1 == EMPTY_VALUE || l1 == EMPTY_VALUE)
      return(false);

   double hiNear = HighAt(shift);
   double loNear = LowAt(shift);
   double hiPrev = HighAt(shift + n);
   double loPrev = LowAt(shift + n);
   if(hiNear == EMPTY_VALUE || loNear == EMPTY_VALUE ||
      hiPrev == EMPTY_VALUE || loPrev == EMPTY_VALUE)
      return(false);

   for(int k = 1; k <= n; k++)
     {
      double hh = HighAt(shift + k);
      double ll = LowAt(shift + k);
      double hp = HighAt(shift + n + k);
      double lp = LowAt(shift + n + k);
      if(hh == EMPTY_VALUE || ll == EMPTY_VALUE ||
         hp == EMPTY_VALUE || lp == EMPTY_VALUE)
         return(false);
      if(hh > hiNear)
         hiNear = hh;
      if(ll < loNear)
         loNear = ll;
      if(hp > hiPrev)
         hiPrev = hp;
      if(lp < loPrev)
         loPrev = lp;
     }

   if((hiNear - loNear) < InpPullbackMinATR * atr)
      return(false);

   if(dist > 0.0)
     {
      if(loNear >= loPrev)
         return(false);
      if(c <= h1)
         return(false);
      dir = 1;
     }
   else
     {
      if(hiNear <= hiPrev)
         return(false);
      if(c >= l1)
         return(false);
      dir = -1;
     }

   if(InpReverseSignal)
      dir = -dir;
   return(true);
  }

//+------------------------------------------------------------------+
//| مسیر بازگشت به میانگین , پر کردن دوره های داخل نوار              |
//| شرط , فاصله در بازه تنظیمی , شیب آرام میانگین , جهت رو به میانگین |
//+------------------------------------------------------------------+
bool FadeSignal(int &dir, const int shift)
  {
   dir = 0;
   if(!InpFadeEntry)
      return(false);
   double dist = EmaBuf(EMA_BUF_DIST, shift);
   if(dist == EMPTY_VALUE)
      return(false);
   double absDist = MathAbs(dist);
   if(absDist < InpFadeMinATR || absDist >= InpMinDistATR)
      return(false);
   if(InpFadeSlopeMaxATR > 0.0)
     {
      int slopeBars = InpEarlySlopeBars;
      if(slopeBars < 2)
         slopeBars = 2;
      double maNow  = EmaBuf(EMA_BUF_MA, shift);
      double maPast = EmaBuf(EMA_BUF_MA, shift + slopeBars);
      double atr    = AtrAt(shift);
      if(maNow == EMPTY_VALUE || maPast == EMPTY_VALUE || atr <= 0.0)
         return(false);
      if(MathAbs(maNow - maPast) / atr > InpFadeSlopeMaxATR)
         return(false);
     }
   dir = (dist > 0.0) ? -1 : 1;
   if(InpReverseSignal)
      dir = -dir;
   return(true);
  }

bool BoxSignal(int &dir, const int shift)
  {
   dir = 0;
   double atr = AtrAt(shift);
   if(atr <= 0.0)
      return(false);

   int bars = InpBoxBars;
   if(bars < 5)
      bars = 5;
   int skip = InpRetestMaxBars;
   if(skip < 1)
      skip = 1;

   double hi = SwingHigh(shift + skip, bars);
   double lo = SwingLow(shift + skip, bars);
   if(hi == EMPTY_VALUE || lo == EMPTY_VALUE)
      return(false);
   if((hi - lo) > InpBoxAtrFactor * atr)
      return(false);

   double c = CloseAt(shift);
   double h = HighAt(shift);
   double l = LowAt(shift);
   if(c == EMPTY_VALUE || h == EMPTY_VALUE || l == EMPTY_VALUE)
      return(false);

   double touch = 0.10 * atr;
   if(c > hi && l <= hi + touch)
     {
      dir = 1;
      if(InpReverseSignal)
         dir = -dir;
      return(true);
     }
   if(c < lo && h >= lo - touch)
     {
      dir = -1;
      if(InpReverseSignal)
         dir = -dir;
      return(true);
     }
   return(false);
  }

//+------------------------------------------------------------------+
//| بررسی دوره ای شرط ها , فقط گزارش است و هیچ سفارشی ارسال نمی کند   |
//| بررسی بی صدا انجام می شود و فقط یک خط خلاصه چاپ می گردد            |
//+------------------------------------------------------------------+
void PeriodicCheck()
  {
   int mins = InpCheckMinutes;
   if(mins <= 0)
      return;
   datetime now = TimeCurrent();
   if(g_lastBeat > 0 && (now - g_lastBeat) < (mins * 60))
      return;
   g_lastBeat = now;

   int longs  = 0;
   int shorts = 0;
   CountOwn((ulong)InpMagic, longs, shorts);

   double atr = AtrAt(InpSignalShift);
   double sig = EmaBuf(EMA_BUF_SIGNAL, InpSignalShift);
   double dst = EmaBuf(EMA_BUF_DIST, InpSignalShift);

   //--- شرط ها بدون سکوت ارزیابی می شوند , قبول یا رد هر شرط در تب کارشناسان و فایل لاگ چاپ می شود

   string block = "";
   if(!InpAllowTrade)
      block = "کلید معامله";
   else if(!TradePermitted())
      block = "اجازه ترمینال";
   else if(!RiskLimitsOk())
      block = "ریسک روزانه";
   else if(!HourFilterOk())
      block = "ساعت";
   else if(!DayFilterOk())
      block = "روز";
   else if(!AtrCapOk())
      block = "ATR";
   else if(!SpreadOk())
      block = "اسپرد";
   else if(InpMaxPositions > 0 && (longs + shorts) >= InpMaxPositions)
      block = "سقف پوزیشن";
   else if(!SignalReady())
      block = "آماده داده";
   g_silent = false;

   string ready = "بله";
   if(block != "")
      ready = "خیر,مانع=" + block;

   string distTxt = "نامعلوم";
   if(dst != EMPTY_VALUE)
      distTxt = DoubleToString(MathAbs(dst), 2) + " ATR";

   Print(RM_TAG, " بررسی,آماده=", ready,
         ",وضعیت=", StateText((int)sig),
         ",فاصله=", distTxt,
         ",ATR=", DoubleToString(atr / _Point, 0),
         ",اسپرد=", DoubleToString(SpreadPoints(), 0),
         ",باز=", longs + shorts);
  }

//+------------------------------------------------------------------+
//| OnTimer , سرویس دیتاست و بررسی دوره ای شرط ها                    |
//+------------------------------------------------------------------+
void OnTimer()
  {
   DsService();
   PeriodicCheck();
  }

//+------------------------------------------------------------------+
void OnTick()
  {
   double equity = AccountInfoDouble(ACCOUNT_EQUITY);
   DsService();
   if(equity > g_peakEquity)
     {
      g_peakEquity = equity;
      AcctPeakSave(equity);
     }

   RefreshDaily();

   if(!LicenseOk())
      return;

   ManagePositions();

   if(WeekendBlocked())
     {
      CloseAllOwn("پایان هفته");
      return;
     }

   //--- از این نقطه به بعد فقط در کندل تازه , تا لاگ روی هر تیک پر نشود
   datetime barTime = iTime(_Symbol, g_tf, 0);
   if(barTime == 0)
      return;
   if(barTime == g_lastBarTime)
      return;

   //--- این دو پیام فقط یک بار در هر کندل , نه روی هر تیک
   bool warnOnce = (barTime != g_lastWarnBar);

   if(!InpAllowTrade)
     {
      if(warnOnce)
        {
         g_lastWarnBar = barTime;
         CondMsg("کلید معامله", false, "خاموش,بدون ورود", "");
         if(InpVerbose && InpTradeWasLogged)
            Print(RM_TAG, " اجازه معامله خاموش,فقط مدیریت پوزیشن اجرا می شود");
        }
      return;
     }

   if(!SignalReady())
     {
      if(warnOnce)
        {
         g_lastWarnBar = barTime;
         CondMsg("آماده داده", false, "هندل یا کندل کم است,بدون ورود", "");
         if(InpVerbose)
            Print(RM_TAG, " داده آماده نیست,هندل=",
                  (g_emaH == INVALID_HANDLE ? "نامعتبر" : "معتبر"),
                  ",محاسبه=", (g_emaH == INVALID_HANDLE ? 0 : BarsCalculated(g_emaH)),
                  ",لازم=", InpSignalShift + 2);
        }
      return;
     }

   g_lastBarTime = barTime;
   g_barsProcessed++;

   if(!TradePermitted())
      return;
   if(DupInstance())
     {
      g_rejectCount++;
      CondMsg("نمونه تکراری", false, "اکسپرت دیگری روی همین نماد با همین مجیک باز است", "");
      return;
     }
   if(!RiskLimitsOk())
      return;

   int shift = InpSignalShift;
   double sigVal = EmaBuf(EMA_BUF_SIGNAL, shift);
   double prevVal= EmaBuf(EMA_BUF_SIGNAL, shift + 1);
   if(sigVal == EMPTY_VALUE || prevVal == EMPTY_VALUE)
     {
      CondMsg("خواندن سیگنال", false, "بافر خالی,بدون ورود", "");
      return;
     }

   int sig  = (int)sigVal;
   int prev = (int)prevVal;
   if(InpReverseSignal)
     {
      sig  = -sig;
      prev = -prev;
     }

   if(InpVerbose)
      Print(RM_TAG, " کندل,", TimeToString(barTime, TIME_MINUTES),
            ",", StateText(sig), ",قبل=", StateText(prev),
            ",اسپرد=", DoubleToString(SpreadPoints(), 0));

   if(InpCloseOnOpposite && sig != 0)
      CloseOpposite(sig);

   int dir = 0;
   bool fromTrend = false;
   string reason = "";
   double distNeed = InpMinDistATR;
   bool   fromZone = false;

   //--- مسیر یک , ورود محدوده , رفتار نسخه دو
   if(InpEntryZone && sig != 0)
     {
      bool fresh = true;
      if(InpEntryMode == ENTRY_ON_ZONE_CHANGE)
        {
         if(sig > 0 && prev == 1)
            fresh = false;
         if(sig < 0 && prev == -1)
            fresh = false;
        }
      if(fresh)
        {
         dir = sig;
         reason   = (sig > 0) ? "محدوده خرید" : "محدوده فروش";
         fromZone = true;
        }
     }

   //--- اگر فاصله از سقف گذشته باشد , مسیر محدوده رها می شود تا مسیر پولبک شانس داشته باشد
   if(dir != 0 && fromZone)
     {
      double dNow = EmaBuf(EMA_BUF_DIST, shift);
      if(dNow != EMPTY_VALUE && InpMaxDistATR > 0.0 && MathAbs(dNow) > InpMaxDistATR)
        {
         dir = 0;
         fromZone = false;
         reason = "";
        }
     }

   //--- مسیر دو , ورود زودهنگام , مکمل ابتدای روند
   if(dir == 0 && InpEntryEarly)
     {
      int d = 0;
      if(EarlySignal(d, shift))
        {
         dir = d;
         reason = (d > 0) ? "کراس زودهنگام خرید" : "کراس زودهنگام فروش";
         distNeed = InpEarlyDistFactor * InpMinDistATR;
        }
     }

   //--- مسیر سه , شکست فشردگی با ریتست لبه
   //--- مسیر پنج , شکست محدوده کوتاه , برای دوره هایی که قیمت نزدیک میانگین است
   if(dir == 0 && InpRangeBreakout)
     {
      int d = 0;
      if(RangeBreakoutSignal(d, shift))
        {
         dir = d;
         reason = (d > 0) ? "شکست محدوده خرید" : "شکست محدوده فروش";
        }
     }

   //--- مسیر چهار , پولبک در روند قوی , برای دوره هایی که فاصله از میانگین از سقف گذشته است
   if(dir == 0 && InpTrendPullback)
     {
      int d = 0;
      if(TrendPullbackSignal(d, shift))
        {
         dir = d;
         reason = (d > 0) ? "پولبک روند صعودی" : "پولبک روند نزولی";
         fromTrend = true;
        }
     }

   //--- مسیر سه , شکست فشردگی با ریتست لبه
   if(dir == 0 && InpEntryBreakout)
     {
      int d = 0;
      if(BoxSignal(d, shift))
        {
         dir = d;
         reason = (d > 0) ? "شکست فشردگی خرید" : "شکست فشردگی فروش";
        }
     }

   //--- مسیر شش , بازگشت به میانگین , آخرین مسیر و پرکننده دوره های داخل نوار
   if(dir == 0 && InpFadeEntry)
     {
      int d = 0;
      if(FadeSignal(d, shift))
        {
         dir = d;
         reason = (d > 0) ? "بازگشت به میانگین خرید" : "بازگشت به میانگین فروش";
         distNeed = InpFadeMinATR;
        }
     }

   if(dir == 0)
     {
      g_sigCount++;
      if(InpVerbose)
        {
         string why = "";
         if(!InpEntryZone && !InpEntryEarly && !InpEntryBreakout && !InpFadeEntry)
            why = "مسیر ورود خاموش";
         else if(sig == 0)
            why = "قیمت داخل محدوده";
         else
            why = "وضعیت ماندگار";
         Print(RM_TAG, " بی سیگنال,دلیل=", why,
               ",وضعیت=", StateText(sig), ",قبل=", StateText(prev));
        }
      return;
     }

   //--- کول داون پس از استاپ , تا در همان روند شکست خورده دوباره ورود نشود
   if(InpReentryCooldownBars > 0 && g_lastStopTime > 0)
     {
      int barsSince = iBarShift(_Symbol, g_tf, g_lastStopTime, false);
      if(barsSince >= 0 && barsSince < InpReentryCooldownBars)
        {
         g_rejectCount++;
         CondMsg("کول داون", false,
                 StringFormat("کندل گذشته از استاپ=%d", barsSince),
                 StringFormat("لازم=%d", InpReentryCooldownBars));
         return;
        }
     }

   //--- شرط جهت مجاز
   bool dirAllowed = (dir > 0) ? InpAllowLong : InpAllowShort;
   CondMsg("جهت مجاز", dirAllowed,
           StringFormat("جهت=%s,مسیر=%s", (dir > 0 ? "خرید" : "فروش"), reason),
           (dir > 0 ? "خرید=" + OnOff(InpAllowLong) : "فروش=" + OnOff(InpAllowShort)));
   if(!dirAllowed)
     {
      g_rejectCount++;
      return;
     }

   //--- گیت جهت روند , ضد ورود خلاف روند قوی
   if(!TrendGateOk(dir, shift))
     {
      g_rejectCount++;
      return;
     }

   //--- قفل تکرار هم جهت , ضد ورود دوباره پس از استاپ های پیوسته
   if(!StopLockOk(dir))
     {
      g_rejectCount++;
      return;
     }

   //--- شرط سقف یک پوزیشن
   int longs = 0;
   int shorts = 0;
   CountOwn((ulong)InpMagic, longs, shorts);
   bool posOk = true;
   if(InpMaxPositions > 0 && (longs + shorts) >= InpMaxPositions)
      posOk = false;
   CondMsg("سقف پوزیشن", posOk,
           StringFormat("باز=%d,خرید=%d,فروش=%d", longs + shorts, longs, shorts),
           (InpMaxPositions > 0 ? "سقف=" + PosLimitText(InpMaxPositions) : "خاموش"));
   if(!posOk)
     {
      g_rejectCount++;
      return;
     }

   //--- شرط ساعت , روز , سقف نوسان و سقف اسپرد
   if(!HourFilterOk())
     {
      g_rejectCount++;
      return;
     }
   if(!DayFilterOk())
     {
      g_rejectCount++;
      return;
     }
   if(!AtrCapOk())
     {
      g_rejectCount++;
      return;
     }
if(!RegimeOk())
     {
      g_rejectCount++;
      return;
     }
   
   if(!SpreadOk())
     {
      g_rejectCount++;
      return;
     }

   //--- شرط فاصله از میانگین , فقط در مسیر محدوده بازدارنده است
   //--- در مسیرهای زودهنگام و شکست , این شرط گزارشی است و رفتار قبلی حفظ می شود
   bool distSoft = !fromZone;
   if(!DistFilterOk(dir, shift, distNeed, distSoft, fromTrend))
     {
      g_rejectCount++;
      return;
     }

   //--- شرط تایم فریم مرجع
   if(!HtfAllows(dir))
     {
      g_rejectCount++;
      return;
     }

   if(OpenTrade(dir > 0, shift, reason))
      g_entryCount++;
   else
      g_rejectCount++;
  }
//+------------------------------------------------------------------+

//+