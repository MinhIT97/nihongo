import json
from pathlib import Path

ROOT = Path(r"c:\laragon\www\japan")
DATASETS = ROOT / "datasets"


def expand_grammar() -> int:
    path = DATASETS / "grammar_n5.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    existing = {item["pattern"] for item in data}

    more_grammar = [
        (2, "この / その / あの + Danh từ", "Chỉ định danh từ: Này / Đó / Kia", "この・その・あの + Danh từ",
         "Khác với これ・それ・あれ đứng độc lập, この・その・あの luôn đứng trực tiếp trước danh từ.",
         [("この本は面白いです。", "このほんはおもしろいです。", "Quyển sách này rất hay."),
          ("あの人は誰ですか。", "あのひとはだれですか。", "Người kia là ai vậy?")]),
        (2, "ここ / そこ / あそこ", "Đại từ chỉ nơi chốn: Đây / Đó / Kia", "ここ・そこ・あそこ + は + Địa điểm + です",
         "ここ là chỗ người nói; そこ là chỗ gần người nghe; あそこ là chỗ xa cả hai.",
         [("ここは教室です。", "ここはきょうしつです。", "Ở đây là phòng học."),
          ("駅はあそこです。", "えきはあそこです。", "Nhà ga ở đằng kia.")]),
        (3, "〜は いくらですか", "Hỏi giá tiền", "Danh từ + は + いくらですか",
         "Dùng khi mua sắm để hỏi giá tiền. Trả lời bằng số tiền + 円 (えん) + です.",
         [("このりんごはいくらですか。", "このりんごはいくらですか。", "Quả táo này bao nhiêu tiền?"),
          ("それは千円です。", "それはせんえんです。", "Cái đó giá 1.000 Yên.")]),
        (4, "Thời gian に V-ます", "Thời điểm diễn ra hành động", "Mốc thời gian cụ thể + に + Động từ",
         "Dùng trợ từ に sau giờ, thứ, ngày, tháng cụ thể. Không dùng に sau 今日, 明日, 昨日, 毎日.",
         [("毎日6時に起きます。", "まいにちろくじにおきます。", "Mỗi ngày tôi thức dậy lúc 6 giờ."),
          ("日曜日に友達に会います。", "にちようびにともだちにあいます。", "Chủ nhật tôi gặp bạn.")]),
        (4, "〜から 〜まで", "Từ ... đến ...", "N1 + から + N2 + まで",
         "Diễn tả điểm bắt đầu (から) và điểm kết thúc (まで) về thời gian hoặc khoảng cách.",
         [("9時から5時まで働きます。", "くじからごじまではたらきます。", "Tôi làm việc từ 9 giờ đến 5 giờ."),
          ("家から駅まで10分です。", "いえからえきまでじゅっぷんです。", "Từ nhà đến ga mất 10 phút.")]),
        (5, "N1 と N2 (và / cùng với)", "Nối danh từ hoặc chỉ người cùng làm", "N1 + と + N2 / Người + と + Động từ",
         "Khi nối hai danh từ thì có nghĩa là 'và'; khi đi với người và động từ thì có nghĩa là 'cùng với'.",
         [("パンと卵を食べます。", "パンとたまごをたべます。", "Tôi ăn bánh mì và trứng."),
          ("家族と旅行します。", "かぞくとりょこうします。", "Tôi đi du lịch cùng gia đình.")]),
        (5, "N1 や N2 など", "Liệt kê không đầy đủ (như là...)", "N1 + や + N2 (+ など)",
         "Dùng khi chỉ nêu vài ví dụ tiêu biểu trong nhiều vật khác nhau.",
         [("机の上に本やペンなどがあります。", "つくえのうえにほんやペンなどがあります。", "Trên bàn có sách, bút v.v.")]),
        (6, "Tính từ -い / Tính từ -な", "Mô tả tính chất sự vật", "A-い + です / A-な (bỏ な) + です",
         "Tính từ đuôi い giữ nguyên い (phủ định đổi thành くない); tính từ đuôi な bỏ な (phủ định thêm ではありません).",
         [("この部屋は広いです。", "このへやはひろいです。", "Căn phòng này rộng."),
          ("ここは静かではありません。", "ここはしずかではありません。", "Ở đây không yên tĩnh.")]),
        (7, "〜が あります / います", "Có đồ vật / Có người & động vật", "Địa điểm + に + Vật/Người + が + あります・います",
         "あります dùng cho đồ vật, cây cối, thời gian; います dùng cho người và động vật.",
         [("部屋にテレビがあります。", "へやにテレビがあります。", "Trong phòng có tivi."),
          ("庭に猫がいます。", "にわにねこがいます。", "Ngoài sân có con mèo.")]),
        (7, "N が 好き / 上手 / 下手 です", "Thích / Giỏi / Kém cái gì", "Danh từ + が + 好き / 嫌い / 上手 / 下手 + です",
         "Các tính từ chỉ sở thích và năng lực dùng trợ từ が đánh dấu đối tượng.",
         [("私は日本料理が好きです。", "わたしはにほんりょうりがすきです。", "Tôi thích món ăn Nhật Bản."),
          ("ミンさんは日本語が上手です。", "ミンさんはにほんごがじょうずです。", "Bạn Minh giỏi tiếng Nhật.")]),
        (8, "V-ませんか / V-ましょう", "Mời mọc & Rủ rê cùng làm", "Động từ bỏ ます + ませんか / ましょう",
         "V-ませんか là lời mời lịch sự ('Cùng làm... không?'); V-ましょう mang sắc thái rủ rê nhiệt tình ('Cùng làm nhé!').",
         [("一緒に昼ご飯を食べませんか。", "いっしょにひるごはんをたべませんか。", "Cùng ăn trưa với tôi không?"),
          ("はい、食べましょう。", "はい、たべましょう。", "Vâng, cùng ăn nhé!")]),
        (8, "V-て ください", "Yêu cầu / Nhờ vả lịch sự (Hãy...)", "Động từ thể て + ください",
         "Dùng để nhờ vả, hướng dẫn hoặc yêu cầu ai đó làm việc gì lịch sự.",
         [("ここに名前を書いてください。", "ここになまえをかいてください。", "Hãy viết tên vào đây giúp tôi."),
          ("もう少しゆっくり話してください。", "もうすこしゆっくりはなしてください。", "Xin hãy nói chậm hơn một chút.")]),
        (9, "V-てもいいです (か)", "Xin phép / Cho phép làm gì", "Động từ thể て + もいいです(か)",
         "Dùng để hỏi xin phép ('Tôi làm... có được không?') hoặc cho phép ai đó làm gì.",
         [("ここで写真を撮ってもいいですか。", "ここでしゃしんをとってもいいですか。", "Tôi chụp ảnh ở đây có được không?"),
          ("はい、いいですよ。", "はい、いいですよ。", "Được chứ ạ.")]),
        (9, "V-てはいけません", "Cấm đoán (Không được phép...)", "Động từ thể て + はいけません",
         "Diễn tả quy định hoặc sự nghiêm cấm không được làm hành động nào đó.",
         [("教室でお酒を飲んではいけません。", "きょうしつでおさけをのんではいけません。", "Không được uống rượu trong lớp học.")]),
        (9, "V-ないでください", "Đề nghị đừng làm gì (Xin đừng...)", "Động từ thể ない + でください",
         "Dạng phủ định của V-てください, khuyên nhủ hoặc đề nghị ai đó không làm gì.",
         [("忘れないでください。", "わすれないでください。", "Xin đừng quên nhé."),
          ("ここでタバコを吸わないでください。", "ここでタバコをすわないでください。", "Xin đừng hút thuốc ở đây.")]),
        (10, "V-ることができます", "Diễn tả khả năng (Có thể...)", "V-る + ことができます",
         "Nói về năng lực hoặc điều kiện cho phép thực hiện hành động.",
         [("私は漢字を読むことができます。", "わたしはかんじをよむことができます。", "Tôi có thể đọc chữ Hán.")]),
        (10, "V-たことがあります", "Kinh nghiệm đã từng làm gì", "V-た + ことがあります",
         "Diễn tả trải nghiệm từng có trong quá khứ.",
         [("日本へ行ったことがありますか。", "にほんへいったことがありますか。", "Bạn đã từng đi Nhật Bản chưa?"),
          ("はい、一度あります。", "はい、いちどあります。", "Rồi, tôi từng đi một lần.")]),
        (10, "N に / A-く なります", "Trở nên / Trở thành...", "N・A-な + に + なります | A-い (bỏ い) + く + なります",
         "Diễn tả sự biến đổi trạng thái tự nhiên hoặc kết quả.",
         [("来月から暖かくなります。", "らいげつからあたたかくなります。", "Từ tháng sau trời sẽ ấm hơn."),
          ("将来、医者になりたいです。", "しょうらい、いしゃになりたいです。", "Tương lai tôi muốn trở thành bác sĩ.")]),
        (11, "〜から (Vì ... nên ...)", "Nêu nguyên nhân, lý do", "Mệnh đề lý do + から、Kết quả",
         "Đặt から cuối mệnh đề nguyên nhân để nối sang kết quả.",
         [("時間がありませんから、タクシーで行きます。", "じかんがありませんから、タクシーでいきます。", "Vì không có thời gian nên tôi đi taxi.")]),
        (11, "〜が / 〜けれど (Nhưng)", "Nối hai vế tương phản", "Mệnh đề 1 + が / けれど、Mệnh đề 2",
         "Nối hai mệnh đề có sắc thái đối lập nhẹ.",
         [("日本語は難しいですが、楽しいです。", "にほんごはむずかしいですが、たのしいです。", "Tiếng Nhật khó nhưng mà vui.")]),
        (11, "V-る まえに / V-た あとで", "Trước khi / Sau khi làm gì", "V-る + まえに | V-た + あとで",
         "Diễn tả trình tự thời gian giữa hai hành động.",
         [("寝る前に、歯を磨きます。", "ねるまえに、はをみがきます。", "Trước khi ngủ tôi đánh răng."),
          ("ご飯を食べた後で、薬を飲みます。", "ごはんをたべたあとで、くすりをのみます。", "Sau khi ăn cơm tôi uống thuốc.")]),
        (12, "A は B より 〜です", "So sánh hơn (A ... hơn B)", "Danh từ A + は + Danh từ B + より + Tính từ + です",
         "So sánh mức độ tính chất giữa hai đối tượng A và B.",
         [("東京はハノイより大きいです。", "とうきょうはハノイよりおおきいです。", "Tokyo lớn hơn Hà Nội.")]),
        (12, "〜の中で 〜が いちばん 〜です", "So sánh nhất (Nhất trong số...)", "Phạm vi + の中で + Đối tượng + が + いちばん + A + です",
         "Nêu đối tượng nổi bật nhất trong một phạm vi nhất định.",
         [("果物の中でりんごがいちばん好きです。", "くだもののなかでりんごがいちばんすきです。", "Trong các loại quả tôi thích táo nhất.")]),
        (12, "V-る つもりです", "Dự định làm gì", "V-る / V-ない + つもりです",
         "Diễn tả dự định, kế hoạch rõ ràng của bản thân.",
         [("来年、日本へ留学するつもりです。", "らいねん、にほんへりゅうがくするつもりです。", "Năm sau tôi dự định đi du học Nhật Bản.")]),
    ]

    next_id = len(data) + 1
    for lesson, pat, title, form, expl, exs in more_grammar:
        if pat in existing:
            continue
        data.append({
            "id": f"gram_{next_id}",
            "lesson_number": lesson,
            "pattern": pat,
            "title_vi": title,
            "formation": form,
            "explanation_vi": expl,
            "jlpt_level": "N5",
            "examples": [{"ja": ja, "furigana": fu, "vi": vi} for ja, fu, vi in exs],
        })
        existing.add(pat)
        next_id += 1

    path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    return len(data)


