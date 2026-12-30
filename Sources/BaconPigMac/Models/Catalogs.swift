import Foundation
import Carbon.HIToolbox

enum BaconCatalogs {
    // 46 authentic ticket styles (0..45)
    static let ticketStyles: [TicketStyle] = [
        TicketStyle(id: 0, name: "培根粉", rarity: .common, accentHex: "#D45C71"),
        TicketStyle(id: 1, name: "嫩芽绿", rarity: .common, accentHex: "#87A579"),
        TicketStyle(id: 2, name: "香芋紫", rarity: .common, accentHex: "#A48ACC"),
        TicketStyle(id: 3, name: "奶油黄", rarity: .common, accentHex: "#EFB957"),
        TicketStyle(id: 4, name: "晴空蓝", rarity: .common, accentHex: "#78A9D2"),
        TicketStyle(id: 5, name: "彩虹镭射", rarity: .hidden, accentHex: "#B57EDC"),
        TicketStyle(id: 6, name: "蜜桃橙", rarity: .common, accentHex: "#D09D87"),
        TicketStyle(id: 7, name: "燕麦奶白", rarity: .common, accentHex: "#C5B19C"),
        TicketStyle(id: 8, name: "雾霾灰蓝", rarity: .common, accentHex: "#96AAB9"),
        TicketStyle(id: 9, name: "浓抹茶", rarity: .common, accentHex: "#81974A"),
        TicketStyle(id: 10, name: "桃桃晴空", rarity: .special, accentHex: "#CA98AA"),
        TicketStyle(id: 11, name: "草莓奶绿", rarity: .special, accentHex: "#C89BA8"),
        TicketStyle(id: 12, name: "香芋奶油", rarity: .special, accentHex: "#B19CC3"),
        TicketStyle(id: 13, name: "蓝莓酸奶", rarity: .special, accentHex: "#98A8CB"),
        TicketStyle(id: 14, name: "柠檬奶霜", rarity: .special, accentHex: "#CCAE73"),
        TicketStyle(id: 15, name: "蜜桃布丁", rarity: .special, accentHex: "#CE9E83"),
        TicketStyle(id: 16, name: "雾森抹茶", rarity: .special, accentHex: "#8DAC9F"),
        TicketStyle(id: 17, name: "晚霞牛奶", rarity: .special, accentHex: "#BF94A6"),
        TicketStyle(id: 18, name: "草莓云朵", rarity: .special, accentHex: "#CB8CA2"),
        TicketStyle(id: 19, name: "春日甜心", rarity: .special, accentHex: "#CF9389"),
        TicketStyle(id: 20, name: "香芋星河", rarity: .special, accentHex: "#A38EC6"),
        TicketStyle(id: 21, name: "柠檬月光", rarity: .special, accentHex: "#C7A867"),
        TicketStyle(id: 22, name: "抹茶梦境", rarity: .special, accentHex: "#939F77"),
        TicketStyle(id: 23, name: "蜜桃奶糖", rarity: .special, accentHex: "#CD8D92"),
        TicketStyle(id: 24, name: "森林奶霜", rarity: .special, accentHex: "#709081"),
        TicketStyle(id: 25, name: "晴日布丁", rarity: .special, accentHex: "#C3A663"),
        TicketStyle(id: 26, name: "爱马仕橙", rarity: .rare, accentHex: "#FF770F"),
        TicketStyle(id: 27, name: "克莱因蓝", rarity: .rare, accentHex: "#012695"),
        TicketStyle(id: 28, name: "皇家蓝", rarity: .rare, accentHex: "#285F7F"),
        TicketStyle(id: 29, name: "酒红色", rarity: .rare, accentHex: "#7C3045"),
        TicketStyle(id: 30, name: "幽绿色", rarity: .rare, accentHex: "#587B5E"),
        TicketStyle(id: 31, name: "马尔斯绿", rarity: .rare, accentHex: "#01847F"),
        TicketStyle(id: 32, name: "深海蓝", rarity: .rare, accentHex: "#003B65"),
        TicketStyle(id: 33, name: "可可棕", rarity: .rare, accentHex: "#795548"),
        TicketStyle(id: 34, name: "复古玫瑰", rarity: .rare, accentHex: "#B87287"),
        TicketStyle(id: 35, name: "黛蓝", rarity: .rare, accentHex: "#425066"),
        TicketStyle(id: 36, name: "铜绿色", rarity: .rare, accentHex: "#549688"),
        TicketStyle(id: 37, name: "蔚蓝海岸", rarity: .rare, accentHex: "#28517F"),
        TicketStyle(id: 38, name: "极光漫游", rarity: .rare, accentHex: "#2C77B8"),
        TicketStyle(id: 39, name: "春日原野", rarity: .rare, accentHex: "#628261"),
        TicketStyle(id: 40, name: "杏桃奶酥", rarity: .rare, accentHex: "#ED9874"),
        TicketStyle(id: 41, name: "午夜橘光", rarity: .rare, accentHex: "#9B576D"),
        TicketStyle(id: 42, name: "落日海湾", rarity: .rare, accentHex: "#376486"),
        TicketStyle(id: 43, name: "青瓷暖阳", rarity: .rare, accentHex: "#75AC96"),
        TicketStyle(id: 44, name: "海盐玫瑰", rarity: .rare, accentHex: "#058681"),
        TicketStyle(id: 45, name: "暮色花信", rarity: .rare, accentHex: "#575F75")
    ]

