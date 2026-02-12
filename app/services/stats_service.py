from datetime import datetime, time, timedelta
from typing import Optional, Dict, List

from fastapi import Depends
from sqlmodel import Session, select

from app.api.deps import get_current_user
from app.core.database import get_session
from app.models.time_block import TimeBlock
from app.models.user import User
from app.models.time_status import TimeStatus
from app.schemas.stats import DailyTimeDistributionStats, WorkingDurationStats, PlanTodayProcessionStats


class StatsService:
    @staticmethod
    def generate_daily_time_distribution(
        current_user: User ,
        session: Session ,
        date: Optional[datetime] = None  # 默认为 None，在函数内处理
    ):
        """
        生成一天时间分配图(2个饼图,一个纯切割,一个按照标签tag分类)所需的响应数据
        :param date: datetime类型的指定日期,默认为今天
        :param current_user: 
        :param session: 
        :return: 
        """
        # 如果未提供日期，默认为今天
        target_date = date if date else datetime.now()

        # 1. 确定当天的起止时间
        start_of_day = datetime.combine(target_date.date(), time.min)
        end_of_day = datetime.combine(target_date.date(), time.max)

        # 2. 查询当天的所有时间块
        statement = select(TimeBlock).where(
            TimeBlock.uid == current_user.uid,
            # 设定的开始时间介于一天之内
            TimeBlock.time_from >= start_of_day,
            TimeBlock.time_from <= end_of_day
        ).order_by(TimeBlock.time_from)

        blocks = session.exec(statement).all()

        # 3. 准备数据容器
        stats_blocks = []
        tag_map: Dict[str, int] = {}  # tag -> total_minutes
        total_day_minutes = 0

        # 4. 遍历处理
        for block in blocks:
            # 计算时长 (分钟)
            duration = int((block.time_to - block.time_from).total_seconds() / 60)
            if duration < 0: duration = 0  # 容错

            # 图1数据: 纯切割
            stats_blocks.append(
                DailyTimeDistributionStats.TimeBlock(
                    title=block.title,
                    time_from=block.time_from,
                    time_to=block.time_to,
                    duration=duration,
                    color=block.color
                )
            )

            # 图2数据: 标签聚合
            # 如果没有标签，归类为 "未分类"
            tag = block.tag if block.tag else "未分类"
            tag_map[tag] = tag_map.get(tag, 0) + duration
            total_day_minutes += duration

        # 5. 生成标签统计列表
        stats_tags = []
        for tag, minutes in tag_map.items():
            percentage = round(minutes / total_day_minutes, 4) if total_day_minutes > 0 else 0
            stats_tags.append(
                DailyTimeDistributionStats.TagSummary(
                    tag=tag,
                    total_minutes=minutes,
                    percentage=percentage
                )
            )

        # 6. 返回
        return DailyTimeDistributionStats(
            blocks=stats_blocks,
            tags=stats_tags
        )

    @staticmethod
    def generate_working_duration_stats(
        current_user: User,
        session: Session,
        range_type: str = "week" # week, 15days, month, quarter, half_year, year
    ) -> WorkingDurationStats:
        """
        生成工作时长统计图数据
        :param current_user:
        :param session:
        :param range_type: 时间跨度,可以为week, 15days, month, quarter, half_year, year,默认为week
        :return:
        """
        today = datetime.now().date()
        
        # 1. 确定时间范围
        if range_type == "week":
            days = 7
        elif range_type == "15days":
            days = 15
        elif range_type == "month":
            days = 30
        elif range_type == "quarter":
            days = 90
        elif range_type == "half_year":
            days = 180
        elif range_type == "year":
            days = 365
        else:
            days = 7 # 默认一周

        start_date = today - timedelta(days=days - 1)
        
        dates = []
        durations = []
        total_duration = 0.0

        # 2. 循环每一天查询数据
        for i in range(days):
            current_date = start_date + timedelta(days=i)
            date_str = current_date.strftime("%Y-%m-%d")
            dates.append(date_str)
            
            day_start = datetime.combine(current_date, time.min)
            day_end = datetime.combine(current_date, time.max)
            
            # 查询当天已完成的任务时长
            statement = select(TimeBlock).where(
                TimeBlock.uid == current_user.uid,
                TimeBlock.status == TimeStatus.COMPLETED,
                TimeBlock.time_from >= day_start,
                TimeBlock.time_from <= day_end
            )
            blocks = session.exec(statement).all()
            
            day_hours = 0.0
            for block in blocks:
                minutes = (block.time_to - block.time_from).total_seconds() / 60
                day_hours += minutes / 60
            
            durations.append(round(day_hours, 2))
            total_duration += day_hours

        average_duration = round(total_duration / days, 2) if days > 0 else 0
        
        return WorkingDurationStats(
            dates=dates,
            durations=durations,
            duration_total=round(total_duration, 2),
            duration_average=average_duration
        )

    @staticmethod
    def generate_plan_today_procession_stats(
        current_user: User,
        session: Session,
        date: Optional[datetime] = None
    ) -> PlanTodayProcessionStats:
        """
        生成今日计划完成进度数据
        """
        target_date = date if date else datetime.now()
        start_of_day = datetime.combine(target_date.date(), time.min)
        end_of_day = datetime.combine(target_date.date(), time.max)
        
        # 查询当天的所有任务
        statement = select(TimeBlock).where(
            TimeBlock.uid == current_user.uid,
            TimeBlock.time_from >= start_of_day,
            TimeBlock.time_from <= end_of_day
        )
        blocks = session.exec(statement).all()
        
        total = len(blocks)
        completed = 0
        timeout = 0
        ongoing = 0
        deserted = 0
        unknown = 0
        
        for block in blocks:
            if block.status == TimeStatus.COMPLETED:
                completed += 1
            elif block.status == TimeStatus.TIMEOUT:
                timeout += 1
            elif block.status == TimeStatus.ONGOING:
                ongoing += 1
            elif block.status == TimeStatus.DESERTED:
                deserted += 1
            else:
                unknown += 1
                
        completion_rate = round(completed / total, 2) if total > 0 else 0.0
        
        return PlanTodayProcessionStats(
            total=total,
            completion_rate=completion_rate,
            completed=completed,
            timeout=timeout,
            ongoing=ongoing,
            deserted=deserted,
            unknown=unknown
        )