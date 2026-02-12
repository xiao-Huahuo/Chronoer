from sqlmodel import SQLModel
from typing import List,Optional
from datetime import datetime
"""
- 可视化统计功能:
    - 一天时间分配图(2个饼图,一个纯切割,一个按照标签tag分类)
    - 工作时长统计图(柱状+折线联合图,横轴时间,纵轴工作时间,时间跨度可以为一周/近15天/一个月/一季度/半年/一年)
    - 今日计划完成进度(进度条环,绿色已完成,红色已错过,黄色进行中,灰色已取消,黑色无状态)
"""
#一日时间分配图 响应DTO
class DailyTimeDistributionStats(SQLModel):
    class TimeBlock(SQLModel):
        title:str
        time_from:datetime
        time_to:datetime
        duration:int
        color:str
    class TagSummary(SQLModel):
        tag:str
        total_minutes:int
        percentage:float

    blocks:List[TimeBlock]#图一:纯切割
    tags:List[TagSummary]#图二:标签分类

#工作时长统计图 响应DTO
class WorkingDurationStats(SQLModel):
    dates:List[str] #横轴日期,格式为"YYYY-MM-DD"
    durations:List[float] #纵轴总工作时间(小时)
    duration_total:float #总计工作时长
    duration_average:float #平均工作时长

#今日计划完成进度 响应DTO
class PlanTodayProcessionStats(SQLModel):
    total:int #总任务数
    completion_rate:float #完成率
    """
    class TimeStatus(IntEnum):
    NONE=0   #没有状态,状态未知
    ONGOING=1  #进行中
    COMPLETED=2   #已完成
    DESERTED=3   #已废弃/已删除
    TIMEOUT=4   #超时未完成
    """
    #绿色已完成,红色已错过,黄色进行中,灰色已取消,黑色无状态
    completed:int
    timeout:int
    ongoing:int
    deserted:int
    unknown:int

