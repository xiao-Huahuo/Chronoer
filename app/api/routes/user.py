from fastapi import APIRouter, Depends
from sqlmodel import Session
from app.core.database import get_session
from app.models.user import User
from app.schemas.user import UserCreate, UserRead
from app.core.security import get_password_hash
from app.api.deps import get_current_user

# 创建路由器
router = APIRouter()  #在main中被登记为"/user"

#用户注册
@router.post("/", response_model=UserRead) #最后返回字段是基于响应DTO(UserRead)过滤后的
def create_user(user: UserCreate, session: Session = Depends(get_session)): #接收注册DTO(UserCreate)
    # 1. 检查邮箱是否已存在 (可选，但推荐)
    # ... (先略过，为了简单，以后再加)

    # 2. 加密密码
    hashed_pwd = get_password_hash(user.pwd)

    # 3. 创建数据库模型实例
    # 用User.model_validate方法(继承SQLModel),接收UserCreate的全部字段并输出给新的User模型,同时更新hashed_pwd字段为加密后的密码
    db_user = User.model_validate(user, update={"hashed_pwd": hashed_pwd})

    # 4. 存入数据库
    session.add(db_user)
    session.commit()
    session.refresh(db_user) # 刷新以获取生成的 uid 和 created_time

    # 5. 返回
    return db_user #最后返回User模型,然后基于"response_model=UserRead"过滤,返回一个UserRead给前端

#查询用户信息
#Header格式:  Authorization: bearer <你的Access Token>
@router.get("/me",response_model=UserRead)
def get_user(current_user: User = Depends(get_current_user)):
    """
    获取当前登录用户的信息
    """
    return current_user