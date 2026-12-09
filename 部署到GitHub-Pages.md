# 用 GitHub Pages 部署「和音」（Windows，全程不需要 Mac）

GitHub Pages 就是给静态目录准备的：你这个包正好是 `index.html` + 图标 + 24,456 个音频，
每个文件都远小于 GitHub 的 100 MB 单文件上限，**总 116 MB**，完全够用。

前提：仓库必须是 **Public**（免费账号的 Pages 只能从公开仓库发布）。

---

## 第 0 步：装 Git（你这台机器还没装）

```powershell
winget install --id Git.Git -e --source winget
```

装完**关掉终端重开一次**（PATH 才会生效），然后 `git --version` 应该能输出版本号。

---

## 第 1 步：在 GitHub 建空仓库

1. 打开 github.com → 右上角 **+** → **New repository**
2. Repository name 填短一点，比如 `heyin`（它直接决定网址：`https://你的用户名.github.io/heyin/`）
3. 选 **Public**
4. **不要**勾 "Add a README file"、"Add .gitignore"、"Choose a license"（保持空仓库，否则后面会冲突）
5. Create repository

---

## 第 2 步：把本地目录推上去

24,456 个文件，**必须用命令行**，网页拖拽上传一次只能 100 个，不现实。

```powershell
cd "解压后的 Heyin-PWA 目录路径"

git init
git config core.autocrlf false          # 避免 Windows 换行符把 .sh/.js 改坏
git config http.postBuffer 524288000   # 116 MB 的推送包，默认缓冲不够会报 RPC failed

git add --all
git commit -m "和音 PWA：4.4MB 页面 + 24,456 条语音"

git branch -M main
git remote add origin https://github.com/你的用户名/heyin.git
git push -u origin main
```

`git add` 这步处理 2 万多个小文件，**要 1～3 分钟**，进度条不动是正常的。

**push 时会弹认证**：GitHub 早就不接受账号密码了，要用 Personal Access Token：

- GitHub → 右上角头像 → **Settings** → 最底下 **Developer settings**
- → **Personal access tokens** → **Tokens (classic)** → **Generate new token (classic)**
- Note 随便写，Expiration 选 90 天，勾选 **`repo`** 这一项 → Generate
- 复制那串 `ghp_...`，在终端提示 `Password for 'https://github.com':` 时**粘它**（不是你的登录密码）

推送中途断了（国内网络常见）就直接再执行一次 `git push -u origin main`，
已经传上去的对象不会重传。

### 想更稳：分批提交

```powershell
git add index.html manifest.json sw.js serve.py README.md .nojekyll *.png
git commit -m "页面与图标"

foreach ($b in 0..48) {
  git add ("audio/{0:D3}" -f $b)
  if ((($b + 1) % 8) -eq 0) { git commit -m "audio batch $b" ; git push }
}
git add --all; git commit -m "audio rest"
git push -u origin main
```

也可以直接双击包里的 `一键推送到GitHub.ps1`，它会检查 Git、初始化、分批提交再推送，
只需要你输入用户名和仓库名。

---

## 第 3 步：打开 Pages

仓库页面 → **Settings** → 左侧 **Pages**

- **Source** 选 `Deploy from a branch`
- **Branch** 选 `main`，目录选 `/ (root)` → **Save**

等 2～10 分钟（首次要处理 2 万多个文件，比普通站点慢）。刷新这个页面，顶部会出现
`Your site is live at https://你的用户名.github.io/heyin/`。

`Heyin-PWA` 目录里的 `.nojekyll` 已经在包里了——它告诉 Pages 别跑 Jekyll，
否则带下划线的文件会被吞、构建也慢。

---

## 第 4 步：iPhone 装到主屏幕

1. Safari 打开 `https://你的用户名.github.io/heyin/`
2. 底部**分享**按钮 → **添加到主屏幕** → 命名「和音」→ 添加
3. 桌面出现蓝色玻璃「あ」图标，点开是全屏、无地址栏

首次打开要下 4.4 MB 页面，会短暂白屏，正常。

---

## 上线后自查

| 检查项 | 怎么做 |
| --- | --- |
| 页面能开 | 打开 `https://.../heyin/index.html` 有界面 |
| 音频能响 | 点任意一个词条，应该出声；没声说明 `audio/` 没推全 |
| 文件数对不对 | 仓库根目录 `(git ls-files audio).Count` 应为 **24456** |
| 断网能用 | 首次加载后关飞行模式，界面仍能打开（语音只有听过的才有缓存） |

---

## 踩坑对照

- **打开是 README 或文件列表**：`index.html` 没在仓库根目录，或 Pages 的 Branch 目录选错了
- **404**：Pages 还没构建完，或者你访问的是 `.../heyin` 少了斜杠，加 `/` 再试
- **推送报 `RPC failed; HTTP 413` 或提前断开**：执行上面那条 `http.postBuffer`，或改走分批推送
- **报 `File ... exceeds 100.00 MB`**：说明你推的是旧的单文件版（158.9 MB），不是这个拆分版
- **页面出来了但点词没声音**：`audio/` 目录没推上去，或目录层级被拍平了（路径是按
  `audio/{序号/500}/{序号}.m4a` 推导的，**不能改名、不能改层级**）
- **添加主屏幕后图标是截图**：Safari 没读到 `apple-touch-icon`，确认 7 张 `icon-*.png` 都传上去了

---

## 三件需要你知道的事

1. **公开仓库意味着语音也公开**。这些 m4a 是 Edge TTS 合成的，个人学习无所谓，
   要公开分发请自行确认授权。
2. **学习进度绑定 origin** `https://你的用户名.github.io`。**改仓库名 = 改网址 = 进度清零**，
   名字定好再开始用。同一个账号下的其它 Pages 站点共用这个 origin 的 localStorage 命名空间。
3. 免费额度：仓库建议 < 1 GB（现在 116 MB），流量软上限 100 GB/月，
   单条语音 3 KB 左右，够用到远远超出日常使用。
