from enum import Enum
class CycleType(Enum):
    DAILY="daily"
    WEEKLY="weekly"
    HALF_MONTHLY="half-monthly"
    MONTHLY="monthly"
    QUARTERLY="quarterly" #季度
    HALF_YEARLY="half-yearly" #半年
    YEARLY="yearly"
    CUSTOM="custom" #自定义
    ONCE="once" #单次,表示无循环