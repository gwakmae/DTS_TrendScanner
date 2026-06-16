//+------------------------------------------------------------------+
//|                            Renderer.mqh                          |
//|  추세선을 "현재 차트 봉마다 점을 찍는" 폴리라인으로 그린다.      |
//|  각 점 가격은 FractalMapper 의 HTF 봉 인덱스 공식으로 계산 →     |
//|  차트 반응성을 유지하면서 TF 변경 시에도 같은 기준 유지.         |
//+------------------------------------------------------------------+
#ifndef DTS_RENDERER_MQH
#define DTS_RENDERER_MQH

#include "Globals.mqh"
#include "TimeframeUtils.mqh"
#include "FractalMapper.mqh"

//+------------------------------------------------------------------+
void DeleteDTSObjects()
{
   int total = ObjectsTotal(0, 0, -1);
   for(int i = total - 1; i >= 0; i--)
   {
      string nm = ObjectName(0, i, 0, -1);
      if(StringFind(nm, DTS_PREFIX) == 0)
         ObjectDelete(0, nm);
   }
}

//+------------------------------------------------------------------+
//| 한 세그먼트(OBJ_TREND) 생성/갱신                                  |
//+------------------------------------------------------------------+
void DrawSeg(string name, datetime t1, double p1, datetime t2, double p2,
             color clr, int width, string tooltip)
{
   if(ObjectFind(0, name) < 0)
      ObjectCreate(0, name, OBJ_TREND, 0, t1, p1, t2, p2);
   else
   {
      ObjectMove(0, name, 0, t1, p1);
      ObjectMove(0, name, 1, t2, p2);
   }

   ObjectSetInteger(0, name, OBJPROP_COLOR, clr);
   ObjectSetInteger(0, name, OBJPROP_WIDTH, width);
   ObjectSetInteger(0, name, OBJPROP_STYLE, STYLE_SOLID);  // B도 실선
   ObjectSetInteger(0, name, OBJPROP_RAY_RIGHT, false);
   ObjectSetInteger(0, name, OBJPROP_RAY_LEFT, false);
   ObjectSetInteger(0, name, OBJPROP_SELECTABLE, false);
   ObjectSetInteger(0, name, OBJPROP_BACK, false);
   ObjectSetInteger(0, name, OBJPROP_HIDDEN, true);
   if(tooltip != "")
      ObjectSetString(0, name, OBJPROP_TOOLTIP, tooltip);
}

//+------------------------------------------------------------------+
//| 추세선 1개를 현재 차트 봉마다 폴리라인으로 그림                    |
//|  - 세그먼트는 이름 규칙으로 갱신/재사용(객체 폭증 방지)           |
//+------------------------------------------------------------------+
void DrawFractalLine(const DtsLine &ln)
{
   ENUM_TIMEFRAMES chartTf = (ENUM_TIMEFRAMES)Period();

   // 그릴 시간 구간을 현재 차트 봉 인덱스로 변환
   int shStart = iBarShift(_Symbol, chartTf, ln.tStart, false); // 과거(큰 인덱스)
   int shEnd   = iBarShift(_Symbol, chartTf, ln.tEnd,   false); // 미래(작은 인덱스)

   if(shStart < 0) shStart = Bars(_Symbol, chartTf) - 1;
   if(shEnd   < 0) shEnd   = 0;

   color clr   = SourceColor(ln.source);
   int   width = GradeWidth(ln.grade);

   string tip = "";
   if(InpShowTooltip)
      tip = StringFormat("%s-%s %s  T:%d R:%d  Score:%.1f",
                         SourcePrefix(ln.source), GradeStr(ln.grade),
                         ln.typeStr, ln.touches, ln.bodyRej, ln.score);

   string baseName = StringFormat("%s%s_L%d_seg", DTS_PREFIX, SourcePrefix(ln.source), ln.lineId);

   // 차트가 구간을 못 덮으면 두 끝점 직선으로 폴백
   if(shStart <= shEnd || shStart - shEnd > 100000)
   {
      double pS = FractalPrice(ln, HtfFractionalIndex(ln.source, ln.tStart));
      double pE = FractalPrice(ln, HtfFractionalIndex(ln.source, ln.tEnd));
      DrawSeg(baseName + "0", ln.tStart, pS, ln.tEnd, pE, clr, width, tip);

      // 남은 옛 세그먼트 정리
      int ex = 1;
      while(true)
      {
         string nm = baseName + IntegerToString(ex);
         if(ObjectFind(0, nm) < 0) break;
         ObjectDelete(0, nm);
         ex++;
      }
      return;
   }

   // 세그먼트가 많으면 스텝으로 솎음
   int totalBars = shStart - shEnd;
   int step = 1;
   if(totalBars > DTS_MAX_SEG)
      step = (int)MathCeil((double)totalBars / (double)DTS_MAX_SEG);

   datetime prevT = 0; double prevP = 0; bool hasPrev = false;
   int segNo = 0;

   for(int cs = shStart; cs >= shEnd; cs -= step)
   {
      datetime t = iTime(_Symbol, chartTf, cs);
      if(t == 0) continue;

      double htfIdx = HtfFractionalIndex(ln.source, t);
      double p = FractalPrice(ln, htfIdx);

      if(hasPrev)
      {
         string nm = baseName + IntegerToString(segNo);
         DrawSeg(nm, prevT, prevP, t, p, clr, width, (segNo==0 ? tip : ""));
         segNo++;
      }
      prevT = t; prevP = p; hasPrev = true;

      // 마지막 봉(shEnd) 포함 보정
      if(cs - step < shEnd && cs != shEnd)
         cs = shEnd + step;
   }

   // 이전 렌더보다 세그먼트가 줄었으면 남은 옛 객체 삭제
   int extra = segNo;
   while(true)
   {
      string nm = baseName + IntegerToString(extra);
      if(ObjectFind(0, nm) < 0)
         break;
      ObjectDelete(0, nm);
      extra++;
   }
}

//+------------------------------------------------------------------+
void RedrawAllLines()
{
   for(int i = 0; i < g_lineCount; i++)
      DrawFractalLine(g_lines[i]);

   ChartRedraw(0);
}

#endif // DTS_RENDERER_MQH
