# DietPilot

DietPilot 是一款专注于减肥减脂的现代 iOS 健康管理应用，采用 SwiftUI + SwiftData 构建。通过 AI 图像识别、智能热量追踪和个性化营养分析，帮助用户科学地实现减脂和增肌目标。

## 功能特性

### AI 食物识别
- 拍照即可识别食物种类，自动估算重量（克）、热量和三大营养素
- 支持多种 AI 提供商：Claude (Anthropic)、GPT-4 Vision (OpenAI)、Gemini (Google)、Ollama (本地部署)、Apple Intelligence (离线)
- 优化的识别 Prompt，参考《中国食物成分表》，包含重量参照体系（碗/盘/常见食物尺寸）
- 识别结果可手动编辑修正（食物名称、重量、各营养素）

### 饮食记录
- 支持早餐、午餐、晚餐、加餐四个餐次
- 每日营养摄入汇总与目标对比
- 历史记录查看，支持 7 天日期切换
- 编辑/删除已有食物记录

### 主界面仪表盘
- 环形热量进度指示器，直观展示每日热量消耗
- 蛋白质/碳水/脂肪三大营养素进度条，实时显示剩余摄入量
- 按餐次分类展示当日食物记录

### 相机体验
- 自定义全屏相机界面，支持闪光灯切换、前后摄像头
- 拍照后直接弹出识别结果页（无需返回主界面）
- 支持从相册选择照片进行识别
- 扫描线动画提供识别过程反馈

### 多 API 架构
- 工厂模式 + 协议抽象，轻松切换 AI 提供商
- API Key 使用 Keychain 安全存储
- 支持自定义 API 端点（兼容 OpenAI 格式）
- 每个提供商可独立配置模型、超时时间等参数

## 技术栈

| 技术 | 用途 |
|------|------|
| Swift 5.0 + SwiftUI | UI 框架 |
| SwiftData | 数据持久化 |
| AVFoundation | 自定义相机 |
| Vision Framework | Apple Intelligence 本地图像识别 |
| URLSession | API 网络请求 |
| Keychain Services | API Key 安全存储 |

## 项目结构

```
DietPilot/
├── DietPilotApp.swift              # 应用入口，SwiftData 容器初始化
├── ContentView.swift               # 根视图
│
├── Models/
│   ├── FoodEntry.swift             # 饮食记录（食物名、热量、营养素、重量、餐次）
│   ├── DailyGoal.swift             # 每日目标（热量、蛋白质、碳水、脂肪目标）
│   ├── UserProfile.swift           # 用户档案（身高、体重、年龄、活动水平）
│   ├── WeightRecord.swift          # 体重记录
│   └── ExerciseRecord.swift        # 运动记录
│
├── Services/
│   ├── VisionServiceProtocol.swift # 视觉识别协议 + 工厂
│   ├── ClaudeVisionService.swift   # 统一入口（向后兼容层）
│   ├── ClaudeVisionAdapter.swift   # Claude API 适配器
│   ├── OpenAIVisionAdapter.swift   # OpenAI GPT-4V 适配器
│   ├── GeminiVisionAdapter.swift   # Google Gemini 适配器
│   ├── OllamaVisionAdapter.swift   # Ollama 本地模型适配器
│   ├── AppleIntelligenceAdapter.swift # Apple Vision Framework 适配器
│   ├── APIProvider.swift           # API 提供商枚举 + 配置结构体
│   ├── APIConfigurationManager.swift # 多提供商配置管理
│   └── KeychainService.swift       # Keychain 安全存储服务
│
├── Views/
│   ├── MainTabView.swift           # 底部 Tab 导航
│   ├── Camera/
│   │   ├── CustomCameraView.swift  # 全屏自定义相机
│   │   ├── CameraViewModel.swift   # 相机业务逻辑（AVFoundation）
│   │   ├── CameraPreviewLayer.swift # 相机预览图层
│   │   ├── CameraToolbarView.swift # 拍照/相册/翻转按钮工具栏
│   │   ├── ScanningOverlayView.swift # 扫描框叠加层
│   │   └── NutritionCardView.swift # 营养信息卡片
│   ├── Diet/
│   │   ├── DietRecordView.swift    # 饮食记录主界面（日期切换、热量环、营养素进度条）
│   │   ├── FoodRecognitionView.swift # AI 识别结果页（可编辑营养素和重量）
│   │   ├── EditFoodEntryView.swift # 编辑已有食物记录
│   │   └── CameraPickerView.swift  # 相机/相册选择器
│   ├── Profile/
│   │   ├── ProfileView.swift       # 个人资料页
│   │   ├── EnhancedAPISettingsView.swift # AI 提供商设置
│   │   └── ProviderConfigurationView.swift # 单个提供商配置
│   ├── Dashboard/                  # 仪表盘
│   ├── Weight/                     # 体重管理
│   └── Exercise/                   # 运动记录
│
└── Utilities/
    └── KeychainMigration.swift     # Keychain 数据迁移工具
```

## AI 提供商配置

### Claude (推荐)
1. 前往 [console.anthropic.com](https://console.anthropic.com) 创建账号
2. 创建 API Key
3. 在 App 中：「我的」→「AI 设置」→ 选择 Claude → 填入 API Key
4. 默认模型：`claude-sonnet-4-6`

### OpenAI
1. 前往 [platform.openai.com](https://platform.openai.com) 获取 API Key
2. 默认模型：`gpt-4o`

### Gemini
1. 前往 [ai.google.dev](https://ai.google.dev) 获取 API Key
2. 默认模型：`gemini-2.0-flash-exp`

### Ollama (本地)
1. 安装 [Ollama](https://ollama.ai) 并拉取 `llava:13b` 模型
2. 无需 API Key，本地运行

### Apple Intelligence (离线)
- 使用 iOS 内置 Vision Framework，完全离线
- 无需配置，但识别精度较低

## 本次更新内容 (v0.2.0)

### 相机界面优化
- **修复退出按钮无响应** — 解决 ZStack 层级遮挡导致的触摸事件拦截问题
- **拍照后直接显示结果** — 不再跳转回主界面再弹出识别页，在相机内直接展示
- **相册选图同样走识别流程** — 从相册选择的照片也在相机内弹出识别结果

### 饮食记录增强
- **日期切换** — 顶部 7 天水平日期选择器，可查看历史记录
- **编辑/删除食物** — 点击已记录的食物即可修改或删除
- **重量字段** — 识别结果新增食物重量（克）显示，可手动调整
- **UI 美化** — 热量显示改为环形进度 + "千卡" 单位，整体更精致

### 营养素显示
- **宏量营养素进度条** — 主界面新增蛋白质/碳水/脂肪三栏进度条
- **剩余量提示** — 实时显示各营养素剩余可摄入量

### AI 识别优化
- **重量估算** — AI 现在会自动估算食物重量（克），并填入重量输入框
- **Prompt 升级** — 包含详细重量参照表、《中国食物成分表》参考、多食物处理规则
- **多 API 支持** — 统一的 Prompt 标准应用于 Claude/OpenAI/Gemini/Ollama 四个适配器
- **默认模型优化** — Claude 默认模型从 Opus 调整为 Sonnet，性价比更高

### 界面文案
- 主界面按钮从「拍照识别」改为「AI 识别」+ sparkles 图标
- 营养卡片移除多余的"编辑"文字
- 热量单位从 "kcal" 改为 "千卡"

## 构建

```bash
# Xcode 构建
xcodebuild -scheme DietPilot -destination 'platform=iOS Simulator,name=iPhone Air' build
```

需要 Xcode 16+ 和 iOS 18.2+ SDK。

## License

Private project.
