import Foundation

enum AppLanguage: String, CaseIterable, Identifiable {
    case system
    case zhHans
    case en

    var id: String { rawValue }

    static var current: AppLanguage {
        let raw = UserDefaults.standard.string(forKey: "appLanguage")
            ?? SharedDefaults.suite.string(forKey: "appLanguage")
            ?? ""
        return AppLanguage(rawValue: raw) ?? .system
    }

    var locale: Locale {
        switch self {
        case .system: return .autoupdatingCurrent
        case .zhHans: return Locale(identifier: "zh-Hans")
        case .en: return Locale(identifier: "en")
        }
    }

    var bundle: Bundle {
        switch self {
        case .system:
            let lang = Locale.preferredLanguages.first?.lowercased() ?? "en"
            let resource: String
            if lang.hasPrefix("zh-hant") || lang.hasPrefix("zh-hk") || lang.hasPrefix("zh-tw") || lang.hasPrefix("zh-mo") {
                resource = "zh-Hant"
            } else if lang.hasPrefix("zh") {
                resource = "zh-Hans"
            } else {
                resource = "en"
            }
            if let path = Bundle.main.path(forResource: resource, ofType: "lproj"),
               let bundle = Bundle(path: path) {
                return bundle
            }
            return .main
        case .zhHans:
            if let path = Bundle.main.path(forResource: "zh-Hans", ofType: "lproj"),
               let bundle = Bundle(path: path) {
                return bundle
            }
            return .main
        case .en:
            if let path = Bundle.main.path(forResource: "en", ofType: "lproj"),
               let bundle = Bundle(path: path) {
                return bundle
            }
            return .main
        }
    }

    var displayName: String {
        switch self {
        case .system: return L10n.text("settings.language.system")
        case .zhHans: return L10n.text("settings.language.zhHans")
        case .en: return L10n.text("settings.language.en")
        }
    }
}

enum L10n {
    static func text(_ key: String) -> String {
        NSLocalizedString(key, bundle: AppLanguage.current.bundle, comment: "")
    }

    static func format(_ key: String, _ args: CVarArg...) -> String {
        String(format: text(key), arguments: args)
    }

    static func paramTitle(_ info: ParamInfo) -> String {
        switch AppLanguage.current {
        case .en:
            return englishTitle(for: info)
        case .zhHans:
            return info.title
        case .system:
            let lang = Locale.preferredLanguages.first?.lowercased() ?? "en"
            if lang.hasPrefix("zh-hant") || lang.hasPrefix("zh-hk") || lang.hasPrefix("zh-tw") || lang.hasPrefix("zh-mo") {
                return info.title.applyingTransform(.init("Hans-Hant"), reverse: false) ?? info.title
            }
            if lang.hasPrefix("zh") {
                return info.title
            }
            return englishTitle(for: info)
        }
    }

    private static func englishTitle(for info: ParamInfo) -> String {
        if let mapped = englishTitleMap[info.title] {
            return mapped
        }
        let hasCJK = info.title.unicodeScalars.contains { $0.value >= 0x4E00 && $0.value <= 0x9FFF }
        if !info.title.isEmpty && !hasCJK {
            return info.title
        }
        return info.kind.title
    }

