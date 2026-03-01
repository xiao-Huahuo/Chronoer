from contextlib import asynccontextmanager
from fastapi import FastAPI
from app.core.database import create_db_and_tables
from app.api.routes import user,login,time_block,stats,schedule,schedule_rule,settings
from app.services.db_init import init_db_data

# 定义生命周期管理器
@asynccontextmanager
async def lifespan(app: FastAPI):
    # 应用启动前执行：创建数据库表
    create_db_and_tables()
    # 初始化管理员和初始数据
    init_db_data()
    yield
    # 应用关闭后执行：这里暂时没有清理工作

# 将 lifespan 传入 FastAPI
app = FastAPI(lifespan=lifespan)

# 注入路由
app.include_router(user.router, prefix="/users", tags=["users"])
app.include_router(login.router,prefix="/login",tags=["login"])
app.include_router(time_block.router,prefix="/time",tags=["time","time-block"])
app.include_router(stats.router,prefix="/stats",tags=["stats","statistics","graph"])
app.include_router(schedule.router,prefix="/schedule",tags=["schedule"])
app.include_router(schedule_rule.router,prefix="/schedule-rule",tags=["schedule-rule"])
app.include_router(settings.router,prefix="/settings",tags=["settings","sys-config"])




@app.get("/")
async def root():
    return {"message": "Hello World"}

if __name__ == "__main__":
    import uvicorn
    # 传app,且reload=True(热重载),改代码后可以直接改后端,无需重启
    uvicorn.run("app.main:app", host="127.0.0.1", port=8080, reload=True)
