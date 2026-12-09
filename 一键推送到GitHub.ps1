# 一键把 Heyin-PWA 推到 GitHub（Windows PowerShell）
#
# 用法：在本目录里右键 -> "使用 PowerShell 运行"，或在终端里：
#   .\一键推送到GitHub.ps1 -User 你的用户名 -Repo heyin
#
# 它会做：检查 Git -> 初始化仓库 -> 分批提交 24,456 个音频（每 8 个目录推一次，
# 断线只会丢一小段）-> 推送。认证按提示粘 Personal Access Token。

param(
    [Parameter(Mandatory = $true)][string]$User,
    [Parameter(Mandatory = $true)][string]$Repo
)

$ErrorActionPreference = 'Stop'

if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Write-Host "未检测到 Git。先运行：" -ForegroundColor Yellow
    Write-Host "  winget install --id Git.Git -e --source winget" -ForegroundColor Cyan
    Write-Host "装完关掉终端重开一次，再执行本脚本。" -ForegroundColor Yellow
    exit 1
}

Set-Location $PSScriptRoot

if (-not (Test-Path .git)) {
    Write-Host "==> 初始化仓库"
    git init | Out-Null
}
git config core.autocrlf false
git config http.postBuffer 524288000
git config core.quotepath false

$url = "https://github.com/$User/$Repo.git"
$remotes = git remote 2>$null
if ($remotes -match 'origin') { git remote set-url origin $url } else { git remote add origin $url }
git branch -M main

Write-Host "==> 提交页面、图标与脚本"
git add index.html manifest.json sw.js serve.py README.md 部署到GitHub-Pages.md .nojekyll 2>$null
git add -- *.png 2>$null
git commit -m "页面、图标与配置" 2>$null
if ($LASTEXITCODE -ne 0) { Write-Host "    （无新变更，跳过）" }

Write-Host "==> 分批提交音频（共 49 个目录，每 8 个推一次）"
foreach ($b in 0..48) {
    $dir = "audio/{0:D3}" -f $b
    if (Test-Path $dir) { git add $dir }
    if ((($b + 1) % 8) -eq 0 -or $b -eq 48) {
        git commit -m ("audio {0:D3}" -f $b) 2>$null
        if ($LASTEXITCODE -eq 0) {
            Write-Host "    推送 $dir"
            git push -u origin main
        }
    }
}

Write-Host "==> 收尾"
git add --all
git commit -m "音频剩余" 2>$null
git push -u origin main

$count = (git ls-files audio).Count
Write-Host ""
Write-Host "完成。本地跟踪的音频文件数：$count（应为 24456）"
Write-Host "下一步：仓库 Settings -> Pages -> Source 选 Deploy from a branch，Branch 选 main / (root)，Save"
Write-Host "站点地址：https://$User.github.io/$Repo/"
