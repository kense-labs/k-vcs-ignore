# k-vcs-ignore

K0922 · 忽略匹配 · **v0.2.0** · K `>=0.8.5` · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

根级忽略规则，支持通配、目录、取反和父目录排除。可读普通仓库当前 HEAD，未知引用和无效路径保留原判定，不写工作树。端到端使用 Git 仅创建空仓库、中文路径提交、分支重命名及合并夹具。匹配按路径进行，未判断索引跟踪状态，未实现嵌套规则文件或 worktree 指针。复用 kact 的 glob 及 k-vcs-git 的 HEAD 读取。

## 架构与安装

根门面 [`vcs_ignore.k`](vcs_ignore.k) 暴露公开类型与 API，核心实现隔离在 [`internal/`](internal/) 目录。

在消费项目运行以下命令安装并锁定兼容版本，随后在源码中 `import vcs_ignore;`：

```sh
k add kense-labs/k-vcs-ignore --version "^0.2.0"
k lock
k audit
```

## 本地验证与版本演进

[实现](vcs_ignore.k) · [端到端测试](tests/e2e.k) · [形式化验证与反例](verification/README.md) · [变更日志](CHANGELOG.md)

```sh
k task ci
# 或分步执行：
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
k publish --dry-run
```

验证域：四个有序规则的 16 个子集与九条路径的笛卡尔积，含三条非法路径。独立布尔判据核对 144 项，检查错误不覆盖原状态。

[设计](DESIGN.md)、[接口草案](API.md)与[验收规划](ACCEPTANCE.md)保留立项约定；版本演进遵循 [SemVer 2.0.0](https://github.com/kense-labs/kense/blob/main/ecosystem/VERSIONING.md)。
