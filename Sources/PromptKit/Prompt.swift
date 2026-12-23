import Foundation

struct Draft: Codable, Hashable {
    var text = ""
    var style = ""
    var camera = ""
    var light = ""
    var quality = ""
    var negative = "low quality, blurry, bad anatomy, watermark, text"

    static let styles = ["写实", "水彩", "动漫", "油画", "赛博朋克", "水墨", "像素画"]
    static let cameras = ["特写", "半身", "全身", "广角", "俯拍", "仰拍", "微距"]
    static let lights = ["柔光", "逆光", "自然光", "霓虹灯", "电影光", "月光", "暖光"]
    static let qualities = ["高清", "高细节", "最佳画质", "杰作", "超清"]

    var prompt: String {
        var terms = Vocabulary.extract(text).terms
        guard !terms.isEmpty else { return "" }
        terms += [style, camera, light, quality].compactMap { Vocabulary.words[$0] }
        var seen = Set<String>()
        return terms.filter { seen.insert($0.lowercased()).inserted }.joined(separator: ", ")
    }

    var unmatchedText: String {
        Vocabulary.extract(text).unmatched.joined()
    }
}

private enum Vocabulary {
    static let words = [
        "女孩": "girl", "少女": "girl", "男孩": "boy", "少年": "boy", "女人": "woman",
        "男人": "man", "女生": "young woman", "男生": "young man", "老人": "elderly person",
        "人物": "person", "人像": "portrait", "肖像": "portrait", "公主": "princess",
        "骑士": "knight", "武士": "samurai", "精灵": "elf", "宇航员": "astronaut",
        "机器人": "robot", "飞船": "spaceship", "汽车": "car", "自行车": "bicycle",
        "猫": "cat", "橘猫": "orange cat", "小猫": "kitten", "白猫": "white cat",
        "黑猫": "black cat", "狗": "dog", "小狗": "puppy", "柴犬": "Shiba Inu",
        "狐狸": "fox", "熊猫": "panda", "兔子": "rabbit", "龙": "dragon", "鸟": "bird",
        "蝴蝶": "butterfly", "鹿": "deer", "马": "horse", "鲸鱼": "whale",
        "长发": "long hair", "短发": "short hair", "黑发": "black hair", "银发": "silver hair",
        "蓝眼睛": "blue eyes", "汉服": "hanfu", "白裙": "white dress", "裙子": "dress",
        "红色": "red", "蓝色": "blue", "白色": "white", "黑色": "black", "绿色": "green",
        "金色": "golden", "粉色": "pink", "紫色": "purple", "可爱": "cute", "梦幻": "dreamy",
        "微笑": "smiling", "奔跑": "running", "走路": "walking", "飞翔": "flying",
        "坐": "sitting", "站": "standing", "睡觉": "sleeping", "看向镜头": "looking at viewer",
        "背影": "seen from behind", "侧脸": "profile", "窗边": "by the window",
        "海边": "seaside", "海滩": "beach", "大海": "ocean", "海面": "ocean surface",
        "海洋": "ocean", "山": "mountain", "雪山": "snowy mountains", "湖泊": "lake",
        "湖边": "lakeside", "河流": "river", "瀑布": "waterfall", "沙漠": "desert",
        "森林": "forest", "树林": "woods", "树": "tree", "草地": "meadow", "花海": "field of flowers",
        "花": "flowers", "樱花": "cherry blossoms", "玫瑰": "roses", "花园": "garden",
        "城市": "city", "未来城市": "futuristic city", "夜景": "nightscape", "街道": "street",
        "街头": "street", "小镇": "town", "城堡": "castle", "建筑": "architecture",
        "咖啡馆": "cafe", "房间": "room", "天空": "sky", "蓝天": "blue sky", "白云": "white clouds",
        "星空": "starry sky", "银河": "Milky Way", "月亮": "moon", "太阳": "sun",
        "日出": "sunrise", "日落": "sunset", "夕阳": "sunset", "黄昏": "dusk", "清晨": "dawn",
        "夜晚": "night", "雨夜": "rainy night", "雨": "rain", "雪": "snow", "雾": "mist",
        "阳光": "sunlight", "霓虹": "neon lights", "古风": "traditional Chinese style",
        "科幻": "sci-fi", "奇幻": "fantasy", "插画": "illustration", "摄影": "photography",
        "写实": "photorealistic", "水彩": "watercolor", "动漫": "anime", "油画": "oil painting",
        "赛博朋克": "cyberpunk", "水墨": "ink wash painting", "像素画": "pixel art",
        "特写": "close-up", "半身": "medium shot", "全身": "full body", "广角": "wide angle",
        "俯拍": "high angle", "仰拍": "low angle", "微距": "macro",
        "柔光": "soft lighting", "逆光": "backlighting", "自然光": "natural light",
        "霓虹灯": "neon lights", "电影光": "cinematic lighting", "月光": "moonlight", "暖光": "warm lighting",
        "高清": "high resolution", "高细节": "highly detailed", "最佳画质": "best quality",
        "杰作": "masterpiece", "超清": "ultra HD"
    ]

    private static let longest = words.keys.map(\.count).max() ?? 1

    static func extract(_ text: String) -> (terms: [String], unmatched: [String]) {
        var rest = text[...]
        var terms: [String] = []
        var unmatched: [String] = []
        while let first = rest.first {
            if first.isASCII && (first.isLetter || first.isNumber) {
                let phrase = rest.prefix { $0.isASCII && ($0.isLetter || $0.isNumber || " -_".contains($0)) }
                terms.append(phrase.trimmingCharacters(in: .whitespaces))
                rest = rest.dropFirst(phrase.count)
            } else {
                var match = rest.prefix(longest)
                while !match.isEmpty && words[String(match)] == nil { match.removeLast() }
                if let term = words[String(match)] {
                    terms.append(term)
                } else if !first.isASCII {
                    unmatched.append(String(first))
                }
                rest = rest.dropFirst(max(1, match.count))
            }
        }
        return (terms, unmatched)
    }
}

struct History: Codable {
    var items: [Draft] = []

    mutating func save(_ draft: Draft) {
        guard !draft.prompt.isEmpty else { return }
        items.removeAll { $0 == draft }
        items.insert(draft, at: 0)
        items = Array(items.prefix(50))
    }
}
