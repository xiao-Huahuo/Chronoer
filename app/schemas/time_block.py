#DTOs
from typing import Optional,Dict

from sqlmodel import SQLModel, Field

from app.models.time_block import TimeBlockBase
from datetime import datetime

from app.models.time_status import TimeStatus

"""
class TimeBlockBase(SQLModel):
    time_from:datetime=Field(default_factory=datetime.now) #起始时间
    time_to:datetime=Field(default_factory=datetime.now) #截止时间
    title:str #块标题
    content:str #块内容
    comment:str  #注释
    tag:str #内容标签
    color:str  #块颜色
    status:TimeStatus=Field(default=TimeStatus.NONE)  #块状态
    has_alarm:Optional[bool]=Field(default=False)  #闹钟提醒

class TimeBlock(TimeBlockBase,table=True):
    id:int=Field(default=None,primary_key=True) #块id,主键
    #外键和对应的User对象
    uid:int=Field(foreign_key='user.uid') #块所属的用户id
    user:Optional["User"]=Relationship(back_populates="timeblocks")

"""
#创建DTO
class TimeBlockCreate(TimeBlockBase):
    pass

#响应DTO
class TimeBlockRead(TimeBlockBase):
    id:int
    uid:int

#修改DTO
class TimeBlockUpdate(SQLModel):
    time_from:Optional[datetime]=None
    time_to:Optional[datetime]=None
    title:Optional[str]=Field(default=None, max_length=255) # 增加长度限制
    content:Optional[str]=None
    comment:Optional[str]=None
    tag:Optional[str]=None
    color:Optional[str]=None
    status:Optional[TimeStatus]=None
    has_alarm:Optional[bool]=None

#批量修改DTO
class TimeBlockUpdateBatch(SQLModel):
    update_dict:Dict[int,TimeBlockUpdate] #{id:Update}