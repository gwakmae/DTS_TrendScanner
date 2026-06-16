//+------------------------------------------------------------------+
//|                          FractalMapper.mqh                       |
//|  상위 TF(MN/W/D) 봉 인덱스 라인을 현재 차트 봉 시간에 정렬.       |
//|  가격은 항상 HTF 봉 인덱스 공식으로 계산하고, 그 점을 현재 차트   |
//|  봉 시간 위치에 찍어 폴리라인으로 그린다(차트 반응성 유지).      |
//+------------------------------------------------------------------+
#ifndef DTS_FRACTALMAPPER_MQH
#define DTS_FRACTALMAPPER_MQH

#include "DataTypes.mqh"
#include "TimeframeUtils.mqh"

//+------------------------------------------------------------------+
//| 시간 t 를 상위 TF 봉의 분수 인덱스(series 기준)로 변환            |
//|  - series 인덱스: 0=현재봉, 클수록 과거                           |
//|  - t 가 두 봉 사이면 선형 보간                                    |
//|  - t 가 최신봉보다 미래면 음수 인덱스로 외삽                      |
//+------------------------------------------------------------------+
double HtfFractionalIndex(ENUM_DTS_SOURCE s, datetime t)
{
   ENUM_TIMEFRAMES tf = SourceTF(s);

   int shift = iBarShift(_Symbol, tf, t, false);

   datetime tBar = iTime(_Symbol, tf, shift);
   if(tBar == 0)
      return (double)shift;

   datetime tNewer = iTime(_Symbol, tf, MathMax(shift - 1, 0)); // 한 칸 미래 봉

   // 미래 외삽: t 가 최신봉(shift=0)보다 미래
   datetime tLatest = iTime(_Symbol, tf, 0);
   if(t >= tLatest)
   {
      double barSec = (double)PeriodSeconds(tf);
      if(barSec <= 0) barSec = 86400;
      double sec = (double)(t - tLatest);
      return -(sec / barSec);   // 미래로 갈수록 인덱스 음수
   }

   if(shift <= 0)
      return 0.0;

   // 두 봉(tBar=과거쪽, tNewer=미래쪽) 사이 선형 보간
   double span = (double)(tNewer - tBar);
   if(span <= 0)
      return (double)shift;

   double frac = (double)(t - tBar) / span;   // 0(=tBar) ~ 1(=tNewer)
   return (double)shift - frac;               // tBar=shift, tNewer=shift-1
}

//+------------------------------------------------------------------+
//| HTF 봉 인덱스 공식으로 가격 계산                                  |
//|  value(idx) = pOld + slopePerBar * (idxOld - idx)                |
//|  (idx 가 작아질수록 미래)                                         |
//+------------------------------------------------------------------+
double FractalPrice(const DtsLine &ln, double htfIdx)
{
   return ln.pOld + ln.slopePerBar * ((double)ln.idxOld - htfIdx);
}

#endif // DTS_FRACTALMAPPER_MQH
