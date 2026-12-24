---
description: 运行测试、负载检查和 Linux 容器验证，并了解代码结构。
---

# 参与开发

需要 Crystal 1.22 或更新版本，不用装别的。

```sh
git clone https://github.com/shootingfly/request-validation.git
cd request-validation
make check
```

`make check` 会运行测试，并检查格式和版本号是否一致。

## 发布之前

```sh
make release-check
```

它会执行 CI（持续集成）里的全部检查：

| | |
| --- | --- |
| `make check` | 同上 |
| `make example` | 一个使用契约的小程序 |
| `make install-check` | 在新项目里安装本库并运行契约 |
| `crystal spec --release` | 开启优化后再跑一遍测试 |
| `make production-check` | 负载和内存 |

最后一项会启动真实的服务器，用 16 个客户端发送 4,000 个请求，再把带有 1 万条错误的请求体检查 50 次。任何一部分超过 60 秒，或者结束后内存增长超过 32 MiB，就算失败。它能发现明显的退步，但不能证明没有内存泄漏。

## 在任何机器上测试 Linux

装了 Docker 就可以：

```sh
bash scripts/check_linux.sh
```

它在容器里用支持的最低和最高版本 Crystal 运行 `make release-check`。测试的是最近一次提交，不包括还没提交的改动。

## 在 GitHub Actions 里

每次推送和拉取请求都会运行 `make release-check`：在 Linux 上用 Crystal 1.22.0 和最新版，在 macOS 上用最新版。每周一还会在 `main` 上自动再跑一遍，及早发现 Crystal 新版本带来的问题。

## 代码结构

| `src/request_validation/` 下的文件 | |
| --- | --- |
| `contract.cr` | `schema` 和 `rule` 宏，检查声明并生成代码 |
| `input.cr` | 把 JSON、参数和混合来源变成一个哈希 |
| `field.cr` | 读取字段：在不在、是不是 `null`、内容是什么 |
| `converters.cr` | 把文本和 JSON 转成 Crystal 的值 |
| `constraints.cr` | 长度、范围和可选值 |
| `result.cr`、`error.cr` | 返回给你的东西 |
| `metadata.cr` | 给工具用的字段描述 |

`spec/fixtures/` 里是**不应该**编译通过的程序。新增选项时，每种误用都要加一个。

## 本站

```sh
cd website
npm ci
npm run docs:dev
```

每一页都有英文版和 `zh/` 下的中文版，两边要一起改。
