# 有限域契约验证

- 实现提交 `cf08d871eacd22bbd28dec504cce6e0624c73b49`，工具 `k v0.4.1-65-gaa152f5 (runtime ad0b647c1a57)`
- [端到端程序](../tests/e2e.k) 通过。验证范围为根级忽略规则，支持通配、目录、取反和父目录排除。可读普通仓库当前 HEAD，未知引用和无效路径保留原判定，不写工作树。端到端使用 Git 仅创建空仓库、中文路径提交、分支重命名及合并夹具。匹配按路径进行，未判断索引跟踪状态，未实现嵌套规则文件或 worktree 指针。复用 kact 的 glob 及 k-vcs-git 的 HEAD 读取。
- [独立判据及枚举](model.k) 生成 144 个观察值，期望为真的有 48 个，为假的有 96 个。
- 输入边界为四个有序规则的 16 个子集与九条路径的笛卡尔积，含三条非法路径。独立布尔判据核对 144 项，检查错误不覆盖原状态。
- 契约文件 SHA-256 为 `5c5b9f074968645ef575bd0fbd85122032ae3930b532c329849670cf00a03c55`。

## 结果

```text
states: 287 generated, 144 distinct, 0 left on queue, depth 2
actions (times enabled): Done=143 Evaluate=143
VERDICT: PASS
states: 289 generated, 145 distinct, 0 left on queue, depth 2
actions (times enabled): Done=144 Evaluate=144
VERDICT: PASS
```

TLC 穷举前 N−1 和全部 N 个观察值。每个编号由 K 测试程序的循环确定。每行包含编号、独立预期、实际判定与后置条件。模型校验判定相符且后置条件成立。检查对象是实际 K 代码在有限域内的结果表，不覆盖未枚举输入、真实并发交错、编译器正确性或外部服务行为。

## 反例

在临时副本把 `decision.ignored = effect > 0` 改为 `decision.ignored = effect < 0` 后，第 10 号观察值出现反例。预期 1，实际 0，后置条件 1。模型中反转 Observed 判断也触发 ContractHolds 违规。原始源码未被更改。

## 复核

运行 `k run tests/e2e.k` 和 `k run verification/model.k`。正式复核使用 kense 主仓库的 [验证脚本](https://github.com/kense-labs/kense/blob/main/ecosystem/verify.py) 和 dmoka/skills 的 model-check-design 工具。
