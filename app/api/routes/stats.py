from fastapi import APIRouter, Depends, Query
from datetime import datetime, time
from sqlmodel import Session, select
from typing import List, Dict, Optional

from app.services.stats_service import StatsService
from app.api.deps import get_current_user
from app.core.database import get_session
from app.schemas.stats import DailyTimeDistributionStats, WorkingDurationStats, PlanTodayProcessionStats
from app.models.user import User

router=APIRouter()

"""
- 可视化统计功能:
    - 一天时间分配图(2个饼图,一个纯切割,一个按照标签tag分类)
    - 工作时长统计图(柱状+折线联合图,横轴时间,纵轴工作时间,时间跨度可以为一周/近15天/一个月/一季度/半年/一年)
    - 今日计划完成进度(进度条环,绿色已完成,红色已错过,黄色进行中,灰色已取消,黑色无状态)
"""

#一天时间分配图
@router.get("/daily-time-distribution",response_model=DailyTimeDistributionStats)
def get_daily_time_distribution(
    date: Optional[datetime] = None, # 默认为 None，在函数内处理
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    """
    最终json形式:
    {
      "blocks": [  // 对应图1：纯切割
        { "title": "写代码", "duration_minutes": 120, "color": "#FF0000" },
        { "title": "午休", "duration_minutes": 60, "color": "#00FF00" }
      ],
      "tags": [    // 对应图2：按标签分类
        { "tag": "工作", "total_minutes": 300, "percentage": 0.6 },
        { "tag": "生活", "total_minutes": 180, "percentage": 0.36 }
      ]
    }
    """
    return StatsService.generate_daily_time_distribution(
        date=date,
        current_user=current_user,
        session=session
    )

# 工作时长统计图
@router.get("/working-duration", response_model=WorkingDurationStats)
def get_working_duration_stats(
    range_type: str = Query("week", description="week, 15days, month, quarter, half_year, year"),
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    return StatsService.generate_working_duration_stats(
        current_user=current_user,
        session=session,
        range_type=range_type
    )

# 今日计划完成进度
@router.get("/today-progress", response_model=PlanTodayProcessionStats)
def get_today_progress_stats(
    date: Optional[datetime] = None,
    current_user: User = Depends(get_current_user),
    session: Session = Depends(get_session)
):
    return StatsService.generate_plan_today_procession_stats(
        current_user=current_user,
        session=session,
        date=date
    )