from sqlmodel import Session, select
from app.models.schedule import Schedule
from app.models.time_block import TimeBlock

def delete_schedule_cascade(session: Session, schedule: Schedule):
    """
    级联删除计划及其关联的规则和待办事项
    """
    # 1. 删除关联的规则和待办
    for rule in schedule.generated_rules:
        # 1.1 删除该规则生成的所有 TimeBlock
        # 注意：TimeBlock 通过 rid 关联到 ScheduleRule
        blocks_to_delete = session.exec(
            select(TimeBlock).where(TimeBlock.rid == rule.rid)
        ).all()
        for block in blocks_to_delete:
            session.delete(block)
            
        # 1.2 删除规则本身
        session.delete(rule)
        
    # 2. 删除计划本身
    session.delete(schedule)