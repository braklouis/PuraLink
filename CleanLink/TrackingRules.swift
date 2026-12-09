import Foundation

enum ParamCategory: String, Equatable {
    case tracking
    case functional
    case unknown
}

enum RevealKind: String, CaseIterable, Identifiable, Equatable, Hashable {
    case account
    case device
    case session
    case source
    case time
    case referrer
    case creator
    case ad
    case token
    case other

    var id: String { rawValue }

    var title: String {
        L10n.text("kind.\(rawValue).title")
    }

    var explanation: String {
        L10n.text("kind.\(rawValue).explanation")
    }

    var symbol: String {
        switch self {
        case .account: return "person.crop.circle"
        case .device: return "iphone"
        case .session: return "number"
        case .source: return "arrow.up.right.square"
        case .time: return "clock"
        case .referrer: return "point.topleft.down.curvedto.point.bottomright.up"
        case .creator: return "person"
        case .ad: return "megaphone"
        case .token: return "key"
        case .other: return "ellipsis.circle"
        }
    }

    var order: Int {
        switch self {
        case .account: return 0
        case .device: return 1
        case .session: return 2
        case .source: return 3
        case .time: return 4
        case .referrer: return 5
        case .creator: return 6
        case .ad: return 7
        case .token: return 8
        case .other: return 9
        }
    }
}

struct ParamInfo: Equatable {
    let kind: RevealKind
    let title: String
    let detail: String
}

struct PlatformRule: Identifiable {
    let name: String
    let suffixes: [String]
    let remove: [String: ParamInfo]
    let keep: [String: ParamInfo]
    let removePrefixes: [(String, ParamInfo)]

    private let removeLower: [String: ParamInfo]
    private let keepLower: [String: ParamInfo]
    private let removePrefixesLower: [(String, ParamInfo)]

    var id: String { name }

    init(
        name: String,
        suffixes: [String],
        remove: [String: ParamInfo],
        keep: [String: ParamInfo],
        removePrefixes: [(String, ParamInfo)] = []
    ) {
        self.name = name
        self.suffixes = suffixes
        self.remove = remove
        self.keep = keep
        self.removePrefixes = removePrefixes
        self.removeLower = Dictionary(
            remove.map { ($0.key.lowercased(), $0.value) },
            uniquingKeysWith: { first, _ in first }
        )
        self.keepLower = Dictionary(
            keep.map { ($0.key.lowercased(), $0.value) },
            uniquingKeysWith: { first, _ in first }
        )
        self.removePrefixesLower = removePrefixes.map { ($0.0.lowercased(), $0.1) }
    }

    func matches(host: String) -> Bool {
        let lower = host.lowercased()
        return suffixes.contains { suffix in
            lower == suffix || lower.hasSuffix("." + suffix)
        }
    }

    func keepInfo(for name: String, lowercased: String) -> ParamInfo? {
        keep[name] ?? keepLower[lowercased]
    }

    func removeInfo(for name: String, lowercased: String) -> ParamInfo? {
        if let exact = remove[name] { return exact }
        if let ci = removeLower[lowercased] { return ci }
        if let prefix = removePrefixes.first(where: { name.hasPrefix($0.0) }) {
            return prefix.1
        }
        if let prefix = removePrefixesLower.first(where: { lowercased.hasPrefix($0.0) }) {
            return prefix.1
        }
        return nil
    }
}

enum TrackingRules {
    static func platform(for host: String) -> PlatformRule? {
        var candidate = host.lowercased()
        while candidate.hasSuffix(".") {
            candidate.removeLast()
        }
        guard !candidate.isEmpty else { return nil }

        if let exact = suffixIndex[candidate] {
            return exact
        }
        var searchStart = candidate.startIndex
        while let dotIndex = candidate[searchStart...].firstIndex(of: ".") {
            let nextIndex = candidate.index(after: dotIndex)
            guard nextIndex < candidate.endIndex else { break }
            let suffix = String(candidate[nextIndex...])
            if let matched = suffixIndex[suffix] {
                return matched
            }
            searchStart = nextIndex
        }
        return nil
    }

    private static let suffixIndex: [String: PlatformRule] = {
        var index: [String: PlatformRule] = [:]
        for rule in platforms {
            for suffix in rule.suffixes {
                let key = suffix.lowercased()
                if index[key] == nil {
                    index[key] = rule
                }
            }
        }
        return index
    }()

    static let platforms: [PlatformRule] = [
        bilibili,
        xiaohongshu,
        douyin,
        kuaishou,
        weibo,
        zhihu,
        toutiao,
        baidu,
        douban,
        hupu,
        smzdm,
        taobao,
        goofish,
        jd,
        pinduoduo,
        meituan,
        dianping,
        wechat,
        tencentVideo,
        iqiyi,
        youku,
        xiaoyuzhou,
        ximalaya,
        jike,
        juejin,
        csdn,
        sspai,
        kugouMusic,
        amap,
        dewu,
        feishu,
        youtubeMusic,
        youtube,
        x,
        instagram,
        threads,
        facebook,
        reddit,
        linkedin,
        pinterest,
        snapchat,
        telegram,
        tiktok,
        twitch,
        soundcloud,
        spotify,
        appleMusic,
        appleAppStore,
        netease,
        qqMusic,
        amazon,
        ebay,
        aliexpress,
        shopee,
        lazada,
        temu,
        shein,
        walmart,
        bestBuy,
        booking,
        airbnb,
        trip,
        steam,
        github,
        substack,
        medium,
        vimeo,
        quora,
        tumblr,
        bluesky,
        discord,
        netflix,
        notion,
        figma,
        productHunt,
        stackExchange,
        wikipedia,
        bingSearch,
        yahoo,
        google
    ]