    static func ticketStyle(id: Int) -> TicketStyle {
        ticketStyles.first { $0.id == id } ?? ticketStyles[0]
    }

    static func pickRandomTicket(recentIds: [Int]) -> TicketStyle {
        // Weighted rarity: 5% hidden rainbow, 20% rare, 35% special, 40% common
        let roll = Int.random(in: 0..<100)
        let targetRarity: TicketRarity
        if roll < 5 {
            targetRarity = .hidden
        } else if roll < 25 {
            targetRarity = .rare
        } else if roll < 60 {
            targetRarity = .special
        } else {
            targetRarity = .common
        }
        let pool = ticketStyles.filter { $0.rarity == targetRarity && !recentIds.contains($0.id) }
        if let picked = pool.randomElement() {
            return picked
        }
        return ticketStyles.filter { $0.rarity == targetRarity }.randomElement() ?? ticketStyles[0]
    }

    static let rainbowSecretQuotes = [
        "偷偷把今天的彩虹留给你。",
        "恭喜你，捕获一只幸运培根！",
        "今天，彩虹落在你手里啦。",
        "本猪偷偷给你开了个小灶。",
        "嘘，这是我们之间的小秘密。"
    ]

    static let focusCelebrationEntries: [(expression: String, quotes: [String])] = [
        ("欢呼", ["今天的掌声，全部送给你！", "本猪为你撒花！"]),
        ("耶", ["耶！又完成一件事。", "这一局，你赢啦！"]),
        ("快乐", ["快乐加一，烦恼减一。", "今天也有值得开心的小事。"]),
        ("哈哈", ["哈哈，干得漂亮！", "本猪先替你笑一个。"]),
        ("厉害", ["本猪承认，你有两把刷子。", "墨镜戴好，今天你最酷。"]),
        ("你真帅", ["认真起来还挺帅的嘛！", "今天的你有点耀眼。"]),
        ("收到", ["收到！培根给你记上了。", "努力已签收，夸夸马上到。"]),
        ("爱你", ["汉堡分你一半，爱你加倍。", "本猪把最爱的留给你。"]),
        ("喜欢", ["喜欢认真起来的你。", "这颗心，给努力的你。"]),
        ("比心", ["比个心，接住啦！", "本猪的爱心已送达。"]),
        ("请喝茶", ["辛苦啦，这杯本猪请客。", "茶泡好了，来歇一会儿。"]),
        ("喝奶茶", ["奶茶给你留着呢。", "奖励你一杯精神奶茶！"]),
        ("放松", ["好啦，肩膀放松一下。", "枕头准备好了，来躺躺。"]),
        ("悠闲", ["现在可以发一会儿呆啦。", "来，陪本猪吹吹风。"]),
        ("摸鱼", ["现在可以光明正大摸鱼啦。", "鱼我抓好了，休息去吧！"]),
        ("呆", ["脑袋放空三秒，开始！", "发呆名额给你留了一个。"]),
        ("敲木鱼", ["功德＋1，专注力＋100！", "咚！这一下是为你敲的。"]),
        ("送花", ["送你一朵小红花！", "花给你，掌声也给你。"]),
        ("花花", ["今天的努力，悄悄发芽了。", "本猪头上开花啦！"]),
        ("画心心", ["画颗心，给今天的你。", "认真一笔，爱心一颗。"]),
        ("么么哒", ["隔空送你一个么么哒！", "啵！夸夸已送达。"]),
        ("星星眼", ["眼睛里的星星都给你。", "本猪看你的眼神都亮了！"]),
        ("爱了", ["这么认真的你，爱了！", "爱心多到装不下啦。"]),
        ("冲", ["冲得漂亮！先歇一歇。", "本猪一路跟着你呢！"]),
        ("背书包", ["书包里又多了一点收获。", "这份认真，打包带走！"]),
        ("努力学习", ["翻过这一页，又前进一点。", "本猪陪你读到这里啦。"]),
        ("答对了", ["给今天的认真打个勾。", "这题我会，答案是你超棒！"]),
        ("举手", ["我举手！我要表扬你。", "本猪申请给你加分！"]),
        ("嘻嘻", ["嘻嘻，你又做到了。", "偷偷替你开心一下。"]),
        ("荡秋千", ["忙完啦，来荡会儿秋千。", "把小烦恼荡到天边去！"]),
        ("度假", ["放个小假，本猪带路。", "椰子开好啦，来晒太阳。"]),
        ("听歌", ["下一首，点给认真的你。", "戴上耳机，休息一首歌。"]),
        ("玩游戏", ["这一关顺利通关！", "本猪给你存好进度啦。"]),
        ("拍照", ["咔嚓！记录认真发光的你。", "来，给今天的努力留个影。"]),
        ("买买买", ["本猪给你放个奖励券！", "今天的认真，无价！"]),
        ("吃雪糕", ["辛苦啦，奖励你一根雪糕！", "快接住，雪糕要化啦。"]),
        ("干饭", ["认真完毕，开饭！", "本猪已经摆好碗筷啦。"]),
        ("吃大瓜", ["今天的快乐，分你一半。", "最甜的那一口留给你！"]),
        ("珍珠", ["这颗珍珠，是你的奖品。", "你比珍珠还闪亮！"]),
        ("吹空调", ["给忙碌的脑袋降降温。", "风口给你，本猪不抢。"]),
        ("沐浴", ["把疲惫冲走，舒服一下。", "今天的辛苦，洗掉啦！"]),
        ("望远镜", ["远远就看见你在努力。", "本猪发现了一位专注高手！"]),
        ("放大镜", ["仔细看过啦，值得表扬。", "认真藏不住，本猪看见了。"]),
        ("倒立", ["换个角度看，你也很棒。", "本猪倒过来给你鼓掌！"]),
        ("坏笑", ["嘿嘿，你还真有点厉害。", "偷偷给你多加一分。"]),
        ("略", ["略略略，拖延又输了一局。", "任务完成，本猪先溜啦。"]),
        ("开怀大笑", ["笑这么开心，都是因为你。", "嘴角都快咧到耳朵啦！"]),
        ("早安", ["今天的努力，明天会开花。", "浇点水，等好事发芽。"]),
        ("下雪", ["送你一场小小的雪。", "围巾给你，暖暖歇一会儿。"]),
        ("圣诞老猪", ["礼物袋里装满了夸夸。", "圣诞老猪提前来送礼啦！"]),
        ("吃月饼", ["今天也算圆满啦！", "这块月饼，分你一半。"]),
        ("晚安3", ["月亮来接你下班啦。", "今晚的月亮也为你亮着。"])
    ]

