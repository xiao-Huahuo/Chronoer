from typing import Optional
from sqlmodel import SQLModel
from app.models.sys_config import SysConfigBase


class SysConfigRead(SysConfigBase):
    uid: int


class SysConfigUpdate(SQLModel):
    theme: Optional[str] = None
    language: Optional[str] = None
    todo_layout: Optional[str] = None
    todo_show_completed: Optional[bool] = None