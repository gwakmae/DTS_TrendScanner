//+------------------------------------------------------------------+
//|                           ScanEngine.mqh                         |
//|  스윙 탐색 + 후보 생성 + Top 선별 (봉 인덱스 기반).               |
//|  결과를 g_lines 에 DtsLine 으로 저장 → Renderer 가 그림.         |
//|  HTF 정합: 두 앵커 봉의 실제 (시간,가격)을 그대로 저장.          |
//+------------------------------------------------------------------+
#ifndef DTS_SCANENGINE_MQH
#define DTS_SCANENGINE_MQH

#include "Globals.mqh"
#include "DataTypes.mqh"
#include "TimeframeUtils.mqh"
#include "Renderer.mqh"

//+------------------------------------------------------------------+
//| g_lines 에 추가 (폴리라인: 봉 인덱스 정의 + 그릴 구간)           |
//+------------------------------------------------------------------+
void AddLine(ENUM_DTS_SOURCE src, double pOld, int idxOld, double slope,
             datetime tStart, datetime tEnd, int grade, string typeStr,
             int touches, int bodyRej, double score)
{
   if(g_lineCount >= DTS_MAX_LINES)
      return;

   int n = ArraySize(g_lines);
   ArrayResize(g_lines, n + 1);

   g_lines[n].source      = src;
   g_lines[n].pOld        = pOld;
   g_lines[n].idxOld      = idxOld;
   g_lines[n].slopePerBar = slope;
   g_lines[n].tStart      = tStart;
   g_lines[n].tEnd        = tEnd;
   g_lines[n].grade       = grade;
   g_lines[n].typeStr     = typeStr;
   g_lines[n].touches     = touches;
   g_lines[n].bodyRej     = bodyRej;
   g_lines[n].score       = score;
   g_lines[n].lineId      = n;

   g_lineCount = n + 1;
}


