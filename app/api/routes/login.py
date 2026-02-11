from datetime import timedelta, datetime
from typing import Any

from fastapi import APIRouter, Depends, HTTPException
from fastapi.security import OAuth2PasswordRequestForm
from sqlmodel import Session, select

from app.core.database import get_session
from app.core.security import create_access_token, verify_password, ACCESS_TOKEN_EXPIRE_MINUTES
from app.models.user import User
from app.schemas.token import Token

router = APIRouter()

#用户登录
@router.post("/", response_model=Token)
def login_access_token(
    session: Session = Depends(get_session),
    form_data: OAuth2PasswordRequestForm = Depends(),
        #body类型为x-www-form-urlencoded,字段:
        #username: 你的邮箱 (例如 test@gmail.com)
        #password: 你的密码 (例如 111111)
) -> Any:
    """
    OAuth2兼容的access-token验证登录接口
    :param session:
    :param form_data:
    :return:
    """
    # 根据邮箱查找用户
    # 注意：OAuth2 规范要求字段名为 username，但我们实际传的是邮箱
    statement = select(User).where(User.email == form_data.username)
    user = session.exec(statement).first()

    # 验证用户是否存在以及密码是否正确
    if not user or not verify_password(form_data.password, user.hashed_pwd):
        raise HTTPException(status_code=400, detail="Incorrect email or password")

    # 检查用户是否被冻结 (可选)
    # ...

    # 更新最后登录时间
    user.last_login = datetime.now()
    session.add(user)
    session.commit()

    # 生成 Token 有效期
    access_token_expires = timedelta(minutes=ACCESS_TOKEN_EXPIRE_MINUTES)

    # 生成 Token
    # sub 字段存放用户 ID (uid)
    access_token = create_access_token(
        subject=user.uid, expires_delta=access_token_expires
    )

    # 返回 Token 对象
    return Token(access_token=access_token, token_type="bearer")
