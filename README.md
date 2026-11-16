# 净链 Clean Link

粘贴一条分享链接，看看平台能反查到什么，再复制清理后的版本。

## 做什么

- 从分享文本里自动提取链接。
- 标出平台写入的追踪参数：设备 ID、账号 ID、分享会话、来源、时间、推荐链路、广告点击 ID 等。
- 默认移除已知追踪参数，保留内容定位参数和访问令牌，避免链接打不开。
- 每个参数都能单独保留或移除，清理后的链接可复制或分享。
- 全部在本机解析，不联网、不保存链接。

## 自动清理剪贴板

打开或回到前台时，如果剪贴板里有链接，App 会提取、清理并复制清理后的链接。可在「判定依据 → 行为」里关闭。iOS 首次会询问是否允许粘贴。

## 布局

常规宽度（例如 iPhone Duo 展开）使用双栏：左侧输入和摘要，右侧清理结果、暴露项和参数。折叠或窄屏时回到单栏。

## 规则范围

覆盖国内外 51 个平台，包括：

- 国内：Bilibili、小红书、抖音、快手、微博、知乎、今日头条、百度、豆瓣、虎扑、什么值得买、淘宝 / 天猫、京东、拼多多、美团、大众点评、微信公众号。
- 国际：YouTube、X、Instagram、Threads、Facebook、Reddit、LinkedIn、Pinterest、Snapchat、Telegram、TikTok、Twitch、SoundCloud、Spotify、Apple Music、Amazon、eBay、AliExpress、Shopee、Lazada、Temu、SHEIN、Booking.com、Airbnb、Trip.com、Steam、Medium、Vimeo、Quora、Tumblr、Bluesky、Google 搜索。
- 通用：`utm_*`、`gclid`、`fbclid`、`msclkid`、`ttclid`、`twclid` 等广告参数。

不认识的参数默认保留。`xsec_token`、`xsec_source`、`p`、`t`、`list` 等内容定位或访问令牌默认保留。

## 语言

界面支持 English、简体中文、香港繁体中文。跟随系统语言，也可在系统设置里单独为 App 指定。

## 构建

```bash
xcodegen generate
xcodebuild -project CleanLink.xcodeproj -scheme CleanLink \
  -destination 'platform=iOS Simulator,name=iPhone 18 Pro' \
  -derivedDataPath build build
```

## 未包含

- 分享扩展（Share Extension）。
- 链接历史记录。
- 联网校验短链跳转。

## 图标

图标包含浅色、深色和 tinted 三种变体，适配 iPhone 的图标外观；界面用自适应布局，支持横竖屏，折叠/展开按宽度自动调整。

## 性能与体积

Release 构建使用 `-Osize` 和 space 资源优化。单次解析约 0.6 ms；Release 设备包约 1.5 MB，压缩后约 320 KB。

```bash
python3 scripts/generate_icon.py
```