//+------------------------------------------------------------------+
//| 단일 TF 스캔                                                      |
//+------------------------------------------------------------------+
void ScanTimeframe(ENUM_DTS_SOURCE src,
                   int lookback, int swingLen, int minTouches, double touchTolPct,
                   int maxViolation, bool allowCross, int maxDraw, int extendBars,
                   double dedupPricePct, double dedupSlopeTol, double spanWeight,
                   double atr, double rangeHigh, double rangeLow)
{
   ENUM_TIMEFRAMES tf = SourceTF(src);

   int bufSize = lookback + swingLen + 5;
   if(Bars(_Symbol, tf) < bufSize)
      return;

   double highs[],lows[],closes[],opens[];
   datetime times[];
   ArraySetAsSeries(highs,true);  ArraySetAsSeries(lows,true);
   ArraySetAsSeries(closes,true); ArraySetAsSeries(opens,true);
   ArraySetAsSeries(times,true);

   if(CopyHigh(_Symbol,tf,0,bufSize,highs)<bufSize)   return;
   if(CopyLow(_Symbol,tf,0,bufSize,lows)<bufSize)     return;
   if(CopyClose(_Symbol,tf,0,bufSize,closes)<bufSize) return;
   if(CopyOpen(_Symbol,tf,0,bufSize,opens)<bufSize)   return;
   if(CopyTime(_Symbol,tf,0,bufSize,times)<bufSize)   return;

   double tolerance = atr * touchTolPct;
   if(tolerance <= 0) return;

   //--- Swing 탐색 ---
   DtsSwing sw[];
   int sc = 0;
   int startBar = MathMax(swingLen,1);
   for(int i=startBar; i<lookback; i++)
   {
      bool isHigh=true;
      for(int k=1;k<=swingLen;k++)
         if(highs[i]<highs[i-k]||highs[i]<highs[i+k]){isHigh=false;break;}
      if(isHigh && sc<DTS_MAX_SWINGS)
      { ArrayResize(sw,sc+1); sw[sc].barIdx=i; sw[sc].price=highs[i]; sw[sc].type=+1; sw[sc].time=times[i]; sc++; }

      bool isLow=true;
      for(int k=1;k<=swingLen;k++)
         if(lows[i]>lows[i-k]||lows[i]>lows[i+k]){isLow=false;break;}
      if(isLow && sc<DTS_MAX_SWINGS)
      { ArrayResize(sw,sc+1); sw[sc].barIdx=i; sw[sc].price=lows[i]; sw[sc].type=-1; sw[sc].time=times[i]; sc++; }
   }
   if(sc<2) return;

   double fullSpan = (double)(lookback - 1);

   // 후보 임시 저장 (앵커 시간/가격 포함)
   double   cdPOld[], cdSlope[], cdProjNow[], cdScore[], cdPA[], cdPB[];
   int      cdIdxOld[], cdIdxNew[], cdTouch[], cdBody[];
   string   cdType[];
   datetime cdTA[], cdTB[];
   int cc = 0;

   for(int a=0;a<sc-1;a++)
   {
      for(int b=a+1;b<sc;b++)
      {
         if(cc >= DTS_MAX_CAND) break;
         if(sw[a].barIdx==sw[b].barIdx && MathAbs(sw[a].price-sw[b].price)<_Point) continue;
         if(!allowCross && sw[a].type!=sw[b].type) continue;
         if(MathAbs(sw[a].barIdx-sw[b].barIdx)<2) continue;

         int io,in2;
         if(sw[a].barIdx > sw[b].barIdx){io=a;in2=b;}else{io=b;in2=a;}

         double pOld=sw[io].price, pNew=sw[in2].price;
         int    idxOld=sw[io].barIdx, idxNew=sw[in2].barIdx;
         int idxDiff = idxOld - idxNew;
         if(idxDiff == 0) continue;
         double slope = (pNew - pOld) / (double)idxDiff;

         double projNow = pOld + slope * (double)(idxOld - 0);
         double projEnd = pOld + slope * (double)(idxOld - (-extendBars));
         double lineMin = MathMin(projNow, projEnd);
         double lineMax = MathMax(projNow, projEnd);
         if(lineMax < rangeLow || lineMin > rangeHigh) continue;

         int typeA=sw[io].type, typeB=sw[in2].type;
         bool isHH=(typeA==+1&&typeB==+1);
         bool isLL=(typeA==-1&&typeB==-1);

         int touches=0,bodyRej=0,violations=0;
         for(int k=0;k<lookback;k++)
         {
            double lineVal = pOld + slope * (double)(idxOld - k);
            double minDist = MathMin(MathMin(MathAbs(highs[k]-lineVal),MathAbs(lows[k]-lineVal)),
                                     MathMin(MathAbs(opens[k]-lineVal),MathAbs(closes[k]-lineVal)));
            if(minDist<=tolerance)
            {
               touches++;
               double bt=MathMax(closes[k],opens[k]), bb=MathMin(closes[k],opens[k]);
               if(bt<lineVal-tolerance*0.2 || bb>lineVal+tolerance*0.2) bodyRej++;
            }
            if(k>=idxNew && k<=idxOld)
            {
               if(isHH && highs[k] > lineVal+tolerance) violations++;
               if(isLL && lows[k]  < lineVal-tolerance) violations++;
            }
         }
         if(touches<minTouches) continue;
         if((isHH||isLL) && violations>maxViolation) continue;

         double spanRatio = (fullSpan>0)? (double)idxDiff/fullSpan : 0.0;
         double score = touches*2.0 + bodyRej*3.0 + spanRatio*spanWeight - violations*1.5;
         if(score<=0) continue;

         string ts=(isHH)?"HH":(isLL)?"LL":((typeA==+1)?"HL":"LH");

         // 마그넷 스냅 (앵커 두 점을 봉의 실제 OHLC 중 가장 가까운 값에 붙임)
         double useOld = pOld, useNew = pNew, useSlope = slope;
         if(InpMagnetSnap)
         {
            double pts1[4]; pts1[0]=highs[idxOld];pts1[1]=lows[idxOld];pts1[2]=opens[idxOld];pts1[3]=closes[idxOld];
            double pts2[4]; pts2[0]=highs[idxNew];pts2[1]=lows[idxNew];pts2[2]=opens[idxNew];pts2[3]=closes[idxNew];
            double sO=pts1[0], dO=MathAbs(pts1[0]-pOld);
            for(int q=1;q<4;q++){double d=MathAbs(pts1[q]-pOld); if(d<dO){dO=d;sO=pts1[q];}}
            double sN=pts2[0], dN=MathAbs(pts2[0]-pNew);
            for(int q=1;q<4;q++){double d=MathAbs(pts2[q]-pNew); if(d<dN){dN=d;sN=pts2[q];}}
            useOld = sO;
            useNew = sN;
            if(idxDiff!=0) useSlope = (sN - sO)/(double)idxDiff;
         }

         ArrayResize(cdPOld,cc+1);   ArrayResize(cdSlope,cc+1);
         ArrayResize(cdProjNow,cc+1);ArrayResize(cdScore,cc+1);
         ArrayResize(cdPA,cc+1);     ArrayResize(cdPB,cc+1);
         ArrayResize(cdIdxOld,cc+1); ArrayResize(cdIdxNew,cc+1);
         ArrayResize(cdTouch,cc+1);  ArrayResize(cdBody,cc+1);
         ArrayResize(cdType,cc+1);
         ArrayResize(cdTA,cc+1);     ArrayResize(cdTB,cc+1);

         cdPOld[cc]=useOld; cdSlope[cc]=useSlope; cdProjNow[cc]=projNow; cdScore[cc]=score;
         cdPA[cc]=useOld;   cdPB[cc]=useNew;
         cdIdxOld[cc]=idxOld; cdIdxNew[cc]=idxNew; cdTouch[cc]=touches; cdBody[cc]=bodyRej;
         cdType[cc]=ts;
         cdTA[cc]=times[idxOld];  // 과거 앵커 봉 시간 (HTF)
         cdTB[cc]=times[idxNew];  // 미래쪽 앵커 봉 시간 (HTF)
         cc++;
      }
   }
   if(cc==0) return;

   //--- Top 선별 (dedup) ---
   double dedupTol = atr*dedupPricePct;
   double us[]; ArrayResize(us,cc);
   for(int i=0;i<cc;i++) us[i]=cdScore[i];
   int top[]; ArrayResize(top,0);
   int drawn=0;
   for(int it=0; it<cc && drawn<maxDraw; it++)
   {
      double bv=-1; int bi=-1;
      for(int i=0;i<cc;i++) if(us[i]>bv){bv=us[i];bi=i;}
      if(bi==-1||bv<=0) break;
      us[bi]=-999;
      bool dup=false;
      for(int d=0;d<drawn;d++)
      {
         int pi=top[d];
         if(MathAbs(cdProjNow[bi]-cdProjNow[pi])>dedupTol) continue;
         double sA=MathAbs(cdSlope[bi]),sB=MathAbs(cdSlope[pi]);
         double sAvg=(sA+sB)/2.0,sDif=MathAbs(cdSlope[bi]-cdSlope[pi]);
         if(sAvg>0 && sDif/sAvg<dedupSlopeTol){dup=true;break;}
         else if(sAvg<=0 && sDif<_Point*10){dup=true;break;}
      }
      if(dup) continue;
      ArrayResize(top,drawn+1); top[drawn]=bi; drawn++;
   }

   int td=ArraySize(top);
   if(td==0) return;
   double maxS=0,minS=1e18;
   for(int n=0;n<td;n++){double s=cdScore[top[n]]; if(s>maxS)maxS=s; if(s<minS)minS=s;}
   double rngS=maxS-minS, thrS=maxS-rngS*0.20, thrA=maxS-rngS*0.50;

   for(int n=0;n<td;n++)
   {
      int idx=top[n];
      double s=cdScore[idx];
      int grade = (s>=thrS)?0:((s>=thrA)?1:2);

      datetime tEnd = AddBarsTime(times[0], src, extendBars);

      AddLine(src, cdPOld[idx], cdIdxOld[idx], cdSlope[idx],
              cdTA[idx], tEnd, grade, cdType[idx],
              cdTouch[idx], cdBody[idx], s);
   }

}

