from typing import Optional, List
from datetime import datetime
from sqlmodel import SQLModel, Field
from app.models.schedule import ScheduleBase
from app.schemas.schedule_rule import ScheduleRuleCreate, ScheduleRuleRead

# 创建模型 - 继承 Base
class ScheduleCreate(ScheduleBase):
    # 允许在创建计划时同时创建多个规则
    rules: List[ScheduleRuleCreate] = []
    
    # 覆盖 Base 中的字段，设为可选并给默认值
    total_rules: int = 0
    total_timeblocks: int = 0
    completed: int = 0

# 读取模型 - 继承 Base 并添加 ID 和规则列表
class ScheduleRead(ScheduleBase):
    sid: int
    uid: int
    created_time: datetime
    last_modified: datetime
    # 读取计划时，同时返回其下的所有规则
    generated_rules: List[ScheduleRuleRead] = []

# 更新模型 - 所有字段可选
class ScheduleUpdate(SQLModel):
    title: Optional[str] = Field(default=None, max_length=255)
    description: Optional[str] = None
    color: Optional[str] = None
    tag: Optional[str] = None
    total_rules: Optional[int] = None
    total_timeblocks: Optional[int] = None
    completed: Optional[int] = None
    termination_time: Optional[datetime] = None