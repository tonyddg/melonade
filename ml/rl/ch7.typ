#import "/book.typ": book-page, cross-link, templates
#show: book-page.with(title: "TD 算法改进")
#import "/utility/include.typ": *

= TD 算法改进

在 #cross-link("/reinforce_learning/ch2.typ")[DQN] 与 #cross-link("/reinforce_learning/ch4.typ")[Actor-Critic 模型] 中介绍的传统 TD 算法存在诸多问题, 如果直接使用几乎很难收敛, 如果要真正构建一个可用的强化学习模型, 应对 TD 算法进行改进

== 基础 TD 算法回顾

#cross-link("/reinforce_learning/ch2.typ", reference: <sec:时序差分学习>)[TD 算法基本示例]

=== 回报的特点 <sec:回报的特点>

根据#cross-link("/reinforce_learning/ch1.typ", reference: <sec:回报与折扣>)[回报]的定义可知

$
U_t & = sum_(i = 0)^oo gamma^i R_(t + i)\
U_t & = R_t + gamma (sum_(i = 0)^oo gamma^i R_(t + 1 + i))\
U_t & = R_t + gamma U_(t + 1)
$

=== SARSA 算法 <sec:SARSA算法>

算法目标: 动作价值函数 $Q_pi (s_t , a_t)$ \
对应网络预测 $q (s , a ; bm(w))$

用于 #cross-link("/reinforce_learning/ch4.typ")[Actor-Critic 模型]

==== TD 目标的估计 <sec:SARSA算法-TD目标的估计>

$
Q_pi (s_t , a_t) & = bb(E) [U_t \| s_t , a_t]\
 & = bb(E) [R_t + gamma U_(t + 1) \| s_t , a_t]\
 & = bb(E) [R_t \| s_t , a_t] + gamma bb(E) [U_(t + 1) \| s_t , a_t]\
 & = bb(E) [R_t \| s_t , a_t] + gamma bb(E) [Q_pi (S_(t + 1) , A_(t + 1)) \| s_t , a_t]\
 & approx r_t + gamma Q_pi (s_(t + 1) , a_(t + 1))
$

其中

- $bb(E) [U_(t + 1) \| s_t , a_t] = bb(E) [Q_pi (S_(t + 1) , A_(t + 1)) \| s_t , a_t]$ 等式成立的原因如下
  - $Q_pi (s , a)$ 即给定 $s , a$ 时 $U_t$ 的期望
  - $Q_pi (S_t , A_t)$ 中, $S_t , A_t$ 也成了无法确定的随机变量, 此时 $Q_pi (S_t , A_t)$ 与 $U_t$ 并非同一随机变量，但条件期望的塔式性质使上述期望等式成立
- $bb(E) [R_t \| s_t , a_t] approx r_t$ 即 $n = 1$ 的#cross-link("/reinforce_learning/ch6.typ", reference: <sec:蒙特卡洛期望估计>)[蒙特卡洛期望估计] \($Q_pi$ 同理)

因此对于目标 $Q_pi (s_t , a_t)$

TD 目标满足

$
y_t = r_t + gamma q (s_(t + 1) , a_(t + 1) ; bm(w)_t)
$

TD 误差满足

$
delta_t = q (s_t , a_t ; bm(w)_t) - y_t
$

==== 价值网络更新步骤 <sec:SARSA算法-价值网络更新步骤>

- 确定五元组 $(s_t , a_t , r_t , s_(t + 1) , tilde(a)_(t + 1))$
  - $s_t , a_t$ 来自时刻 $t$ 观测到的状态与做出决策 \(Actor)
  - $r_t , s_(t + 1)$ 来自做出动作后环境转移给出的奖励与新状态
  - $tilde(a)_(t + 1)$ 来自网络 \(Actor) 在当前时刻 $bm(theta)_t$ 对未来状态尝试做出的决策 $tilde(a)_(t + 1)$
- 确定 TD 目标与误差
  - 通过网络 \(Critic) 在当前时刻 $bm(w)_t$ 对未来动作价值进行评估 $tilde(q)_(t + 1) = q (s_(t + 1) , a_(t + 1) ; bm(w)_t)$
  - 根据网络对未来的评估 $tilde(q)_(t + 1)$ 与当前检测到的奖励 $r_t$ 合成 TD 目标 $y_t = r_t + gamma tilde(q)_(t + 1)$
  - 通过网络 \(Critic) 对当前时刻的动作做出评估作为模型预测 $q_t = q (s_t , a_t ; bm(w)_t)$
  - 计算 TD 误差 $delta_t = q_t - y_t$
