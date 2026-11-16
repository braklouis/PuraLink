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
}