    private static let englishTitleMap: [String: String] = [
        "分P": "Part",
        "播放位置": "Timestamp",
        "开始位置": "Start time",
        "结束位置": "End time",
        "视频 ID": "Video ID",
        "分P ID": "Part ID",
        "页码": "Page",
        "访问令牌": "Access token",
        "令牌来源": "Token source",
        "图片序号": "Image index",
        "搜索词": "Search query",
        "关键词": "Keyword",
        "账号 ID": "Account ID",
        "用户 ID": "User ID",
        "用户名": "Username",
        "分享者 ID": "Sharer ID",
        "用户码": "User code",
        "小红书号": "Account ID",
        "设备 ID": "Device ID",
        "安装 ID": "Install ID",
        "设备与会话": "Device & session",
        "分享会话": "Share session",
        "分享 ID": "Share ID",
        "分享令牌": "Share token",
        "会话 ID": "Session ID",
        "会话密钥": "Session key",
        "访问 ID": "Visit ID",
        "启动 ID": "Launch ID",
        "请求 ID": "Request ID",
        "请求时间": "Request time",
        "分享来源": "Share source",
        "分享设备": "Share device",
        "分享平台": "Share platform",
        "分享方式": "Share method",
        "分享渠道": "Share channel",
        "分享时间": "Share time",
        "分享标记": "Share tag",
        "分享次数": "Share count",
        "分享标识": "Share key",
        "推荐链路": "Referral path",
        "页面链路": "Page path",
        "创作者 ID": "Creator ID",
        "入口场景": "Entry scene",
        "故事模式": "Story mode",
        "平台编号": "Platform ID",
        "商品 ID": "Item ID",
        "规格 ID": "SKU ID",
        "价格": "Price",
        "校验值": "Signature",
        "口令": "Passcode",
        "公众号 ID": "Account ID",
        "文章 ID": "Article ID",
        "文章序号": "Article index",
        "文章签名": "Signature",
        "文章校验值": "Checksum",
        "歌曲 ID": "Track ID",
        "歌曲 MID": "Track MID",
        "专辑 MID": "Album MID",
        "播放列表": "Playlist",
        "列表序号": "Track index",
        "界面语言": "Language",
        "语言": "Language",
        "地区": "Region",
        "广告点击 ID": "Ad click ID",
        "广告来源": "Ad source",
        "广告内容": "Ad content",
        "广告令牌": "Ad token",
        "推广标签": "Affiliate tag",
        "UTM 渠道参数": "UTM campaign",
        "推荐请求 ID": "Rec request ID",
        "推荐参数": "Rec param",
        "搜索前缀": "Search prefix",
        "搜索排名": "Search rank",
        "查询 ID": "Query ID",
        "来源": "Source",
        "点击时间": "Click time",
        "分享者信息": "Sharer info",
        "首次分享信息": "First sharer info",
        "应用 ID": "App ID",
        "单集 ID": "Episode ID",
        "标签页": "Tab",
        "排序": "Sort",
        "自定义规则": "Custom rule",
        "自定义保留": "Custom keep",
        "文件 ID": "File ID",
        "消息 ID": "Message ID",
        "节点 ID": "Node ID",
        "页面 ID": "Page ID",
        "内容 ID": "Content ID",
        "栏目 ID": "Section ID",
        "话题": "Topic",
        "版本": "Version",
        "客户端": "Client",
        "客户端 ID": "Client ID",
        "站点 ID": "Site ID",
        "推荐人 ID": "Referrer ID",
        "分享人": "Sharer",
        "追踪参数": "Tracking param",
        "追踪 ID": "Tracking ID",
        "剧集 ID": "Show ID",
        "专辑 ID": "Album ID",
        "列表 ID": "List ID",
        "起点节点": "Starting node",
        "缩放": "Scaling",
        "模式": "Mode",
        "查询来源": "Query source",
        "原始查询": "Original query",
        "历史查询": "Last query",
        "搜索键": "Search key",
        "合作伙伴代码": "Partner code",
        "搜索类型": "Search type",
        "结果页码": "Result page",
        "关联推荐": "Related referral",
        "不跳转": "No redirect",
        "条目": "Article",
        "版本 ID": "Revision ID",
        "对比版本": "Diff version",
        "节目 ID": "Show ID",
        "二次分享": "Reshare",
        "评论 ID": "Comment ID",
        "视图": "View",
        "记录 ID": "Record ID",
        "工作表": "Sheet",
        "数据表": "Table",
        "文档来源": "Doc source",
        "广告 ID": "Ad ID",
        "广告参数": "Ad param",
        "分享参数": "Share param",
        "应用类型": "App type",
        "歌曲哈希": "Track hash",
        "推广点击 ID": "Promo click ID",
        "推广位 ID": "Ad slot ID",
        "地点 ID": "Place ID",
        "地点参数": "Place param",
        "地点名称": "Place name",
        "坐标位置": "Coordinates",
        "城市": "City",
        "选中规格": "Selected SKU",
        "口令分享 ID": "Passcode share ID",
        "邀请码": "Invite code",
        "推荐上下文": "Rec context",
        "片段来源": "Clip source",
        "频道": "Channel",
        "App 版本": "App version",
        "HubSpot CTA 参数": "HubSpot CTA",
        "HubSpot 参数": "HubSpot param",
        "HubSpot 广告参数": "HubSpot ad",
        "HubSpot 邮件参数": "HubSpot email",
        "Matomo 渠道参数": "Matomo campaign",
        "PC 来源": "PC source",
        "Pin ID": "Pin ID",
        "Vero 访客 ID": "Vero visitor ID",
        "一次性令牌": "One-time token",
        "上一页": "Previous page",
        "上下文": "Context",
        "上报时间": "Report time",
        "下载来源": "Download source",
        "专栏来源": "Column source",
        "业务来源": "Business source",
        "交互标记": "Interaction flag",
        "会员令牌": "Member token",
        "会员签名": "Member signature",
        "会话令牌": "Session token",
        "会话参数": "Session param",
        "会话时间": "Session time",
        "会话标识": "Session key",
        "位置": "Position",
        "作者分享": "Author share",
        "促销来源": "Promo source",
        "像素比": "Pixel ratio",
        "儿童数": "Children",
        "入住日期": "Check-in",
        "入口 ID": "Entry ID",
        "关联 ID": "Related ID",
        "内容哈希": "Content hash",
        "分享": "Share",
        "分享 App": "Share app",
        "分享入口": "Share entry",
        "分享内容 ID": "Shared item ID",
        "分享口令": "Share passcode",
        "分享子类型": "Share subtype",
        "分享安装 ID": "Share install ID",
        "分享层级": "Share depth",
        "分享弹窗": "Share sheet",
        "分享弹窗 ID": "Share sheet ID",
        "分享版本": "Share version",
        "分享码": "Share code",
        "分享签名": "Share signature",
        "分享类型": "Share type",
        "分享链接": "Share link",
        "分享链接 ID": "Share link ID",
        "分析客户端 ID": "Analytics client ID",
        "分类": "Category",
        "分类节点": "Category node",
        "分页": "Pagination",
        "创意 ASIN": "Creative ASIN",
        "创意 ID": "Creative ID",
        "刷新标记": "Refresh flag",
        "功能代码": "Feature code",
        "区域 ID": "Region ID",
        "单条模式": "Single mode",
        "发送设备": "Sender device",
        "合作伙伴": "Partner",
        "同意标记": "Consent flag",
        "唤起标记": "Launch flag",
        "商品点击 ID": "Product click ID",
        "商家 ID": "Merchant ID",
        "商户 ID": "Store ID",
        "回答 ID": "Answer ID",
        "团购 ID": "Deal ID",
        "地区 ID": "Area ID",
        "地区跳转": "Region redirect",
        "埋点参数": "Telemetry param",
        "城市 ID": "City ID",
        "域名": "Domain",
        "复制链接": "Copy link",
        "外部 ID": "External ID",
        "婴儿数": "Infants",
        "媒体伙伴 ID": "Media partner ID",
        "媒体类型": "Media type",
        "字幕设置": "Captions",
        "字幕语言": "Subtitle language",
        "安装状态": "Install state",
        "实验参数": "Experiment",
        "宠物数": "Pets",
        "对比模式": "Diff mode",
        "嵌入来源": "Embed source",
        "嵌入模式": "Embed mode",
        "嵌入设置": "Embed options",
        "工具 ID": "Tool ID",
        "帖子 ID": "Post ID",
        "平台": "Platform",
        "广告创意 ID": "Ad creative ID",
        "广告子标签": "Ad sub-tag",
        "广告数据": "Ad data",
        "广告渠道": "Ad channel",
        "店铺 ID": "Shop ID",
        "建议位置": "Suggestion rank",
        "建议计数": "Suggestion count",
        "引荐来源": "Referrer",
        "引荐签名": "Referrer sig",
        "引荐链接": "Referrer link",
        "弹窗": "Popup",
        "循环": "Loop",
        "微信入口": "WeChat entry",
        "微信分享 ID": "WeChat share ID",
        "微信来源": "WeChat source",
        "微博 ID": "Weibo ID",
        "成人数": "Adults",
        "房间数": "Rooms",
        "打开方式": "Open mode",
        "扩展参数": "Extra param",
        "捆绑包 ID": "Bundle ID",
        "推广 ID": "Promo ID",
        "推广参数": "Promo param",
        "推广子参数": "Promo sub-param",
        "推广平台": "Promo platform",
        "推广方 ID": "Affiliate ID",
        "推广短链": "Promo short link",
        "推广短键": "Promo key",
        "推广追踪": "Promo tracking",
        "推荐 ID": "Rec ID",
        "推荐位置": "Rec position",
        "推荐分享 ID": "Rec share ID",
        "推荐分组 ID": "Rec group ID",
        "推荐商品": "Recommended item",
        "推荐来源": "Rec source",
        "推荐标签": "Rec tag",
        "推荐渠道": "Rec channel",
        "推荐类型": "Rec type",
        "推荐组件 ID": "Rec widget ID",
        "搜索 ID": "Search ID",
        "搜索会话参数": "Search session",
        "搜索参数": "Search param",
        "播放上下文": "Playback context",
        "播放类型": "Playback type",
        "数量": "Count",
        "时间范围": "Time range",
        "曝光 ID": "Impression ID",
        "最低价": "Min price",
        "最高价": "Max price",
        "条目 ID": "Item ID",
        "来源 ID": "Source ID",
        "来源事件": "Source event",
        "来源代码": "Source code",
        "来源场景": "Source scene",
        "来源子场景": "Source sub-scene",
        "来源应用": "Source app",
        "来源标记": "Source tag",
        "来源模块": "Source module",
        "来源类型": "Source type",
        "来源链路": "Source path",
        "标题类型": "Title type",
        "榜单位置": "Chart rank",
        "模块 ID": "Module ID",
        "活动 ID": "Campaign ID",
        "活动参数": "Campaign param",
        "活动标识": "Campaign key",
        "渠道": "Channel",
        "渠道参数": "Channel param",
        "渠道来源": "Channel source",
        "渠道类型": "Channel type",
        "渠道追踪参数": "Channel tracker",
        "渲染来源": "Render source",
        "游戏 ID": "Game ID",
        "点击参数": "Click param",
        "点击链路": "Click path",
        "热门排名": "Trending rank",
        "片段 ID": "Clip ID",
        "界面位置": "UI placement",
        "登录票据": "Login ticket",
        "目的地 ID": "Destination ID",
        "目的地类型": "Destination type",
        "直播来源": "Live source",
        "相册 ID": "Album ID",
        "短名": "Short name",
        "空白字符": "Whitespace",
        "窗口宽度": "Window width",
        "窗口高度": "Window height",
        "站点来源": "Site source",
        "类型": "Type",
        "终端 ID": "Terminal ID",
        "结果数量": "Result count",
        "编码": "Encoding",
        "网络类型": "Network type",
        "职位 ID": "Job ID",
        "联盟 ID": "Affiliate ID",
        "联盟参数": "Affiliate param",
        "联盟用户 ID": "Affiliate user ID",
        "自动播放": "Autoplay",
        "自定义 ID": "Custom ID",
        "营销事件": "Marketing event",
        "营销区域": "Marketing region",
        "营销渠道": "Marketing channel",
        "规格": "Variant",
        "设备类型": "Device type",
        "访客 ID": "Visitor ID",
        "账号": "Account",
        "货币": "Currency",
        "贴纸集": "Sticker pack",
        "跨域链接 ID": "Cross-domain ID",
        "跳转": "Redirect",
        "跳转标记": "Redirect flag",
        "跳转计数": "Redirect count",
        "转化参数": "Conversion param",
        "进入来源": "Entry source",
        "追踪令牌": "Tracking token",
        "追踪码": "Track code",
        "评论锚点标记": "Comment anchor",
        "QQ 聊天类型": "QQ chat type",
        "退房日期": "Check-out",
        "邮件令牌": "Email token",
        "邮件广告": "Email ad",
        "邮件活动 ID": "Email campaign ID",
        "邮件访客 ID": "Email visitor ID",
        "酒店 ID": "Hotel ID",
        "鉴赏家": "Curator",
        "鉴赏家列表": "Curator list",
        "链接 ID": "Link ID",
        "链接代码": "Link code",
        "链接类型": "Link type",
        "问题": "Question",
        "页面来源": "Page source",
        "页面访问 ID": "Page visit ID",
        "顺序": "Order",
        "频道来源": "Channel source"
    ]
}
