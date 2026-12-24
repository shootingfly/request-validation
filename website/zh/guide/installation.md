---
description: 把 request_validation 加到 Crystal 项目里。
---

# 安装

需要 [Crystal](https://crystal-lang.org/install/) 1.22 或更新版本，低于 2.0。本库只用到标准库。

在 `shard.yml` 里加上它。注意仓库名是 `request-validation`（连字符），依赖名是 `request_validation`（下划线）：

```yaml [shard.yml]
dependencies:
  request_validation:
    github: shootingfly/request-validation
    version: ~> 1.2
```

```sh
shards install
```

然后引入：

```crystal
require "request_validation"
```

[Runcobo](https://runcobo.github.io/runcobo/) 应用已经自带，不用再加。

## 版本

遵循语义化版本，不兼容的改动只会出现在新的主版本里。每个版本的变化见[更新日志](/zh/changelog)。

接下来，[写一个契约](/zh/guide/quick-start)。
