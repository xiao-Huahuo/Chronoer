from contextlib import asynccontextmanager
from fastapi import FastAPI
from app.core.database import create_db_and_tables
from app.api.routes import user as user_router
# 必须导入所有模型，以便 SQLModel 能识别它们的关系
from app.models.time_block import TimeBlock 

# 定义生命周期管理器
@asynccontextmanager
async def lifespan(app: FastAPI):
    # 应用启动前执行：创建数据库表
    create_db_and_tables()
    yield
    # 应用关闭后执行：这里暂时没有清理工作

# 将 lifespan 传入 FastAPI
app = FastAPI(lifespan=lifespan)

# 修正：使用 user_router.router
app.include_router(user_router.router, prefix="/users", tags=["users"])

@app.get("/")
async def root():
    return {"message": "Hello World"}

@app.get("/hello/{name}")
async def say_hello(name: str):
    return {"message": f"Hello {name}"}

if __name__ == "__main__":
    import uvicorn
    # 传app,且reload=True(热重载),改代码后可以直接改后端,无需重启
    uvicorn.run("app.main:app", host="127.0.0.1", port=8080, reload=True)
