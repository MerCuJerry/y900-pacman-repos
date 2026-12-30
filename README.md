# y900-pacman-repos

通过 Git 子模块集中管理联想 Y900（TB522FU）的 Arch Linux 打包仓库，方便一次拉取并复现各仓库的版本组合。

## 使用软件仓库

在 Arch Linux ARM 的 `/etc/pacman.conf` 末尾添加以下配置。

```ini
[tb522fu]
SigLevel = Optional TrustAll
Server = https://github.com/MerCuJerry/y900-pacman-repos/releases/download/rolling
```

软件包和数据库尚未签名。此配置仅适用于信任该发布渠道的设备。

```bash
sudo pacman -Syu
pacman -Sl tb522fu
```

## 构建与发布

Build 在 ARM64 上按子模块锁定的提交全量打包。`.github/package-ignore` 每行填写一个要跳过的子模块路径。
Build 仅上传各子模块的软件包 Artifact。PR 和手动构建到此结束。
推送到 main 且构建成功后，Release 汇总软件包，复用已发布的同名包，再生成 `tb522fu.db`、`tb522fu.files` 和 `SHA256SUMS`。发布前会跳过已被新提交取代的构建。

`rolling` 是可移动标签。发布保留同名软件包的原始内容，更新软件包时必须提高 `pkgver` 或 `pkgrel`。
数据库更新后会移除过期包。若本地数据库过旧导致下载失败，请重新同步并升级系统。

### 手动发布

在 Actions 的 Release 页面选择 Run workflow，分支选 `main`。将 Build 运行页面 URL 中 `/actions/runs/` 后的数字填入 `run_id`。也可使用 GitHub CLI。

```bash
gh run list --workflow build.yml --branch main --status success
gh workflow run release.yml --ref main -f run_id=123456789
```

仅接受本仓库 main 上由 push 或手动触发的成功 Build。软件包 Artifact 默认保留 14 天。
发布旧提交时需勾选 `force` 或追加 `-f force=true`。这会移动 `rolling` 标签并移除目标构建之外的包，仍复用同名包。已安装的软件包不会自动降级。
