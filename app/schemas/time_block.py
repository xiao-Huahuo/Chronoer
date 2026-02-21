#DTOs
from typing import Optional,Dict

from sqlmodel import SQLModel, Field

from app.models.time_block import TimeBlockBase
from datetime import datetime

from app.models.time_status import TimeStatus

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