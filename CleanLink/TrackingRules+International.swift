import Foundation

extension TrackingRules {
    // MARK: - Facebook

    static let facebook = PlatformRule(
        name: "Facebook",
        suffixes: ["facebook.com", "fb.com", "fb.watch"],
        remove: [
            "mibextid": info(.source, "来源", "Facebook App 来源标识。"),
            "ref": info(.source, "来源", "来源标记。"),
            "refid": info(.source, "来源 ID", "来源标识。"),
            "__tn__": info(.source, "来源", "Facebook 来源标记。"),
            "rc": info(.session, "会话参数", "会话参数。"),
            "_rdr": info(.source, "来源", "来源标记。"),
            "extid": info(.session, "外部 ID", "外部标识。"),
            "hc_ref": info(.referrer, "引荐来源", "引荐来源。"),
            "fref": info(.source, "来源", "来源标记。"),
            "paipv": info(.session, "页面访问 ID", "页面访问标识。"),
            "eav": info(.session, "会话参数", "会话参数。"),
            "sfnsn": info(.source, "来源", "来源标记。"),
            "rdid": info(.session, "推荐 ID", "推荐标识。"),
            "share_url": info(.source, "分享链接", "分享来源链接。")
        ],
        keep: [
            "id": info(.other, "内容 ID", "定位内容，保留。"),
            "story_fbid": info(.other, "内容 ID", "定位内容，保留。"),
            "fbid": info(.other, "内容 ID", "定位内容，保留。"),
            "v": info(.other, "视频 ID", "定位视频，保留。"),
            "set": info(.other, "相册 ID", "定位相册，保留。")
        ],
        removePrefixes: [
            ("__cft__", info(.session, "会话令牌", "Facebook 会话令牌。")),
            ("__xts__", info(.session, "会话令牌", "Facebook 会话令牌。"))
        ]
    )

    // MARK: - Reddit

    static let reddit = PlatformRule(
        name: "Reddit",
        suffixes: ["reddit.com", "redd.it"],
        remove: [
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "correlation_id": info(.session, "关联 ID", "这次访问的关联标识。"),
            "ref": info(.source, "来源", "来源标记。"),
            "ref_source": info(.source, "来源", "来源标记。"),
            "rdt": info(.ad, "广告点击 ID", "Reddit 广告点击标识。"),
            "rdt_cid": info(.ad, "广告创意 ID", "Reddit 广告创意标识。"),
            "euid": info(.session, "访客 ID", "访客标识。")
        ],
        keep: [
            "sort": info(.other, "排序", "评论排序，保留。"),
            "t": info(.other, "时间范围", "时间范围，保留。"),
            "after": info(.other, "分页", "分页标记，保留。"),
            "before": info(.other, "分页", "分页标记，保留。"),
            "count": info(.other, "数量", "数量，保留。"),
            "limit": info(.other, "数量", "数量，保留。"),
            "context": info(.other, "上下文", "评论上下文，保留。")
        ]
    )

    // MARK: - LinkedIn

    static let linkedin = PlatformRule(
        name: "LinkedIn",
        suffixes: ["linkedin.com", "lnkd.in"],
        remove: [
            "trk": info(.ad, "追踪参数", "LinkedIn 追踪参数。"),
            "trackingId": info(.ad, "追踪 ID", "LinkedIn 追踪标识。"),
            "lipi": info(.ad, "广告点击 ID", "LinkedIn 广告点击标识。"),
            "lici": info(.ad, "广告创意 ID", "LinkedIn 广告创意标识。"),
            "midToken": info(.session, "会员令牌", "会员会话令牌。"),
            "midSig": info(.session, "会员签名", "会员会话签名。"),
            "eid": info(.session, "活动 ID", "活动标识。"),
            "refId": info(.source, "来源 ID", "来源标识。"),
            "refid": info(.source, "来源 ID", "来源标识。")
        ],
        keep: [
            "currentJobId": info(.other, "职位 ID", "定位职位，保留。"),
            "keywords": info(.other, "搜索词", "搜索词，保留。"),
            "geoId": info(.other, "地区 ID", "地区筛选，保留。"),
            "f_TPR": info(.other, "时间范围", "时间范围，保留。"),
            "position": info(.other, "位置", "列表位置，保留。"),
            "pageNum": info(.other, "页码", "页码，保留。"),
            "otpToken": info(.token, "一次性令牌", "部分链接需要它才能打开，保留。")
        ]
    )

    // MARK: - Pinterest