    static let relaxExpressions = [
        "摸鱼", "听歌", "玩游戏", "悠闲", "请喝茶", "喝奶茶", "放松", "敲木鱼",
        "呆", "瘫", "躺", "躺2", "溜了", "吃啥", "干饭", "干饭2", "望", "望远镜", "拍照", "吹空调"
    ]

    static let studyExpressions = ["背书包", "努力学习", "答对了", "举手", "go", "好的"]
    static let workExpressions = ["加班", "收到", "OK", "喳", "go", "好的", "努力学习"]
    static let hugExpressions = ["心", "画心心", "爱你", "送花2", "喜欢", "比心"]
    static let observeExpressions = ["望", "望远镜", "放大镜", "让我看看"]
    static let specialCostumeExpressions = ["健身", "八戒", "冰激凌", "寿司", "汉堡包", "皇后", "蛋糕", "蛙"]

    static let blindBoxThemes: [(id: String, title: String, expressions: [String])] = [
        ("random", "随机", []),
        ("happy", "开心", ["欢呼", "耶", "快乐", "哈哈", "嘻嘻", "开怀大笑", "眉开眼笑", "星星眼", "厉害", "你真帅", "比心", "喜欢"]),
        ("slack", "摆烂", ["摸鱼", "摆烂", "瘫", "躺", "躺2", "打盹", "呆", "没劲", "卷不动了", "不干了", "溜了", "埋了算了"]),
        ("mouth", "嘴替", ["收到", "OK", "喳", "无语", "嫌弃", "扣分", "零分", "掀桌子", "不想听", "翻旧账", "那我走", "真的假的"]),
        ("funny", "搞怪", ["我好方", "omg", "尬", "汗", "倒立", "坏笑", "略", "束手就擒", "猪瘾犯了", "蒙在鼓里", "贼", "一起拉屎"]),
        ("gentle", "温柔", ["心", "画心心", "爱你", "爱你我的宝", "么么哒", "送花", "送花2", "花花", "请喝茶", "喝奶茶", "早安", "晚安3"]),
        ("secret", "神秘彩蛋", ["健身", "八戒", "冰激凌", "寿司", "汉堡包", "皇后", "蛋糕", "蛙", "圣诞老猪", "独角兽", "驯鹿", "放鞭炮"])
    ]

