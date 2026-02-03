from enum import Enum

class UserAccess(Enum):
    NORMAL = 1  # 普通用户
    SUPER_ADMIN = 2  # 超级管理员
    FROZEN = 3  # 被封号的用户