    // MARK: - Bilibili

    static let bilibili = PlatformRule(
        name: "Bilibili",
        suffixes: ["bilibili.com", "b23.tv", "bilibili.tv"],
        remove: [
            "-Arouter": info(.source, "入口场景", "打开链接时使用的入口场景。"),
            "buvid": info(.device, "设备 ID", "B 站给这台设备生成的标识，可能在你其他分享里重复出现。"),
            "from_spmid": info(.referrer, "推荐链路", "你从哪个推荐入口点进视频。"),
            "is_story_h5": info(.source, "故事模式", "是否以故事模式打开。"),
            "mid": info(.account, "账号 ID", "分享者的 B 站用户 ID。"),
            "plat_id": info(.source, "平台编号", "平台内部的来源编号。"),
            "share_from": info(.source, "分享入口", "分享发生的入口。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID，用来把后续点击归到同一次分享。"),
            "share_source": info(.source, "分享来源", "你从哪个 App 分享出来，例如 QQ、微信。"),
            "share_tag": info(.source, "分享标记", "平台给这次分享打的标记。"),
            "share_times": info(.other, "分享次数", "分享次数标记。"),
            "spmid": info(.referrer, "页面链路", "当前页面在 App 里的位置。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。"),
            "unique_k": info(.other, "分享标识", "这次分享的短标识。"),
            "up_id": info(.creator, "创作者 ID", "视频作者的 ID，不是你的账号。"),
            "bsource": info(.source, "来源", "B 站内部来源标识。"),
            "bcut": info(.source, "来源", "B 站内部来源标识。"),
            "msource": info(.source, "来源", "B 站内部来源标识。"),
            "spm_id_from": info(.referrer, "推荐链路", "你从哪个页面点进来。"),
            "vd_source": info(.source, "来源", "分享来源标识。"),
            "from_source": info(.source, "来源", "来源标识。"),
            "seid": info(.session, "会话 ID", "平台会话标识。"),
            "session_id": info(.session, "会话 ID", "平台会话标识。"),
            "visit_id": info(.session, "访问 ID", "这次访问的标识。"),
            "launch_id": info(.session, "启动 ID", "App 启动标识。"),
            "live_from": info(.source, "直播来源", "直播入口来源。"),
            "hotRank": info(.source, "热门排名", "热门榜单位置。"),
            "hotrank": info(.source, "热门排名", "热门榜单位置。"),
            "tab": info(.source, "标签页", "来源标签页。"),
            "broadcast_type": info(.source, "播放类型", "播放类型。"),
            "csource": info(.source, "来源", "来源标识。"),
            "bbid": info(.device, "设备 ID", "B 站浏览器设备标识。"),
            "vt": info(.session, "访问令牌", "B 站内部访问标记。"),
            "ts": info(.time, "分享时间", "分享发生的时间戳。")
        ],
        keep: [
            "p": info(.other, "分P", "视频分P序号，保留。"),
            "t": info(.other, "播放位置", "从第几秒开始播放，保留。"),
            "aid": info(.other, "视频 ID", "视频编号，保留。"),
            "cid": info(.other, "分P ID", "分P编号，保留。"),
            "page": info(.other, "页码", "分P页码，保留。"),
            "start": info(.other, "开始位置", "播放开始位置，保留。"),
            "end": info(.other, "结束位置", "播放结束位置，保留。")
        ]
    )

    // MARK: - 小红书

