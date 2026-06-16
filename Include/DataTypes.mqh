//+------------------------------------------------------------------+
//|                           DataTypes.mqh                          |
//+------------------------------------------------------------------+
#ifndef DTS_DATATYPES_MQH
#define DTS_DATATYPES_MQH

#include "Defines.mqh"

//--- 스윙 포인트 (series 인덱스: 0=현재, 클수록 과거)
struct DtsSwing
{
   int      barIdx;
   double   price;
   int      type;     // +1 high, -1 low
   datetime time;
};

//--- 확정된 추세선 (폴리라인 렌더링용)
//    가격은 HTF 봉 인덱스 공식(pOld/idxOld/slopePerBar)으로 계산하고,
//    그 점을 현재 차트 봉 시간 위치에 찍어 폴리라인으로 그린다.
struct DtsLine
{
   ENUM_DTS_SOURCE source;

   // 봉 인덱스 기반 정의 (해당 HTF series 기준) — 폴리라인 계산의 핵심
   double   pOld;          // 과거 앵커 가격 (스냅 반영)
   int      idxOld;        // 과거 앵커 봉 인덱스 (HTF series)
   double   slopePerBar;   // HTF 봉 1개당 변화량

   datetime tStart;        // 그릴 구간 시작 시간 (과거 앵커 봉 시간)
   datetime tEnd;          // 그릴 구간 끝 시간 (우측 연장)

   int      grade;         // 0=S,1=A,2=B
   string   typeStr;       // HH/LL/HL/LH
   int      touches;
   int      bodyRej;
   double   score;

   int      lineId;        // 오브젝트 이름용
};

#endif // DTS_DATATYPES_MQH
