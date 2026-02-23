from typing import List
from datetime import datetime
from app.models.time_block import TimeBlock
from app.models.time_status import TimeStatus

def check_and_update_status(block: TimeBlock) -> None:
    """
    检查并更新单个时间块的状态。
    逻辑：
    1. 如果状态是 COMPLETED 或 DESERTED，不自动变更。
    2. 如果有结束时间且已过期 -> TIMEOUT。
    3. 如果没有结束时间，或结束时间在未来 -> ONGOING。
    """
    # 已完成或已废弃的不自动变
    if block.status in (TimeStatus.COMPLETED, TimeStatus.DESERTED):
        return

    now = datetime.now()
    
    # 如果有结束时间
    if block.time_to:
        # 确保 time_to 是 naive datetime 以便比较
        time_to = block.time_to
        if time_to.tzinfo is not None:
            time_to = time_to.replace(tzinfo=None)
            
        # 打印调试日志
        print(f"[Status Check] ID:{block.id} Title:{block.title} TimeTo:{time_to} Now:{now} CurrentStatus:{block.status}")
            
        if time_to < now:
            if block.status != TimeStatus.TIMEOUT:
                print(f"  -> Changing to TIMEOUT")
                block.status = TimeStatus.TIMEOUT
        else:
            if block.status != TimeStatus.ONGOING:
                print(f"  -> Changing to ONGOING")
                block.status = TimeStatus.ONGOING
    else:
        # 没有结束时间，默认为进行中
        if block.status != TimeStatus.ONGOING:
            print(f"  -> Changing to ONGOING (No end time)")
            block.status = TimeStatus.ONGOING

def sort_time_blocks(blocks: List[TimeBlock]) -> List[TimeBlock]:
    """
    对时间块列表进行排序
    排序规则:
    1. 状态: 进行中(1) > 超时(4) > 已完成(2) > 已废弃(3) > 未知(0)
    2. 开始时间: 有开始时间 > 无开始时间 (时间早的在前)
    3. 标题首字母: 数字(0-9) > 小写字母(a-z) > 大写字母(A-Z) > 其他
    """
    
    def get_sort_key(block: TimeBlock):
        # 1. 状态权重
        # 期望顺序: ONGOING(1) -> TIMEOUT(4) -> COMPLETED(2) -> DESERTED(3) -> NONE(0)
        # 映射为权重: 0 -> 1 -> 2 -> 3 -> 4 (越小越靠前)
        status_map = {
            TimeStatus.ONGOING: 0,
            TimeStatus.TIMEOUT: 1,
            TimeStatus.COMPLETED: 2,
            TimeStatus.DESERTED: 3,
            TimeStatus.NONE: 4
        }
        status_weight = status_map.get(block.status, 4)
        
        # 2. 时间权重
        # 有时间排前面，无时间排后面
        # 有时间的话，时间戳越小越靠前
        if block.time_from:
            has_time = 0 # 有时间
            time_val = block.time_from.timestamp()
        else:
            has_time = 1 # 无时间
            time_val = 0 # 占位
            
        # 3. 标题首字母权重
        # 数字 0~9 > 小写 a~z > 大写 A~Z > 其他
        title = block.title
        char_weight = 3 # 默认其他
        char_code = 0
        
        if title:
            c = title[0]
            code = ord(c)
            
            if ord('0') <= code <= ord('9'):
                char_weight = 0
                char_code = code
            elif ord('a') <= code <= ord('z'):
                char_weight = 1
                char_code = code
            elif ord('A') <= code <= ord('Z'):
                char_weight = 2
                char_code = code
            else:
                char_weight = 3
                char_code = code
        
        return (status_weight, has_time, time_val, char_weight, char_code, title)

    return sorted(blocks, key=get_sort_key)