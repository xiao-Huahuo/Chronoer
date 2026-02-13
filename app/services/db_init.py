import json
from pathlib import Path
from datetime import datetime
from sqlmodel import Session, select
from app.core.database import engine
from app.models.user import User
from app.models.time_block import TimeBlock
from app.models.time_status import TimeStatus
from app.core.security import get_password_hash, verify_password
from app.models.user_access import UserAccess

def init_db_data():
    """
    初始化数据库数据
    """
    
    root_dir = Path(__file__).resolve().parent.parent.parent
    
    admin_config_path = root_dir / "admin_data.json"
    if not admin_config_path.exists():
        print(f"Warning: {admin_config_path} not found. Skipping admin creation.")
        return

    try:
        with open(admin_config_path, "r", encoding="utf-8") as f:
            admin_data = json.load(f)
    except Exception as e:
        print(f"Error reading admin_data.json: {e}")
        return

    admin_uname = admin_data.get("uname")
    if not admin_uname:
        print("Error: 'uname' not found in admin_data.json")
        return

    with Session(engine) as session:
        user = session.exec(select(User).where(User.uname == admin_uname)).first()
        if not user:
            print(f"Initializing database with admin user '{admin_uname}' and sample data...")
            
            raw_password = admin_data.get("password", "123456")
            print(f"Raw password repr: {repr(raw_password)}") # 调试：打印 repr
            
            hashed = get_password_hash(raw_password)
            
            admin_user = User(
                uname=admin_uname,
                email=admin_data.get("email", ""),
                phone=admin_data.get("phone", ""),
                hashed_pwd=hashed,
                access=UserAccess.SUPER_ADMIN
            )
            session.add(admin_user)
            session.commit()
            session.refresh(admin_user)
            print(f"Admin user created: {admin_user.uname} (ID: {admin_user.uid})")
            
            is_valid = verify_password(raw_password, admin_user.hashed_pwd)
            print(f"Immediate password verification: {is_valid}")

            # 4. 导入 JSON 数据
            json_path = root_dir / "temp_time_blocks.json"
            if json_path.exists():
                try:
                    with open(json_path, "r", encoding="utf-8") as f:
                        data = json.load(f)
                        
                    count = 0
                    for item in data:
                        time_from = None
                        if item.get("time_from"):
                            try:
                                time_from = datetime.fromisoformat(item["time_from"])
                            except ValueError:
                                pass 
                        
                        time_to = None
                        if item.get("time_to"):
                            try:
                                time_to = datetime.fromisoformat(item["time_to"])
                            except ValueError:
                                pass

                        status_val = item.get("status", 0)
                        try:
                            status = TimeStatus(status_val)
                        except ValueError:
                            status = TimeStatus.NONE
                        
                        block = TimeBlock(
                            uid=admin_user.uid, 
                            title=item.get("title", "无标题"),
                            content=item.get("content", ""),
                            comment=item.get("comment", ""),
                            tag=item.get("tag", "默认"),
                            color=item.get("color", "#5858BC"),
                            time_from=time_from,
                            time_to=time_to,
                            status=status
                        )
                        session.add(block)
                        count += 1
                    
                    session.commit()
                    print(f"Successfully imported {count} time blocks.")
                except Exception as e:
                    print(f"Error importing JSON: {e}")
            else:
                print(f"Warning: {json_path} not found. Skipping data import.")
        else:
            print(f"Admin user '{admin_uname}' already exists. Skipping initialization.")