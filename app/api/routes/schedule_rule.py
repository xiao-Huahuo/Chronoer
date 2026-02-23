from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException
from sqlmodel import Session, select

from app.api.deps import get_current_user
from app.core.database import get_session
from app.models.schedule import Schedule
from app.models.schedule_rule import ScheduleRule
from app.models.time_block import TimeBlock
from app.models.user import User
from app.schemas.schedule_rule import ScheduleRuleCreate, ScheduleRuleRead, ScheduleRuleUpdate

router = APIRouter()

# 创建日程条
@router.post("/", response_model=ScheduleRuleRead)
def create_schedule_rule(
    rule_in: ScheduleRuleCreate,
    sid: int, # 必须指定所属计划ID
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    # 1. 检查计划是否存在且属于当前用户
    schedule = session.get(Schedule, sid)
    if not schedule:
        raise HTTPException(status_code=404, detail="Schedule not found")
    if schedule.uid != current_user.uid:
        raise HTTPException(status_code=403, detail="Not enough permissions")

    # 2. 创建规则
    rule_db = ScheduleRule.model_validate(rule_in, update={"sid": sid})
    session.add(rule_db)
    session.commit()
    session.refresh(rule_db)
    
    return rule_db

# 查询日程条
@router.get("/search", response_model=List[ScheduleRuleRead])
def get_schedule_rules(
    sid: Optional[int] = None,
    rid: Optional[int] = None,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    # 基础查询：连接 Schedule 表以检查用户权限
    statement = select(ScheduleRule).join(Schedule).where(Schedule.uid == current_user.uid)
    
    if sid:
        statement = statement.where(ScheduleRule.sid == sid)
    if rid:
        statement = statement.where(ScheduleRule.rid == rid)
        
    rules = session.exec(statement).all()
    return rules

# 修改日程条 (级联更新时间块)
@router.patch("/{rid}", response_model=ScheduleRuleRead)
def update_schedule_rule(
    rid: int,
    rule_in: ScheduleRuleUpdate,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    # 1. 查找规则并检查权限
    # 这里需要 join Schedule 来检查 uid
    statement = select(ScheduleRule, Schedule).where(ScheduleRule.rid == rid).join(Schedule)
    result = session.exec(statement).first()
    
    if not result:
        raise HTTPException(status_code=404, detail="Rule not found")
        
    rule_db, schedule_db = result
    
    if schedule_db.uid != current_user.uid:
        raise HTTPException(status_code=403, detail="Not enough permissions")
        
    # 2. 更新字段
    update_data = rule_in.model_dump(exclude_unset=True)
    for key, value in update_data.items():
        setattr(rule_db, key, value)
        
    session.add(rule_db)
    
    # 3. 级联更新时间块
    # 3.1 如果标题改变，更新时间块标题
    if 'title' in update_data:
        new_title = update_data['title']
        blocks = session.exec(select(TimeBlock).where(TimeBlock.rid == rid)).all()
        for block in blocks:
            block.title = new_title
            session.add(block)
            
    # 3.2 如果内容改变，更新时间块内容
    if 'content' in update_data:
        new_content = update_data['content']
        blocks = session.exec(select(TimeBlock).where(TimeBlock.rid == rid)).all()
        for block in blocks:
            block.content = new_content
            session.add(block)
            
    # 3.3 如果标签改变，更新时间块标签
    if 'tag' in update_data:
        new_tag = update_data['tag']
        blocks = session.exec(select(TimeBlock).where(TimeBlock.rid == rid)).all()
        for block in blocks:
            block.tag = new_tag
            session.add(block)
            
    # 3.4 如果颜色改变，更新时间块颜色
    if 'color' in update_data:
        new_color = update_data['color']
        blocks = session.exec(select(TimeBlock).where(TimeBlock.rid == rid)).all()
        for block in blocks:
            block.color = new_color
            session.add(block)
            
    # 3.5 如果闹钟设置改变，更新时间块闹钟
    if 'has_alarm' in update_data:
        new_alarm = update_data['has_alarm']
        blocks = session.exec(select(TimeBlock).where(TimeBlock.rid == rid)).all()
        for block in blocks:
            block.has_alarm = new_alarm
            session.add(block)

    session.commit()
    session.refresh(rule_db)
    
    return rule_db

# 删除日程条 (级联删除生成的 TimeBlock)
@router.delete("/{rid}", response_model=ScheduleRuleRead)
def delete_schedule_rule(
    rid: int,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    # 1. 查找规则并检查权限
    statement = select(ScheduleRule, Schedule).where(ScheduleRule.rid == rid).join(Schedule)
    result = session.exec(statement).first()
    
    if not result:
        raise HTTPException(status_code=404, detail="Rule not found")
        
    rule_db, schedule_db = result
    
    if schedule_db.uid != current_user.uid:
        raise HTTPException(status_code=403, detail="Not enough permissions")
    
    # 2. 级联删除生成的 TimeBlock
    blocks_to_delete = session.exec(
        select(TimeBlock).where(TimeBlock.rid == rid)
    ).all()
    for block in blocks_to_delete:
        session.delete(block)
        
    # 3. 删除规则本身
    session.delete(rule_db)
    session.commit()
    
    return rule_db

# 批量删除日程条
@router.post("/batch/delete", response_model=List[ScheduleRuleRead])
def delete_schedule_rules_batch(
    rids: List[int],
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    # 1. 查询所有待删除的规则 (同时检查权限)
    statement = select(ScheduleRule).join(Schedule).where(
        Schedule.uid == current_user.uid,
        ScheduleRule.rid.in_(rids)
    )
    rules_to_delete = session.exec(statement).all()
    
    if not rules_to_delete:
        raise HTTPException(status_code=404, detail="No matching rules found to delete.")
        
    # 2. 循环删除
    for rule in rules_to_delete:
        # 删除关联的 TimeBlock
        blocks_to_delete = session.exec(
            select(TimeBlock).where(TimeBlock.rid == rule.rid)
        ).all()
        for block in blocks_to_delete:
            session.delete(block)
            
        # 删除规则
        session.delete(rule)
        
    session.commit()
    
    return rules_to_delete