from typing import Optional

from sqlmodel import SQLModel, Field


class SysConfigBase(SQLModel):
    theme: Optional[str] = Field(default="light")  # 颜色主题,"light"/"dark"
    language: Optional[str] = Field(default="zh-CN")  # 语言
    # 待办插件设置
    todo_layout: Optional[str] = Field(default="list")  # 待办样貌,"list"-清单样式,"banner"-横幅模式,"block"-方块模式
    todo_show_completed: Optional[bool] = Field(default=False)  # 显示已完成待办


class SysConfig(SysConfigBase, table=True):
    __tablename__ = "sys_config"
    user_id: Optional[int] = Field(default=None, primary_key=True, foreign_key="user.uid")  # 直接用用户ID作为主键