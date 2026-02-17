from datetime import timedelta, datetime

from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select, update
from typing import List,Optional
from app.api.deps import get_current_user
from app.core.database import get_session
from app.models.time_block import TimeBlock, TimeStatus
from app.models.user import User
from app.schemas.time_block import *
from app.services.time_block_service import sort_time_blocks

router=APIRouter()

#创建时间块
@router.post(path="/",response_model=TimeBlockRead)
def create_time_block(time_in:TimeBlockCreate,current_user:User=Depends(get_current_user),session:Session=Depends(get_session)):
    # 关联用户
    time_block_db=TimeBlock.model_validate(time_in,update={"uid":current_user.uid})
    #存入数据库
    session.add(time_block_db)
    session.commit()
    session.refresh(time_block_db)
    return time_block_db


#查询时间块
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
    # === 惰性更新逻辑 (Lazy Update) ===
    now = datetime.now()
    
    # 1. 将超时的任务标记为 TIMEOUT
    statement_update_timeout = (
        update(TimeBlock)
        .where(TimeBlock.uid == current_user.uid)
        .where(TimeBlock.status == TimeStatus.ONGOING) # 修正：使用 ONGOING (1) 而不是 planning
        .where(TimeBlock.time_to != None) # 只更新有截止时间的任务
        .where(TimeBlock.time_to < now)
        .values(status=TimeStatus.TIMEOUT)
    )
    session.exec(statement_update_timeout)

    # 2. 将已清除时间且状态为 TIMEOUT 的任务重置为 ONGOING
    statement_update_reset = (
        update(TimeBlock)
        .where(TimeBlock.uid == current_user.uid)
        .where(TimeBlock.status == TimeStatus.TIMEOUT)
        .where(TimeBlock.time_to == None) # 没有截止时间
        .values(status=TimeStatus.ONGOING)
    )
    session.exec(statement_update_reset)
    
    session.commit()
    # === 惰性更新逻辑结束 ===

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

    # 时间块自动排序
    blocks = session.exec(statement).all()
    
    # 使用业务层排序逻辑
    return sort_time_blocks(blocks)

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
    
    # 特殊逻辑：如果清除了时间 (time_to 为 None)，且当前状态是 TIMEOUT，则重置为 ONGOING
    # 注意：update_data 中 time_to 为 None 表示要清除时间
    if 'time_to' in update_data and update_data['time_to'] is None:
        if time_block_db.status == TimeStatus.TIMEOUT:
            update_data['status'] = TimeStatus.ONGOING

    for key, value in update_data.items():
        setattr(time_block_db, key, value)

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

#批量删除时间块
@router.post("/batch/delete",response_model=List[TimeBlockRead])
def delete_time_block_batch(ids:List[int],session:Session=Depends(get_session),current_user:User=Depends(get_current_user)):
    # 1. 一次性查出所有属于当前用户的、待删除的块
    statement = select(TimeBlock).where(
        TimeBlock.uid == current_user.uid,
        TimeBlock.id.in_(ids)
    )
    blocks_to_delete = session.exec(statement).all()

    if not blocks_to_delete:
        raise HTTPException(status_code=404, detail="No matching time blocks found to delete.")

    # 2. 循环删除已查出的对象 (这部分很快，因为对象已在内存中)
    for time in blocks_to_delete:
        session.delete(time)

    session.commit()

    # 返回被成功删除的列表
    return blocks_to_delete

#批量修改时间块
@router.post("/batch/update",response_model=List[TimeBlockRead])
def update_time_block_batch(time_in:TimeBlockUpdateBatch,session:Session=Depends(get_session),current_user:User=Depends(get_current_user)):
    # 1. 获取所有需要更新的 ID
    ids_to_update = time_in.update_dict.keys()
    
    # 2. 查询这些 ID 对应的、属于当前用户的 TimeBlock
    statement = select(TimeBlock).where(
        TimeBlock.uid == current_user.uid,
        TimeBlock.id.in_(ids_to_update)
    )
    blocks_to_update = session.exec(statement).all()
    
    # 3. 遍历 TimeBlock 列表，更新每一个 TimeBlock
    for time_block in blocks_to_update:
        # 3.1. 确保 update_dict 中包含该 TimeBlock 的 ID
        if time_block.id not in time_in.update_dict:
            # 如果没有，说明数据不一致，直接忽略 (或者抛出异常)
            continue
        
        # 3.2. 获取该 TimeBlock 对应的 TimeBlockUpdate 对象
        update_details = time_in.update_dict[time_block.id].model_dump(exclude_unset=True)
        
        # 3.3. 更新 TimeBlock
        for key, value in update_details.items():
            setattr(time_block, key, value)
        
        # 3.4. 添加到 session 中
        session.add(time_block)
    
    # 4. 提交更改
    session.commit()
    
    # 5. 刷新 TimeBlock 对象
    for time_block in blocks_to_update:
        session.refresh(time_block)
    
    return blocks_to_update

#批量创建时间块
@router.post("/batch/create",response_model=List[TimeBlockRead])
def create_time_block_batch(times_in:List[TimeBlockCreate],current_user:User=Depends(get_current_user),session:Session=Depends(get_session)):
    time_blocks_db=[TimeBlock.model_validate(time,update={"uid":current_user.uid}) for time in times_in]
    session.add_all(time_blocks_db)
    session.commit()
    for time in time_blocks_db:
        session.refresh(time)
    return time_blocks_db