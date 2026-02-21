from datetime import datetime
from app.models.user_access import UserAccess
from sqlmodel import SQLModel, Field, Relationship
from typing import List, Optional

#通用模型,无需存入数据库
class UserBase(SQLModel):
    uname:str=Field(index=True) #用户名
    email:str=Field(unique=True,index=True)  #邮箱,不可重复,建立索引便于查找
    # 修改：手机号不再唯一，且可选
    phone:Optional[str]=Field(default=None) 
    access:UserAccess=Field(default=UserAccess.NORMAL)  #用户权限,默认普通用户

#数据库模型
class User(UserBase,table=True):
    # 修正：default=None，而不是 True
    uid: Optional[int] = Field(default=None, primary_key=True)  #uid作为自增主键
    hashed_pwd:str #哈希加密后的密码
    created_time:datetime=Field(default_factory=datetime.now)  #账户创建时间
    last_login:datetime=Field(default_factory=datetime.now)  #最后登录时间
    #拥有的时间块
    timeblocks:List["TimeBlock"]=Relationship(back_populates="user")  #用户拥有的时间块的id列表
    #拥有的计划
    schedules:List["Schedule"]=Relationship(back_populates="user")  #用户拥有的计划的sid列表