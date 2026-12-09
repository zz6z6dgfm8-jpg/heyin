# 和音 · PWA（已把语音包拆出主文件）

原来那份 158.9 MB 的 `index.html`，空间几乎全被一行 `window.NANAMI_CLIPS` 占了：
**24,456 条词条的 base64 M4A 语音，单行 155.31 MB**。现在它被拆成 24,456 个独立
`.m4a`，主页缩到 **4.44 MB**，语音改成"播到哪个词才拉哪个文件"。

## 目录

| 文件 / 目录 | 作用 |
| --- | --- |
| `index.html` | 应用本体，**4.44 MB**（原 158.9 MB），逻辑与原来一致 |
| `audio/000 … audio/048/` | 24,456 个词条音频，共 115.89 MB，按 `序号//500` 分 49 个目录 |
| `manifest.json` | 主屏幕命名、图标、`display: standalone` |
| `icon-120/152/167/180/192/512/1024.png` | iOS 各机型图标 |
| `sw.js` | 离线缓存：应用外壳必缓存，语音"用过即缓存" |
| `serve.py` | 本地/局域网测试服务 |
| `.nojekyll` | 告诉 GitHub Pages 不要跑 Jekyll（否则构建变慢、部分文件被吞） |
| `部署到GitHub-Pages.md` | 从装 Git 到添加到主屏幕的完整流程，含踩坑对照 |
| `一键推送到GitHub.ps1` | 自动初始化仓库、分批提交 2.4 万个音频并推送 |

## 改了什么（只动了两处）

1. `window.NANAMI_CLIPS = {…}` 那一行 → 换成一张极小的 `NANAMI_CLIP_FILES` 映射
   （词条 → 序号），路径由序号推导：`audio/{序号/500 三位}/{序号五位}.m4a`。
2. `playNatural()` 开头加了一个分支：拿不到内存里的 base64 时，先 `fetch` 对应的
   `.m4a`，转回 base64 塞进缓存，**再调用同一个 `playNatural` 走原来的播放逻辑**。

原来的三种播放路径（iOS 的 `data:audio/mp4;base64`、Blob URL、Web Audio `decodeAudioBuffer`）
一个字都没改，所以兼容性和回退链跟以前完全一样；拉取失败会走原有的 `onFail`，回退系统日语 TTS。

已做的验证：整段 1.13 MB 主脚本 `node --check` 通过；真实 HTTP 拉取 24,456 个文件中的抽样，
字节与原 base64 解码结果逐字节一致；`requestClip` 命中缓存时同步返回。

## 部署

现在主页只有 4.44 MB，**普通静态托管就能直接放了**（GitHub Pages 的单文件 100 MB 限制也不再是问题），
难点只剩"24,456 个小文件怎么传上去"——网页拖拽上传不现实，用命令行：

```bash
rsync -av --progress ./ user@服务器:/var/www/heyin/
# 或
git add . && git commit -m "split audio" && git push
```

nginx 最小配置：

```nginx
location / {
    root /var/www/heyin;
    index index.html;
}
location /audio/ {
    root /var/www/heyin;
    expires 30d;          # 音频是静态的，让它躺在浏览器缓存里
}
```

放好之后 iPhone Safari 打开 `https://你的域名/index.html` → 分享 → **添加到主屏幕**。

## 和单文件版相比，唯一的代价

- **离线不再"一次性全量"**：应用外壳（4.44 MB）首次打开就进缓存，之后断网也能开；
  但**语音只有点过、播放过的那些**会被 `sw.js` 缓存下来。想整本离线，第一次打开后
  挨个词听一遍不现实，建议直接装 IPA 版本（音频在 App 包里，天然全量离线）。
- 首次点某个词时会多一次网络往返（本地几毫秒，公网几十毫秒），之后走内存缓存。

## 本地先看一眼

```bash
python serve.py        # 或 python serve.py 8080
```

终端会打印局域网地址，iPhone 连同一 WiFi 打开即可。

## 注意

- 学习进度仍存在 `localStorage`，绑定 origin：**换域名 = 换一套进度**，正式用之前把域名定死。
- 文件名是纯数字序号（不是日文），避免 URL 编码和同名覆盖问题；词条到序号的对应关系
  内嵌在 `index.html` 里，不要手动改名或挪目录，否则路径推导会失配。
- 目录结构别拍平：`audio/000/00000.m4a` 里的两位都是推导出来的，改层级即失效。
