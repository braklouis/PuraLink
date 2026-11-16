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
}
