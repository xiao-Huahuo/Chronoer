from typing import List, Optional
from datetime import datetime
from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select

from app.api.deps import get_current_user
from app.core.database import get_session
from app.models.schedule import Schedule
from app.models.schedule_rule import ScheduleRule
from app.models.time_block import TimeBlock
from app.models.user import User
from app.schemas.schedule import ScheduleCreate, ScheduleRead, ScheduleUpdate
from app.services.schedule_service import delete_schedule_cascade

router = APIRouter()

#创建计划
@router.post(path="/", response_model=ScheduleRead)
def create_schedule(
    schedule_in: ScheduleCreate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    # 1. 创建 Schedule 实例 (排除 rules 字段，因为它是 Pydantic 字段而非 SQLModel 字段)
    # 注意：model_validate 会自动忽略多余字段，但为了保险起见，我们手动处理
    schedule_data = schedule_in.model_dump(exclude={"rules"})
    
    # 手动添加 created_time 和 last_modified，因为 model_validate 可能不会自动触发 default_factory
    now = datetime.now()
    update_dict = {
        "uid": current_user.uid,
        "created_time": now,
        "last_modified": now
    }
    
    schedule_db = Schedule.model_validate(schedule_data, update=update_dict)
    
    # 2. 创建 ScheduleRule 实例列表
    rules_db = []
    for rule_in in schedule_in.rules:
        # 实例化规则，注意这里不需要手动设置 sid，ORM 会处理
        rule_db = ScheduleRule.model_validate(rule_in)
        rules_db.append(rule_db)
    
    # 3. 建立关联
    schedule_db.generated_rules = rules_db
    
    # 4. 保存到数据库 (级联保存,SQLAlchemy自动处理级联插入和外键关联)
    session.add(schedule_db)
    session.commit()
    session.refresh(schedule_db)
    
    return schedule_db

#查询计划
@router.get(path="/search", response_model=List[ScheduleRead])
def get_schedules(
    sid: Optional[int] = None,
    title: Optional[str] = None,
    tag: Optional[str] = None,
    start_time: Optional[datetime] = None, # 筛选创建时间晚于此时间的计划
    end_time: Optional[datetime] = None,   # 筛选创建时间早于此时间的计划
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    # 基础查询：只查当前用户的计划
    statement = select(Schedule).where(Schedule.uid == current_user.uid)
    
    # 动态添加条件
    if sid:
        statement = statement.where(Schedule.sid == sid)
    if title:
        statement = statement.where(Schedule.title.contains(title)) # 模糊查询
    if tag:
        statement = statement.where(Schedule.tag.contains(tag)) # 模糊查询
    
    # 时间范围查询 (基于创建时间 created_time)
    if start_time:
        statement = statement.where(Schedule.created_time >= start_time)
    if end_time:
        statement = statement.where(Schedule.created_time <= end_time)
        
    # 执行查询
    schedules = session.exec(statement).all()
    
    return schedules

#修改计划自身字段 (级联更新规则和时间块)
@router.patch(path="/{sid}", response_model=ScheduleRead)
def update_schedule(
    sid: int,
    schedule_in: ScheduleUpdate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    # 1. 查找计划
    schedule_db = session.get(Schedule, sid)
    if not schedule_db:
        raise HTTPException(status_code=404, detail="Schedule not found")
    if schedule_db.uid != current_user.uid:
        raise HTTPException(status_code=403, detail="Not enough permissions")
    
    # 2. 更新基础字段
    update_data = schedule_in.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(schedule_db, key, value)
    
    # 3. 更新时间
    schedule_db.last_modified = datetime.now()
    
    # 4. 级联更新逻辑
    # 4.1 如果颜色改变，更新所有规则和时间块
    if 'color' in update_data:
        new_color = update_data['color']
        # 更新规则
        for rule in schedule_db.generated_rules:
            rule.color = new_color
            session.add(rule)
            
            # 更新该规则下的时间块 (仅更新未完成的，或者全部更新视需求而定)
            # 这里选择全部更新，保持一致性
            blocks = session.exec(select(TimeBlock).where(TimeBlock.rid == rule.rid)).all()
            for block in blocks:
                block.color = new_color
                session.add(block)

    # 4.2 如果标签改变，更新所有规则和时间块
    if 'tag' in update_data:
        new_tag = update_data['tag']
        for rule in schedule_db.generated_rules:
            rule.tag = new_tag
            session.add(rule)
            
            blocks = session.exec(select(TimeBlock).where(TimeBlock.rid == rule.rid)).all()
            for block in blocks:
                block.tag = new_tag
                session.add(block)

    # 4.3 如果终止时间改变，更新规则并清理无效时间块
    if 'termination_time' in update_data:
        new_term_time = update_data['termination_time']
        for rule in schedule_db.generated_rules:
            rule.termination_time = new_term_time
            session.add(rule)
            
            if new_term_time is not None:
                # 删除超出新终止时间的未来时间块
                blocks_to_delete = session.exec(
                    select(TimeBlock)
                    .where(TimeBlock.rid == rule.rid)
                    .where(TimeBlock.time_from > new_term_time)
                ).all()
                for block in blocks_to_delete:
                    session.delete(block)

    # 5. 保存
    session.add(schedule_db)
    session.commit()
    session.refresh(schedule_db)
    
    return schedule_db

#级联删除计划以及其下的日程和时间块
@router.delete(path="/{sid}", response_model=ScheduleRead)
def delete_schedule(
    sid: int,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    # 1. 查找计划
    schedule_db = session.get(Schedule, sid)
    if not schedule_db:
        raise HTTPException(status_code=404, detail="Schedule not found")
    if schedule_db.uid != current_user.uid:
        raise HTTPException(status_code=403, detail="Not enough permissions")
    
    # 2. 调用 Service 执行级联删除
    delete_schedule_cascade(session, schedule_db)
    
    # 3. 提交事务
    session.commit()
    
    return schedule_db

# 批量删除计划
@router.post("/batch/delete", response_model=List[ScheduleRead])
def delete_schedules_batch(
    sids: List[int],
    session: Session = Depends(get_session),
    current_user: User = Depends(get_current_user)
):
    # 1. 查询所有待删除的计划
    statement = select(Schedule).where(
        Schedule.uid == current_user.uid,
        Schedule.sid.in_(sids)
    )
    schedules_to_delete = session.exec(statement).all()
    
    if not schedules_to_delete:
        raise HTTPException(status_code=404, detail="No matching schedules found to delete.")

    # 2. 循环执行级联删除
    for schedule in schedules_to_delete:
        delete_schedule_cascade(session, schedule)

    # 3. 提交事务
    session.commit()
    
    return schedules_to_delete