    static let milkTeaIceOptions = ["少冰", "微冰", "去冰", "常温"]
    static let milkTeaToppingOptions = ["珍珠", "椰果", "茶冻", "芋圆", "雪顶"]

    // Exact 61 keycap rects measured on 644x192 keyboard-positions.png (top-left origin)
    struct KeycapRect {
        let x: CGFloat
        let y: CGFloat
        let w: CGFloat
        let h: CGFloat
        let isLeftHand: Bool

        var center: CGPoint { CGPoint(x: x + w / 2, y: y + h / 2) }
    }

    static let keyboardCanvasSize = CGSize(width: 644, height: 192)

    static let keycapRows: [[KeycapRect]] = [
        // Row 0 (14 keys): ` 1 2 3 4 5 6 7 8 9 0 - = Backspace
        [
            .init(x: 21, y: 21, w: 36, h: 26, isLeftHand: true),
            .init(x: 61, y: 21, w: 36, h: 26, isLeftHand: true),
            .init(x: 101, y: 21, w: 36, h: 26, isLeftHand: true),
            .init(x: 141, y: 21, w: 36, h: 26, isLeftHand: true),
            .init(x: 181, y: 21, w: 36, h: 26, isLeftHand: true),
            .init(x: 221, y: 21, w: 36, h: 26, isLeftHand: true),
            .init(x: 261, y: 21, w: 36, h: 26, isLeftHand: true),
            .init(x: 301, y: 21, w: 37, h: 26, isLeftHand: false),
            .init(x: 342, y: 21, w: 36, h: 26, isLeftHand: false),
            .init(x: 382, y: 21, w: 36, h: 26, isLeftHand: false),
            .init(x: 422, y: 21, w: 36, h: 26, isLeftHand: false),
            .init(x: 462, y: 21, w: 36, h: 26, isLeftHand: false),
            .init(x: 502, y: 21, w: 36, h: 26, isLeftHand: false),
            .init(x: 542, y: 21, w: 76, h: 26, isLeftHand: false)
        ],
        // Row 1 (14 keys): Tab Q W E R T Y U I O P [ ] \
        [
            .init(x: 21, y: 51, w: 56, h: 26, isLeftHand: true),
            .init(x: 81, y: 51, w: 36, h: 26, isLeftHand: true),
            .init(x: 121, y: 51, w: 36, h: 26, isLeftHand: true),
            .init(x: 161, y: 51, w: 36, h: 26, isLeftHand: true),
            .init(x: 201, y: 51, w: 36, h: 26, isLeftHand: true),
            .init(x: 241, y: 51, w: 36, h: 26, isLeftHand: true),
            .init(x: 281, y: 51, w: 37, h: 26, isLeftHand: false),
            .init(x: 322, y: 51, w: 36, h: 26, isLeftHand: false),
            .init(x: 362, y: 51, w: 36, h: 26, isLeftHand: false),
            .init(x: 402, y: 51, w: 36, h: 26, isLeftHand: false),
            .init(x: 442, y: 51, w: 36, h: 26, isLeftHand: false),
            .init(x: 482, y: 51, w: 36, h: 26, isLeftHand: false),
            .init(x: 522, y: 51, w: 36, h: 26, isLeftHand: false),
            .init(x: 562, y: 51, w: 56, h: 26, isLeftHand: false)
        ],
        // Row 2 (13 keys): Caps A S D F G H J K L ; ' Return
        [
            .init(x: 21, y: 81, w: 66, h: 26, isLeftHand: true),
            .init(x: 91, y: 81, w: 36, h: 26, isLeftHand: true),
            .init(x: 131, y: 81, w: 36, h: 26, isLeftHand: true),
            .init(x: 171, y: 81, w: 36, h: 26, isLeftHand: true),
            .init(x: 211, y: 81, w: 36, h: 26, isLeftHand: true),
            .init(x: 251, y: 81, w: 36, h: 26, isLeftHand: true),
            .init(x: 291, y: 81, w: 37, h: 26, isLeftHand: false),
            .init(x: 332, y: 81, w: 36, h: 26, isLeftHand: false),
            .init(x: 372, y: 81, w: 36, h: 26, isLeftHand: false),
            .init(x: 412, y: 81, w: 36, h: 26, isLeftHand: false),
            .init(x: 452, y: 81, w: 36, h: 26, isLeftHand: false),
            .init(x: 492, y: 81, w: 36, h: 26, isLeftHand: false),
            .init(x: 532, y: 81, w: 86, h: 26, isLeftHand: false)
        ],
        // Row 3 (12 keys): LShift Z X C V B N M , . / RShift
        [
            .init(x: 21, y: 111, w: 86, h: 26, isLeftHand: true),
            .init(x: 111, y: 111, w: 36, h: 26, isLeftHand: true),
            .init(x: 151, y: 111, w: 36, h: 26, isLeftHand: true),
            .init(x: 191, y: 111, w: 36, h: 26, isLeftHand: true),
            .init(x: 231, y: 111, w: 36, h: 26, isLeftHand: true),
            .init(x: 271, y: 111, w: 36, h: 26, isLeftHand: true),
            .init(x: 311, y: 111, w: 37, h: 26, isLeftHand: false),
            .init(x: 352, y: 111, w: 36, h: 26, isLeftHand: false),
            .init(x: 392, y: 111, w: 36, h: 26, isLeftHand: false),
            .init(x: 432, y: 111, w: 36, h: 26, isLeftHand: false),
            .init(x: 472, y: 111, w: 36, h: 26, isLeftHand: false),
            .init(x: 512, y: 111, w: 106, h: 26, isLeftHand: false)
        ],
        // Row 4 (8 keys): Ctrl Option Cmd Space RCmd ROption Fn RCtrl
        [
            .init(x: 21, y: 141, w: 49, h: 26, isLeftHand: true),
            .init(x: 74, y: 141, w: 48, h: 26, isLeftHand: true),
            .init(x: 126, y: 141, w: 49, h: 26, isLeftHand: true),
            .init(x: 179, y: 141, w: 236, h: 26, isLeftHand: false),
            .init(x: 419, y: 141, w: 49, h: 26, isLeftHand: false),
            .init(x: 472, y: 141, w: 48, h: 26, isLeftHand: false),
            .init(x: 524, y: 141, w: 41, h: 26, isLeftHand: false),
            .init(x: 569, y: 141, w: 49, h: 26, isLeftHand: false)
        ]
    ]

