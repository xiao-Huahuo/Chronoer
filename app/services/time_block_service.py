from typing import List
from app.models.time_block import TimeBlock
from app.models.time_status import TimeStatus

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
            # 逐字符比较比较复杂，这里简化为只比较首字母，
            # 如果需要完全一致的逐字符比较，Python 字符串默认比较是 ASCII 码 (0-9 < A-Z < a-z)
            # 但需求是 0-9 < a-z < A-Z
            # 所以我们需要转换一下
            
            # 这里为了简化且满足主要需求，我们构建一个自定义的比较字符串
            # 或者直接返回 tuple 进行比较
            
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
        
        # 返回一个元组，Python 会依次比较元组中的元素
        return (status_weight, has_time, time_val, char_weight, char_code, title)

    # 使用 sorted 函数进行排序，不改变原列表，返回新列表
    return sorted(blocks, key=get_sort_key)