    static let pinterest = PlatformRule(
        name: "Pinterest",
        suffixes: ["pinterest.com", "pin.it"],
        remove: [
            "sender": info(.source, "来源", "分享来源。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "nic": info(.ad, "广告点击 ID", "Pinterest 广告点击标识。"),
            "nic_v2": info(.ad, "广告点击 ID", "Pinterest 广告点击标识。")
        ],
        keep: [
            "pin": info(.other, "Pin ID", "定位 Pin，保留。"),
            "id": info(.other, "Pin ID", "定位 Pin，保留。"),
            "invite_code": info(.token, "邀请码", "邀请链接需要它才能生效，保留。")
        ]
    )

    // MARK: - Snapchat

    static let snapchat = PlatformRule(
        name: "Snapchat",
        suffixes: ["snapchat.com"],
        remove: [
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。"),
            "sid": info(.session, "会话 ID", "会话标识。"),
            "cid": info(.session, "客户端 ID", "客户端标识。")
        ],
        keep: [
            "id": info(.other, "内容 ID", "定位内容，保留。")
        ]
    )

    // MARK: - Telegram

    static let telegram = PlatformRule(
        name: "Telegram",
        suffixes: ["t.me", "telegram.me"],
        remove: [
            "start": info(.source, "推荐参数", "推荐来源载荷。"),
            "startgroup": info(.source, "推荐参数", "群组推荐来源载荷。"),
            "tgaddr": info(.source, "来源", "来源地址。")
        ],
        keep: [
            "single": info(.other, "单条模式", "嵌入单条消息，保留。"),
            "embed": info(.other, "嵌入模式", "嵌入模式，保留。"),
            "domain": info(.other, "域名", "嵌入域名，保留。"),
            "set": info(.other, "贴纸集", "贴纸集，保留。")
        ]
    )

    // MARK: - Threads

    static let threads = PlatformRule(
        name: "Threads",
        suffixes: ["threads.net", "threads.com"],
        remove: [
            "xmt": info(.source, "来源", "Threads 来源参数。"),
            "slof": info(.source, "来源", "Threads 来源参数。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。")
        ],
        keep: [
            "id": info(.other, "帖子 ID", "定位帖子，保留。")
        ]
    )

    // MARK: - Twitch

    static let twitch = PlatformRule(
        name: "Twitch",
        suffixes: ["twitch.tv"],
        remove: [
            "tt_content": info(.ad, "广告内容", "Twitch 广告内容标识。"),
            "tt_medium": info(.ad, "广告渠道", "Twitch 广告渠道标识。"),
            "tt_email": info(.ad, "邮件广告", "Twitch 邮件广告标识。"),
            "ref": info(.source, "来源", "来源标记。"),
            "referrer": info(.referrer, "引荐来源", "引荐页面。")
        ],
        keep: [
            "channel": info(.other, "频道", "频道名，保留。"),
            "video": info(.other, "视频 ID", "定位视频，保留。"),
            "clip": info(.other, "片段 ID", "定位片段，保留。"),
            "t": info(.other, "播放位置", "播放位置，保留。")
        ]
    )

    // MARK: - SoundCloud

    static let soundcloud = PlatformRule(
        name: "SoundCloud",
        suffixes: ["soundcloud.com"],
        remove: [
            "si": info(.session, "分享令牌", "SoundCloud 分享追踪令牌。"),
            "ref": info(.source, "来源", "来源标记。"),
            "shared": info(.source, "分享", "分享标记。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。")
        ],
        keep: [
            "in": info(.other, "播放列表", "播放列表，保留。"),
            "t": info(.other, "播放位置", "播放位置，保留。")
        ]
    )

    // MARK: - Apple Music

    static let appleMusic = PlatformRule(
        name: "Apple Music",
        suffixes: ["music.apple.com"],
        remove: [
            "itscg": info(.ad, "广告来源", "Apple 广告来源标识。"),
            "itsct": info(.ad, "广告内容", "Apple 广告内容标识。"),
            "ign-itscg": info(.ad, "广告来源", "Apple 广告来源标识。"),
            "ign-itsct": info(.ad, "广告内容", "Apple 广告内容标识。"),
            "at": info(.ad, "广告令牌", "Apple 广告令牌。"),
            "ct": info(.ad, "广告内容", "Apple 广告内容标识。"),
            "uo": info(.source, "来源", "Apple 来源标识。"),
            "mt": info(.source, "来源", "Apple 来源标识。")
        ],
        keep: [
            "i": info(.other, "歌曲 ID", "定位歌曲，保留。"),
            "l": info(.other, "语言", "界面语言，保留。"),
            "ls": info(.other, "链接类型", "链接类型，保留。"),
            "v": info(.other, "视频 ID", "定位视频，保留。")
        ]
    )

    // MARK: - eBay

    static let ebay = PlatformRule(
        name: "eBay",
        suffixes: ["ebay.com", "ebay.co.uk", "ebay.de", "ebay.com.au", "ebay.ca", "ebay.fr", "ebay.it", "ebay.es", "ebay.com.hk", "ebay.com.sg"],
        remove: [
            "_trkparms": info(.ad, "追踪参数", "eBay 追踪参数。"),
            "_trksid": info(.ad, "追踪 ID", "eBay 追踪标识。"),
            "mkcid": info(.ad, "营销渠道", "营销渠道标识。"),
            "mkrid": info(.ad, "营销区域", "营销区域标识。"),
            "campid": info(.ad, "活动 ID", "广告活动标识。"),
            "toolid": info(.ad, "工具 ID", "广告工具标识。"),
            "customid": info(.ad, "自定义 ID", "广告自定义标识。"),
            "mkevt": info(.ad, "营销事件", "营销事件标识。"),
            "siteid": info(.source, "站点 ID", "站点标识。"),
            "amdata": info(.ad, "广告数据", "广告数据。"),
            "ul_ref": info(.source, "来源", "来源标识。"),
            "_from": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "_nkw": info(.other, "搜索词", "搜索词，保留。"),
            "_sacat": info(.other, "分类", "分类，保留。"),
            "_udlo": info(.other, "最低价", "最低价，保留。"),
            "_udhi": info(.other, "最高价", "最高价，保留。"),
            "epid": info(.other, "商品 ID", "商品标识，保留。"),
            "hash": info(.token, "内容哈希", "商品定位哈希，保留。"),
            "roken": info(.token, "会话令牌", "部分链接需要它才能打开，保留。")
        ]
    )

    // MARK: - AliExpress

    static let aliexpress = PlatformRule(
        name: "AliExpress",
        suffixes: ["aliexpress.com", "aliexpress.us", "aliexpress.ru"],
        remove: [
            "spm": info(.referrer, "页面链路", "阿里系页面埋点。"),
            "scm": info(.referrer, "来源链路", "阿里系来源埋点。"),
            "aff_platform": info(.ad, "推广平台", "联盟推广平台。"),
            "aff_trace_key": info(.ad, "推广追踪", "联盟推广追踪标识。"),
            "aff_short_key": info(.ad, "推广短链", "联盟推广短链标识。"),
            "aff_fcid": info(.ad, "推广点击 ID", "联盟推广点击标识。"),
            "aff_fsk": info(.ad, "推广短键", "联盟推广短键。"),
            "aff_rid": info(.ad, "推广 ID", "联盟推广标识。"),
            "terminal_id": info(.source, "终端 ID", "终端标识。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。")
        ],
        keep: [
            "item_id": info(.other, "商品 ID", "定位商品，保留。"),
            "productId": info(.other, "商品 ID", "定位商品，保留。"),
            "sku_id": info(.other, "规格 ID", "定位规格，保留。")
        ],
        removePrefixes: [
            ("aff_", info(.ad, "推广参数", "联盟推广参数。"))
        ]
    )

    // MARK: - Shopee

    static let shopee = PlatformRule(
        name: "Shopee",
        suffixes: ["shopee.com", "shopee.sg", "shopee.com.my", "shopee.co.id", "shopee.ph", "shopee.co.th", "shopee.vn", "shopee.tw", "shopee.com.br", "shopee.com.mx"],
        remove: [
            "smtt": info(.source, "来源", "Shopee 来源标识。"),
            "sp_atk": info(.session, "追踪令牌", "Shopee 追踪令牌。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。")
        ],
        keep: [
            "itemid": info(.other, "商品 ID", "定位商品，保留。"),
            "shopid": info(.other, "店铺 ID", "定位店铺，保留。")
        ]
    )

    // MARK: - Lazada

    static let lazada = PlatformRule(
        name: "Lazada",
        suffixes: ["lazada.com", "lazada.sg", "lazada.com.my", "lazada.co.id", "lazada.com.ph", "lazada.co.th", "lazada.vn"],
        remove: [
            "spm": info(.referrer, "页面链路", "Lazada 页面埋点。"),
            "scm": info(.referrer, "来源链路", "Lazada 来源埋点。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。")
        ],
        keep: [
            "item_id": info(.other, "商品 ID", "定位商品，保留。"),
            "sku_id": info(.other, "规格 ID", "定位规格，保留。")
        ]
    )

    // MARK: - Temu

    static let temu = PlatformRule(
        name: "Temu",
        suffixes: ["temu.com"],
        remove: [
            "_x_share_uid": info(.account, "分享者 ID", "分享者的 Temu 用户 ID。"),
            "_x_share_channel": info(.source, "分享渠道", "分享渠道。"),
            "_x_share_platform": info(.source, "分享平台", "分享平台。"),
            "_x_share_time": info(.time, "分享时间", "分享时间戳。"),
            "_x_share_source": info(.source, "分享来源", "分享来源。"),
            "refer_share_id": info(.session, "推荐分享 ID", "推荐分享标识。"),
            "refer_share_uid": info(.account, "推荐人 ID", "推荐人的用户 ID。"),
            "refer_share_channel": info(.source, "推荐渠道", "推荐渠道。"),
            "refer_share_source": info(.source, "推荐来源", "推荐来源。"),
            "share_uid": info(.account, "分享者 ID", "分享者的用户 ID。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。")
        ],
        keep: [
            "_x_share_token": info(.token, "分享令牌", "部分分享链接需要它才能打开，保留。"),
            "share_token": info(.token, "分享令牌", "部分分享链接需要它才能打开，保留。"),
            "goods_id": info(.other, "商品 ID", "定位商品，保留。")
        ]
    )

    // MARK: - SHEIN

    static let shein = PlatformRule(
        name: "SHEIN",
        suffixes: ["shein.com", "shein.co.uk", "shein.com.au", "shein.de", "shein.fr", "shein.es", "shein.it", "shein.com.mx", "shein.com.br"],
        remove: [
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。"),
            "src_identifier": info(.source, "来源", "来源标识。"),
            "src_module": info(.source, "来源模块", "来源模块。"),
            "src_tab_page_id": info(.session, "页面 ID", "页面标识。")
        ],
        keep: [
            "goods_id": info(.other, "商品 ID", "定位商品，保留。"),
            "sku": info(.other, "规格", "定位规格，保留。")
        ]
    )

    // MARK: - Booking.com

    static let booking = PlatformRule(
        name: "Booking.com",
        suffixes: ["booking.com"],
        remove: [
            "aid": info(.ad, "联盟 ID", "联盟推广标识。"),
            "label": info(.ad, "推广标签", "推广标签。"),
            "sid": info(.session, "会话 ID", "会话标识。"),
            "source": info(.source, "来源", "来源标记。"),
            "ref": info(.source, "来源", "来源标记。"),
            "referrer": info(.referrer, "引荐来源", "引荐页面。")
        ],
        keep: [
            "checkin": info(.other, "入住日期", "入住日期，保留。"),
            "checkout": info(.other, "退房日期", "退房日期，保留。"),
            "group_adults": info(.other, "成人数", "成人数，保留。"),
            "no_rooms": info(.other, "房间数", "房间数，保留。"),
            "group_children": info(.other, "儿童数", "儿童数，保留。"),
            "selected_currency": info(.other, "货币", "货币，保留。"),
            "lang": info(.other, "语言", "语言，保留。"),
            "dest_id": info(.other, "目的地 ID", "目的地，保留。"),
            "dest_type": info(.other, "目的地类型", "目的地类型，保留。")
        ]
    )

    // MARK: - Airbnb

    static let airbnb = PlatformRule(
        name: "Airbnb",
        suffixes: ["airbnb.com", "airbnb.com.hk", "airbnb.co.uk", "airbnb.com.au", "airbnb.ca", "airbnb.fr", "airbnb.de", "airbnb.it", "airbnb.es", "airbnb.jp"],
        remove: [
            "source_impression_id": info(.ad, "曝光 ID", "广告曝光标识。"),
            "previous_page": info(.source, "上一页", "来源页面。"),
            "federated_search_id": info(.session, "搜索 ID", "联合搜索标识。"),
            "ref": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "check_in": info(.other, "入住日期", "入住日期，保留。"),
            "check_out": info(.other, "退房日期", "退房日期，保留。"),
            "adults": info(.other, "成人数", "成人数，保留。"),
            "children": info(.other, "儿童数", "儿童数，保留。"),
            "infants": info(.other, "婴儿数", "婴儿数，保留。"),
            "pets": info(.other, "宠物数", "宠物数，保留。"),
            "modal": info(.other, "弹窗", "弹窗状态，保留。")
        ]
    )

    // MARK: - Trip.com

    static let trip = PlatformRule(
        name: "Trip.com",
        suffixes: ["trip.com", "ctrip.com"],
        remove: [
            "allianceid": info(.ad, "联盟 ID", "联盟推广标识。"),
            "ouid": info(.ad, "联盟用户 ID", "联盟推广用户标识。"),
            "sid": info(.session, "会话 ID", "会话标识。"),
            "trip_sub1": info(.ad, "推广子参数", "推广子参数。"),
            "trip_sub2": info(.ad, "推广子参数", "推广子参数。"),
            "trip_sub3": info(.ad, "推广子参数", "推广子参数。"),
            "trip_sub4": info(.ad, "推广子参数", "推广子参数。"),
            "trip_sub5": info(.ad, "推广子参数", "推广子参数。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。"),
            "share_medium": info(.source, "分享设备", "分享时使用的设备类型。"),
            "share_plat": info(.source, "分享平台", "分享时使用的平台。"),
            "share_session_id": info(.session, "分享会话", "这次分享生成的唯一 ID。"),
            "timestamp": info(.time, "分享时间", "分享发生的 Unix 时间戳。")
        ],
        keep: [
            "hotelId": info(.other, "酒店 ID", "定位酒店，保留。"),
            "cityId": info(.other, "城市 ID", "定位城市，保留。"),
            "checkin": info(.other, "入住日期", "入住日期，保留。"),
            "checkout": info(.other, "退房日期", "退房日期，保留。")
        ]
    )

    // MARK: - Steam

    static let steam = PlatformRule(
        name: "Steam",
        suffixes: ["steampowered.com", "steamcommunity.com"],
        remove: [
            "snr": info(.ad, "促销来源", "Steam 促销来源标识。"),
            "curator_clanid": info(.source, "鉴赏家", "鉴赏家推荐标识。"),
            "curator_listid": info(.source, "鉴赏家列表", "鉴赏家列表标识。"),
            "ref": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "appid": info(.other, "游戏 ID", "定位游戏，保留。"),
            "bundleid": info(.other, "捆绑包 ID", "定位捆绑包，保留。"),
            "cc": info(.other, "货币", "货币，保留。"),
            "l": info(.other, "语言", "语言，保留。")
        ]
    )

    // MARK: - Medium

    static let medium = PlatformRule(
        name: "Medium",
        suffixes: ["medium.com"],
        remove: [
            "source": info(.source, "来源", "来源标记。"),
            "sk": info(.session, "分享令牌", "Medium 分享令牌。"),
            "ref": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "postId": info(.other, "文章 ID", "定位文章，保留。")
        ]
    )

    // MARK: - Vimeo

    static let vimeo = PlatformRule(
        name: "Vimeo",
        suffixes: ["vimeo.com"],
        remove: [
            "share": info(.source, "分享", "分享标记。"),
            "ref": info(.source, "来源", "来源标记。"),
            "fe": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "v": info(.other, "视频 ID", "定位视频，保留。"),
            "t": info(.other, "播放位置", "播放位置，保留。")
        ]
    )

    // MARK: - Quora

    static let quora = PlatformRule(
        name: "Quora",
        suffixes: ["quora.com"],
        remove: [
            "share": info(.source, "分享", "分享标记。"),
            "s": info(.source, "来源", "来源标记。"),
            "ref": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "q": info(.other, "问题", "问题，保留。"),
            "answer": info(.other, "回答 ID", "定位回答，保留。"),
            "topic": info(.other, "话题", "话题，保留。")
        ]
    )

    // MARK: - Tumblr

    static let tumblr = PlatformRule(
        name: "Tumblr",
        suffixes: ["tumblr.com"],
        remove: [
            "source": info(.source, "来源", "来源标记。"),
            "ref": info(.source, "来源", "来源标记。"),
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "share_source": info(.source, "分享来源", "分享来源。")
        ],
        keep: [
            "id": info(.other, "帖子 ID", "定位帖子，保留。")
        ]
    )

    // MARK: - Bluesky

    static let bluesky = PlatformRule(
        name: "Bluesky",
        suffixes: ["bsky.app"],
        remove: [
            "ref_src": info(.source, "来源", "引荐来源。"),
            "ref_url": info(.referrer, "引荐链接", "引荐页面地址。")
        ],
        keep: [
            "handle": info(.other, "账号", "账号名，保留。"),
            "rkey": info(.other, "帖子 ID", "定位帖子，保留。")
        ]
    )

    // MARK: - Apple App Store

    static let appleAppStore = PlatformRule(
        name: "Apple App Store",
        suffixes: ["apps.apple.com", "podcasts.apple.com"],
        remove: [
            "pt": info(.ad, "推广方 ID", "Apple 推广方标识。"),
            "ct": info(.ad, "活动标识", "Apple 广告活动标识。"),
            "mt": info(.source, "媒体类型", "Apple 来源类型参数。"),
            "itscg": info(.ad, "广告来源", "Apple 广告来源标识。"),
            "itsct": info(.ad, "广告内容", "Apple 广告内容标识。"),
            "ign-itscg": info(.ad, "广告来源", "Apple 广告来源标识。"),
            "ign-itsct": info(.ad, "广告内容", "Apple 广告内容标识。"),
            "at": info(.ad, "广告令牌", "Apple 广告令牌。"),
            "uo": info(.source, "来源", "Apple 来源标识。")
        ],
        keep: [
            "id": info(.other, "应用 ID", "定位应用或播客，保留。"),
            "l": info(.other, "语言", "界面语言，保留。"),
            "i": info(.other, "单集 ID", "定位单集，保留。"),
            "platform": info(.other, "平台", "展示平台，保留。")
        ]
    )

    // MARK: - GitHub

    static let github = PlatformRule(
        name: "GitHub",
        suffixes: ["github.com"],
        remove: [
            "ref": info(.source, "来源", "GitHub 推荐或来源标记。")
        ],
        keep: [
            "tab": info(.other, "标签页", "页面标签，保留。"),
            "q": info(.other, "搜索词", "搜索词，保留。"),
            "page": info(.other, "页码", "分页页码，保留。"),
            "l": info(.other, "语言", "语言筛选，保留。"),
            "type": info(.other, "类型", "筛选类型，保留。"),
            "s": info(.other, "排序", "排序方式，保留。"),
            "o": info(.other, "顺序", "排序顺序，保留。"),
            "diff": info(.other, "对比模式", "代码对比视图，保留。"),
            "w": info(.other, "空白字符", "空白字符差异显示，保留。")
        ]
    )

    // MARK: - Substack

    static let substack = PlatformRule(
        name: "Substack",
        suffixes: ["substack.com"],
        remove: [
            "r": info(.referrer, "推荐人 ID", "Substack 推荐或分享来源标记。"),
            "triedRedirect": info(.source, "跳转标记", "Substack 跳转标记。"),
            "showWelcomeOnShare": info(.source, "分享弹窗", "分享欢迎页标记。"),
            "open": info(.source, "打开方式", "Substack 打开方式参数。"),
            "publication_id": info(.source, "专栏来源", "Substack 专栏来源标识。")
        ],
        keep: [
            "post_id": info(.other, "文章 ID", "定位文章，保留。")
        ]
    )

    // MARK: - Discord

    static let discord = PlatformRule(
        name: "Discord",
        suffixes: ["discord.com", "discord.gg"],
        remove: [
            "event": info(.source, "来源事件", "Discord 链接来源事件。"),
            "ref": info(.source, "来源", "来源标记。"),
            "source": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "invite": info(.token, "邀请码", "邀请参数，保留。")
        ]
    )

    // MARK: - Netflix

    static let netflix = PlatformRule(
        name: "Netflix",
        suffixes: ["netflix.com"],
        remove: [
            "trackId": info(.referrer, "推荐链路", "Netflix 推荐位追踪标识。"),
            "tctx": info(.session, "推荐上下文", "Netflix 推荐上下文追踪参数。"),
            "trkid": info(.referrer, "推荐链路", "Netflix 推荐位追踪标识。"),
            "s": info(.source, "来源", "分享来源。"),
            "source": info(.source, "来源", "分享来源。"),
            "clip": info(.source, "片段来源", "分享片段标识。")
        ],
        keep: [
            "jbv": info(.other, "剧集 ID", "定位影片或剧集，保留。"),
            "q": info(.other, "搜索词", "搜索词，保留。"),
            "t": info(.other, "播放位置", "播放位置，保留。")
        ]
    )

    // MARK: - Notion

    static let notion = PlatformRule(
        name: "Notion",
        suffixes: ["notion.so", "notion.site"],
        remove: [
            "pvs": info(.source, "页面来源", "Notion 页面查看来源参数。"),
            "source": info(.source, "来源", "分享来源。"),
            "ref": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "v": info(.other, "视图", "数据库视图，保留。"),
            "p": info(.other, "页面 ID", "定位侧边预览页面，保留。"),
            "pm": info(.other, "打开方式", "页面打开方式，保留。")
        ]
    )

    // MARK: - Figma

    static let figma = PlatformRule(
        name: "Figma",
        suffixes: ["figma.com"],
        remove: [
            "share_id": info(.session, "分享 ID", "这次分享的标识。"),
            "source": info(.source, "来源", "分享来源。"),
            "ref": info(.source, "来源", "来源标记。"),
            "fuid": info(.account, "用户 ID", "分享者的 Figma 用户 ID。")
        ],
        keep: [
            "t": info(.token, "访问令牌", "Figma 文件访问或版本令牌，保留。"),
            "node-id": info(.other, "节点 ID", "定位画布节点，保留。"),
            "page-id": info(.other, "页面 ID", "定位页面，保留。"),
            "mode": info(.other, "模式", "视图模式，保留。"),
            "scaling": info(.other, "缩放", "原型缩放方式，保留。"),
            "starting-point-node-id": info(.other, "起点节点", "原型起点节点，保留。")
        ]
    )

    // MARK: - YouTube Music

    static let youtubeMusic = PlatformRule(
        name: "YouTube Music",
        suffixes: ["music.youtube.com"],
        remove: [
            "si": info(.session, "分享令牌", "YouTube Music 分享追踪令牌。"),
            "feature": info(.source, "来源", "分享或推荐来源标记。"),
            "pp": info(.other, "分享参数", "分享时附带的编码参数。"),
            "kw": info(.source, "来源标记", "YouTube 来源标记。"),
            "app": info(.source, "应用类型", "打开链接时的应用类型。")
        ],
        keep: [
            "v": info(.other, "歌曲 ID", "定位歌曲或视频，保留。"),
            "list": info(.other, "播放列表", "播放列表 ID，保留。"),
            "index": info(.other, "列表序号", "播放列表中的序号，保留。"),
            "t": info(.other, "播放位置", "播放位置，保留。"),
            "hl": info(.other, "界面语言", "界面语言，保留。")
        ]
    )

    // MARK: - Bing Search

    static let bingSearch = PlatformRule(
        name: "Bing Search",
        suffixes: ["bing.com", "cn.bing.com"],
        remove: [
            "cvid": info(.session, "会话 ID", "Bing 搜索会话标识。"),
            "qs": info(.source, "查询来源", "Bing 搜索建议来源参数。"),
            "pq": info(.source, "原始查询", "输入法或历史查询前缀。"),
            "sc": info(.source, "建议计数", "搜索建议内部参数。"),
            "sp": info(.source, "建议位置", "搜索建议选中位置。"),
            "ghc": info(.source, "来源", "Bing 搜索内部标记。"),
            "lq": info(.source, "历史查询", "上次搜索词。"),
            "sk": info(.source, "搜索键", "Bing 搜索内部参数。"),
            "pc": info(.source, "合作伙伴代码", "Bing 搜索入口渠道代码。")
        ],
        keep: [
            "q": info(.other, "搜索词", "搜索词，保留。"),
            "first": info(.other, "结果页码", "分页起始位置，保留。"),
            "FORM": info(.other, "搜索类型", "Bing 搜索类型标记，保留。"),
            "setlang": info(.other, "语言", "界面语言，保留。")
        ]
    )

    // MARK: - Yahoo

    static let yahoo = PlatformRule(
        name: "Yahoo",
        suffixes: ["yahoo.com"],
        remove: [
            "guccounter": info(.session, "跳转计数", "Yahoo 跳转追踪计数器。"),
            "guce_referrer": info(.referrer, "引荐来源", "Yahoo 引荐来源页面。"),
            "guce_referrer_sig": info(.session, "引荐签名", "Yahoo 引荐来源签名。"),
            "fr": info(.source, "来源", "Yahoo 搜索来源标记。"),
            "fr2": info(.source, "来源", "Yahoo 搜索来源标记。"),
            "_guc_consent_skip": info(.source, "同意标记", "Yahoo 跳转标记。"),
            "soc_src": info(.source, "分享来源", "社交分享来源。"),
            "soc_trk": info(.source, "分享渠道", "社交分享渠道。")
        ],
        keep: [
            "p": info(.other, "搜索词", "搜索词，保留。"),
            "b": info(.other, "结果页码", "分页起始位置，保留。")
        ]
    )

    // MARK: - Walmart

    static let walmart = PlatformRule(
        name: "Walmart",
        suffixes: ["walmart.com"],
        remove: [
            "athbdg": info(.ad, "推广标签", "Walmart 徽章推广参数。"),
            "athcpid": info(.ad, "推广位 ID", "Walmart 推广位置标识。"),
            "athpgid": info(.referrer, "页面 ID", "Walmart 页面标识。"),
            "athznid": info(.referrer, "区域 ID", "Walmart 页面区域标识。"),
            "athmtid": info(.ad, "模块 ID", "Walmart 推荐模块标识。"),
            "athena": info(.session, "推荐参数", "Walmart 推荐追踪开关。"),
            "clickid": info(.ad, "广告点击 ID", "Walmart 联盟点击标识。"),
            "irgwc": info(.ad, "联盟参数", "Impact 联盟推广标记。"),
            "sourceid": info(.source, "来源", "来源标识。"),
            "veh": info(.source, "渠道", "渠道标识。"),
            "wmlspartner": info(.ad, "合作伙伴", "Walmart 联盟合作伙伴。"),
            "adid": info(.ad, "广告 ID", "广告标识。"),
            "wl0": info(.ad, "广告参数", "广告追踪参数。")
        ],
        keep: [
            "q": info(.other, "搜索词", "搜索词，保留。"),
            "page": info(.other, "页码", "分页页码，保留。"),
            "sort": info(.other, "排序", "排序方式，保留。"),
            "selected": info(.other, "选中规格", "选中规格，保留。")
        ]
    )

    // MARK: - Best Buy

    static let bestBuy = PlatformRule(
        name: "Best Buy",
        suffixes: ["bestbuy.com"],
        remove: [
            "ref": info(.source, "来源", "来源标记。"),
            "loc": info(.source, "位置", "页面来源位置。"),
            "acampID": info(.ad, "活动 ID", "广告活动标识。"),
            "irclickid": info(.ad, "广告点击 ID", "联盟点击标识。"),
            "irgwc": info(.ad, "联盟参数", "联盟推广标记。"),
            "mpid": info(.ad, "媒体伙伴 ID", "联盟媒体伙伴标识。"),
            "ar": info(.source, "来源", "来源标记。"),
            "intl": info(.source, "地区跳转", "国际站点跳转参数。")
        ],
        keep: [
            "skuId": info(.other, "商品 ID", "定位商品，保留。"),
            "st": info(.other, "搜索词", "搜索词，保留。"),
            "cp": info(.other, "页码", "分页页码，保留。")
        ]
    )

    // MARK: - Product Hunt

    static let productHunt = PlatformRule(
        name: "Product Hunt",
        suffixes: ["producthunt.com"],
        remove: [
            "ref": info(.source, "来源", "Product Hunt 来源标记。"),
            "bc": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "q": info(.other, "搜索词", "搜索词，保留。"),
            "comment": info(.other, "评论 ID", "定位评论，保留。")
        ]
    )

    // MARK: - Stack Exchange

    static let stackExchange = PlatformRule(
        name: "Stack Exchange",
        suffixes: ["stackoverflow.com", "stackexchange.com", "superuser.com", "serverfault.com", "askubuntu.com"],
        remove: [
            "rq": info(.referrer, "关联推荐", "从相关问题跳转过来的标记。"),
            "s": info(.source, "来源", "分享或搜索来源标记。"),
            "source": info(.source, "来源", "来源标记。"),
            "ref": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "q": info(.other, "搜索词", "搜索词，保留。"),
            "tab": info(.other, "标签页", "页面标签，保留。"),
            "page": info(.other, "页码", "分页页码，保留。"),
            "sort": info(.other, "排序", "排序方式，保留。"),
            "answertab": info(.other, "排序", "回答排序方式，保留。"),
            "noredirect": info(.other, "不跳转", "保留原问题页面，保留。")
        ]
    )

    // MARK: - Wikipedia

    static let wikipedia = PlatformRule(
        name: "Wikipedia",
        suffixes: ["wikipedia.org"],
        remove: [
            "wprov": info(.source, "来源", "Wikipedia 来源与搜索入口标记。"),
            "ref": info(.source, "来源", "来源标记。"),
            "source": info(.source, "来源", "来源标记。")
        ],
        keep: [
            "search": info(.other, "搜索词", "搜索词，保留。"),
            "title": info(.other, "条目", "定位条目，保留。"),
            "oldid": info(.other, "版本 ID", "定位历史版本，保留。"),
            "diff": info(.other, "对比版本", "版本对比参数，保留。"),
            "uselang": info(.other, "语言", "界面语言，保留。")
        ]
    )
}
