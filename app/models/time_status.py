from enum import IntEnum

class TimeStatus(IntEnum):
    NONE=0   #没有状态,状态未知
    PLANNING=1  #准备中,未完成
    COMPLETED=2   #已完成
    DESERTED=3   #已废弃/已删除
    TIMEOUT=4   #超时未完成