    static func keycap(for macKeyCode: UInt16) -> KeycapRect {
        let map: [Int: (Int, Int)] = [
            // Row 0
            kVK_Escape: (0, 0), kVK_ANSI_Grave: (0, 0),
            kVK_ANSI_1: (0, 1), kVK_ANSI_2: (0, 2), kVK_ANSI_3: (0, 3), kVK_ANSI_4: (0, 4),
            kVK_ANSI_5: (0, 5), kVK_ANSI_6: (0, 6), kVK_ANSI_7: (0, 7), kVK_ANSI_8: (0, 8),
            kVK_ANSI_9: (0, 9), kVK_ANSI_0: (0, 10), kVK_ANSI_Minus: (0, 11), kVK_ANSI_Equal: (0, 12),
            kVK_Delete: (0, 13), kVK_ForwardDelete: (0, 13),
            // Row 1
            kVK_Tab: (1, 0),
            kVK_ANSI_Q: (1, 1), kVK_ANSI_W: (1, 2), kVK_ANSI_E: (1, 3), kVK_ANSI_R: (1, 4),
            kVK_ANSI_T: (1, 5), kVK_ANSI_Y: (1, 6), kVK_ANSI_U: (1, 7), kVK_ANSI_I: (1, 8),
            kVK_ANSI_O: (1, 9), kVK_ANSI_P: (1, 10), kVK_ANSI_LeftBracket: (1, 11),
            kVK_ANSI_RightBracket: (1, 12), kVK_ANSI_Backslash: (1, 13),
            // Row 2
            kVK_CapsLock: (2, 0),
            kVK_ANSI_A: (2, 1), kVK_ANSI_S: (2, 2), kVK_ANSI_D: (2, 3), kVK_ANSI_F: (2, 4),
            kVK_ANSI_G: (2, 5), kVK_ANSI_H: (2, 6), kVK_ANSI_J: (2, 7), kVK_ANSI_K: (2, 8),
            kVK_ANSI_L: (2, 9), kVK_ANSI_Semicolon: (2, 10), kVK_ANSI_Quote: (2, 11),
            kVK_Return: (2, 12),
            // Row 3
            kVK_Shift: (3, 0),
            kVK_ANSI_Z: (3, 1), kVK_ANSI_X: (3, 2), kVK_ANSI_C: (3, 3), kVK_ANSI_V: (3, 4),
            kVK_ANSI_B: (3, 5), kVK_ANSI_N: (3, 6), kVK_ANSI_M: (3, 7),
            kVK_ANSI_Comma: (3, 8), kVK_ANSI_Period: (3, 9), kVK_ANSI_Slash: (3, 10),
            kVK_RightShift: (3, 11),
            // Row 4
            kVK_Control: (4, 0), kVK_Option: (4, 1), kVK_Command: (4, 2),
            kVK_Space: (4, 3),
            kVK_RightCommand: (4, 4), kVK_RightOption: (4, 5), kVK_Function: (4, 6), kVK_RightControl: (4, 7),
            // Arrow keys map to bottom-right area
            kVK_LeftArrow: (4, 5), kVK_DownArrow: (4, 6), kVK_RightArrow: (4, 7), kVK_UpArrow: (3, 11)
        ]
        if let (r, c) = map[Int(macKeyCode)] {
            return keycapRows[r][c]
        }
        // Fallback deterministic slot
        let row = Int(macKeyCode) % 4
        let col = Int(macKeyCode) % keycapRows[row].count
        return keycapRows[row][col]
    }
}
