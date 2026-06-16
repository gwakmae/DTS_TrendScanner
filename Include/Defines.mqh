//+------------------------------------------------------------------+
//|                            Defines.mqh                           |
//+------------------------------------------------------------------+
#ifndef DTS_DEFINES_MQH
#define DTS_DEFINES_MQH

enum ENUM_DTS_SOURCE
{
   DTS_SRC_MONTHLY = 0,
   DTS_SRC_WEEKLY  = 1,
   DTS_SRC_DAILY   = 2,
   DTS_SRC_H4      = 3
};

#define DTS_PREFIX        "DTS_"
#define DTS_MAX_SWINGS    80
#define DTS_MAX_CAND      300
#define DTS_MAX_LINES     200      // 전체 라인(M+W+D+H4 합) 상한
#define DTS_MAX_SEG       400      // 라인 1개당 세그먼트 점 상한

#endif // DTS_DEFINES_MQH
