from passlib.context import CryptContext

# 创建一个密码上下文，配置使用 bcrypt 算法
pwd_context = CryptContext(schemes=["bcrypt"], deprecated="auto")

# 1. 加密密码
def get_password_hash(password: str) -> str:
    return pwd_context.hash(password)

# 2. 验证密码 (以后登录会用到)
def verify_password(plain_password: str, hashed_password: str) -> bool:
    return pwd_context.verify(plain_password, hashed_password)