from time_status import TimeStatus
from datetime import datetime
class TimeBlock:
    def __init__(self):
        self.id=0   #块的唯一标识符
        self.uid=0   #块所属的用户id
        self.time_from=datetime.now()  #起始时间
        self.time_to=datetime.now()   #截止时间
        self.title=''  #块标题
        self.content=''  #块内容
        self.comment=''  #注释
        self.tag=''   #内容标签
        self.color=None   #块颜色
        self.status=TimeStatus.NONE   #块状态


