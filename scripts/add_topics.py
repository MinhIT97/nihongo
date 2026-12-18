import json
from pathlib import Path

ROOT = Path(r"c:\laragon\www\japan")
DATASETS = ROOT / "datasets"

KANJI_TOPIC_MAP = {
    # Số đếm & Tiền tệ
    "一": "Số đếm & Tiền tệ", "二": "Số đếm & Tiền tệ", "三": "Số đếm & Tiền tệ",
    "四": "Số đếm & Tiền tệ", "五": "Số đếm & Tiền tệ", "六": "Số đếm & Tiền tệ",
    "七": "Số đếm & Tiền tệ", "八": "Số đếm & Tiền tệ", "九": "Số đếm & Tiền tệ",
    "十": "Số đếm & Tiền tệ", "百": "Số đếm & Tiền tệ", "千": "Số đếm & Tiền tệ",
    "万": "Số đếm & Tiền tệ", "円": "Số đếm & Tiền tệ", "半": "Số đếm & Tiền tệ",

    # Thời gian & Lịch
    "日": "Thời gian & Lịch", "月": "Thời gian & Lịch", "火": "Thời gian & Lịch",
    "水": "Thời gian & Lịch", "木": "Thời gian & Lịch", "金": "Thời gian & Lịch",
    "土": "Thời gian & Lịch", "年": "Thời gian & Lịch", "時": "Thời gian & Lịch",
    "分": "Thời gian & Lịch", "今": "Thời gian & Lịch", "週": "Thời gian & Lịch",
    "毎": "Thời gian & Lịch", "午": "Thời gian & Lịch", "前": "Thời gian & Lịch",
    "後": "Thời gian & Lịch", "先": "Thời gian & Lịch",

    # Con người & Gia đình
    "人": "Con người & Gia đình", "子": "Con người & Gia đình", "女": "Con người & Gia đình",
    "男": "Con người & Gia đình", "父": "Con người & Gia đình", "母": "Con người & Gia đình",
    "友": "Con người & Gia đình", "私": "Con người & Gia đình", "名": "Con người & Gia đình",

    # Cơ thể & Giác quan
    "口": "Cơ thể & Giác quan", "目": "Cơ thể & Giác quan", "耳": "Cơ thể & Giác quan",
    "手": "Cơ thể & Giác quan", "足": "Cơ thể & Giác quan", "気": "Cơ thể & Giác quan",

    # Thiên nhiên & Phương hướng
    "山": "Thiên nhiên & Phương hướng", "川": "Thiên nhiên & Phương hướng", "田": "Thiên nhiên & Phương hướng",
    "天": "Thiên nhiên & Phương hướng", "空": "Thiên nhiên & Phương hướng", "雨": "Thiên nhiên & Phương hướng",
    "花": "Thiên nhiên & Phương hướng", "上": "Thiên nhiên & Phương hướng", "下": "Thiên nhiên & Phương hướng",
    "中": "Thiên nhiên & Phương hướng", "外": "Thiên nhiên & Phương hướng", "左": "Thiên nhiên & Phương hướng",
    "右": "Thiên nhiên & Phương hướng", "北": "Thiên nhiên & Phương hướng", "南": "Thiên nhiên & Phương hướng",
    "東": "Thiên nhiên & Phương hướng", "西": "Thiên nhiên & Phương hướng",

    # Trường học & Ngôn ngữ
    "本": "Trường học & Ngôn ngữ", "学": "Trường học & Ngôn ngữ", "校": "Trường học & Ngôn ngữ",
    "生": "Trường học & Ngôn ngữ", "語": "Trường học & Ngôn ngữ", "文": "Trường học & Ngôn ngữ",
    "字": "Trường học & Ngôn ngữ", "書": "Trường học & Ngôn ngữ", "読": "Trường học & Ngôn ngữ",
    "聞": "Trường học & Ngôn ngữ", "話": "Trường học & Ngôn ngữ", "言": "Trường học & Ngôn ngữ",

    # Địa điểm & Giao thông
    "国": "Địa điểm & Giao thông", "駅": "Địa điểm & Giao thông", "電": "Địa điểm & Giao thông",
    "車": "Địa điểm & Giao thông", "道": "Địa điểm & Giao thông", "店": "Địa điểm & Giao thông",
    "社": "Địa điểm & Giao thông", "家": "Địa điểm & Giao thông", "室": "Địa điểm & Giao thông",
    "町": "Địa điểm & Giao thông",

    # Động từ & Tính từ cơ bản
    "食": "Hành động & Tính chất", "飲": "Hành động & Tính chất", "見": "Hành động & Tính chất",
    "行": "Hành động & Tính chất", "来": "Hành động & Tính chất", "帰": "Hành động & Tính chất",
    "買": "Hành động & Tính chất", "休": "Hành động & Tính chất", "入": "Hành động & Tính chất",
    "出": "Hành động & Tính chất", "立": "Hành động & Tính chất", "会": "Hành động & Tính chất",
    "大": "Hành động & Tính chất", "小": "Hành động & Tính chất", "高": "Hành động & Tính chất",
    "安": "Hành động & Tính chất", "新": "Hành động & Tính chất", "古": "Hành động & Tính chất",
    "長": "Hành động & Tính chất", "多": "Hành động & Tính chất", "少": "Hành động & Tính chất",
    "白": "Hành động & Tính chất", "何": "Hành động & Tính chất",
}

GRAMMAR_TOPIC_MAP = {
    1: "Giới thiệu & Câu cơ bản",
    2: "Chỉ định & Nơi chốn",
    3: "Động từ thể ます & Mua sắm",
    4: "Trợ từ thời gian & Di chuyển",
    5: "Liệt kê & Nơi diễn ra",
    6: "Tính từ & Mong muốn",
    7: "Tồn tại & Sở thích",
    8: "Mời rủ & Nhờ vả (て)",
    9: "Xin phép & Cấm đoán",
    10: "Khả năng, Kinh nghiệm & Biến đổi",
    11: "Nối câu & Trình tự thời gian",
    12: "So sánh & Dự định",
}


def main() -> None:
    kanji_path = DATASETS / "kanji_n5.json"
    kanjis = json.loads(kanji_path.read_text(encoding="utf-8"))
    for item in kanjis:
        item["topic"] = KANJI_TOPIC_MAP.get(item["character"], "Hành động & Tính chất")
    kanji_path.write_text(json.dumps(kanjis, ensure_ascii=False, indent=2), encoding="utf-8")

    grammar_path = DATASETS / "grammar_n5.json"
    grammars = json.loads(grammar_path.read_text(encoding="utf-8"))
    for item in grammars:
        item["topic"] = GRAMMAR_TOPIC_MAP.get(item["lesson_number"], "Cấu trúc N5")
    grammar_path.write_text(json.dumps(grammars, ensure_ascii=False, indent=2), encoding="utf-8")

    print("KANJI_TOPICS:", len({k["topic"] for k in kanjis}))
    print("GRAMMAR_TOPICS:", len({g["topic"] for g in grammars}))


if __name__ == "__main__":
    main()
