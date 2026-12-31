import Foundation

/// 内置离线中英互译（樱键盘 2.5.0 新增）。
///
/// - 词表为常用词自编对照表（无第三方词典数据，无授权负担），随键盘打包；
/// - 中→英：最长匹配分词逐词对照，未收录的汉字原样保留；
/// - 英→中：按单词查表（去常见词尾变化），未收录单词原样保留；
/// - 只支持 zh-CN ⇄ en，其他语言返回 nil，由调用方提示；
/// - 全程本地计算，不联网、不需「允许完全访问」。
enum OfflineTranslator {
    static func translate(_ text: String, from src: String, to dst: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if src.hasPrefix("zh"), dst == "en" {
            return chineseToEnglish(trimmed)
        }
        if src == "en", dst.hasPrefix("zh") {
            return englishToChinese(trimmed)
        }
        return nil
    }

    // MARK: 中 → 英（最长匹配）

    private static func chineseToEnglish(_ text: String) -> String {
        var result: [String] = []
        let chars = Array(text)
        var i = 0
        while i < chars.count {
            let c = chars[i]
            if c.isWhitespace {
                i += 1
                continue
            }
            if let punct = punctuation[String(c)] {
                result.append(punct)
                i += 1
                continue
            }
            var matched: (String, Int)?
            let maxLen = min(4, chars.count - i)
            if maxLen >= 1 {
                for len in stride(from: maxLen, through: 1, by: -1) {
                    let word = String(chars[i..<(i + len)])
                    if let en = zhToEn[word] {
                        matched = (en, len)
                        break
                    }
                }
            }
            if let (en, len) = matched {
                if !en.isEmpty { result.append(en) }
                i += len
            } else {
                result.append(String(c))
                i += 1
            }
        }
        var out = ""
        for token in result {
            if token.count == 1, ".,!?;:".contains(token) {
                out += token
            } else {
                if !out.isEmpty, !out.hasSuffix(" ") { out += " " }
                out += token
            }
        }
        return out.isEmpty ? text : out
    }

    // MARK: 英 → 中（逐词）

    private static func englishToChinese(_ text: String) -> String {
        var out = ""
        var word = ""
        func flush() {
            guard !word.isEmpty else { return }
            out += lookupEnglish(word) ?? word
            word = ""
        }
        for c in text {
            if c.isLetter || c == "'" {
                word.append(c)
            } else {
                flush()
                if let punct = punctuation[String(c)] {
                    out += punct
                } else if !c.isWhitespace {
                    out.append(c)
                }
            }
        }
        flush()
        return out.isEmpty ? text : out
    }

    private static func lookupEnglish(_ raw: String) -> String? {
        let w = raw.lowercased()
        if let zh = enToZh[w] { return zh }
        // 常见词尾变化：复数/过去式/进行时
        for suffix in ["ing", "ed", "es", "s"] where w.hasSuffix(suffix) && w.count > suffix.count + 2 {
            let stem = String(w.dropLast(suffix.count))
            if let zh = enToZh[stem] { return zh }
            if let zh = enToZh[stem + "e"] { return zh }
        }
        return nil
    }

    private static let punctuation: [String: String] = [
        "。": ".", "，": ",", "！": "!", "？": "?", "；": ";", "：": ":",
        "、": ",", "（": "(", "）": ")", "“": "\"", "”": "\"",
        ".": "。", ",": "，", "!": "！", "?": "？", ";": "；", ":": "：",
    ]

    // MARK: 词表（中 → 英，英→中自动反查）