- 梯度下降更新模型
  - 计算损失函数 $L_t = delta_t^2 \/ 2$
  - 计算预测梯度 $bm(d)_(w , t) = frac(d q_t, d bm(w)) \|_(bm(w) = bm(w)_t)$ \(代码实现时, 需要在计算出 $q_t$ 后立刻求梯度)
  - 随机梯度下降 $bm(w)_(t + 1) = bm(w)_t - alpha delta_t bm(d)_(w , t)$

=== Q-Learning 算法 <sec:Q-Learning算法>

算法目标: 最优动作价值函数 $Q^(\*) (s_t , a_t)$ 对应网络预测 $q (s , a ; bm(w))$

用于#cross-link("/reinforce_learning/ch2.typ", reference: <sec:DQN>)[深度价值网络 DQN]

==== TD 目标的估计

$
Q^(\*) (s_t , a_t) & = bb(E) [R_t + gamma max_a Q^(\*) (S_(t + 1) , a) \| s_t , a_t]\
 & approx r_t + gamma max_a Q^(\*) (s_(t + 1) , a)
$

其中

- 将 $Q^(\*)$ 视为最优策略下的动作价值函数 $Q_(pi^(\*))$, 即可使用#link(<sec:SARSA算法-TD目标的估计>)[上文]的结论
- 由于 $Q^(\*)$ 是最优动作价值函数, 因此其下一步 $a_(t + 1)$ 总是价值最高的的, 在给定下一状态且固定平局处理规则时，有 $a_(t + 1) = op("arg max", limits: #true)_a Q^(\*) (s_(t + 1) , a)$, 此时 $Q^(\*) (S_(t + 1) , A_(t + 1)) = max_a Q^(\*) (S_(t + 1) , a)$
- $bb(E) [max_a Q^(\*) (S_(t + 1) , a) \| s_t , a_t] approx max_a Q^(\*) (s_(t + 1) , a)$ 即 $n = 1$ 的#cross-link("/reinforce_learning/ch6.typ", reference: <sec:蒙特卡洛期望估计>)[蒙特卡洛期望估计]

因此对于目标 $Q^(\*) (s_t , a_t)$

TD 目标满足

$
y_t = r_t + gamma max_a q (s_(t + 1) , a ; bm(w)_t)
$

TD 误差满足

$
delta_t = q (s_t , a_t , bm(w)_t) - y_t
$

==== 价值网络更新步骤

- 确定四元组 $(s_t , a_t , r_t , s_(t + 1))$
  - 确定方法参考 #link(<sec:SARSA算法-价值网络更新步骤>)[SARSA 算法]
- 确定 TD 目标与误差
  - 通过网络获取在当前时刻 $bm(w)_t$ 对未来动作价值进行评估 $tilde(q)_(t + 1) = max_a q (s_(t + 1) , a ; bm(w)_t)$ \(由于 DQN 决策的特点, 此时也相当于是对未来的决策与评估)
  - 根据网络对未来的评估 $tilde(q)_(t + 1)$ 与当前检测到的奖励 $r_t$ 合成 TD 目标 $y_t = r_t + gamma tilde(q)_(t + 1)$
  - 通过网络获取当前动作的评估 $q_t = q (s_t , a_t ; bm(w)_t)$ \(DQN 中, $a_t$ 即决策时根据 $op("arg max", limits: #true)_a q (s_t , a ; bm(w)_t)$ 确定的)
  - 计算 TD 误差 $delta_t = q_t - y_t$
- 梯度下降更新模型
  - 计算损失函数 $L_t = delta_t^2 \/ 2$
  - 计算预测梯度 $bm(d)_(w , t) = frac(d q_t, d bm(w)) \|_(bm(w) = bm(w)_t)$ \(代码实现时, 需要在计算出 $q_t$ 后立刻求梯度)
  - 随机梯度下降 $bm(w)_(t + 1) = bm(w)_t - alpha delta_t bm(d)_(w , t)$

可以发现 Q-Learning 与 SARSA 算法的本质是相同的, 区别仅在于, Q-Learning 将对未来的决策隐藏在 $tilde(q)_(t + 1)$ 的计算中

== 多步 TD 目标 <sec:多步TD目标>

Rainbow DQN 将多步 TD 目标与其他 DQN 改进结合，参见论文 #link("https://arxiv.org/abs/1710.02298")[Rainbow: Combining Improvements in Deep Reinforcement Learning]

根据#link(<sec:回报的特点>)[回报的特点], 有

$
U_t = sum_(i = 0)^(m - 1) gamma^i R_(t + i) + gamma^m U_(t + m)
$

因此可利用以上式子, 推导 TD 目标, 此时 TD 目标将使用到多步奖励的观测值, 从而得到一个准确性更高的 TD 目标

=== 多步 TD 目标的实现

对于 #link(<sec:SARSA算法>)[SARSA 算法], 此时的 TD 目标为

$
y_t = sum_(i = 0)^(m - 1) gamma^i r_(t + i) + gamma^m q (s_(t + m) , a_(t + m) ; bm(w)_t)
$

对于 #link(<sec:Q-Learning算法>)[Q-Learning 算法], 此时的 TD 目标为

$
y_t = sum_(i = 0)^(m - 1) gamma^i r_(t + i) + gamma^m max_a q (s_(t + m) , a ; bm(w)_t)
$

因此多步 TD 目标即

- 当学习状态转移至 $s_(t + m)$ 并得到奖励 $r_(t + m - 1)$ 时, 对模型 $bm(w)_t$ 进行更新
- 当 $m = 1$ 相当于传统的 TD 算法, 选择合适的超参数 $m$ 可以得到更好的训练效果, 称为 m-step TD Target

== 经验回放 <sec:经验回放>

经验回放是训练 DQN 等模型的标准技巧

- 由论文 #link("https://www.nature.com/articles/nature14236")[Human-level control through deep reinforcement learning] 提出
- 由论文 #link("https://arxiv.org/abs/1712.01275")[A Deeper Look at Experience Replay] 与 #link("https://arxiv.org/abs/2007.06700")[Revisiting Fundamentals of Experience Replay] 讨论

以 #link(<sec:Q-Learning算法>)[Q-Learning 算法]为例, 将时刻 $t$ 与环境交互产生的四元组 $(s_t , a_t , r_t , s_(t + 1))$ 记为一个 Transition, 相当于一条学习经验

如果环境存在一个强制结束时刻 $T$, 参考#link(<sec:最终状态的TD目标>)[笔记], 还需要布尔值 $d_t$ 记录该 Transition 是否为 Episode 中的最后时刻

与#link(<sec:多步TD目标>)[多步 TD 目标]结合时，保存累计折扣奖励、实际跨度 $m$、终点状态 $s_(t + m)$ 及终止标志；自举项使用 $gamma^m$。

=== 传统 TD 算法存在的问题

传统 TD 算法存在以下的弊端导致其难以收敛

- 浪费经验
  - 在时刻 $t$ 得到 Transition 后, 仅进行一次训练就被抛弃
  - 实践表明可以重复将 Trasition 用于训练
- 每次训练 Transition 相关性强
  - 对于相邻时刻 $t , t + 1$ 的两个 Transition, 一般情况下状态 $s_t$ 与 $s_(t + 1)$ 将非常接近, 对于神经网络的学习是有害的
  - 如果要训练一个好的价值网络, 必须将 Transition 打散以消除相关性

=== 基本经验回放 <sec:基本经验回放>

为了克服以上问题, 经验回放算法被提出

经验回放本质即

- 每次学习产生一条新的 Transition 后, 将其保存在经验队列 \(Replay Buffer) 中, 而不用于训练
- 规定经验队列的容量为一个超参数 $n$, 该超参数通常为一个很大的值 $n in (10^5 , 10^6)$
- 如果经验队列已满, 则删除其中最旧的一条 Transition

经验回放中, 使用如下方式完成一次训练

- 由于经验队列中保存了大量经验数据, 因此可以使用 MiniBatch SGD 的方式进行梯度下降
- 每次训练从经验队列中均匀抽样得到 $b$ 条 Transition 作为一个批次
- 分别计算各条 Transition 的 TD 目标与下降梯度 $delta_i bm(d)_(w , t , i)$
- 计算并使用平均下降梯度更新网络参数 $bm(w)_t$

=== 优先经验回放

论文 #link("https://arxiv.org/abs/1511.05952")[Prioritized Experience Replay] 中提出的对于经验回放算法的一种改进

对于经验队列中的 Transition, 其的重要性不同, 对于很少出现的 Transition 应当着重训练

可使用 TD 误差的绝对值 $lr(|delta_t|)$ 衡量 Transition 的重要性, TD 误差越大, 表明模型对于该条 Transition 中的情况更不熟悉需要着重训练

优先经验回放中, 抽样不再是等概率的, 第 i 条 Transition 被抽中的概率满足以下两种常见优先级之一（并不等价）

- $P_i prop lr(|delta_i|) + epsilon$ 其中 $epsilon$ 为一个小量保证所有 Transition 都有概率被抽到
- $P_i prop 1 \/ r (lr(|delta_i|))$ 其中 $r (lr(|delta_i|))$ 为 $lr(|delta_i|)$ 在经验队列中的次序

调整学习率

- 由于各条 Transition 被抽到的概率不同, 因此需要对其学习率做出调整, 抽到概率越大的 Transition 学习率越小
- 优先经验回放中, 使用 $(n P_i)^(- beta)$ 乘以 $alpha$ 调整学习率, 当概率大于均匀分布即 $P_i > 1 / n$ 学习率减小, 反之学习率增大
- 超参数 $beta in \( 0 , 1 \]$ 越大调整效果越强, 设置 $beta$ 时, 通常选择较小的值并逐渐增大到 $1$

Transition 记录

- 在优先经验回放中, 除了 Transition 的四元组, 还要额外保存 TD 误差 $lr(|delta_i|)$
- 由于 $delta_i$ 需要在梯度下降后才能确定, 因此对于一个刚加入经验队列的 Transition, 认为其 $delta_i$ 为一个极大值, 增大其被用于训练的概率
- 当 Transition 被取出训练后, 需要使用最新模型得到的 TD 误差更新其在经验队列中记录的 $lr(|delta_i|)$

=== 经验回放的使用条件

参考 #link("https://zhuanlan.zhihu.com/p/346433931")

通常将强化学习分为两种类型

- Off-Policy 目标策略与行为策略不同
- On-Policy 目标策略与行为策略相同

其中

- 行为策略是旧的, 过去用于产生动作的策略
- 目标策略是参数优化得到的新策略

经验回放通常用于 Off-Policy 算法；On-Policy 算法若复用旧策略的数据，需要重要性采样等适当修正或限制策略变化。

是否 On-Policy 取决于目标策略和行为策略是否相同，而不是是否使用 $Q_pi$ 或 $V_pi$。

- 对于 On-Policy 的 Actor-Critic 算法与 REINFORCE 算法, 两者在求策略梯度时, 均需要 $Q_pi$ 因此是 On-Policy, 前者通过价值网络拟合, 后者使用 $u_t$ 估计

对于典型的 Off-Policy 算法则相反

- DQN 中, 价值网络即对 $Q^(\*)$ 的拟合, 与具体策略无关
- #cross-link("/reinforce_learning/ch11.typ", reference: <sec:确定策略梯度>)[DDPG] 中，Critic 估计目标确定性策略的动作价值函数，仍可使用离策略数据

== TD 算法其他注意

=== 最终状态的 TD 目标 <sec:最终状态的TD目标>

假设时刻 $T$ 的动作产生了任务定义的终止转移，则终止后的回报为零，所以

$
U_T = R_T
$

此时的 TD 目标为 $y_T = r_T$。记 $d_t$ 为真正终止的指示变量，则 Q-Learning 的统一目标可写为

$
y_t = r_t + gamma (1 - d_t) max_a q (s_(t + 1) , a ; bm(w)_t)
$

应区分任务终止（terminated，例如成功或失败）与外部时间限制导致的截断（truncated）。如果后者并非任务定义中的终止状态，通常仍需对下一状态进行自举。若任务本身具有固定有限时域，则时域信息属于状态的一部分。

=== 高估问题

由于 TD 算法中的自举, 因此都会存在类似 #cross-link("/reinforce_learning/ch8.typ", reference: <sec:高估问题>)[DQN 的高估问题]

不同于#link(<sec:经验回放>)[经验回放]存在使用条件限制, Target Network 常用于 DQN、DDPG、SAC 等自举算法，但并非所有 TD 算法（例如标准 #cross-link("/reinforce_learning/ch10.typ", reference: <sec:A2C模型>)[A2C]）都需要它，也不能保证总能改善性能。
