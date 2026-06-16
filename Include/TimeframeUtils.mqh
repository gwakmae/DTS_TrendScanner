//+------------------------------------------------------------------+
//|                         TimeframeUtils.mqh                       |
//+------------------------------------------------------------------+
#ifndef DTS_TIMEFRAMEUTILS_MQH
#define DTS_TIMEFRAMEUTILS_MQH

#include "Defines.mqh"
#include "Globals.mqh"   // InpColor*, InpWidth* input 사용을 위해

string TFToString(ENUM_TIMEFRAMES tf)
{
   switch(tf)
   {
      case PERIOD_M1:  return "M1";
      case PERIOD_M5:  return "M5";
      case PERIOD_M15: return "M15";
      case PERIOD_M30: return "M30";
      case PERIOD_H1:  return "H1";
      case PERIOD_H4:  return "H4";
      case PERIOD_D1:  return "D1";
      case PERIOD_W1:  return "W1";
      case PERIOD_MN1: return "MN1";
      default:         return EnumToString(tf);
   }
}

ENUM_TIMEFRAMES SourceTF(ENUM_DTS_SOURCE s)
{
   if(s == DTS_SRC_MONTHLY) return PERIOD_MN1;
   if(s == DTS_SRC_WEEKLY)  return PERIOD_W1;
   if(s == DTS_SRC_DAILY)   return PERIOD_D1;
   if(s == DTS_SRC_H4)      return PERIOD_H4;
   return PERIOD_D1;
}

string SourcePrefix(ENUM_DTS_SOURCE s)
{
   if(s == DTS_SRC_MONTHLY) return "MN";
   if(s == DTS_SRC_WEEKLY)  return "W";
   if(s == DTS_SRC_DAILY)   return "D";
   if(s == DTS_SRC_H4)      return "H4";
   return "D";
}

color SourceColor(ENUM_DTS_SOURCE s)
{
   if(s == DTS_SRC_MONTHLY) return InpColorMonthly;
   if(s == DTS_SRC_WEEKLY)  return InpColorWeekly;
   if(s == DTS_SRC_DAILY)   return InpColorDaily;
   if(s == DTS_SRC_H4)      return InpColorH4;
   return InpColorDaily;
}

int GradeWidth(int grade)
{
   if(grade == 0) return InpWidthS;
   if(grade == 1) return InpWidthA;
   return InpWidthB;
}

string GradeStr(int grade)
{
   if(grade == 0) return "S";
   if(grade == 1) return "A";
   return "B";
}

string PriceToString(double price)
{
   return DoubleToString(price, _Digits);
}

//+------------------------------------------------------------------+
//| 미래 봉 시간 생성                                                 |
//+------------------------------------------------------------------+
datetime AddBarsTime(datetime baseTime, ENUM_DTS_SOURCE s, int bars)
{
   if(s == DTS_SRC_MONTHLY)
   {
      MqlDateTime mt; TimeToStruct(baseTime, mt);
      mt.mon += bars;
      while(mt.mon > 12){ mt.mon -= 12; mt.year++; }
      while(mt.mon < 1) { mt.mon += 12; mt.year--; }
      mt.day=1; mt.hour=0; mt.min=0; mt.sec=0;
      return StructToTime(mt);
   }

   if(s == DTS_SRC_WEEKLY)
      return baseTime + (datetime)bars * 7 * 24 * 3600;

   if(s == DTS_SRC_H4)
      return baseTime + (datetime)bars * 4 * 3600;

   // Daily: 영업일 기준 주말 스킵
   datetime t = baseTime;
   int added = 0;
   while(added < bars)
   {
      t += 24*3600;
      MqlDateTime mt; TimeToStruct(t, mt);
      if(mt.day_of_week != 0 && mt.day_of_week != 6)
         added++;
   }
   return t;
}

#endif // DTS_TIMEFRAMEUTILS_MQH
