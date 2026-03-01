from fastapi import APIRouter, Depends
from sqlmodel import Session
from app.core.database import get_session
from app.api.deps import get_current_user
from app.models.user import User
from app.models.sys_config import SysConfig
from app.schemas.sys_config import SysConfigRead, SysConfigUpdate

router = APIRouter()

@router.get("/", response_model=SysConfigRead)
def get_settings(
    session: Session = Depends(get_session),
    current_user: User = Depends(get_current_user)
):
    """
    获取当前用户的系统设置。
    如果设置不存在，会自动创建默认设置。
    """
    # 尝试查找当前用户的设置
    # 因为 user_id 是主键，直接用 session.get 即可
    settings = session.get(SysConfig, current_user.id)
    
    # 如果不存在，则创建默认设置
    if not settings:
        settings = SysConfig(user_id=current_user.id)
        session.add(settings)
        session.commit()
        session.refresh(settings)
        
    return settings

@router.patch("/", response_model=SysConfigRead)
def update_settings(
    settings_in: SysConfigUpdate,
    session: Session = Depends(get_session),
    current_user: User = Depends(get_current_user)
):
    """
    更新当前用户的系统设置（部分更新）。
    """
    # 查找当前设置
    settings = session.get(SysConfig, current_user.id)
    
    # 如果不存在，先创建默认的
    if not settings:
        settings = SysConfig(user_id=current_user.id)
        session.add(settings) # 注意：这里先add但不commit，下面update会一起提交，或者为了安全先commit一次也可以
        session.commit()
        session.refresh(settings)
    
    # 更新字段
    update_data = settings_in.model_dump(exclude_unset=True)
    settings.sqlmodel_update(update_data)
    
    session.add(settings)
    session.commit()
    session.refresh(settings)
    
    return settings