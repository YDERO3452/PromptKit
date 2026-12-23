# PromptKit

中文描述转英文提示词，离线词库，无网络请求。选风格、镜头、光线、质量，复制正面/负面词，或复制后打开 Draw Things 手动粘贴。历史保存在本机，最近 50 条。

未识别的中文会在界面提示，需自行检查；英文短语原样保留。

## 构建

SwiftPM + xtool，iOS 17+。推 main 后 GitHub Actions 自动出未签名 IPA 到 `latest` Release，自己签名安装。图标源文件为 `Assets/AppIcon1024.png.b64`，CI 还原为 PNG。
