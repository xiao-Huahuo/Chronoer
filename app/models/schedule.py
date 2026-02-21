from typing import Optional, List

from app.models.cycle_type import CycleType
from app.models.time_status import TimeStatus
from datetime import datetime
from sqlmodel import SQLModel,Field,Relationship

class ScheduleBase(SQLModel):
    description:Optional[str]=Field(default=None)  #计划描述
    tag:str  #内容标签,应为"tag1,tag2,tag3"等格式
    total_rules:int #计划所含的日程条数:日程条(ScheduleRule)可以循环,但是循环的日程条只占用日程条数的1
    total_timeblocks:int #计划所生成的日程数,日程条循环所产生的多个日程都算入
    completed:int #计划中已完成的日程条数

    #以下的字段都影响生成的日程条的字段
    title:str  #计划标题,生成的日程条在tag域中追加"<所属计划title>"
    color:str  #计划颜色,生成的日程条也继承此颜色
    termination_time:Optional[datetime]=Field(default=None) #计划终止时间,计划生成的日程条的循环不应超出此时间,如果没有则是无尽计划
    

class Schedule(ScheduleBase,table=True):
    __tablename__ = "schedule"
    sid:int=Field(default=None,primary_key=True) #计划id,主键
    created_time:datetime #计划创建时间
    last_modified:datetime #计划最后修改时间
    #所属用户
    uid:int=Field(foreign_key='user.uid') #计划所属的用户id
    user:Optional["User"]=Relationship(back_populates="schedules")
    #含有的日程条
    #计划(Schedule)包含可循环的日程条(ScheduleRule),日程条控制单个时间块(TimeBlock)的循环问题
    generated_rules:List["ScheduleRule"]=Relationship(back_populates="schedule")  #计划所生成的日程条的id列表