from datetime import datetime
from typing import Optional, List

from sqlmodel import SQLModel, Field, Relationship

from app.models.cycle_type import CycleType


class ScheduleRuleBase(SQLModel):
    cycle_type:CycleType=Field(default=CycleType.ONCE) #循环类型
    #只有当cycle_type为WEEKLY或者CUSTOM,则以下的cycle_values值才有意义
    #WEEKLY则cycle_values应该为"2,3,4,5"之类,表示星期几多选
    #CUSTOM则cycle_values应该为"2026-1-30,2026-2-18"之类,表示用户自选日期
    cycle_values:Optional[str]=Field(default=None)  
    termination_time:Optional[datetime]=Field(default=None) #日程条终止时间,继承于所属计划日程条的循环不应超出此时间,如果没有则是无尽计划
    #以下的字段均影响生成的时间块
    day_time_from: Optional[str] = Field(default=None)  #单日起始时间,格式为"HH:MM:SS";
    day_time_to: Optional[str] = Field(default=None)  #单日终止时间,格式为"HH:MM:SS".时间块的起止时间是对应的日期拼接单日时间得到的datetime
    title: str = Field(max_length=255) #日程条标题
    content: str  # 日程条内容
    comment: str  # 日程条注释
    tag: str  # 内容标签,应为"tag1,tag2,tag3"等格式,计划生成的日程条在tag域中追加"<所属计划title>"
    color: str  # 日程条颜色,继承于所属计划
    has_alarm: Optional[bool] = Field(default=False)  # 闹钟提醒,如果为True,则每到相应循环日期,相应的时间块发起闹钟提醒
    
class ScheduleRule(ScheduleRuleBase,table=True):
    __tablename__ = "schedule_rule"
    rid:int=Field(default=None,primary_key=True) #日程条id,主键
    #所属计划
    sid:int=Field(default=None,foreign_key='schedule.sid') #所属计划id
    schedule:Optional["Schedule"]=Relationship(back_populates="generated_rules")
    #拥有的时间块
    generated_timeblocks:List["TimeBlock"]=Relationship(back_populates="schedule_rule")