    static let xiaohongshu = PlatformRule(
        name: "Xiaohongshu",
        suffixes: ["xiaohongshu.com", "xhslink.com", "rednote.com", "rednotelink.com"],
        remove: [
            "appuid": info(.account, "账号 ID", "分享者的小红书用户 ID。"),
            "apptime": info(.time, "分享时间", "分享发生的时间戳。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_from_user_hidden": info(.source, "分享者信息", "是否隐藏分享者信息。"),
            "author_share": info(.source, "作者分享", "是否由作者分享。"),
            "xhsshare": info(.source, "分享方式", "分享方式标记，例如复制链接。"),
            "app_platform": info(.source, "分享平台", "分享时使用的平台。"),
            "app_version": info(.source, "App 版本", "分享时的小红书版本。"),
            "source": info(.source, "来源", "分享来源。"),
            "type": info(.source, "类型", "分享类型。"),
            "exsource": info(.source, "来源", "分享来源。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
            "share_tag": info(.source, "分享标记", "平台给这次分享打的标记。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。"),
            "unique_k": info(.other, "分享标识", "这次分享的短标识。"),
            "from_spmid": info(.referrer, "推荐链路", "你从哪个推荐入口点进笔记。"),
            "spmid": info(.referrer, "页面链路", "当前页面在 App 里的位置。"),
            "ignoreEngage": info(.source, "交互标记", "小红书分享交互标记。"),
            "shareRedId": info(.account, "小红书号", "分享者的小红书账号标识。"),
            "xhs_g_s": info(.source, "分享来源", "小红书分享来源标识。"),
            "wechatWid": info(.session, "微信分享 ID", "从微信分享时的会话标识。"),
            "wechatOrigin": info(.source, "微信来源", "微信分享来源标记。"),
            "channel_type": info(.source, "渠道类型", "分享渠道类型。"),
            "note_flow_source": info(.referrer, "推荐链路", "笔记推荐流来源。"),
            "pc_source": info(.source, "PC 来源", "桌面端访问来源。"),
            "commentAnchorType": info(.source, "评论锚点标记", "小红书分享附带的评论锚点标记。"),
            "share_channel": info(.source, "分享渠道", "分享出去的目标平台（如 QQ、微信）。"),
            "track_code": info(.session, "追踪码", "分享链路追踪码。")
        ],
        keep: [
            "xsec_token": info(.token, "访问令牌", "小红书用来校验分享权限；移除后可能打不开笔记。"),
            "xsec_source": info(.token, "令牌来源", "与 xsec_token 配套，保留。"),
            "img_index": info(.other, "图片序号", "打开指定图片，保留。")
        ]
    )

    // MARK: - 抖音

    static let douyin = PlatformRule(
        name: "Douyin",
        suffixes: ["douyin.com", "iesdouyin.com"],
        remove: [
            "previous_page": info(.source, "上一页", "分享前所在的页面。"),
            "modeFrom": info(.source, "来源", "分享入口。"),
            "share_token": info(.session, "分享令牌", "这次分享的令牌。"),
            "share_uid": info(.account, "分享者 ID", "分享者的抖音用户 ID。"),
            "u_code": info(.account, "用户码", "分享者的用户码。"),
            "iid": info(.device, "安装 ID", "App 安装标识。"),
            "with_sec_did": info(.device, "设备 ID", "设备标识。"),
            "tt_from": info(.source, "来源", "分享来源。"),
            "share_sign": info(.other, "分享签名", "分享参数签名。"),
            "share_version": info(.source, "分享版本", "分享参数版本。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "sec_uid": info(.account, "用户 ID", "分享者的用户 ID。"),
            "did": info(.device, "设备 ID", "设备标识。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
            "share_tag": info(.source, "分享标记", "平台给这次分享打的标记。"),
            "unique_k": info(.other, "分享标识", "这次分享的短标识。"),
            "from_spmid": info(.referrer, "推荐链路", "你从哪个推荐入口点进视频。"),
            "spmid": info(.referrer, "页面链路", "当前页面在 App 里的位置。"),
            "enter_from": info(.source, "进入来源", "进入视频的入口。"),
            "video_share_track_ver": info(.other, "分享版本", "分享追踪参数版本。"),
            "titleType": info(.source, "标题类型", "来源标题类型。"),
            "checksum": info(.other, "校验值", "分享参数校验值。"),
            "share_iid": info(.session, "分享安装 ID", "分享时的安装标识。"),
            "source": info(.source, "来源", "分享来源。"),
            "refer": info(.referrer, "引荐来源", "引荐页面。"),
            "_r": info(.session, "请求 ID", "这次请求的标识。"),
            "_t": info(.session, "请求时间", "这次请求的时间标识。"),
            "is_from_webapp": info(.source, "来源", "是否来自网页版。"),
            "sender_device": info(.source, "发送设备", "分享时使用的设备。"),
            "share_app_id": info(.source, "分享 App", "分享来源 App。"),
            "share_link_id": info(.session, "分享链接 ID", "分享链接标识。"),
            "share_item_id": info(.other, "分享内容 ID", "分享内容标识。"),
            "ug_btm": info(.referrer, "页面链路", "抖音页面位置埋点。"),
            "share_copy_type": info(.source, "分享方式", "复制分享链接的方式。"),
            "share_channel": info(.source, "分享渠道", "分享出去的渠道。"),
            "from_ssr": info(.source, "渲染来源", "服务端渲染来源标记。")
        ],
        keep: [
            "modal_id": info(.other, "视频 ID", "打开指定视频，保留。"),
            "vid": info(.other, "视频 ID", "打开指定视频，保留。"),
            "region": info(.other, "地区", "内容地区，保留。")
        ]
    )

    // MARK: - 微博

    static let weibo = PlatformRule(
        name: "Weibo",
        suffixes: ["weibo.com", "weibo.cn"],
        remove: [
            "band_rank": info(.source, "榜单位置", "这条微博在榜单中的位置。"),
            "cate": info(.source, "分类", "来源分类。"),
            "from": info(.source, "来源", "分享来源。"),
            "luicode": info(.source, "来源代码", "微博来源代码。"),
            "lfid": info(.referrer, "来源 ID", "来源信息流 ID。"),
            "featurecode": info(.source, "功能代码", "入口功能代码。"),
            "sharetype": info(.source, "分享类型", "分享类型。"),
            "subtype": info(.source, "分享子类型", "分享子类型。"),
            "wm": info(.source, "来源", "来源标记。"),
            "s_trans": info(.session, "会话标识", "这次访问的会话标识。"),
            "extparam": info(.other, "扩展参数", "平台扩展参数。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
            "share_tag": info(.source, "分享标记", "平台给这次分享打的标记。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。"),
            "unique_k": info(.other, "分享标识", "这次分享的短标识。"),
            "from_spmid": info(.referrer, "推荐链路", "你从哪个推荐入口点进微博。"),
            "spmid": info(.referrer, "页面链路", "当前页面在 App 里的位置。"),
            "uid": info(.account, "账号 ID", "分享者的微博用户 ID。"),
            "isappinstalled": info(.source, "安装状态", "是否安装了微博 App。"),
            "refer_flag": info(.source, "来源标记", "来源标记。")
        ],
        keep: [
            "id": info(.other, "微博 ID", "定位微博，保留。"),
            "mblogid": info(.other, "微博 ID", "定位微博，保留。"),
            "type": info(.other, "类型", "内容类型，保留。")
        ]
    )

    // MARK: - YouTube

    static let youtube = PlatformRule(
        name: "YouTube",
        suffixes: ["youtube.com", "youtu.be"],
        remove: [
            "si": info(.session, "分享令牌", "YouTube 分享追踪令牌，用来归因这次分享。"),
            "feature": info(.source, "来源", "分享或推荐来源标记。"),
            "pp": info(.other, "分享参数", "分享时附带的编码参数。"),
            "ab_channel": info(.source, "频道来源", "分享链接里的频道标记。"),
            "kw": info(.source, "来源标记", "YouTube 来源标记。"),
            "app": info(.source, "应用类型", "打开链接时的应用类型。"),
            "embeds_referring_euri": info(.referrer, "嵌入来源", "嵌入式播放器的来源页面。"),
            "source_ve_path": info(.referrer, "界面位置", "YouTube 页面点击位置编码。")
        ],
        keep: [
            "v": info(.other, "视频 ID", "定位视频，保留。"),
            "t": info(.other, "播放位置", "从第几秒开始播放，保留。"),
            "start": info(.other, "播放位置", "从第几秒开始播放，保留。"),
            "list": info(.other, "播放列表", "播放列表 ID，保留。"),
            "index": info(.other, "列表序号", "播放列表中的序号，保留。"),
            "hl": info(.other, "界面语言", "界面语言，保留。"),
            "cc_lang_pref": info(.other, "字幕语言", "字幕语言，保留。"),
            "cc_load_policy": info(.other, "字幕设置", "字幕显示设置，保留。"),
            "loop": info(.other, "循环", "循环播放设置，保留。"),
            "playnext": info(.other, "自动播放", "自动播放设置，保留。"),
            "enablejsapi": info(.other, "嵌入设置", "嵌入播放器设置，保留。"),
            "origin": info(.other, "嵌入来源", "嵌入播放器来源，保留。")
        ]
    )

    // MARK: - X

    static let x = PlatformRule(
        name: "X",
        suffixes: ["x.com", "twitter.com"],
        remove: [
            "s": info(.source, "分享来源", "X 的分享来源代码。"),
            "t": info(.session, "分享令牌", "X 的分享追踪令牌。"),
            "ref_src": info(.source, "来源", "引荐来源。"),
            "ref_url": info(.referrer, "引荐链接", "引荐页面地址。"),
            "twclid": info(.ad, "广告点击 ID", "X 广告点击标识。"),
            "cn": info(.source, "渠道", "渠道标记。"),
            "mx": info(.source, "分享标记", "X 分享元数据标记。"),
            "src": info(.source, "来源", "X 搜索或分享来源。")
        ],
        keep: [
            "lang": info(.other, "语言", "界面语言，保留。")
        ]
    )

    // MARK: - Instagram

    static let instagram = PlatformRule(
        name: "Instagram",
        suffixes: ["instagram.com", "instagr.am"],
        remove: [
            "igsh": info(.session, "分享令牌", "Instagram 分享追踪令牌。"),
            "igshid": info(.session, "分享令牌", "Instagram 分享追踪令牌。")
        ],
        keep: [
            "img_index": info(.other, "图片序号", "打开指定图片，保留。"),
            "hl": info(.other, "语言", "界面语言，保留。")
        ]
    )

    // MARK: - TikTok

    static let tiktok = PlatformRule(
        name: "TikTok",
        suffixes: ["tiktok.com"],
        remove: [
            "is_from_webapp": info(.source, "来源", "是否来自网页版。"),
            "sender_device": info(.source, "发送设备", "分享时使用的设备。"),
            "share_app_id": info(.source, "分享 App", "分享来源 App。"),
            "share_link_id": info(.session, "分享链接 ID", "分享链接标识。"),
            "share_item_id": info(.other, "分享内容 ID", "分享内容标识。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。"),
            "u_code": info(.account, "用户码", "分享者的用户码。"),
            "_r": info(.session, "请求 ID", "这次请求的标识。"),
            "_t": info(.session, "请求时间", "这次请求的时间标识。"),
            "sec_uid": info(.account, "用户 ID", "分享者的用户 ID。"),
            "share_uid": info(.account, "分享者 ID", "分享者的用户 ID。"),
            "share_token": info(.session, "分享令牌", "这次分享的令牌。"),
            "checksum": info(.other, "校验值", "分享参数校验值。"),
            "share_iid": info(.session, "分享安装 ID", "分享时的安装标识。"),
            "source": info(.source, "来源", "分享来源。"),
            "refer": info(.referrer, "引荐来源", "引荐页面。"),
            "enter_from": info(.source, "进入来源", "进入视频的入口。"),
            "video_share_track_ver": info(.other, "分享版本", "分享追踪参数版本。"),
            "titleType": info(.source, "标题类型", "来源标题类型。"),
            "share_sign": info(.other, "分享签名", "分享参数签名。"),
            "share_version": info(.source, "分享版本", "分享参数版本。"),
            "is_copy_url": info(.source, "复制链接", "是否通过复制链接分享。"),
            "ug_btm": info(.referrer, "页面链路", "TikTok 页面位置埋点。"),
            "share_copy_type": info(.source, "分享方式", "复制分享链接的方式。"),
            "share_channel": info(.source, "分享渠道", "分享出去的渠道。"),
            "from_ssr": info(.source, "渲染来源", "服务端渲染来源标记。")
        ],
        keep: [
            "lang": info(.other, "语言", "界面语言，保留。"),
            "region": info(.other, "地区", "内容地区，保留。")
        ]
    )

    // MARK: - 淘宝 / 天猫

    static let taobao = PlatformRule(
        name: "Taobao / Tmall",
        suffixes: ["taobao.com", "tmall.com", "tb.cn"],
        remove: [
            "spm": info(.referrer, "页面链路", "阿里系页面埋点。"),
            "scm": info(.referrer, "来源链路", "阿里系来源埋点。"),
            "utparam": info(.other, "埋点参数", "阿里系埋点参数。"),
            "pvid": info(.session, "页面访问 ID", "这次页面访问的标识。"),
            "ali_trackid": info(.ad, "广告点击 ID", "阿里系广告点击标识。"),
            "ali_refid": info(.ad, "广告来源", "阿里系广告来源标识。"),
            "suid": info(.account, "用户 ID", "分享者的用户 ID。"),
            "share_crt_vid": info(.session, "分享令牌", "分享创建标识。"),
            "shareurl": info(.source, "分享链接", "分享来源链接。"),
            "short_name": info(.source, "短名", "分享短名。"),
            "sp_tk": info(.other, "分享口令", "分享口令。"),
            "cpp": info(.other, "点击参数", "点击参数。"),
            "shareuniqueid": info(.session, "分享 ID", "分享唯一标识。"),
            "ttid": info(.source, "来源", "来源标识。"),
            "un": info(.account, "用户名", "分享者用户名。"),
            "sourceType": info(.source, "来源类型", "来源类型。"),
            "ut_sk": info(.device, "设备与会话", "阿里系分享追踪标识，含设备与渠道信息。"),
            "shareUniqueId": info(.session, "分享 ID", "这次分享的唯一标识。"),
            "share_crt_v": info(.source, "分享版本", "淘宝分享参数版本。"),
            "un_site": info(.source, "站点来源", "分享站点来源。"),
            "sp_abtk": info(.other, "实验参数", "淘宝 A/B 实验标记。"),
            "tbSocialPopKey": info(.session, "分享弹窗 ID", "淘宝社交分享弹窗标识。"),
            "app": info(.source, "来源应用", "分享来源应用。"),
            "sm": info(.source, "分享签名", "淘宝分享来源标记。")
        ],
        keep: [
            "id": info(.other, "商品 ID", "定位商品，保留。"),
            "itemId": info(.other, "商品 ID", "定位商品，保留。"),
            "skuId": info(.other, "规格 ID", "定位规格，保留。"),
            "bxsign": info(.token, "校验值", "部分商品链接需要它才能打开，保留。"),
            "tk": info(.token, "口令", "部分商品链接需要它才能打开，保留。"),
            "price": info(.other, "价格", "商品价格，保留。")
        ]
    )

    // MARK: - 微信公众号

    static let wechat = PlatformRule(
        name: "WeChat Articles",
        suffixes: ["mp.weixin.qq.com"],
        remove: [
            "scene": info(.source, "来源场景", "打开文章的场景。"),
            "subscene": info(.source, "来源子场景", "打开文章的子场景。"),
            "clicktime": info(.time, "点击时间", "点击文章的时间戳。"),
            "enterid": info(.source, "入口 ID", "进入文章的入口标识。"),
            "ascene": info(.source, "来源场景", "来源场景。"),
            "devicetype": info(.source, "设备类型", "打开文章的设备的类型。"),
            "version": info(.source, "版本", "客户端版本。"),
            "nettype": info(.source, "网络类型", "打开文章时的网络类型。"),
            "abtest_cookie": info(.other, "实验参数", "A/B 实验分组参数。"),
            "exportkey": info(.session, "会话密钥", "微信会话密钥。"),
            "pass_ticket": info(.session, "登录票据", "微信登录票据。"),
            "wx_header": info(.source, "微信入口", "微信内入口标记。"),
            "sessionid": info(.session, "会话 ID", "微信会话标识。"),
            "key": info(.session, "会话密钥", "微信会话密钥。"),
            "realreporttime": info(.time, "上报时间", "上报时间戳。"),
            "poc_token": info(.session, "访问令牌", "访问令牌。"),
            "from": info(.source, "来源", "分享来源。"),
            "isappinstalled": info(.source, "安装状态", "是否安装了微信。"),
            "mpshare": info(.source, "分享标记", "公众号文章分享标记。"),
            "srcid": info(.referrer, "来源 ID", "文章来源路径标识。"),
            "sharer_shareinfo": info(.session, "分享者信息", "微信记录的分享链路与归因载荷。"),
            "sharer_shareinfo_first": info(.session, "首次分享信息", "首次转发的分享归因载荷。"),
            "sharer_sharetime": info(.time, "分享时间", "分享发生的时间戳。")
        ],
        keep: [
            "__biz": info(.other, "公众号 ID", "定位公众号，保留。"),
            "mid": info(.other, "文章 ID", "定位文章，保留。"),
            "idx": info(.other, "文章序号", "文章序号，保留。"),
            "sn": info(.token, "文章签名", "文章校验值，保留。"),
            "chksm": info(.token, "文章校验值", "部分文章需要它才能打开，保留。"),
            "lang": info(.other, "语言", "界面语言，保留。")
        ]
    )

    // MARK: - Spotify

    static let spotify = PlatformRule(
        name: "Spotify",
        suffixes: ["open.spotify.com", "spotify.com"],
        remove: [
            "si": info(.session, "分享令牌", "Spotify 分享追踪令牌。"),
            "context": info(.source, "播放上下文", "播放上下文来源。"),
            "nd": info(.source, "来源", "来源标记。"),
            "dl_branch": info(.source, "下载来源", "下载来源标记。"),
            "sp_cid": info(.session, "客户端 ID", "客户端标识。")
        ],
        keep: [
            "go": info(.other, "跳转", "跳转参数，保留。"),
            "hl": info(.other, "语言", "界面语言，保留。")
        ]
    )

    // MARK: - 网易云音乐

    static let netease = PlatformRule(
        name: "NetEase Cloud Music",
        suffixes: ["music.163.com"],
        remove: [
            "userid": info(.account, "用户 ID", "分享者的网易云用户 ID。"),
            "from": info(.source, "来源", "分享来源。"),
            "sharefrom": info(.source, "分享来源", "分享来源。"),
            "app_version": info(.source, "App 版本", "分享时的 App 版本。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_token": info(.session, "分享令牌", "这次分享的令牌。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。"),
            "unique_k": info(.other, "分享标识", "这次分享的短标识。"),
            "from_spmid": info(.referrer, "推荐链路", "你从哪个推荐入口点进歌曲。"),
            "spmid": info(.referrer, "页面链路", "当前页面在 App 里的位置。"),
            "uct2": info(.session, "分享会话", "网易云分享会话令牌。"),
            "dlt": info(.source, "下载来源", "网易云下载来源标记。"),
            "sc": info(.source, "分享渠道", "网易云分享渠道。"),
            "tn": info(.source, "来源标记", "网易云来源标记。")
        ],
        keep: [
            "id": info(.other, "歌曲 ID", "定位歌曲，保留。"),
            "type": info(.other, "类型", "内容类型，保留。")
        ]
    )

    // MARK: - QQ 音乐

    static let qqMusic = PlatformRule(
        name: "QQ Music",
        suffixes: ["y.qq.com"],
        remove: [
            "ADTAG": info(.ad, "广告来源", "QQ 音乐广告来源标记。"),
            "from": info(.source, "来源", "分享来源。"),
            "sharefrom": info(.source, "分享来源", "分享来源。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_token": info(.session, "分享令牌", "这次分享的令牌。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。"),
            "unique_k": info(.other, "分享标识", "这次分享的短标识。"),
            "from_spmid": info(.referrer, "推荐链路", "你从哪个推荐入口点进歌曲。"),
            "spmid": info(.referrer, "页面链路", "当前页面在 App 里的位置。"),
            "openinqqmusic": info(.source, "唤起标记", "唤起 QQ 音乐客户端标记。"),
            "g_f": info(.source, "渠道来源", "QQ 音乐分享渠道标记。"),
            "platform": info(.source, "分享平台", "分享时使用的平台。")
        ],
        keep: [
            "songid": info(.other, "歌曲 ID", "定位歌曲，保留。"),
            "songmid": info(.other, "歌曲 MID", "定位歌曲，保留。"),
            "albummid": info(.other, "专辑 MID", "定位专辑，保留。"),
            "type": info(.other, "类型", "内容类型，保留。")
        ]
    )

    // MARK: - Amazon

    static let amazon = PlatformRule(
        name: "Amazon",
        suffixes: [
            "amazon.com", "amazon.cn", "amazon.co.uk", "amazon.de", "amazon.co.jp",
            "amazon.ca", "amazon.fr", "amazon.it", "amazon.es", "amazon.com.au",
            "amazon.in", "amazon.com.br", "amazon.com.mx", "amazon.nl", "amazon.se",
            "amazon.pl", "amazon.sg", "amazon.ae", "amazon.sa", "amazon.com.tr"
        ],
        remove: [
            "ref": info(.source, "来源", "Amazon 来源标记。"),
            "tag": info(.ad, "推广标签", "Amazon 联盟推广标签。"),
            "linkCode": info(.source, "链接代码", "链接来源代码。"),
            "linkId": info(.session, "链接 ID", "链接标识。"),
            "camp": info(.ad, "活动 ID", "广告活动标识。"),
            "creative": info(.ad, "创意 ID", "广告创意标识。"),
            "creativeASIN": info(.ad, "创意 ASIN", "广告创意商品标识。"),
            "ascsubtag": info(.ad, "广告子标签", "广告子标签。"),
            "pd_rd_r": info(.session, "推荐请求 ID", "推荐请求标识。"),
            "pd_rd_w": info(.session, "推荐组件 ID", "推荐组件标识。"),
            "pd_rd_wg": info(.session, "推荐分组 ID", "推荐分组标识。"),
            "pf_rd_p": info(.session, "推荐参数", "推荐参数。"),
            "pf_rd_r": info(.session, "推荐请求 ID", "推荐请求标识。"),
            "pf_rd_s": info(.session, "推荐位置", "推荐位置。"),
            "pf_rd_t": info(.session, "推荐类型", "推荐类型。"),
            "pf_rd_i": info(.session, "推荐商品", "推荐商品标识。"),
            "qid": info(.session, "查询 ID", "搜索查询标识。"),
            "sr": info(.source, "搜索排名", "搜索结果排名。"),
            "sprefix": info(.source, "搜索前缀", "搜索前缀。"),
            "crid": info(.ad, "创意 ID", "广告创意标识。"),
            "dib": info(.session, "推荐参数", "推荐参数。"),
            "dib_tag": info(.session, "推荐标签", "推荐标签。"),
            "content-id": info(.ad, "内容 ID", "广告内容标识。"),
            "th": info(.source, "来源", "来源标记。"),
            "psc": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "k": info(.other, "搜索词", "搜索词，保留。"),
            "i": info(.other, "分类", "商品分类，保留。"),
            "node": info(.other, "分类节点", "分类节点，保留。"),
            "keywords": info(.other, "搜索词", "搜索词，保留。")
        ],
        removePrefixes: [
            ("ref_", info(.source, "来源", "Amazon 来源标记。")),
            ("pd_rd_", info(.session, "推荐参数", "Amazon 推荐参数。")),
            ("pf_rd_", info(.session, "推荐参数", "Amazon 推荐参数。"))
        ]
    )

    // MARK: - Google 搜索

    static let google = PlatformRule(
        name: "Google Search",
        suffixes: [
            "google.com", "google.com.hk", "google.co.jp", "google.co.uk",
            "google.de", "google.fr", "google.com.au", "google.ca",
            "google.com.sg", "google.com.tw"
        ],
        remove: [
            "ved": info(.referrer, "点击链路", "Google 搜索结果的点击追踪。"),
            "ei": info(.session, "会话时间", "Google 内部的时间或会话参数。"),
            "sa": info(.source, "来源", "来源标记。"),
            "source": info(.source, "来源", "来源标记。"),
            "cd": info(.source, "来源", "来源标记。"),
            "cad": info(.source, "来源", "来源标记。"),
            "uact": info(.source, "来源", "来源标记。"),
            "usg": info(.session, "会话参数", "会话参数。"),
            "aqs": info(.source, "查询来源", "查询来源。"),
            "sclient": info(.source, "客户端", "客户端标识。"),
            "biw": info(.source, "窗口宽度", "浏览器窗口宽度。"),
            "bih": info(.source, "窗口高度", "浏览器窗口高度。"),
            "dpr": info(.source, "像素比", "设备像素比。"),
            "gs_lcp": info(.session, "搜索参数", "搜索会话参数。"),
            "oq": info(.source, "原始查询", "原始搜索词。"),
            "gs_lp": info(.session, "搜索参数", "搜索会话参数。"),
            "sourceid": info(.source, "来源", "来源标识。"),
            "srsltid": info(.ad, "商品点击 ID", "Google 商品点击标识。")
        ],
        keep: [
            "q": info(.other, "搜索词", "搜索词，保留。"),
            "start": info(.other, "结果页码", "结果页码，保留。"),
            "num": info(.other, "结果数量", "每页结果数量，保留。"),
            "hl": info(.other, "语言", "界面语言，保留。"),
            "gl": info(.other, "地区", "搜索地区，保留。"),
            "tbm": info(.other, "搜索类型", "搜索类型，保留。")
        ]
    )

    // MARK: - 通用规则

    static let shareMetadata: [String: ParamInfo] = [
        "share_source": info(.source, "分享来源", "分享来源。"),
        "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
        "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
        "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
        "share_tag": info(.source, "分享标记", "平台给这次分享打的标记。"),
        "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。"),
        "unique_k": info(.other, "分享标识", "这次分享的短标识。"),
        "from_spmid": info(.referrer, "推荐链路", "你从哪个推荐入口点进来。"),
        "spmid": info(.referrer, "页面链路", "当前页面在 App 里的位置。")
    ]

    static let globalPrefixes: [(String, ParamInfo)] = [
        ("utm_", info(.ad, "UTM 渠道参数", "UTM 参数，标记这次访问来自哪个渠道、活动或内容。")),
        ("mtm_", info(.ad, "Matomo 渠道参数", "Matomo 渠道追踪参数。")),
        ("pk_", info(.ad, "Matomo 渠道参数", "Matomo 渠道追踪参数。")),
        ("hsa_", info(.ad, "HubSpot 广告参数", "HubSpot 广告追踪参数。")),
        ("_hs", info(.ad, "HubSpot 参数", "HubSpot 营销追踪参数。")),
        ("vero_", info(.ad, "Vero 访客 ID", "Vero 邮件营销访客标识。")),
        ("trk_", info(.ad, "渠道追踪参数", "营销渠道追踪参数。"))
    ]

    static let globalPrefixesLower: [(String, ParamInfo)] = globalPrefixes.map { ($0.0.lowercased(), $0.1) }

    static let globalRemove: [String: ParamInfo] = [
        "gclid": ad("广告点击 ID"),
        "gclsrc": ad("广告点击 ID"),
        "dclid": ad("广告点击 ID"),
        "gbraid": ad("广告点击 ID"),
        "wbraid": ad("广告点击 ID"),
        "gad_source": ad("广告来源"),
        "srsltid": ad("商品点击 ID"),
        "fbclid": ad("广告点击 ID"),
        "msclkid": ad("广告点击 ID"),
        "ttclid": ad("广告点击 ID"),
        "twclid": ad("广告点击 ID"),
        "li_fat_id": ad("广告点击 ID"),
        "epik": ad("广告点击 ID"),
        "s_kwcid": ad("广告点击 ID"),
        "ef_id": ad("广告点击 ID"),
        "yclid": ad("广告点击 ID"),
        "igshid": sessionInfo("分享令牌"),
        "igsh": sessionInfo("分享令牌"),
        "mc_cid": ad("邮件活动 ID"),
        "mc_eid": ad("邮件访客 ID"),
        "_hsenc": ad("HubSpot 邮件参数"),
        "_hsmi": ad("HubSpot 邮件参数"),
        "hsCtaTracking": ad("HubSpot CTA 参数"),
        "vero_id": ad("访客 ID"),
        "wickedid": ad("访客 ID"),
        "_ga": sessionInfo("分析客户端 ID"),
        "_gl": sessionInfo("跨域链接 ID"),
        "_gcl_au": ad("转化参数"),
        "mkt_tok": ad("邮件令牌"),
        "rb_clickid": ad("广告点击 ID"),
        "s_cid": ad("活动 ID"),
        "elqTrackId": ad("广告参数"),
        "elqTrack": ad("广告参数"),
        "oly_anon_id": ad("访客 ID"),
        "oly_enc_id": ad("访客 ID"),
        "trk_contact": ad("渠道参数"),
        "trk_module": ad("渠道参数"),
        "trk_sid": ad("渠道参数"),
        "trkCampaign": ad("渠道参数"),
        "sc_campaign": ad("活动参数"),
        "sc_channel": ad("活动参数"),
        "sc_content": ad("活动参数"),
        "sc_medium": ad("活动参数"),
        "sc_outcome": ad("活动参数"),
        "sc_geo": ad("活动参数"),
        "sc_country": ad("活动参数"),
        "qq_aio_chat_type": info(.source, "QQ 聊天类型", "从 QQ 聊天窗口打开或分享链接时附加的会话类型标识（单聊/群聊等）。"),
        "track_code": sessionInfo("追踪码"),
        "share_channel": info(.source, "分享渠道", "分享出去的目标平台标识。")
    ]

    static let globalRemoveLower: [String: ParamInfo] = Dictionary(
        globalRemove.map { ($0.key.lowercased(), $0.value) },
        uniquingKeysWith: { first, _ in first }
    )

    static func globalRemoveInfo(for name: String, lowercased: String) -> ParamInfo? {
        if let exact = globalRemove[name] { return exact }
        if let ci = globalRemoveLower[lowercased] { return ci }
        if let prefix = globalPrefixes.first(where: { name.hasPrefix($0.0) }) {
            return prefix.1
        }
        if let prefix = globalPrefixesLower.first(where: { lowercased.hasPrefix($0.0) }) {
            return prefix.1
        }
        return nil
    }

    static func info(_ kind: RevealKind, _ title: String, _ detail: String) -> ParamInfo {
        ParamInfo(kind: kind, title: title, detail: detail)
    }

    static func ad(_ title: String) -> ParamInfo {
        info(.ad, title, "广告或渠道点击标识，用来把这次访问归因到某次投放。")
    }

    static func sessionInfo(_ title: String) -> ParamInfo {
        info(.session, title, "平台用来区分访客或分享的标识。")
    }
}