    private static let pairs: [(String, String)] = [
        ("你好", "hello"), ("谢谢", "thank you"), ("再见", "goodbye"), ("请", "please"),
        ("对不起", "sorry"), ("没关系", "never mind"), ("早上好", "good morning"),
        ("晚上好", "good evening"), ("晚安", "good night"), ("欢迎", "welcome"),
        ("我", "I"), ("你", "you"), ("他", "he"), ("她", "she"), ("我们", "we"),
        ("你们", "you"), ("他们", "they"), ("自己", "oneself"), ("谁", "who"),
        ("什么", "what"), ("哪里", "where"), ("什么时候", "when"), ("为什么", "why"),
        ("怎么", "how"), ("多少", "how much"), ("几个", "how many"), ("哪个", "which"),
        ("这", "this"), ("那", "that"), ("这里", "here"), ("那里", "there"),
        ("是", "is"), ("不是", "is not"), ("有", "have"), ("没有", "no"),
        ("可以", "can"), ("能", "can"), ("会", "will"), ("要", "want"),
        ("想", "want"), ("需要", "need"), ("喜欢", "like"), ("爱", "love"),
        ("知道", "know"), ("觉得", "think"), ("认为", "think"), ("希望", "hope"),
        ("去", "go"), ("来", "come"), ("看", "look"), ("听", "listen"),
        ("说", "say"), ("讲", "speak"), ("读", "read"), ("写", "write"),
        ("吃", "eat"), ("喝", "drink"), ("睡", "sleep"), ("起床", "get up"),
        ("工作", "work"), ("学习", "study"), ("玩", "play"), ("买", "buy"),
        ("卖", "sell"), ("给", "give"), ("拿", "take"), ("找", "find"),
        ("等", "wait"), ("等一下", "wait a moment"), ("开始", "start"),
        ("结束", "finish"), ("完成", "complete"), ("帮忙", "help"), ("帮助", "help"),
        ("问", "ask"), ("回答", "answer"), ("告诉", "tell"), ("打电话", "call"),
        ("发消息", "send a message"), ("见面", "meet"), ("认识", "know"),
        ("住", "live"), ("走", "walk"), ("跑", "run"), ("开车", "drive"),
        ("坐", "sit"), ("站", "stand"), ("打开", "open"), ("关上", "close"),
        ("关闭", "close"), ("送", "send"), ("收到", "receive"), ("付钱", "pay"),
        ("花钱", "spend"), ("赚钱", "earn money"), ("做饭", "cook"),
        ("洗澡", "take a shower"), ("穿", "wear"), ("带", "bring"),
        ("忘", "forget"), ("记得", "remember"), ("试", "try"), ("用", "use"),
        ("改", "change"), ("换", "change"), ("修", "fix"), ("坏了", "broken"),
        ("好", "good"), ("坏", "bad"), ("大", "big"), ("小", "small"),
        ("多", "many"), ("少", "few"), ("快", "fast"), ("慢", "slow"),
        ("新", "new"), ("旧", "old"), ("贵", "expensive"), ("便宜", "cheap"),
        ("热", "hot"), ("冷", "cold"), ("暖和", "warm"), ("凉快", "cool"),
        ("忙", "busy"), ("累", "tired"), ("饿", "hungry"), ("渴", "thirsty"),
        ("高兴", "happy"), ("开心", "happy"), ("难过", "sad"), ("生气", "angry"),
        ("漂亮", "beautiful"), ("好看", "good-looking"), ("难看", "ugly"),
        ("重要", "important"), ("容易", "easy"), ("难", "difficult"),
        ("简单", "simple"), ("方便", "convenient"), ("麻烦", "troublesome"),
        ("安全", "safe"), ("危险", "dangerous"), ("干净", "clean"),
        ("脏", "dirty"), ("安静", "quiet"), ("吵", "noisy"), ("远", "far"),
        ("近", "near"), ("早", "early"), ("晚", "late"), ("长", "long"),
        ("短", "short"), ("高", "high"), ("低", "low"), ("真", "true"),
        ("假", "fake"), ("对", "right"), ("错", "wrong"), ("一样", "same"),
        ("不同", "different"), ("所有", "all"), ("每", "every"),
        ("一些", "some"), ("很多", "a lot"), ("一点", "a little"),
        ("非常", "very"), ("很", "very"), ("太", "too"), ("更", "more"),
        ("最", "most"), ("也", "also"), ("还", "still"), ("就", "just"),
        ("只", "only"), ("都", "all"), ("再", "again"), ("又", "again"),
        ("已经", "already"), ("正在", "now"), ("马上", "right away"),
        ("立刻", "immediately"), ("先", "first"), ("然后", "then"),
        ("因为", "because"), ("所以", "so"), ("但是", "but"), ("如果", "if"),
        ("虽然", "although"), ("和", "and"), ("或", "or"), ("或者", "or"),
        ("的", ""), ("了", ""), ("吗", ""), ("呢", ""), ("吧", ""),
        ("在", "at"), ("到", "to"), ("从", "from"), ("跟", "with"),
        ("对", "to"), ("为", "for"), ("把", ""), ("被", ""),
        ("今天", "today"), ("明天", "tomorrow"), ("昨天", "yesterday"),
        ("现在", "now"), ("早上", "morning"), ("中午", "noon"),
        ("下午", "afternoon"), ("晚上", "evening"), ("夜里", "night"),
        ("今年", "this year"), ("明年", "next year"), ("去年", "last year"),
        ("这周", "this week"), ("下周", "next week"), ("上周", "last week"),
        ("时间", "time"), ("小时", "hour"), ("分钟", "minute"), ("秒", "second"),
        ("天", "day"), ("星期", "week"), ("月", "month"), ("年", "year"),
        ("周末", "weekend"), ("生日", "birthday"), ("节日", "holiday"),
        ("人", "person"), ("朋友", "friend"), ("家人", "family"),
        ("爸爸", "father"), ("妈妈", "mother"), ("哥哥", "older brother"),
        ("姐姐", "older sister"), ("弟弟", "younger brother"),
        ("妹妹", "younger sister"), ("孩子", "child"), ("儿子", "son"),
        ("女儿", "daughter"), ("老婆", "wife"), ("老公", "husband"),
        ("老师", "teacher"), ("学生", "student"), ("医生", "doctor"),
        ("老板", "boss"), ("同事", "colleague"), ("邻居", "neighbor"),
        ("男人", "man"), ("女人", "woman"), ("先生", "Mr."), ("小姐", "Miss"),
        ("家", "home"), ("房子", "house"), ("房间", "room"), ("门", "door"),
        ("窗户", "window"), ("桌子", "table"), ("椅子", "chair"),
        ("床", "bed"), ("厨房", "kitchen"), ("厕所", "toilet"),
        ("学校", "school"), ("医院", "hospital"), ("商店", "shop"),
        ("超市", "supermarket"), ("饭店", "restaurant"), ("酒店", "hotel"),
        ("机场", "airport"), ("车站", "station"), ("银行", "bank"),
        ("公司", "company"), ("办公室", "office"), ("城市", "city"),
        ("国家", "country"), ("中国", "China"), ("美国", "America"),
        ("日本", "Japan"), ("英国", "Britain"), ("世界", "world"),
        ("路", "road"), ("街", "street"), ("桥", "bridge"), ("公园", "park"),
        ("手机", "phone"), ("电脑", "computer"), ("电视", "TV"),
        ("车", "car"), ("汽车", "car"), ("火车", "train"), ("飞机", "plane"),
        ("公交车", "bus"), ("地铁", "subway"), ("自行车", "bicycle"),
        ("船", "boat"), ("钱", "money"), ("价格", "price"), ("票", "ticket"),
        ("书", "book"), ("报纸", "newspaper"), ("照片", "photo"),
        ("电影", "movie"), ("音乐", "music"), ("歌", "song"),
        ("游戏", "game"), ("礼物", "gift"), ("衣服", "clothes"),
        ("鞋", "shoes"), ("包", "bag"), ("钥匙", "key"), ("水", "water"),
        ("茶", "tea"), ("咖啡", "coffee"), ("啤酒", "beer"), ("酒", "wine"),
        ("饭", "rice"), ("面条", "noodles"), ("面包", "bread"),
        ("水果", "fruit"), ("苹果", "apple"), ("香蕉", "banana"),
        ("肉", "meat"), ("鱼", "fish"), ("鸡", "chicken"), ("蛋", "egg"),
        ("牛奶", "milk"), ("菜", "vegetable"), ("汤", "soup"),
        ("早饭", "breakfast"), ("午饭", "lunch"), ("晚饭", "dinner"),
        ("天气", "weather"), ("雨", "rain"), ("雪", "snow"), ("风", "wind"),
        ("太阳", "sun"), ("月亮", "moon"), ("天上", "sky"), ("海", "sea"),
        ("山", "mountain"), ("河", "river"), ("花", "flower"), ("树", "tree"),
        ("猫", "cat"), ("狗", "dog"), ("鸟", "bird"),
        ("身体", "body"), ("头", "head"), ("手", "hand"), ("脚", "foot"),
        ("眼睛", "eye"), ("耳朵", "ear"), ("嘴", "mouth"), ("心", "heart"),
        ("病", "sick"), ("药", "medicine"), ("疼", "pain"),
        ("问题", "question"), ("答案", "answer"), ("意思", "meaning"),
        ("名字", "name"), ("地址", "address"), ("号码", "number"),
        ("电话", "phone"), ("邮箱", "email"), ("密码", "password"),
        ("账号", "account"), ("消息", "message"), ("新闻", "news"),
        ("故事", "story"), ("话", "words"), ("语言", "language"),
        ("中文", "Chinese"), ("英文", "English"), ("英语", "English"),
        ("汉语", "Chinese"), ("翻译", "translate"), ("词典", "dictionary"),
        ("事情", "thing"), ("东西", "thing"), ("办法", "way"),
        ("机会", "chance"), ("计划", "plan"), ("决定", "decision"),
        ("原因", "reason"), ("结果", "result"), ("办法", "method"),
        ("工作日", "weekday"), ("假期", "vacation"), ("旅行", "travel"),
        ("旅游", "travel"), ("出差", "business trip"), ("会议", "meeting"),
        ("考试", "exam"), ("作业", "homework"), ("课", "lesson"),
        ("一", "one"), ("二", "two"), ("三", "three"), ("四", "four"),
        ("五", "five"), ("六", "six"), ("七", "seven"), ("八", "eight"),
        ("九", "nine"), ("十", "ten"), ("百", "hundred"), ("千", "thousand"),
        ("万", "ten thousand"), ("第一", "first"), ("第二", "second"),
        ("半", "half"), ("双", "pair"),
        ("上", "up"), ("下", "down"), ("左", "left"), ("右", "right"),
        ("前", "front"), ("后", "back"), ("里", "inside"), ("外", "outside"),
        ("东", "east"), ("南", "south"), ("西", "west"), ("北", "north"),
        ("旁边", "next to"), ("对面", "opposite"), ("中间", "middle"),
        ("附近", "nearby"), ("远处", "far away"),
        ("红色", "red"), ("蓝色", "blue"), ("绿色", "green"),
        ("黄色", "yellow"), ("黑色", "black"), ("白色", "white"),
        ("粉色", "pink"), ("紫色", "purple"), ("灰色", "gray"),
        ("行", "OK"), ("好的", "OK"), ("可以的", "sure"), ("当然", "of course"),
        ("没问题", "no problem"), ("真的", "really"), ("假的", "fake"),
        ("小心", "careful"), ("注意", "attention"), ("快点", "hurry up"),
        ("慢慢来", "take your time"), ("别担心", "don't worry"),
        ("恭喜", "congratulations"), ("祝你好运", "good luck"),
        ("加油", "come on"), ("辛苦了", "thanks for your hard work"),
        ("不好意思", "excuse me"), ("打扰了", "sorry to bother you"),
        ("多少钱", "how much is it"), ("太贵了", "too expensive"),
        ("便宜点", "cheaper please"), ("我要这个", "I want this"),
        ("在哪里", "where is it"), ("怎么走", "how to get there"),
        ("我不懂", "I don't understand"), ("我明白了", "I understand"),
        ("再说一遍", "say it again"), ("慢点说", "speak slowly"),
        ("你好吗", "how are you"), ("我很好", "I am fine"),
        ("最近怎么样", "how have you been"), ("好久不见", "long time no see"),
        ("想你了", "miss you"), ("我爱你", "I love you"),
        ("没事", "it's fine"), ("没关系", "it doesn't matter"),
        ("随便", "whatever"), ("都行", "either is fine"),
        ("等我一下", "wait for me"), ("我来了", "I am coming"),
        ("我到了", "I have arrived"), ("出发", "set off"),
        ("回家", "go home"), ("上班", "go to work"), ("下班", "get off work"),
        ("上学", "go to school"), ("放学", "school is over"),
        ("睡觉了", "go to bed"), ("起床了", "get up"),
        ("吃饭了", "time to eat"), ("饿了", "hungry"), ("渴了", "thirsty"),
        ("累了", "tired"), ("困了", "sleepy"),
    ]

