set dotenv-load := false

# 默认列出所有可用命令
default:
    @just --list

# 编译 Swift 包
build:
    swift build

# 代码格式化 (SwiftFormat)
fmt:
    swiftformat Sources Tests

# 检查格式是否规范（不修改文件，适合 CI）
fmt-check:
    swiftformat Sources Tests --lint

# 静态代码检查 (SwiftLint)
lint:
    swiftlint lint --strict

# 自动修复 lint 问题并格式化
fix:
    swiftlint --fix
    swiftformat Sources Tests

# 运行 Swift Testing 单元测试
test:
    swift test

# 一键全量检查：lint + 格式校验 + 单元测试
check: lint fmt-check test

# 检查 .env 模型配置（不泄露明文 Key）
config:
    swift run ios-agent check-config

# Day 1：测试单次对话 + Token/耗时/费用统计
ping prompt="用一句话解释 Swift 的 actor 是干什么的":
    swift run ios-agent ping "{{prompt}}"

# Day 1：测试结构化 JSON 任务分诊
triage desc="首页 SwiftUI 列表滑动时偶发卡顿，且在异步刷新数据时控制台报主线程更新警告":
    swift run ios-agent analyze-task "{{desc}}"

# Day 2：测试单 Agent ReAct + Tool Calling 闭环
agent task="查看当前 Swift 工程目录并读取 Package.swift 与 README.md，总结模块划分和目前进度" workspace=".":
    swift run ios-agent agent "{{task}}" --workspace "{{workspace}}"
