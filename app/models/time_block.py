from typing import Optional

from app.models.time_status import TimeStatus
from datetime import datetime
from sqlmodel import SQLModel,Field,Relationship

class TimeBlockBase(SQLModel):
    # 起止时间Optional，允许为空,表示不限时事件或无限计划
    time_from: Optional[datetime] = Field(default=None) 
    time_to: Optional[datetime] = Field(default=None) 
    title:str #块标题
    content:str #块内容
    comment:str  #注释
    tag:str #内容标签,应为"tag1,tag2,tag3"等格式
    color:str  #块颜色
    status:TimeStatus=Field(default=TimeStatus.NONE)  #块状态

class TimeBlock(TimeBlockBase,table=True):
    id:int=Field(default=None,primary_key=True) #块id,主键
    #外键和对应的User对象
    uid:int=Field(foreign_key='user.uid') #块所属的用户id
    user:Optional["User"]=Relationship(back_populates="timeblocks")