    private static let zhToEn: [String: String] = {
        var dict: [String: String] = [:]
        for (zh, en) in pairs { dict[zh] = en }
        return dict
    }()

    private static let enToZh: [String: String] = {
        var dict: [String: String] = [:]
        for (zh, en) in pairs where !en.isEmpty {
            let key = en.lowercased()
            if dict[key] == nil { dict[key] = zh }
        }
        // 常用功能词补充
        let extra: [String: String] = [
            "the": "", "a": "一个", "an": "一个", "am": "是", "are": "是",
            "was": "是", "were": "是", "be": "是", "been": "是",
            "do": "做", "does": "做", "did": "做", "done": "完成",
            "my": "我的", "your": "你的", "his": "他的", "her": "她的",
            "our": "我们的", "their": "他们的", "me": "我", "him": "他",
            "us": "我们", "them": "他们", "it": "它", "its": "它的",
            "not": "不", "no": "不", "yes": "是的", "ok": "好的",
            "hi": "你好", "hey": "嘿", "thanks": "谢谢", "bye": "再见",
            "good": "好", "great": "很好", "nice": "不错", "fine": "挺好",
            "well": "好", "very": "非常", "much": "很多", "many": "很多",
            "more": "更多", "most": "最", "less": "更少", "little": "一点",
            "some": "一些", "any": "任何", "all": "所有", "every": "每",
            "each": "每个", "other": "其他", "another": "另一个",
            "same": "一样", "different": "不同", "new": "新", "old": "旧",
            "first": "第一", "last": "最后", "next": "下一个",
            "get": "得到", "got": "得到", "make": "做", "made": "做",
            "take": "拿", "took": "拿", "see": "看", "saw": "看",
            "come": "来", "came": "来", "go": "去", "went": "去",
            "know": "知道", "think": "想", "want": "想", "need": "需要",
            "like": "喜欢", "love": "爱", "feel": "觉得", "look": "看",
            "use": "用", "find": "找", "give": "给", "tell": "告诉",
            "work": "工作", "call": "打电话", "try": "试", "ask": "问",
            "help": "帮助", "talk": "说话", "turn": "转", "start": "开始",
            "show": "展示", "hear": "听", "play": "玩", "run": "跑",
            "move": "移动", "live": "住", "bring": "带", "write": "写",
            "sit": "坐", "stand": "站", "lose": "输", "pay": "付钱",
            "meet": "见面", "learn": "学习", "change": "改变",
            "watch": "看", "follow": "跟随", "stop": "停", "speak": "说",
            "read": "读", "allow": "允许", "add": "加", "spend": "花",
            "grow": "长大", "open": "打开", "walk": "走", "win": "赢",
            "teach": "教", "offer": "提供", "remember": "记得",
            "wait": "等", "buy": "买", "send": "发送", "build": "建造",
            "stay": "停留", "fall": "掉下", "cut": "切", "reach": "到达",
            "kill": "杀", "remain": "保持", "eat": "吃", "drink": "喝",
            "sleep": "睡觉", "wake": "醒", "drive": "开车", "fly": "飞",
            "sing": "唱歌", "dance": "跳舞", "cook": "做饭",
            "today": "今天", "tomorrow": "明天", "yesterday": "昨天",
            "now": "现在", "then": "然后", "here": "这里", "there": "那里",
            "where": "哪里", "when": "什么时候", "why": "为什么",
            "how": "怎么", "what": "什么", "who": "谁", "which": "哪个",
            "because": "因为", "but": "但是", "if": "如果", "so": "所以",
            "and": "和", "or": "或", "with": "和", "without": "没有",
            "for": "为了", "from": "从", "to": "到", "at": "在",
            "in": "在", "on": "在", "of": "的", "about": "关于",
            "over": "超过", "after": "之后", "before": "之前",
            "between": "之间", "under": "下面", "again": "再",
            "always": "总是", "never": "从不", "often": "经常",
            "sometimes": "有时候", "usually": "通常", "really": "真的",
            "just": "就", "only": "只", "also": "也", "too": "也",
            "still": "还", "already": "已经", "yet": "还",
            "thing": "东西", "way": "方法", "day": "天", "man": "男人",
            "woman": "女人", "child": "孩子", "world": "世界",
            "life": "生活", "hand": "手", "part": "部分", "place": "地方",
            "case": "情况", "week": "星期", "company": "公司",
            "system": "系统", "program": "程序", "question": "问题",
            "night": "夜晚", "point": "点", "home": "家", "water": "水",
            "room": "房间", "mother": "妈妈", "father": "爸爸",
            "area": "区域", "money": "钱", "story": "故事", "fact": "事实",
            "month": "月", "lot": "很多", "right": "对", "study": "学习",
            "book": "书", "eye": "眼睛", "job": "工作", "word": "词",
            "business": "生意", "issue": "问题", "side": "边",
            "kind": "种类", "head": "头", "house": "房子",
            "service": "服务", "friend": "朋友", "power": "力量",
            "hour": "小时", "game": "游戏", "line": "线", "end": "结束",
            "member": "成员", "law": "法律", "car": "车", "city": "城市",
            "name": "名字", "team": "团队", "minute": "分钟",
            "idea": "想法", "kid": "孩子", "body": "身体",
            "information": "信息", "back": "后面", "parent": "父母",
            "face": "脸", "others": "其他人", "level": "水平",
            "office": "办公室", "door": "门", "health": "健康",
            "person": "人", "art": "艺术", "war": "战争",
            "history": "历史", "party": "派对", "result": "结果",
            "morning": "早上", "reason": "原因", "research": "研究",
            "girl": "女孩", "boy": "男孩", "moment": "时刻",
            "air": "空气", "teacher": "老师", "force": "力量",
            "education": "教育", "phone": "手机", "food": "食物",
            "price": "价格", "free": "免费", "full": "满",
            "big": "大", "small": "小", "large": "大", "long": "长",
            "high": "高", "low": "低", "early": "早", "late": "晚",
            "young": "年轻", "important": "重要", "few": "少",
            "public": "公共", "bad": "坏", "able": "能",
            "happy": "开心", "sad": "难过", "beautiful": "漂亮",
            "easy": "容易", "hard": "难", "difficult": "难",
            "simple": "简单", "hot": "热", "cold": "冷", "warm": "暖和",
            "fast": "快", "slow": "慢", "busy": "忙", "tired": "累",
            "hungry": "饿", "thirsty": "渴", "sick": "病",
            "safe": "安全", "dangerous": "危险", "clean": "干净",
            "quiet": "安静", "far": "远", "near": "近", "true": "真",
            "wrong": "错", "sure": "当然", "ready": "准备好",
        ]
        for (en, zh) in extra where dict[en] == nil { dict[en] = zh }
        return dict
    }()
}