def expand_vocab() -> int:
    path = DATASETS / "vocab_n5.json"
    data = json.loads(path.read_text(encoding="utf-8"))
    existing_words = {item["word"] for item in data}

    # (lesson, topic, word, reading, romaji, meaning_vi, pos, kanji_refs, ex_ja, ex_furi, ex_vi)
    more_vocab = [
        # Bài 1: Chào hỏi & Giao tiếp cơ bản
        (1, "Chào hỏi & Giao tiếp", "さようなら", "さようなら", "sayounara", "Tạm biệt", "Cụm từ", [], "先生、さようなら。", "せんせい、さようなら。", "Em chào thầy/cô ra về ạ."),
        (1, "Chào hỏi & Giao tiếp", "おやすみなさい", "おやすみなさい", "oyasuminasai", "Chúc ngủ ngon", "Cụm từ", [], "遅いですね。おやすみなさい。", "おそいですね。おやすみなさい。", "Muộn rồi nhỉ. Chúc ngủ ngon."),
        (1, "Chào hỏi & Giao tiếp", "お願いします", "おねがいします", "onegaishimasu", "Xin vui lòng / Nhờ anh/chị", "Cụm từ", ["願"], "これからよろしくお願いします。", "これからよろしくおねがいします。", "Từ nay xin được giúp đỡ nhiều ạ."),
        (1, "Chào hỏi & Giao tiếp", "はい", "はい", "hai", "Vâng / Đúng vậy", "Thán từ", [], "はい、わかりました。", "はい、わかりました。", "Vâng, tôi hiểu rồi ạ."),
        (1, "Chào hỏi & Giao tiếp", "いいえ", "いいえ", "iie", "Không / Không có gì", "Thán từ", [], "いいえ、どういたしまして。", "いいえ、どういたしまして。", "Không có chi đâu ạ."),
        (1, "Chào hỏi & Giao tiếp", "失礼します", "しつれいします", "shitsurei shimasu", "Xin phép (vào/về trước)", "Cụm từ", ["失","礼"], "お先に失礼します。", "おさきにしつれいします。", "Tôi xin phép về trước ạ."),

        # Bài 2: Con người, Gia đình & Nghề nghiệp
        (2, "Con người & Gia đình", "家族", "かぞく", "kazoku", "Gia đình", "Danh từ", ["家"], "私の家族は四人です。", "わたしのかぞくはよにんです。", "Gia đình tôi có 4 người."),
        (2, "Con người & Gia đình", "お父さん", "おとうさん", "otousan", "Bố / Cha (kính trọng)", "Danh từ", ["父"], "お父さんは会社員です。", "おとうさんはかいしゃいんです。", "Bố tôi là nhân viên công ty."),
        (2, "Con người & Gia đình", "お母さん", "おかあさん", "okaasan", "Mẹ (kính trọng)", "Danh từ", ["母"], "お母さんの料理はおいしいです。", "おかあさんのりょうりはおいしいです。", "Món ăn của mẹ rất ngon."),
        (2, "Con người & Gia đình", "兄", "あに", "ani", "Anh trai (của mình)", "Danh từ", [], "兄は東京に住んでいます。", "あにはとうきょうにすんでいます。", "Anh trai tôi đang sống ở Tokyo."),
        (2, "Con người & Gia đình", "姉", "あね", "ane", "Chị gái (của mình)", "Danh từ", [], "姉は英語の先生です。", "あねはえいごのせんせいです。", "Chị gái tôi là giáo viên tiếng Anh."),
        (2, "Con người & Gia đình", "弟", "おとうと", "otouto", "Em trai", "Danh từ", [], "弟は高校生です。", "おとうとはこうこうせいです。", "Em trai tôi là học sinh cấp 3."),
        (2, "Con người & Gia đình", "妹", "いもうと", "imouto", "Em gái", "Danh từ", [], "妹は音楽が好きです。", "いもうとはおんがくがすきです。", "Em gái tôi thích âm nhạc."),
        (2, "Con người & Gia đình", "子供", "こども", "kodomo", "Trẻ em / Con cái", "Danh từ", ["子"], "公園で子供が遊んでいます。", "こうえんでこどもがあそんでいます。", "Trẻ em đang chơi ở công viên."),
        (2, "Con người & Gia đình", "会社員", "かいしゃいん", "kaishain", "Nhân viên công ty", "Danh từ", ["会","社"], "兄はITの会社員です。", "あにはアイティーのかいしゃいんです。", "Anh tôi là nhân viên công ty IT."),
        (2, "Con người & Gia đình", "医者", "いしゃ", "isha", "Bác sĩ", "Danh từ", [], "将来、医者になりたいです。", "しょうらい、いしゃになりたいです。", "Tương lai tôi muốn trở thành bác sĩ."),
        (2, "Con người & Gia đình", "男の人", "おとこのひと", "otoko no hito", "Người đàn ông", "Danh từ", ["男","人"], "あの男の人は誰ですか。", "あのおとこのひとはだれですか。", "Người đàn ông kia là ai vậy?"),
        (2, "Con người & Gia đình", "女の人", "おんなのひと", "onna no hito", "Người phụ nữ", "Danh từ", ["女","人"], "親切な女の人ですね。", "しんせつなおんなのひとですね。", "Người phụ nữ thật tốt bụng nhỉ."),

        # Bài 3: Trường học & Đồ dùng
        (3, "Trường học & Đồ dùng", "学校", "がっこう", "gakkou", "Trường học", "Danh từ", ["学","校"], "8時に学校へ行きます。", "はちじにがっこうへいきます。", "8 giờ tôi đi đến trường."),
        (3, "Trường học & Đồ dùng", "大学", "だいがく", "daigaku", "Trường đại học", "Danh từ", ["大","学"], "大学で経済を勉強しています。", "だいがくでけいざいをべんきょうしています。", "Tôi đang học kinh tế ở đại học."),
        (3, "Trường học & Đồ dùng", "教室", "きょうしつ", "kyoushitsu", "Phòng học", "Danh từ", ["室"], "教室に学生がいます。", "きょうしつにがくせいがいます。", "Trong phòng học có sinh viên."),
        (3, "Trường học & Đồ dùng", "図書館", "としょかん", "toshokan", "Thư viện", "Danh từ", [], "図書館は静かです。", "としょかんはしずかです。", "Thư viện rất yên tĩnh."),
        (3, "Trường học & Đồ dùng", "鉛筆", "えんぴつ", "enpitsu", "Bút chì", "Danh từ", [], "鉛筆で名前を書いてください。", "えんぴつでなまえをかいてください。", "Hãy viết tên bằng bút chì."),
        (3, "Trường học & Đồ dùng", "ペン", "ペン", "pen", "Cái bút", "Danh từ", [], "これは私のペンです。", "これはわたしのペンです。", "Đây là cái bút của tôi."),
        (3, "Trường học & Đồ dùng", "ノート", "ノート", "nooto", "Quyển vở", "Danh từ", [], "ノートに漢字を書きます。", "ノートにかんじをかきます。", "Tôi viết Kanji vào vở."),
        (3, "Trường học & Đồ dùng", "机", "つくえ", "tsukue", "Cái bàn", "Danh từ", [], "机の上に本があります。", "つくえのうえにほんがあります。", "Trên bàn có quyển sách."),
        (3, "Trường học & Đồ dùng", "椅子", "いす", "isu", "Cái ghế", "Danh từ", [], "椅子に座ってください。", "いすにすわってください。", "Xin mời ngồi xuống ghế."),
        (3, "Trường học & Đồ dùng", "鞄", "かばん", "kaban", "Cái cặp / Túi xách", "Danh từ", [], "鞄の中に財布があります。", "かばんのなかにさいふがあります。", "Trong cặp có ví tiền."),
        (3, "Trường học & Đồ dùng", "時計", "とけい", "tokei", "Đồng hồ", "Danh từ", ["時"], "新しい時計を買いました。", "あたらしいとけいをかいました。", "Tôi đã mua một chiếc đồng hồ mới."),
        (3, "Trường học & Đồ dùng", "傘", "かさ", "kasa", "Cái ô / Dù", "Danh từ", [], "雨が降っていますから、傘を持ちます。", "あめがふっていますから、かさをもちます。", "Vì trời đang mưa nên tôi mang theo ô."),
        (3, "Trường học & Đồ dùng", "携帯", "けいたい", "keitai", "Điện thoại di động", "Danh từ", [], "携帯の番号を教えてください。", "けいたいのばんごうをおしえてください。", "Cho tôi xin số điện thoại di động của bạn."),
        (3, "Trường học & Đồ dùng", "新聞", "しんぶん", "shinbun", "Báo giấy", "Danh từ", ["新","聞"], "毎朝新聞を読みます。", "まいあさしんぶんをよみます。", "Mỗi sáng tôi đọc báo."),

        # Bài 4: Số đếm, Thời gian & Lịch
        (4, "Thời gian & Lịch", "朝", "あさ", "asa", "Buổi sáng", "Danh từ", [], "毎朝6時に起きます。", "まいあさろくじにおきます。", "Mỗi sáng tôi dậy lúc 6 giờ."),
        (4, "Thời gian & Lịch", "昼", "ひる", "hiru", "Buổi trưa", "Danh từ", [], "昼ご飯は何を食べますか。", "ひるごはんはなにをたべますか。", "Bữa trưa bạn ăn gì vậy?"),
        (4, "Thời gian & Lịch", "夜", "よる", "yoru", "Buổi tối / Ban đêm", "Danh từ", [], "夜11時に寝ます。", "よるじゅういちじにねます。", "Tôi đi ngủ lúc 11 giờ đêm."),
        (4, "Thời gian & Lịch", "午前", "ごぜん", "gozen", "Buổi sáng (AM)", "Danh từ", ["午","前"], "午前9時から授業が始まります。", "ごぜんくじからじゅぎょうがはじまります。", "Tiết học bắt đầu từ 9 giờ sáng."),
        (4, "Thời gian & Lịch", "午後", "ごご", "gogo", "Buổi chiều (PM)", "Danh từ", ["午","後"], "午後は図書館へ行きます。", "ごごはとしょかんへいきます。", "Buổi chiều tôi đi thư viện."),
        (4, "Thời gian & Lịch", "今週", "こんしゅう", "konshuu", "Tuần này", "Danh từ", ["今","週"], "今週の土曜日は休みです。", "こんしゅうのどようびはやすみです。", "Thứ Bảy tuần này được nghỉ."),
        (4, "Thời gian & Lịch", "来週", "らいしゅう", "raishuu", "Tuần sau", "Danh từ", ["来","週"], "来週、大阪へ行きます。", "らいしゅう、おおさかへいきます。", "Tuần sau tôi sẽ đi Osaka."),
        (4, "Thời gian & Lịch", "先週", "せんしゅう", "senshuu", "Tuần trước", "Danh từ", ["先","週"], "先週、映画を見ました。", "せんしゅう、えいがをみました。", "Tuần trước tôi đã xem phim."),
        (4, "Thời gian & Lịch", "今年", "ことし", "kotoshi", "Năm nay", "Danh từ", ["今","年"], "今年、N5を受けます。", "ことし、エヌごをうけます。", "Năm nay tôi sẽ thi N5."),
        (4, "Thời gian & Lịch", "来年", "らいねん", "rainen", "Năm sau", "Danh từ", ["来","年"], "来年、日本へ行きたいです。", "らいねん、にほんへいきたいです。", "Năm sau tôi muốn đi Nhật Bản."),
        (4, "Thời gian & Lịch", "去年", "きょねん", "kyonen", "Năm ngoái", "Danh từ", ["年"], "去年、日本語を始めました。", "きょねん、にほんごをはじめました。", "Năm ngoái tôi đã bắt đầu học tiếng Nhật."),
        (4, "Thời gian & Lịch", "月曜日", "げつようび", "getsuyoubi", "Thứ Hai", "Danh từ", ["月","日"], "月曜日に会議があります。", "げつようびにかいぎがあります。", "Thứ Hai có cuộc họp."),
        (4, "Thời gian & Lịch", "日曜日", "にちようび", "nichiyoubi", "Chủ Nhật", "Danh từ", ["日"], "日曜日は家で休みます。", "にちようびはいえでやすみます。", "Chủ Nhật tôi nghỉ ngơi ở nhà."),
        (4, "Thời gian & Lịch", "誕生日", "たんじょうび", "tanjoubi", "Sinh nhật", "Danh từ", ["生","日"], "誕生日にプレゼントをもらいました。", "たんじょうびにプレゼントをもらいました。", "Tôi đã nhận được quà vào ngày sinh nhật."),

        # Bài 5: Đồ ăn & Thức uống
        (5, "Đồ ăn & Thức uống", "朝ご飯", "あさごはん", "asagohan", "Bữa sáng", "Danh từ", [], "毎日朝ご飯を食べます。", "まいにちあさごはんをたべます。", "Mỗi ngày tôi đều ăn sáng."),
        (5, "Đồ ăn & Thức uống", "パン", "パン", "pan", "Bánh mì", "Danh từ", [], "朝ご飯はパンとコーヒーです。", "あさごはんはパンとコーヒーです。", "Bữa sáng của tôi là bánh mì và cà phê."),
        (5, "Đồ ăn & Thức uống", "卵", "たまご", "tamago", "Trứng", "Danh từ", [], "スーパーで卵を買います。", "スーパーでたまごをかいます。", "Tôi mua trứng ở siêu thị."),
        (5, "Đồ ăn & Thức uống", "果物", "くだもの", "kudamono", "Trái cây", "Danh từ", [], "日本の果物は甘いです。", "にほんのくだものはあまいです。", "Trái cây Nhật rất ngọt."),
        (5, "Đồ ăn & Thức uống", "りんご", "りんご", "ringo", "Quả táo", "Danh từ", [], "りんごを二つください。", "りんごをふたつください。", "Cho tôi 2 quả táo."),
        (5, "Đồ ăn & Thức uống", "牛乳", "ぎゅうにゅう", "gyuunyuu", "Sữa bò", "Danh từ", [], "毎朝牛乳を飲みます。", "まいあさぎゅうにゅうをのみます。", "Mỗi sáng tôi uống sữa."),
        (5, "Đồ ăn & Thức uống", "コーヒー", "コーヒー", "koohii", "Cà phê", "Danh từ", [], "喫茶店でコーヒーを飲みます。", "きっさてんでコーヒーをのみます。", "Tôi uống cà phê ở quán cà phê."),
        (5, "Đồ ăn & Thức uống", "お酒", "おさけ", "osake", "Rượu", "Danh từ", [], "週末に少しお酒を飲みます。", "しゅうまつにすこしおさけをのみます。", "Cuối tuần tôi uống một chút rượu."),
        (5, "Đồ ăn & Thức uống", "料理", "りょうり", "ryouri", "Món ăn / Nấu ăn", "Danh từ", [], "ベトナム料理が大好きです。", "ベトナムりょうりがだいすきです。", "Tôi rất thích món ăn Việt Nam."),
        (5, "Đồ ăn & Thức uống", "砂糖", "さとう", "satou", "Đường (gia vị)", "Danh từ", [], "コーヒーに砂糖を入れます。", "コーヒーにさとうをいれます。", "Tôi cho đường vào cà phê."),
        (5, "Đồ ăn & Thức uống", "塩", "しお", "shio", "Muối", "Danh từ", [], "塩を少し入れてください。", "しおをすこしいれてください。", "Hãy cho vào một chút muối."),

        # Bài 6: Địa điểm, Nhà cửa & Phương hướng
        (6, "Địa điểm & Nhà cửa", "家", "いえ", "ie", "Ngôi nhà", "Danh từ", ["家"], "私の家は駅の近くです。", "わたしのいえはえきのちかくです。", "Nhà tôi ở gần nhà ga."),
        (6, "Địa điểm & Nhà cửa", "部屋", "へや", "heya", "Căn phòng", "Danh từ", [], "部屋をきれいに掃除します。", "へやをきれいにそうじします。", "Tôi dọn dẹp phòng sạch sẽ."),
        (6, "Địa điểm & Nhà cửa", "台所", "だいどころ", "daidokoro", "Nhà bếp", "Danh từ", [], "母は台所で料理をしています。", "はははだいどころでりょうりをしています。", "Mẹ đang nấu ăn ở trong bếp."),
        (6, "Địa điểm & Nhà cửa", "窓", "まど", "mado", "Cửa sổ", "Danh từ", [], "暑いから、窓を開けましょう。", "あついから、まどをあけましょう。", "Vì nóng nên mở cửa sổ ra nhé."),
        (6, "Địa điểm & Nhà cửa", "ドア", "ドア", "doa", "Cửa ra vào", "Danh từ", [], "ドアを閉めてください。", "ドアをしめてください。", "Xin hãy đóng cửa lại."),
        (6, "Địa điểm & Nhà cửa", "店", "みせ", "mise", "Cửa hàng", "Danh từ", ["店"], "あの店はパンがおいしいです。", "あのみせはパンがおいしいです。", "Cửa hàng kia bán bánh mì ngon lắm."),
        (6, "Địa điểm & Nhà cửa", "スーパー", "スーパー", "suupaa", "Siêu thị", "Danh từ", [], "夕方スーパーへ買い物に行きます。", "ゆうがたスーパーへかいものにいきます。", "Chiều tối tôi đi siêu thị mua sắm."),
        (6, "Địa điểm & Nhà cửa", "銀行", "ぎんこう", "ginkou", "Ngân hàng", "Danh từ", ["行"], "銀行は3時に閉まります。", "ぎんこうはさんじにしまります。", "Ngân hàng đóng cửa lúc 3 giờ."),
        (6, "Địa điểm & Nhà cửa", "郵便局", "ゆうびんきょく", "yuubinkyoku", "Bưu điện", "Danh từ", [], "郵便局で切手を買います。", "ゆうびんきょくできってをかいます。", "Tôi mua tem ở bưu điện."),
        (6, "Địa điểm & Nhà cửa", "病院", "びょういん", "byouin", "Bệnh viện", "Danh từ", [], "頭が痛いから、病院へ行きます。", "あたまがいたいから、びょういんへいきます。", "Vì đau đầu nên tôi đi bệnh viện."),
        (6, "Địa điểm & Nhà cửa", "公園", "こうえん", "kouen", "Công viên", "Danh từ", [], "毎朝公園を散歩します。", "まいあさこうえんをさんぽします。", "Mỗi sáng tôi đi dạo ở công viên."),
        (6, "Địa điểm & Nhà cửa", "レストラン", "レストラン", "resutoran", "Nhà hàng", "Danh từ", [], "駅前のレストランで食事します。", "えきまえのレストランでしょくじします。", "Tôi ăn tại nhà hàng trước ga."),
        (6, "Địa điểm & Nhà cửa", "上", "うえ", "ue", "Phía trên", "Danh từ", ["上"], "テーブルの上に花瓶があります。", "テーブルのうえにかびんがあります。", "Trên bàn có bình hoa."),
        (6, "Địa điểm & Nhà cửa", "下", "した", "shita", "Phía dưới", "Danh từ", ["下"], "机の下に猫がいます。", "つくえのしたにねこがいます。", "Dưới gầm bàn có con mèo."),
        (6, "Địa điểm & Nhà cửa", "左", "ひだり", "hidari", "Bên trái", "Danh từ", ["左"], "次の角を左へ曲がります。", "つぎのかどをひだりへまがります。", "Rẽ trái ở góc đường tiếp theo."),
        (6, "Địa điểm & Nhà cửa", "右", "みぎ", "migi", "Bên phải", "Danh từ", ["右"], "右側に郵便局があります。", "みぎがわにゆうびんきょくがあります。", "Ở bên phải có bưu điện."),

        # Bài 7: Phương tiện & Di chuyển
        (7, "Phương tiện & Du lịch", "駅", "えき", "eki", "Nhà ga", "Danh từ", ["駅"], "駅まで歩いて10分です。", "えきまであるいてじゅっぷんです。", "Đi bộ đến nhà ga mất 10 phút."),
        (7, "Phương tiện & Du lịch", "電車", "でんしゃ", "densha", "Tàu điện", "Danh từ", ["電","車"], "電車で会社へ通っています。", "でんしゃでかいしゃへかよっています。", "Tôi đi làm hằng ngày bằng tàu điện."),
        (7, "Phương tiện & Du lịch", "バス", "バス", "basu", "Xe buýt", "Danh từ", [], "バスに乗って学校へ行きます。", "バスにのってがっこうへいきます。", "Tôi lên xe buýt đi đến trường."),
        (7, "Phương tiện & Du lịch", "自転車", "じてんしゃ", "jitensha", "Xe đạp", "Danh từ", ["車"], "自転車で駅へ行きます。", "じてんしゃでえきへいきます。", "Tôi đi đến nhà ga bằng xe đạp."),
        (7, "Phương tiện & Du lịch", "車", "くるま", "kuruma", "Xe ô tô", "Danh từ", ["車"], "父は車で仕事に行きます。", "ちちはくるまでしごとにいきます。", "Bố tôi đi làm bằng ô tô."),
        (7, "Phương tiện & Du lịch", "飛行機", "ひこうき", "hikouki", "Máy bay", "Danh từ", ["行"], "飛行機で東京へ行きました。", "ひこうきでとうきょうへいきました。", "Tôi đã đi Tokyo bằng máy bay."),
        (7, "Phương tiện & Du lịch", "空港", "くうこう", "kuukou", "Sân bay", "Danh từ", ["空"], "空港まで友達を迎えに行きます。", "くうこうまでともだちをむかえにいきます。", "Tôi đi ra sân bay đón bạn."),
        (7, "Phương tiện & Du lịch", "切符", "きっぷ", "kippu", "Vé (tàu/xe)", "Danh từ", [], "駅で切符を買います。", "えきできっぷをかいます。", "Tôi mua vé ở nhà ga."),
        (7, "Phương tiện & Du lịch", "地図", "ちず", "chizu", "Bản đồ", "Danh từ", [], "スマホの地図を見ながら歩きます。", "スマホのちずをみながらあるきます。", "Tôi vừa xem bản đồ trên điện thoại vừa đi bộ."),
        (7, "Phương tiện & Du lịch", "ホテル", "ホテル", "hoteru", "Khách sạn", "Danh từ", [], "きれいなホテルに泊まりました。", "きれいなホテルにとまりました。", "Tôi đã nghỉ ở một khách sạn đẹp."),
        (7, "Phương tiện & Du lịch", "写真", "しゃしん", "shashin", "Bức ảnh", "Danh từ", [], "京都でたくさん写真を撮りました。", "きょうとでたくさんしゃしんをとりました。", "Tôi đã chụp rất nhiều ảnh ở Kyoto."),

        # Bài 8: Thiên nhiên, Thời tiết & Mùa
        (8, "Thiên nhiên & Thời tiết", "天気", "てんき", "tenki", "Thời tiết", "Danh từ", ["天","気"], "明日はいい天気でしょう。", "あしたはいいてんきでしょう。", "Ngày mai chắc thời tiết sẽ đẹp."),
        (8, "Thiên nhiên & Thời tiết", "雨", "あめ", "ame", "Mưa", "Danh từ", ["雨"], "朝から雨が降っています。", "あさからあめがふっています。", "Trời mưa từ sáng tới giờ."),
        (8, "Thiên nhiên & Thời tiết", "雪", "ゆき", "yuki", "Tuyết", "Danh từ", [], "冬は北海道で雪が降ります。", "ふゆはほっかいどうでゆきがふります。", "Mùa đông ở Hokkaido có tuyết rơi."),
        (8, "Thiên nhiên & Thời tiết", "風", "かぜ", "kaze", "Gió", "Danh từ", [], "今日は強い風が吹いています。", "きょうはつよいかぜがふいています。", "Hôm nay gió thổi rất mạnh."),
        (8, "Thiên nhiên & Thời tiết", "山", "やま", "yama", "Ngọn núi", "Danh từ", ["山"], "週末に友達と山に登ります。", "しゅうまつにともだちとやまにのぼります。", "Cuối tuần tôi leo núi cùng bạn."),
        (8, "Thiên nhiên & Thời tiết", "川", "かわ", "kawa", "Con sông", "Danh từ", ["川"], "この川の水はとてもきれいです。", "このかわのみずはとてもきれいです。", "Nước ở con sông này rất sạch."),
        (8, "Thiên nhiên & Thời tiết", "海", "うみ", "umi", "Biển", "Danh từ", [], "夏休みに海へ泳ぎに行きます。", "なつやすみにうみへおよぎにいきます。", "Kỳ nghỉ hè tôi đi biển bơi."),
        (8, "Thiên nhiên & Thời tiết", "春", "はる", "haru", "Mùa xuân", "Danh từ", [], "春になると桜が咲きます。", "はるになるとさくらがさきます。", "Khi mùa xuân đến hoa anh đào nở."),
        (8, "Thiên nhiên & Thời tiết", "夏", "なつ", "natsu", "Mùa hè", "Danh từ", [], "ベトナムの夏はとても暑いです。", "ベトナムのなつはとてもあついです。", "Mùa hè ở Việt Nam rất nóng."),
        (8, "Thiên nhiên & Thời tiết", "秋", "あき", "aki", "Mùa thu", "Danh từ", [], "秋は涼しくて過ごしやすいです。", "あきはすずしくてすごしやすいです。", "Mùa thu mát mẻ dễ chịu."),
        (8, "Thiên nhiên & Thời tiết", "冬", "ふゆ", "fuyu", "Mùa đông", "Danh từ", [], "冬は温かい鍋が食べたいです。", "ふゆはあたたかいなべがたべたいです。", "Mùa đông tôi muốn ăn lẩu nóng."),
        (8, "Thiên nhiên & Thời tiết", "花", "はな", "hana", "Hoa", "Danh từ", ["花"], "公園にきれいな花が咲いています。", "こうえんにきれいなはながさいています。", "Trong công viên có hoa đẹp đang nở."),

        # Bài 9: Cơ thể, Trang phục & Màu sắc
        (9, "Cơ thể & Trang phục", "目", "め", "me", "Mắt", "Danh từ", ["目"], "パソコンを見すぎて目が疲れました。", "パソコンをみすぎてめがつかれました。", "Xem máy tính quá nhiều nên mỏi mắt."),
        (9, "Cơ thể & Trang phục", "耳", "みみ", "mimi", "Tai", "Danh từ", ["耳"], "あの犬は耳が大きいです。", "あのいぬはみみがおおきいです。", "Con chó kia có đôi tai to."),
        (9, "Cơ thể & Trang phục", "口", "くち", "kuchi", "Miệng", "Danh từ", ["口"], "大きい口を開けてください。", "おおきいくちをあけてください。", "Xin hãy há miệng to ra."),
        (9, "Cơ thể & Trang phục", "手", "て", "te", "Tay", "Danh từ", ["手"], "ご飯の前に手を洗います。", "ごはんのまえにてをあらいます。", "Trước khi ăn cơm tôi rửa tay."),
        (9, "Cơ thể & Trang phục", "足", "あし", "ashi", "Chân", "Danh từ", ["足"], "たくさん歩いて足が痛いです。", "たくさんあるいてあしがいたいです。", "Đi bộ nhiều quá nên đau chân."),
        (9, "Cơ thể & Trang phục", "頭", "あたま", "atama", "Đầu", "Danh từ", [], "今日は少し頭が痛いです。", "きょうはすこしあたまがいたいです。", "Hôm nay tôi hơi đau đầu một chút."),
        (9, "Cơ thể & Trang phục", "服", "ふく", "fuku", "Quần áo", "Danh từ", [], "デパートで新しい服を買いました。", "デパートであたらしいふくをかいました。", "Tôi đã mua quần áo mới ở trung tâm thương mại."),
        (9, "Cơ thể & Trang phục", "シャツ", "シャツ", "shatsu", "Áo sơ mi", "Danh từ", [], "白いシャツを着ています。", "しろいシャツをきています。", "Tôi đang mặc áo sơ mi trắng."),
        (9, "Cơ thể & Trang phục", "靴", "くつ", "kutsu", "Đôi giày", "Danh từ", [], "玄関で靴を脱いでください。", "げんかんでくつをぬいでください。", "Xin hãy cởi giày ở lối vào."),
        (9, "Cơ thể & Trang phục", "帽子", "ぼうし", "boushi", "Cái mũ", "Danh từ", ["子"], "日差しが強いので帽子をかぶります。", "ひざしがつよいのでぼうしをかぶります。", "Vì nắng gắt nên tôi đội mũ."),
        (9, "Cơ thể & Trang phục", "眼鏡", "めがね", "megane", "Kính mắt", "Danh từ", [], "田中さんは眼鏡をかけています。", "たなかさんはめがねをかけています。", "Anh Tanaka đang đeo kính."),
        (9, "Cơ thể & Trang phục", "白い", "しろい", "shiroi", "Màu trắng", "Tính từ -い", ["白"], "白い犬がとてもかわいいです。", "しろいいぬがとてもかわいいです。", "Chú chó màu trắng rất dễ thương."),
        (9, "Cơ thể & Trang phục", "黒い", "くろい", "kuroi", "Màu đen", "Tính từ -い", [], "黒い鞄を探しています。", "くろいかばんをさがしています。", "Tôi đang tìm chiếc cặp màu đen."),
        (9, "Cơ thể & Trang phục", "赤い", "あかい", "akai", "Màu đỏ", "Tính từ -い", [], "赤いりんごを買いました。", "あかいりんごをかいました。", "Tôi đã mua quả táo màu đỏ."),
        (9, "Cơ thể & Trang phục", "青い", "あおい", "aoi", "Màu xanh dương", "Tính từ -い", [], "今日は空がとても青いです。", "きょうはそらがとてもあおいです。", "Hôm nay bầu trời thật xanh."),

        # Bài 10: Động từ sinh hoạt hàng ngày
        (10, "Động từ sinh hoạt", "起きる", "おきる", "okiru", "Thức dậy", "Động từ II", [], "毎朝6時半に起きます。", "まいあさろくじはんにおきます。", "Mỗi sáng tôi thức dậy lúc 6 giờ rưỡi."),
        (10, "Động từ sinh hoạt", "寝る", "ねる", "neru", "Đi ngủ", "Động từ II", [], "昨日は10時に寝ました。", "きのうはじゅうじにねました。", "Hôm qua tôi đã đi ngủ lúc 10 giờ."),
        (10, "Động từ sinh hoạt", "働く", "はたらく", "hataraku", "Làm việc", "Động từ I", [], "月曜日から金曜日まで働きます。", "げつようびからきんようびまではたらきます。", "Tôi làm việc từ thứ Hai đến thứ Sáu."),
        (10, "Động từ sinh hoạt", "休む", "やすむ", "yasumu", "Nghỉ ngơi", "Động từ I", ["休"], "日曜日はゆっくり休みます。", "にちようびはゆっくりやすみます。", "Chủ nhật tôi nghỉ ngơi thư giãn."),
        (10, "Động từ sinh hoạt", "歩く", "あるく", "aruku", "Đi bộ", "Động từ I", [], "健康のために毎日歩きます。", "けんこうのためにまいにちあるきます。", "Tôi đi bộ mỗi ngày vì sức khỏe."),
        (10, "Động từ sinh hoạt", "走る", "はしる", "hashiru", "Chạy", "Động từ I", [], "公園の周りを走っています。", "こうえんのまわりをはしっています。", "Tôi đang chạy bộ quanh công viên."),
        (10, "Động từ sinh hoạt", "泳ぐ", "およぐ", "oyogu", "Bơi lội", "Động từ I", [], "プールで毎週泳ぎます。", "プールでまいしゅうおよぎます。", "Mỗi tuần tôi đi bơi ở hồ bơi."),
        (10, "Động từ sinh hoạt", "洗う", "あらう", "arau", "Rửa / Giặt", "Động từ I", [], "石鹸で手を洗います。", "せっけんでてをあらいます。", "Tôi rửa tay bằng xà phòng."),
        (10, "Động từ sinh hoạt", "掃除する", "そうじする", "souji suru", "Dọn dẹp vệ sinh", "Động từ III", [], "土曜日に部屋を掃除します。", "どようびにへやをそうじします。", "Thứ Bảy tôi dọn dẹp phòng."),
        (10, "Động từ sinh hoạt", "洗濯する", "せんたくする", "sentaku suru", "Giặt giũ", "Động từ III", [], "天気がいい日に洗濯します。", "てんきがいいひにせんたくします。", "Tôi giặt đồ vào ngày nắng đẹp."),
        (10, "Động từ sinh hoạt", "料理する", "りょうりする", "ryouri suru", "Nấu ăn", "Động từ III", [], "休みの日は自分で料理します。", "やすみのひはじぶんでりょうりします。", "Ngày nghỉ tôi tự nấu ăn."),
        (10, "Động từ sinh hoạt", "入る", "はいる", "hairu", "Bước vào / Vào", "Động từ I", ["入"], "お風呂に入ります。", "おふろにはいります。", "Tôi đi tắm bồn."),
        (10, "Động từ sinh hoạt", "出る", "でる", "deru", "Đi ra / Rời khỏi", "Động từ II", ["出"], "7時に家を出ます。", "しちじにいえをでます。", "Tôi ra khỏi nhà lúc 7 giờ."),

        # Bài 11: Động từ giao tiếp & Công việc
        (11, "Động từ giao tiếp", "会う", "あう", "au", "Gặp gỡ", "Động từ I", ["会"], "駅前で友達に会います。", "えきまえでともだちにあいます。", "Tôi gặp bạn ở trước ga."),
        (11, "Động từ giao tiếp", "教える", "おしえる", "oshieru", "Dạy / Chỉ bảo", "Động từ II", [], "先生が文法を教えてくれます。", "せんせいがぶんぽうをおしえてくれます。", "Thầy giáo dạy ngữ pháp cho tôi."),
        (11, "Động từ giao tiếp", "習う", "ならう", "narau", "Học (từ ai đó)", "Động từ I", [], "日本人の先生に日本語を習っています。", "にほんじんのせんせいににほんごをならっています。", "Tôi đang học tiếng Nhật từ giáo viên người Nhật."),
        (11, "Động từ giao tiếp", "覚える", "おぼえる", "oboeru", "Ghi nhớ / Thuộc lòng", "Động từ II", [], "毎日10個の単語を覚えます。", "まいにちじゅっこのたんごをおぼえます。", "Mỗi ngày tôi học thuộc 10 từ vựng."),
        (11, "Động từ giao tiếp", "忘れる", "わすれる", "wasureru", "Quên", "Động từ II", [], "傘を電車に忘れました。", "かさをでんしゃにわすれました。", "Tôi để quên ô trên tàu điện rồi."),
        (11, "Động từ giao tiếp", "質問する", "しつもんする", "shitsumon suru", "Đặt câu hỏi", "Động từ III", [], "分からない時、先生に質問します。", "わからないとき、せんせいにしつもんします。", "Khi không hiểu, tôi hỏi thầy cô."),
        (11, "Động từ giao tiếp", "答える", "こたえる", "kotaeru", "Trả lời", "Động từ II", [], "質問に日本語で答えます。", "しつもんににほんごでこたえます。", "Tôi trả lời câu hỏi bằng tiếng Nhật."),
        (11, "Động từ giao tiếp", "待つ", "まつ", "matsu", "Chờ đợi", "Động từ I", [], "ここで5分待ってください。", "ここでごふんまってください。", "Xin hãy đợi ở đây 5 phút."),
        (11, "Động từ giao tiếp", "使う", "つかう", "tsukau", "Sử dụng / Dùng", "Động từ I", [], "パソコンを使って仕事をします。", "パソコンをつかってしごとをします。", "Tôi làm việc bằng máy tính."),
        (11, "Động từ giao tiếp", "作る", "つくる", "tsukuru", "Làm / Chế tạo / Nấu", "Động từ I", [], "晩ご飯にお寿司を作ります。", "ばんごはんにおすしをつくります。", "Tôi làm sushi cho bữa tối."),
        (11, "Động từ giao tiếp", "持つ", "もつ", "motsu", "Cầm / Mang theo", "Động từ I", [], "パスポートを持っていますか。", "パスポートをもっていますか。", "Bạn có mang theo hộ chiếu không?"),
        (11, "Động từ giao tiếp", "貸す", "かす", "kasu", "Cho mượn", "Động từ I", [], "ペンを貸してください。", "ペンをかしてください。", "Cho tôi mượn cây bút với."),
        (11, "Động từ giao tiếp", "借りる", "かりる", "kariru", "Đi mượn", "Động từ II", [], "友達から漫画を借りました。", "ともだちからまんがをかりました。", "Tôi đã mượn truyện tranh của bạn."),

        # Bài 12: Tính từ & Trạng từ thông dụng
        (12, "Tính từ & Trạng từ", "高い", "たかい", "takai", "Cao / Đắt tiền", "Tính từ -い", ["高"], "このカメラはとても高いです。", "このカメラはとてもたかいです。", "Chiếc máy ảnh này rất đắt."),
        (12, "Tính từ & Trạng từ", "安い", "やすい", "yasui", "Rẻ", "Tính từ -い", ["安"], "あのスーパーは野菜が安いです。", "あのスーパーはやさいがやすいです。", "Siêu thị kia bán rau rẻ lắm."),
        (12, "Tính từ & Trạng từ", "古い", "ふるい", "furui", "Cũ / Cổ kính", "Tính từ -い", ["古"], "京都には古いお寺が多いです。", "きょうとにはふるいおてらがおおいです。", "Ở Kyoto có nhiều ngôi chùa cổ."),
        (12, "Tính từ & Trạng từ", "暑い", "あつい", "atsui", "Nóng (thời tiết)", "Tính từ -い", [], "今日は本当に暑いですね。", "きょうはほんとうにあついですね。", "Hôm nay trời nóng thật nhỉ."),
        (12, "Tính từ & Trạng từ", "寒い", "さむい", "samui", "Lạnh (thời tiết)", "Tính từ -い", [], "冬の朝はとても寒いです。", "ふゆのあさはとてもさむいです。", "Buổi sáng mùa đông rất lạnh."),
        (12, "Tính từ & Trạng từ", "忙しい", "いそがしい", "isogashii", "Bận rộn", "Tính từ -い", [], "今週は仕事がとても忙しいです。", "こんしゅうはしごとがとてもいそがしいです。", "Tuần này công việc rất bận."),
        (12, "Tính từ & Trạng từ", "面白い", "おもしろい", "omoshiroi", "Thú vị / Hay", "Tính từ -い", ["白"], "日本のドラマはとても面白いです。", "にほんのドラマはとてもおもしろいです。", "Phim truyền hình Nhật rất hay."),
        (12, "Tính từ & Trạng từ", "きれい", "きれい", "kirei", "Đẹp / Sạch sẽ", "Tính từ -な", [], "桜の花は本当にきれいです。", "さくらのはなはほんとうにきれいです。", "Hoa anh đào thật sự rất đẹp."),
        (12, "Tính từ & Trạng từ", "静か", "しずか", "shizuka", "Yên tĩnh", "Tính từ -な", [], "ここは静かで住みやすい町です。", "ここはしずかですみやすいまちです。", "Đây là khu phố yên tĩnh và dễ sống."),
        (12, "Tính từ & Trạng từ", "便利", "べんり", "benri", "Tiện lợi", "Tính từ -な", [], "駅の近くはとても便利です。", "えきのちかくはとてもべんりです。", "Gần nhà ga rất tiện lợi."),
        (12, "Tính từ & Trạng từ", "有名", "ゆうめい", "yuumei", "Nổi tiếng", "Tính từ -な", ["名"], "富士山は世界で有名な山です。", "ふじさんはせかいでゆうめいなやまです。", "Núi Phú Sĩ là ngọn núi nổi tiếng thế giới."),
        (12, "Tính từ & Trạng từ", "上手", "じょうず", "jouzu", "Giỏi / Khéo léo", "Tính từ -な", ["上","手"], "お箸の使い方が上手ですね。", "おはしのつかいかたがじょうずですね。", "Bạn dùng đũa khéo quá nhỉ."),
        (12, "Tính từ & Trạng từ", "とても", "とても", "totemo", "Rất", "Phó từ", [], "このラーメンはとてもおいしいです。", "このラーメンはとてもおいしいです。", "Món mì ramen này rất ngon."),
        (12, "Tính từ & Trạng từ", "少し", "すこし", "sukoshi", "Một chút", "Phó từ", ["少"], "日本語が少しわかります。", "にほんごがすこしわかります。", "Tôi hiểu tiếng Nhật một chút."),
        (12, "Tính từ & Trạng từ", "たくさん", "たくさん", "takusan", "Nhiều", "Phó từ", [], "今日はたくさん勉強しました。", "きょうはたくさんべんきょうしました。", "Hôm nay tôi đã học rất nhiều."),
        (12, "Tính từ & Trạng từ", "ゆっくり", "ゆっくり", "yukkuri", "Chậm rãi / Thong thả", "Phó từ", [], "ゆっくり話してください。", "ゆっくりはなしてください。", "Xin hãy nói chậm rãi thôi."),
    ]

    next_id = len(data) + 1
    for lesson, topic, word, reading, romaji, mvi, pos, refs, exja, exfuri, exvi in more_vocab:
        if word in existing_words:
            continue
        data.append({
            "id": f"voc_{next_id}",
            "lesson_number": lesson,
            "topic": topic,
            "word": word,
            "reading": reading,
            "romaji": romaji,
            "meaning_vi": mvi,
            "part_of_speech": pos,
            "jlpt_level": "N5",
            "kanji_refs": refs,
            "example_ja": exja,
            "example_furigana": exfuri,
            "example_vi": exvi,
        })
        existing_words.add(word)
        next_id += 1

    path.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")
    return len(data)


if __name__ == "__main__":
    g_count = expand_grammar()
    v_count = expand_vocab()
    print("GRAMMAR_TOTAL:", g_count)
    print("VOCAB_TOTAL:", v_count)
