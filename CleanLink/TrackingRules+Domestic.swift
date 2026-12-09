import Foundation

extension TrackingRules {
    // MARK: - 快手

    static let kuaishou = PlatformRule(
        name: "Kuaishou",
        suffixes: ["kuaishou.com", "kwai.com", "gifshow.com"],
        remove: shareMetadata.merging([
            "shareId": info(.session, "分享 ID", "这次分享的标识。"),
            "shareUid": info(.account, "分享者 ID", "分享者的快手用户 ID。"),
            "authorId": info(.creator, "创作者 ID", "视频作者的 ID，不是你的账号。")
        ]) { _, new in new },
        keep: [
            "shareToken": info(.token, "分享令牌", "分享访问令牌，保留。"),
            "photoId": info(.other, "视频 ID", "定位视频，保留。"),
            "fid": info(.other, "视频 ID", "定位视频，保留。"),
            "cc": info(.other, "内容 ID", "内容标识，保留。")
        ]
    )

    // MARK: - 知乎

    static let zhihu = PlatformRule(
        name: "Zhihu",
        suffixes: ["zhihu.com"],
        remove: shareMetadata.merging([
            "utm_psn": info(.ad, "渠道参数", "知乎渠道追踪参数。"),
            "s_r": info(.source, "来源", "来源标记。"),
            "s_s": info(.source, "来源", "来源标记。"),
            "s_t": info(.source, "来源", "来源标记。")
        ]) { _, new in new },
        keep: [
            "share_code": info(.token, "分享码", "部分分享链接需要它才能打开，保留。"),
            "id": info(.other, "内容 ID", "定位回答或文章，保留。"),
            "answer": info(.other, "回答 ID", "定位回答，保留。")
        ]
    )

    // MARK: - 今日头条

