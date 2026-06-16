//+------------------------------------------------------------------+
//|                       DTS_TrendScanner.mq5                       |
//|     Monthly + Weekly + Daily + Optional H4 Trendline Scanner     |
//|   봉 인덱스 기반 계산 + 현재차트 봉마다 폴리라인(프랙탈) 렌더링    |
//+------------------------------------------------------------------+
#property copyright "DTS"
#property version   "4.10"
#property description "DTS TrendScanner - MN1/W1/D1 + optional H4 fractal trendlines on lower TF"
#property indicator_chart_window
#property indicator_plots 0

#include "Include/Defines.mqh"
#include "Include/DataTypes.mqh"
#include "Include/Globals.mqh"
#include "Include/TimeframeUtils.mqh"
#include "Include/FractalMapper.mqh"
#include "Include/Renderer.mqh"
#include "Include/ScanEngine.mqh"

//+------------------------------------------------------------------+
int OnInit()
{
   IndicatorSetString(INDICATOR_SHORTNAME, "DTS TrendScanner");

   g_atrHandle = iATR(_Symbol, PERIOD_D1, 14);
   if(g_atrHandle == INVALID_HANDLE)
   {
      Print("[DTS] ATR handle failed");
      return INIT_FAILED;
   }

   g_lastScanDailyBar = 0;
   g_lastScanH4Bar    = 0;
   g_scanOK           = false;
   g_lineCount        = 0;
   ArrayResize(g_lines, 0);

   DeleteDTSObjects();

   PrintFormat("[DTS] init done. chart=%s", TFToString((ENUM_TIMEFRAMES)Period()));
   return INIT_SUCCEEDED;
}

//+------------------------------------------------------------------+
void OnDeinit(const int reason)
{
   if(g_atrHandle != INVALID_HANDLE)
      IndicatorRelease(g_atrHandle);

   DeleteDTSObjects();
   ArrayResize(g_lines, 0);
   g_lineCount = 0;

   Print("[DTS] deinit");
}

//+------------------------------------------------------------------+
int OnCalculate(const int        rates_total,
                const int        prev_calculated,
                const datetime  &time[],
                const double    &open[],
                const double    &high[],
                const double    &low[],
                const double    &close[],
                const long      &tick_volume[],
                const long      &volume[],
                const int       &spread[])
{
   datetime curDailyBar = iTime(_Symbol, PERIOD_D1, 0);
   if(curDailyBar == 0)
      return rates_total;

   datetime curH4Bar = 0;
   if(InpShowH4)
   {
      curH4Bar = iTime(_Symbol, PERIOD_H4, 0);
      if(curH4Bar == 0)
         return rates_total;
   }

   bool needScan = false;

   if(!g_scanOK)
      needScan = true;

   if(curDailyBar != g_lastScanDailyBar)
      needScan = true;

   // H4 옵션이 켜진 경우에는 H4 새 봉마다 재스캔
   if(InpShowH4 && curH4Bar != g_lastScanH4Bar)
      needScan = true;

   // 스캔 조건이 아니면 스킵.
   // 단 폴리라인은 차트 변화 시 OnChartEvent에서 다시 그린다.
   if(!needScan)
      return rates_total;

   RunFullScan();
   RedrawAllLines();
   return rates_total;
}

//+------------------------------------------------------------------+
void OnChartEvent(const int id,
                  const long &lparam,
                  const double &dparam,
                  const string &sparam)
{
   // 스크롤/줌/리사이즈 시 폴리라인 좌표를 현재 차트 봉에 맞춰 다시 그린다.
   if(id == CHARTEVENT_CHART_CHANGE)
      RedrawAllLines();
}
//+------------------------------------------------------------------+
