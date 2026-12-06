# Build quick (速成) table: code -> chars in source order.
# ponytail: rank = Big5 level then stroke order; add real frequency (Rime essay) when ranking matters.
import json, sys
def quick(code): return code if len(code) <= 2 else code[0] + code[-1]
def load(path):
    body = open(path, encoding="utf-8").read().split("\n...\n", 1)[1]
    for line in body.splitlines():
        p = line.split("\t")
        if len(p) >= 2 and p[0] and not line.startswith("#") and p[1].isalpha():
            yield p[0], p[1]
table = {}
for path in sys.argv[1:-1]:
    for ch, code in load(path):
        lst = table.setdefault(quick(code), [])
        if ch not in lst: lst.append(ch)
# Most-used characters in HK writing and Cantonese, most common first (hand list).
# ponytail: ~600 chars; swap for a real HK frequency list if order still feels off.
COMMON = ("我你佢的係唔喺咗嘅啲咁冇嚟嘢哋乜點同好人一個有就都去講話會要可以呢啊囉喎嗰"
 "這那是不了在他她們來說到時大上中國也和地得子出生年後自着下過家作對多然而能還沒"
 "看想做知道經最天行方成事工用開學心手面今日明月水火山木土金口目耳頭身高長小少分"
 "老師女男問題信打電話車路門前開關錢買賣食飯飲茶屋企返工放假朋友同學仔女細路靚"
 "真係都幾正抵即刻依家而家先至再已經仲重未曾因為所以但係如果雖然或者定係邊度邊個"
 "幾多幾時點樣乜嘢為何怎麼什麼誰哪個這些那些每各全部只得太很更最非常特別比較應該"
 "需要必須可能一定肯定應當希望喜歡鍾意愛恨怕驚嬲開心快樂傷睇聽見寫讀講笑喊坐企行"
 "走跑跳飛游住居入出起落上下左右東南西北內外中間附近遠近新舊早晚夜午朝今昨聽明後"
 "星期週末春夏秋冬冷熱暖凍風雨雪晴陰香港九龍新界澳門台灣廣州深圳北京上海世界城市"
 "公司學校醫院銀行商場超市餐廳酒店機場地鐵巴士的士火車飛機船單位樓層房廳廚廁浴窗"
 "書本筆紙枱凳床電腦手機網絡相片音樂電影節目新聞報紙雜誌工作公事會議計劃問題答案"
 "結果原因方法情況關係意思意見感覺記得忘記明白清楚認識知識文化歷史社會政府法律經濟"
 "政治教育科學技術發展改變提高減少增加開始結束完成繼續停止準備決定選擇比賽遊戲運動"
 "身體健康病痛藥醫生護士警察律師老闆員工客人朋友爸媽父母哥姐弟妹仔孫爺嫲公婆夫妻"
 "名字號碼地址時間價錢數量第次件張條隻架部本支把位樣種些點半零二三四五六七八九十百千萬億"
 "給讓被把從向往對於關於跟與及並且或而且之後之前以後以前時候的話啦嘛呀哦喇咩")
RANK = {}
for i, c in enumerate(COMMON): RANK.setdefault(c, i)
def rank(ch):
    if ch in RANK: return (0, RANK[ch])
    # Big5 level-1 (common, stroke-ordered) first, then level-2, then the rest.
    try: b = ch.encode("big5")
    except UnicodeError: return (3, 0)
    if len(b) != 2: return (3, 0)
    v = int.from_bytes(b, "big")
    return (1 if 0xA440 <= v <= 0xC67E else 2, v)
for k in table: table[k].sort(key=rank)
assert quick("ivnl") == "il" and quick("a") == "a"
assert table["hi"][0] == "我" and table["of"][0] == "你", table["hi"][:3]
assert "日" in table["a"] and "明" in table["ab"], "sanity"
json.dump(table, open(sys.argv[-1], "w", encoding="utf-8"), ensure_ascii=False, separators=(",", ":"))
print(len(table), "codes", sum(map(len, table.values())), "chars")
