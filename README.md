# k-vcs-ignore

K0922 · 忽略匹配 · **实验性实现** · [MIT](LICENSE) · [生态目录](https://github.com/kense-labs/kense/tree/main/ecosystem)

根级忽略规则，支持通配、目录、取反和父目录排除。可读普通仓库当前 HEAD，未知引用和无效路径保留原判定，不写工作树。端到端使用 Git 仅创建空仓库、中文路径提交、分支重命名及合并夹具。匹配按路径进行，未判断索引跟踪状态，未实现嵌套规则文件或 worktree 指针。复用 kact 的 glob 及 k-vcs-git 的 HEAD 读取。

## 使用与验证

在消费项目运行 `k add kense-labs/k-vcs-ignore` 和 `k lock`，然后在源码中使用 `import vcs_ignore;`。

[实现](vcs_ignore.k) · [端到端示例](tests/e2e.k) · [验证记录与反例](verification/README.md)

~~~sh
k install --locked --offline
k test --locked --offline
k verify
k build --locked --offline
~~~

四个有序规则的 16 个子集与九条路径的笛卡尔积，含三条非法路径。独立布尔判据核对 144 项，检查错误不覆盖原状态。

[设计](DESIGN.md)、[接口草案](API.md)和[验收规划](ACCEPTANCE.md)保留立项时的约定。已验证边界以当前证据为准。
