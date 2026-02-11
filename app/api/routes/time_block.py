from datetime import timedelta, datetime

from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select
from typing import List,Optional
from app.api.deps import get_current_user
from app.core.database import get_session
from app.models.time_block import TimeBlock
from app.models.user import User
from app.schemas.time_block import *

router=APIRouter()

#创建时间块
@router.post(path="/",response_model=TimeBlockRead)
def create_time_block(time_in:TimeBlockCreate,current_user:User=Depends(get_current_user),session:Session=Depends(get_session)):
    # 如果截止时间早于或等于开始时间，自动设为开始时间后1小时
    if time_in.time_to <= time_in.time_from:
        time_in.time_to = time_in.time_from + timedelta(hours=1)

    #关联用户
    time_block_db=TimeBlock.model_validate(time_in,update={"uid":current_user.uid})
    #存入数据库
    session.add(time_block_db)
    session.commit()
    session.refresh(time_block_db)
    return time_block_db


#查询时间块
#5个查询方法: id查询+标题查询+标签查询+状态查询+时间区间查询
@router.get("/search",response_model=List[TimeBlockRead])
def get_time_blocks(
    session:Session=Depends(get_session),
    current_user:User=Depends(get_current_user),
    #查询参数
    id:Optional[int]=None,
    title:Optional[str]=None,
    tag:Optional[str]=None,
    status:Optional[TimeStatus]=None,
    start_time:Optional[datetime]=None,
    end_time:Optional[datetime]=None,

):
    #基础查询,获取此用户的时间块查询
    statement=select(TimeBlock).where(TimeBlock.uid==current_user.uid)
    #动态添加条件
    if id:
        statement=statement.where(TimeBlock.id==id)
    if title:
        statement=statement.where(TimeBlock.title.contains(title)) #模糊查询
    if tag:
        statement=statement.where(TimeBlock.tag.contains(tag)) #含有tag
    if status:
        statement=statement.where(TimeBlock.status==status) #状态
    #时间区间查询
    if start_time:
        statement = statement.where(TimeBlock.time_from >= start_time)
    if end_time:
        statement = statement.where(TimeBlock.time_to <= end_time)

    #按时间进行最终排序
    statement=statement.order_by(TimeBlock.time_from.desc())
    #执行查询
    return session.exec(statement).all()

#修改时间块(部分更新)
@router.patch(path="/{id}",response_model=TimeBlockRead)
def update_time_block(time_in:TimeBlockUpdate,id:int,current_user:User=Depends(get_current_user),session:Session=Depends(get_session)):
    #在数据库中查找时间块,如果不存在则404
    time_block_db=session.get(TimeBlock,id)
    if not time_block_db:
        raise HTTPException(status_code=404, detail="Time block not found")
    #无权限则403
    if time_block_db.uid!=current_user.uid:
        raise HTTPException(status_code=403, detail="Not enough permissions")
    #部分更新
    update_data=time_in.model_dump(exclude_unset=True)
    time_block_db.sqlmodel_update(update_data)
    #保存
    session.add(time_block_db)
    session.commit()
    session.refresh(time_block_db)
    return time_block_db

#删除单个时间块
@router.delete("/{id}",response_model=TimeBlockRead)
def delete_time_block(id:int,session:Session=Depends(get_session),current_user:User=Depends(get_current_user)):
    time_block_db=session.get(TimeBlock,id)
    if not time_block_db:
        raise HTTPException(status_code=404, detail="Time block not found")
    if time_block_db.uid!=current_user.uid:
        raise HTTPException(status_code=403, detail="Not enough permissions")
    session.delete(time_block_db)
    session.commit()
    return time_block_db