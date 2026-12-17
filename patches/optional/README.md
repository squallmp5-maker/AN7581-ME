# 可选补丁目录

把未合并进上游主线、但确认适用于 AN7581 (airoha/an7581) 的独立补丁放在这里，命名如：

```
patches/optional/001-xxx.patch
```

- 默认**不应用**；只有手动触发工作流并把 `apply_optional_patches` 设为 `true` 时才会尝试 `git apply`。
- 应用顺序按文件名排序；应用失败会 warning 跳过，不阻塞编译。
- 应用目标是上游源码树根目录（`openwrt/`），补丁需为 `-p1` 格式。
- 当前为空：所有已知修复已由上游 `wuziwei/ponwrt-AN7581` 主线和本仓库配置覆盖。