    static let toutiao = PlatformRule(
        name: "Toutiao",
        suffixes: ["toutiao.com"],
        remove: shareMetadata.merging([
            "share_uid": info(.account, "分享者 ID", "分享者的头条用户 ID。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "source": info(.source, "来源", "分享来源。"),
            "enter_from": info(.source, "进入来源", "进入内容的入口。")
        ]) { _, new in new },
        keep: [
            "share_token": info(.token, "分享令牌", "部分分享链接需要它才能打开，保留。"),
            "item_id": info(.other, "内容 ID", "定位内容，保留。"),
            "group_id": info(.other, "内容 ID", "定位内容，保留。")
        ]
    )

    // MARK: - 百度

    static let baidu = PlatformRule(
        name: "Baidu",
        suffixes: ["baidu.com"],
        remove: [
            "tn": info(.source, "来源", "百度来源代码。"),
            "f": info(.source, "来源", "来源标记。"),
            "oq": info(.source, "原始查询", "原始搜索词。"),
            "rsp": info(.source, "来源", "来源标记。"),
            "sclient": info(.source, "客户端", "客户端标识。"),
            "sourceid": info(.source, "来源", "来源标识。"),
            "usm": info(.source, "来源", "来源标记。"),
            "usp": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "wd": info(.other, "搜索词", "搜索词，保留。"),
            "pn": info(.other, "页码", "结果页码，保留。"),
            "rn": info(.other, "结果数量", "每页结果数量，保留。"),
            "lm": info(.other, "时间范围", "时间范围，保留。"),
            "kw": info(.other, "关键词", "关键词，保留。"),
            "ie": info(.other, "编码", "查询编码，保留。")
        ],
        removePrefixes: [
            ("rsv_", info(.session, "搜索会话参数", "百度搜索会话参数。"))
        ]
    )

    // MARK: - 豆瓣

    static let douban = PlatformRule(
        name: "Douban",
        suffixes: ["douban.com"],
        remove: shareMetadata.merging([
            "from": info(.source, "来源", "分享来源。"),
            "source": info(.source, "来源", "分享来源。"),
            "share_uid": info(.account, "分享者 ID", "分享者的豆瓣用户 ID。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。")
        ]) { _, new in new },
        keep: [
            "id": info(.other, "内容 ID", "定位条目，保留。"),
            "subject": info(.other, "条目 ID", "定位条目，保留。")
        ]
    )

    // MARK: - 虎扑

    static let hupu = PlatformRule(
        name: "Hupu",
        suffixes: ["hupu.com"],
        remove: shareMetadata.merging([
            "share_uid": info(.account, "分享者 ID", "分享者的虎扑用户 ID。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。")
        ]) { _, new in new },
        keep: [
            "share_token": info(.token, "分享令牌", "部分分享链接需要它才能打开，保留。"),
            "id": info(.other, "帖子 ID", "定位帖子，保留。"),
            "tid": info(.other, "帖子 ID", "定位帖子，保留。")
        ]
    )

    // MARK: - 什么值得买

    static let smzdm = PlatformRule(
        name: "SMZDM",
        suffixes: ["smzdm.com"],
        remove: shareMetadata.merging([
            "from": info(.source, "来源", "分享来源。"),
            "share_uid": info(.account, "分享者 ID", "分享者的值得买用户 ID。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。")
        ]) { _, new in new },
        keep: [
            "share_token": info(.token, "分享令牌", "部分分享链接需要它才能打开，保留。"),
            "id": info(.other, "内容 ID", "定位内容，保留。")
        ]
    )

    // MARK: - 京东

    static let jd = PlatformRule(
        name: "JD",
        suffixes: ["jd.com", "3.cn"],
        remove: shareMetadata.merging([
            "spm": info(.referrer, "页面链路", "京东页面埋点。"),
            "scm": info(.referrer, "来源链路", "京东来源埋点。"),
            "cu": info(.account, "用户 ID", "分享者的京东用户 ID。"),
            "utm_user": info(.account, "用户 ID", "分享者的用户 ID。"),
            "ad_od": info(.ad, "广告来源", "广告来源标记。"),
            "PTAG": info(.ad, "推广标签", "推广标签。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_uid": info(.account, "分享者 ID", "分享者的用户 ID。")
        ]) { _, new in new },
        keep: [
            "share_token": info(.token, "分享令牌", "部分分享链接需要它才能打开，保留。"),
            "sku": info(.other, "商品 ID", "定位商品，保留。"),
            "id": info(.other, "商品 ID", "定位商品，保留。"),
            "wareId": info(.other, "商品 ID", "定位商品，保留。")
        ]
    )

    // MARK: - 拼多多

    static let pinduoduo = PlatformRule(
        name: "Pinduoduo",
        suffixes: ["pinduoduo.com", "yangkeduo.com"],
        remove: shareMetadata.merging([
            "_x_share_uid": info(.account, "分享者 ID", "分享者的拼多多用户 ID。"),
            "_x_share_channel": info(.source, "分享渠道", "分享渠道。"),
            "_x_share_platform": info(.source, "分享平台", "分享平台。"),
            "_x_share_time": info(.time, "分享时间", "分享时间戳。"),
            "_x_share_source": info(.source, "分享来源", "分享来源。"),
            "refer_share_id": info(.session, "推荐分享 ID", "推荐分享标识。"),
            "refer_share_uid": info(.account, "推荐人 ID", "推荐人的用户 ID。"),
            "refer_share_channel": info(.source, "推荐渠道", "推荐渠道。"),
            "refer_share_source": info(.source, "推荐来源", "推荐来源。"),
            "share_uid": info(.account, "分享者 ID", "分享者的用户 ID。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。")
        ]) { _, new in new },
        keep: [
            "_x_share_token": info(.token, "分享令牌", "部分分享链接需要它才能打开，保留。"),
            "share_token": info(.token, "分享令牌", "部分分享链接需要它才能打开，保留。"),
            "goods_id": info(.other, "商品 ID", "定位商品，保留。")
        ]
    )

    // MARK: - 美团

    static let meituan = PlatformRule(
        name: "Meituan",
        suffixes: ["meituan.com"],
        remove: shareMetadata.merging([
            "share_uid": info(.account, "分享者 ID", "分享者的美团用户 ID。"),
            "suid": info(.account, "用户 ID", "分享者的用户 ID。")
        ]) { _, new in new },
        keep: [
            "share_id": info(.token, "分享 ID", "部分分享链接需要它才能打开，保留。"),
            "share_token": info(.token, "分享令牌", "部分分享链接需要它才能打开，保留。"),
            "id": info(.other, "内容 ID", "定位商家或团购，保留。"),
            "dealId": info(.other, "团购 ID", "定位团购，保留。"),
            "poiId": info(.other, "商家 ID", "定位商家，保留。")
        ]
    )

    // MARK: - 大众点评

    static let dianping = PlatformRule(
        name: "Dianping",
        suffixes: ["dianping.com"],
        remove: shareMetadata.merging([
            "share_uid": info(.account, "分享者 ID", "分享者的大众点评用户 ID。"),
            "suid": info(.account, "用户 ID", "分享者的用户 ID。")
        ]) { _, new in new },
        keep: [
            "share_id": info(.token, "分享 ID", "部分分享链接需要它才能打开，保留。"),
            "share_token": info(.token, "分享令牌", "部分分享链接需要它才能打开，保留。"),
            "id": info(.other, "内容 ID", "定位商户或团购，保留。"),
            "shopId": info(.other, "商户 ID", "定位商户，保留。"),
            "dealId": info(.other, "团购 ID", "定位团购，保留。")
        ]
    )

    // MARK: - 闲鱼

    static let goofish = PlatformRule(
        name: "Goofish",
        suffixes: ["goofish.com", "2.taobao.com"],
        remove: [
            "ut_sk": info(.device, "设备与会话", "闲鱼分享追踪标识，含设备与渠道信息。"),
            "forceFlush": info(.source, "刷新标记", "客户端控制参数。"),
            "spm": info(.referrer, "页面链路", "阿里系页面埋点。"),
            "scm": info(.referrer, "来源链路", "阿里系来源埋点。"),
            "share_crt_v": info(.source, "分享版本", "分享参数版本。"),
            "un": info(.account, "用户名", "分享者用户名。"),
            "suid": info(.account, "用户 ID", "分享者的用户 ID。"),
            "app": info(.source, "来源应用", "分享来源应用。"),
            "sourceType": info(.source, "来源类型", "来源类型。"),
            "shareUniqueId": info(.session, "分享 ID", "这次分享的唯一标识。")
        ],
        keep: [
            "id": info(.other, "商品 ID", "定位闲置宝贝，保留。"),
            "itemId": info(.other, "商品 ID", "定位闲置宝贝，保留。")
        ]
    )

    // MARK: - 腾讯视频

    static let tencentVideo = PlatformRule(
        name: "Tencent Video",
        suffixes: ["v.qq.com", "m.v.qq.com"],
        remove: shareMetadata.merging([
            "ptag": info(.ad, "推广标签", "腾讯视频推广或来源标签。"),
            "ADTAG": info(.ad, "广告来源", "腾讯广告来源标记。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_uid": info(.account, "分享者 ID", "分享者的用户 ID。"),
            "open_from": info(.source, "来源", "打开链接的来源入口。"),
            "from": info(.source, "来源", "分享来源。"),
            "second_share": info(.source, "二次分享", "是否来自二次分享。"),
            "url_from": info(.source, "来源", "链接来源标记。"),
            "vuid": info(.account, "用户 ID", "分享者的腾讯视频用户 ID。")
        ]) { _, new in new },
        keep: [
            "vid": info(.other, "视频 ID", "定位视频，保留。"),
            "cid": info(.other, "专辑 ID", "定位剧集或专辑，保留。"),
            "lid": info(.other, "列表 ID", "定位片单，保留。"),
            "t": info(.other, "播放位置", "从第几秒开始播放，保留。"),
            "start": info(.other, "开始位置", "播放开始位置，保留。")
        ]
    )

    // MARK: - 爱奇艺

    static let iqiyi = PlatformRule(
        name: "iQIYI",
        suffixes: ["iqiyi.com", "iq.com"],
        remove: shareMetadata.merging([
            "social_platform": info(.source, "分享平台", "分享到的社交平台。"),
            "sh_plt": info(.source, "分享平台", "分享平台标记。"),
            "p1": info(.source, "来源", "爱奇艺页面来源参数。"),
            "fr": info(.source, "来源", "爱奇艺来源标记。"),
            "vfrm": info(.referrer, "推荐链路", "视频来源页面位置。"),
            "vfrmblk": info(.referrer, "页面链路", "页面区块位置标识。"),
            "vfrmrst": info(.referrer, "页面链路", "页面推荐位标识。"),
            "r_area": info(.referrer, "页面链路", "推荐区域标识。"),
            "r_source": info(.source, "来源", "推荐来源标识。"),
            "r_kt": info(.session, "推荐参数", "推荐会话参数。"),
            "s": info(.source, "来源", "来源标记。"),
            "src": info(.source, "来源", "来源标记。"),
            "msrc": info(.source, "来源", "来源标记。")
        ]) { _, new in new },
        keep: [
            "tvid": info(.other, "视频 ID", "定位视频，保留。"),
            "vid": info(.other, "视频 ID", "定位视频，保留。"),
            "aid": info(.other, "专辑 ID", "定位专辑，保留。"),
            "t": info(.other, "播放位置", "播放位置，保留。"),
            "curid": info(.other, "剧集 ID", "定位当前剧集，保留。")
        ]
    )

    // MARK: - 优酷

    static let youku = PlatformRule(
        name: "Youku",
        suffixes: ["youku.com"],
        remove: shareMetadata.merging([
            "spm": info(.referrer, "页面链路", "阿里系页面埋点。"),
            "scm": info(.referrer, "来源链路", "阿里系来源埋点。"),
            "from": info(.source, "来源", "分享来源。"),
            "s": info(.source, "来源", "分享来源标记。"),
            "source": info(.source, "来源", "分享来源。"),
            "sharekey": info(.session, "分享令牌", "这次分享的追踪密钥。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "firsttime": info(.time, "分享时间", "分享发生的时间戳。")
        ]) { _, new in new },
        keep: [
            "vid": info(.other, "视频 ID", "定位视频，保留。"),
            "showid": info(.other, "节目 ID", "定位节目，保留。"),
            "t": info(.other, "播放位置", "播放位置，保留。")
        ]
    )

    // MARK: - 小宇宙

    static let xiaoyuzhou = PlatformRule(
        name: "Xiaoyuzhou",
        suffixes: ["xiaoyuzhoufm.com"],
        remove: [
            "s": info(.session, "分享令牌", "小宇宙分享追踪令牌，用来归因分享来源。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。")
        ],
        keep: [
            "t": info(.other, "播放位置", "从第几秒开始播放，保留。")
        ]
    )

    // MARK: - 喜马拉雅

    static let ximalaya = PlatformRule(
        name: "Ximalaya",
        suffixes: ["ximalaya.com", "xima.tv"],
        remove: shareMetadata.merging([
            "shrdv": info(.device, "设备 ID", "喜马拉雅分享者设备标识。"),
            "shrh5": info(.source, "分享平台", "分享页面来源。"),
            "shrid": info(.session, "分享 ID", "这次分享的唯一标识。"),
            "shrpid": info(.referrer, "页面链路", "分享页面位置标识。"),
            "shrdt": info(.time, "分享时间", "分享发生的时间戳。"),
            "v": info(.source, "分享版本", "分享参数版本。"),
            "uid": info(.account, "用户 ID", "分享者的喜马拉雅用户 ID。"),
            "shareLevel": info(.other, "分享层级", "转发层级标记。"),
            "commandShareId": info(.session, "口令分享 ID", "口令分享追踪标识。"),
            "shareFrom": info(.source, "分享来源", "分享来源。")
        ]) { _, new in new },
        keep: [
            "id": info(.other, "单集 ID", "定位单集或专辑，保留。"),
            "trackId": info(.other, "单集 ID", "定位单集，保留。"),
            "albumId": info(.other, "专辑 ID", "定位专辑，保留。"),
            "t": info(.other, "播放位置", "播放位置，保留。")
        ]
    )

    // MARK: - 即刻

    static let jike = PlatformRule(
        name: "Jike",
        suffixes: ["okjike.com", "m.okjike.com"],
        remove: [
            "s": info(.session, "分享令牌", "即刻分享追踪令牌。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_depth": info(.other, "分享层级", "分享转发层级。"),
            "share_user_id": info(.account, "分享者 ID", "分享者的即刻用户 ID。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "ref": info(.source, "来源", "来源标记。"),
            "source": info(.source, "来源", "分享来源。"),
            "from": info(.source, "来源", "分享来源。")
        ],
        keep: [
            "id": info(.other, "帖子 ID", "定位帖子，保留。")
        ]
    )

    // MARK: - 掘金

    static let juejin = PlatformRule(
        name: "Juejin",
        suffixes: ["juejin.cn"],
        remove: [
            "share_token": info(.session, "分享令牌", "掘金分享追踪令牌。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "source": info(.source, "来源", "分享来源。"),
            "from": info(.source, "来源", "分享来源。"),
            "enter_from": info(.source, "进入来源", "进入文章的入口。"),
            "ref": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "query": info(.other, "搜索词", "搜索词，保留。"),
            "type": info(.other, "类型", "筛选类型，保留。"),
            "sort": info(.other, "排序", "排序方式，保留。"),
            "page": info(.other, "页码", "分页页码，保留。")
        ]
    )

    // MARK: - CSDN

    static let csdn = PlatformRule(
        name: "CSDN",
        suffixes: ["csdn.net"],
        remove: [
            "spm": info(.referrer, "页面链路", "CSDN 页面点击链路。"),
            "ydreferer": info(.referrer, "引荐来源", "CSDN 引荐来源编码。"),
            "ops_request_misc": info(.session, "搜索会话参数", "CSDN 搜索请求追踪参数。"),
            "request_id": info(.session, "请求 ID", "搜索请求标识。"),
            "biz_id": info(.source, "业务来源", "业务来源标识。"),
            "share_token": info(.session, "分享令牌", "分享追踪令牌。"),
            "shareId": info(.session, "分享 ID", "这次分享的标识。"),
            "from": info(.source, "来源", "分享来源。"),
            "source": info(.source, "来源", "分享来源。")
        ],
        keep: [
            "q": info(.other, "搜索词", "搜索词，保留。"),
            "t": info(.other, "类型", "搜索类型，保留。"),
            "p": info(.other, "页码", "分页页码，保留。")
        ]
    )

    // MARK: - 少数派

    static let sspai = PlatformRule(
        name: "sspai",
        suffixes: ["sspai.com"],
        remove: [
            "from": info(.source, "来源", "分享来源。"),
            "source": info(.source, "来源", "分享来源。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "ref": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "keyword": info(.other, "关键词", "搜索关键词，保留。"),
            "type": info(.other, "类型", "筛选类型，保留。"),
            "page": info(.other, "页码", "分页页码，保留。")
        ]
    )

    // MARK: - 酷狗音乐

    static let kugouMusic = PlatformRule(
        name: "Kugou Music",
        suffixes: ["kugou.com"],
        remove: shareMetadata.merging([
            "from": info(.source, "来源", "分享来源。"),
            "sharefrom": info(.source, "分享来源", "分享来源。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_uid": info(.account, "分享者 ID", "分享者的酷狗用户 ID。"),
            "userid": info(.account, "用户 ID", "分享者的用户 ID。"),
            "dfid": info(.device, "设备 ID", "酷狗设备标识。"),
            "mid": info(.device, "设备 ID", "酷狗设备标识。"),
            "platform": info(.source, "分享平台", "分享时使用的平台。"),
            "chl": info(.source, "渠道", "渠道标识。")
        ]) { _, new in new },
        keep: [
            "hash": info(.other, "歌曲哈希", "定位歌曲，保留。"),
            "album_id": info(.other, "专辑 ID", "定位专辑，保留。"),
            "id": info(.other, "内容 ID", "定位歌曲或歌单，保留。")
        ]
    )

    // MARK: - 高德地图

    static let amap = PlatformRule(
        name: "Amap",
        suffixes: ["amap.com", "gaode.com"],
        remove: [
            "src": info(.source, "来源", "高德分享来源。"),
            "callnative": info(.source, "唤起标记", "是否唤起高德 App。"),
            "callapp": info(.source, "唤起标记", "是否唤起高德 App。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "from": info(.source, "来源", "分享来源。"),
            "uid": info(.account, "用户 ID", "分享者的高德用户 ID。"),
            "platform": info(.source, "分享平台", "分享时使用的平台。")
        ],
        keep: [
            "p": info(.other, "地点参数", "定位地点信息，保留。"),
            "q": info(.other, "坐标位置", "定位经纬度或地点，保留。"),
            "name": info(.other, "地点名称", "地点名称，保留。"),
            "id": info(.other, "地点 ID", "定位地点，保留。"),
            "poiid": info(.other, "地点 ID", "定位地点，保留。"),
            "city": info(.other, "城市", "城市参数，保留。")
        ]
    )

    // MARK: - 得物

    static let dewu = PlatformRule(
        name: "Dewu",
        suffixes: ["dewu.com", "poizon.com"],
        remove: shareMetadata.merging([
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_uid": info(.account, "分享者 ID", "分享者的得物用户 ID。"),
            "share_user_id": info(.account, "分享者 ID", "分享者的得物用户 ID。"),
            "shareFrom": info(.source, "分享来源", "分享来源。"),
            "from": info(.source, "来源", "分享来源。"),
            "source": info(.source, "来源", "分享来源。"),
            "platform": info(.source, "分享平台", "分享时使用的平台。"),
            "channel": info(.source, "分享渠道", "分享渠道。")
        ]) { _, new in new },
        keep: [
            "spuId": info(.other, "商品 ID", "定位商品，保留。"),
            "skuId": info(.other, "规格 ID", "定位规格，保留。"),
            "id": info(.other, "内容 ID", "定位内容，保留。")
        ]
    )

    // MARK: - 飞书

    static let feishu = PlatformRule(
        name: "Feishu",
        suffixes: ["feishu.cn", "larksuite.com"],
        remove: [
            "from": info(.source, "来源", "打开文档的来源标记。"),
            "source": info(.source, "来源", "分享来源。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_token": info(.session, "分享令牌", "分享追踪令牌。"),
            "lark_share_id": info(.session, "分享 ID", "飞书分享追踪标识。"),
            "ccm_open_type": info(.source, "打开方式", "飞书文档打开方式。"),
            "doc_from": info(.source, "文档来源", "文档进入来源。")
        ],
        keep: [
            "sheet": info(.other, "工作表", "定位表格工作表，保留。"),
            "view": info(.other, "视图", "定位多维表格视图，保留。"),
            "table": info(.other, "数据表", "定位数据表，保留。"),
            "record": info(.other, "记录 ID", "定位记录，保留。"),
            "query": info(.other, "搜索词", "搜索词，保留。")
        ]
    )
}