//+------------------------------------------------------------------+
//| 전체 스캔                                                         |
//+------------------------------------------------------------------+
void RunFullScan()
{
   g_scanOK = false;

   double atrBuf[]; ArraySetAsSeries(atrBuf, true);
   if(CopyBuffer(g_atrHandle, 0, 0, 1, atrBuf) <= 0) return;  // 데이터 미준비 → 재시도
   double atr = atrBuf[0];
   if(atr <= 0) return;

   double rangeHigh, rangeLow;
   if(InpRangeAuto)
   {
      double dClose[]; ArraySetAsSeries(dClose, true);
      if(CopyClose(_Symbol, PERIOD_D1, 0, 1, dClose) <= 0) return;
      rangeHigh = dClose[0] + atr * InpRangeGapATR;
      rangeLow  = dClose[0] - atr * InpRangeGapATR;
   }
   else { rangeHigh = InpManualRangeHigh; rangeLow = InpManualRangeLow; }
   if(rangeHigh <= rangeLow) return;

   // 기존 라인 객체 정리 후 재구성
   DeleteDTSObjects();
   ArrayResize(g_lines, 0);
   g_lineCount = 0;

   if(InpShowMonthly)
      ScanTimeframe(DTS_SRC_MONTHLY, InpLookbackMonths, InpSwingLenMonths, InpMinTouchesM,
                    InpTouchTolPctM, InpMaxViolationM, InpAllowCrossM, InpMaxDrawM, InpExtendMonths,
                    InpDedupPricePctM, InpDedupSlopeTolM, InpSpanWeightM, atr, rangeHigh, rangeLow);

   if(InpShowWeekly)
      ScanTimeframe(DTS_SRC_WEEKLY, InpLookbackWeeks, InpSwingLenWeeks, InpMinTouchesW,
                    InpTouchTolPctW, InpMaxViolationW, InpAllowCrossW, InpMaxDrawW, InpExtendWeeks,
                    InpDedupPricePctW, InpDedupSlopeTolW, InpSpanWeightW, atr, rangeHigh, rangeLow);

   if(InpShowDaily)
      ScanTimeframe(DTS_SRC_DAILY, InpLookbackDays, InpSwingLen, InpMinTouchesD,
                    InpTouchTolPctD, InpMaxViolationD, InpAllowCrossD, InpMaxDrawD, InpExtendDays,
                    InpDedupPricePctD, InpDedupSlopeTolD, InpSpanWeightD, atr, rangeHigh, rangeLow);

   // H4 Optional:
   // 기본 OFF.
   // 사용자가 InpShowH4=true 로 켠 경우에만 H4 추세선을 스캔한다.
   // 월/주/일 결과가 있는지 없는지는 인디케이터가 판단하지 않는다.
   if(InpShowH4)
      ScanTimeframe(DTS_SRC_H4, InpLookbackH4, InpSwingLenH4, InpMinTouchesH4,
                    InpTouchTolPctH4, InpMaxViolationH4, InpAllowCrossH4, InpMaxDrawH4, InpExtendH4Bars,
                    InpDedupPricePctH4, InpDedupSlopeTolH4, InpSpanWeightH4, atr, rangeHigh, rangeLow);

   g_scanOK = (g_lineCount > 0) || (Bars(_Symbol,PERIOD_D1) > InpLookbackDays);

   if(g_scanOK)
   {
      g_lastScanDailyBar = iTime(_Symbol, PERIOD_D1, 0);

      if(InpShowH4)
         g_lastScanH4Bar = iTime(_Symbol, PERIOD_H4, 0);
      else
         g_lastScanH4Bar = 0;
   }

   PrintFormat("[DTS] scan ok=%d lines=%d H4=%d", g_scanOK, g_lineCount, InpShowH4);
}

#endif // DTS_SCANENGINE_MQH
