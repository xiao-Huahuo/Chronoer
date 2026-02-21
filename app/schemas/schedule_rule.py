from typing import Optional
from datetime import datetime
from sqlmodel import SQLModel, Field
from app.models.cycle_type import CycleType
from app.models.schedule_rule import ScheduleRuleBase

# 创建模型 - 直接继承 Base
class ScheduleRuleCreate(ScheduleRuleBase):
    pass

# 读取模型 - 继承 Base 并添加 ID
class ScheduleRuleRead(ScheduleRuleBase):
    rid: int
    sid: int

# 更新模型 - 所有字段可选
class ScheduleRuleUpdate(SQLModel):
    cycle_type: Optional[CycleType] = None
    cycle_values: Optional[str] = None
    termination_time: Optional[datetime] = None
    day_time_from: Optional[str] = None
    day_time_to: Optional[str] = None
    title: Optional[str] = Field(default=None, max_length=255)
    content: Optional[str] = None
    comment: Optional[str] = None
    tag: Optional[str] = None
    color: Optional[str] = None
    has_alarm: Optional[bool] = None