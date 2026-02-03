from datetime import datetime
from user_access import UserAccess
class User:
    def __init__(self):
        self.uid=0   #User唯一id
        self.uname=''   #用户名
        self.email=''   #邮箱
        self.phone=''   #手机号
        self.pwd=''   #加密后的密码
        self.created_time=datetime.now()   #账户创建时间
        self.last_login=datetime.now()   #最后登录时间
        self.timeblocks=[]   #用户拥有的时间块的id列表
        self.access=UserAccess.NORMAL  #用户权限,默认普通用户
