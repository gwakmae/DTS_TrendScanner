//+------------------------------------------------------------------+
//|                            Globals.mqh                           |
//+------------------------------------------------------------------+
#ifndef DTS_GLOBALS_MQH
#define DTS_GLOBALS_MQH

#include "DataTypes.mqh"

//==================== Range ====================
input group "Range"
input bool   InpRangeAuto       = true;
input double InpRangeGapATR     = 1.0;
input double InpManualRangeHigh = 0.0;
input double InpManualRangeLow  = 0.0;

//==================== Monthly ====================
input group "Monthly (MN1)"
input bool   InpShowMonthly     = true;
input int    InpLookbackMonths  = 60;
input int    InpSwingLenMonths  = 1;
input int    InpMinTouchesM     = 2;
input double InpTouchTolPctM    = 0.30;
input int    InpMaxViolationM   = 3;
input bool   InpAllowCrossM     = true;
input int    InpMaxDrawM        = 6;
input int    InpExtendMonths    = 3;
input double InpDedupPricePctM  = 0.30;
input double InpDedupSlopeTolM  = 0.20;
input double InpSpanWeightM     = 5.0;

//==================== Weekly ====================
input group "Weekly (W1)"
input bool   InpShowWeekly      = true;
input int    InpLookbackWeeks   = 52;
input int    InpSwingLenWeeks   = 2;
input int    InpMinTouchesW     = 2;
input double InpTouchTolPctW    = 0.30;
input int    InpMaxViolationW   = 3;
input bool   InpAllowCrossW     = true;
input int    InpMaxDrawW        = 8;
input int    InpExtendWeeks     = 4;
input double InpDedupPricePctW  = 0.30;
input double InpDedupSlopeTolW  = 0.20;
input double InpSpanWeightW     = 5.0;

//==================== Daily ====================
input group "Daily (D1)"
input bool   InpShowDaily       = true;
input int    InpLookbackDays    = 60;
input int    InpSwingLen        = 2;
input int    InpMinTouchesD     = 2;
input double InpTouchTolPctD    = 0.30;
input int    InpMaxViolationD   = 3;
input bool   InpAllowCrossD     = true;
input int    InpMaxDrawD        = 10;
input int    InpExtendDays      = 10;
input double InpDedupPricePctD  = 0.30;
input double InpDedupSlopeTolD  = 0.20;
input double InpSpanWeightD     = 5.0;

//==================== H4 ====================
// 기본 OFF. 사용자가 속성에서 켠 경우에만 H4 추세선을 스캔한다.
// 인디케이터가 월/주/일 결과를 보고 자동 판단하지 않는다.
input group "H4 Optional"
input bool   InpShowH4          = false;
input int    InpLookbackH4      = 120;
input int    InpSwingLenH4      = 3;
input int    InpMinTouchesH4    = 2;
input double InpTouchTolPctH4   = 0.25;
input int    InpMaxViolationH4  = 3;
input bool   InpAllowCrossH4    = true;
input int    InpMaxDrawH4       = 10;
input int    InpExtendH4Bars    = 12;
input double InpDedupPricePctH4 = 0.25;
input double InpDedupSlopeTolH4 = 0.20;
input double InpSpanWeightH4    = 5.0;

//==================== Visual ====================
input group "Visual"
input bool   InpMagnetSnap      = true;
// TF별 고정 색상: 월=보라, 주=빨강, 일=갈색, H4=하늘색
input color  InpColorMonthly    = clrBlueViolet;
input color  InpColorWeekly     = clrRed;
input color  InpColorDaily      = clrSaddleBrown;
input color  InpColorH4         = clrDeepSkyBlue;
// 등급별 굵기. 색은 TF별 동일, 굵기로 중요도 표시.
input int    InpWidthS          = 4;
input int    InpWidthA          = 3;
input int    InpWidthB          = 2;
input bool   InpShowTooltip     = true;

//==================== 전역 상태 ====================
int      g_atrHandle        = INVALID_HANDLE;
datetime g_lastScanDailyBar = 0;
datetime g_lastScanH4Bar    = 0;
bool     g_scanOK           = false;

DtsLine  g_lines[];       // 확정된 모든 추세선
int      g_lineCount       = 0;

#endif // DTS_GLOBALS_MQH
