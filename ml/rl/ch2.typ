#import "/book.typ": book-page, cross-link, templates
#show: book-page.with(title: "价值学习")
#import "/utility/include.typ": *

= 价值学习

本文介绍强化学习中的#cross-link("/reinforce_learning/ch1.typ", reference: <sec:强化学习的方向>)[价值学习] \(Value-Based Reinforcement Learning)

== 价值学习分析

价值学习即通过神经网络 DQN 拟合最优动作价值函数 $Q^(\*)$ \
根据拟合得到的 $Q^(\*)$ 与当前场景 $s_t$, 即可评估每个操作未来的期望回报 $Q^(\*) (s_t , a)$, 而回报最大的操作就是最优的

=== 价值学习的适用场景

根据#cross-link("/reinforce_learning/ch1.typ", reference: <sec:动作价值函数>)[动作价值函数的分析]可知, $Q_pi$ 包含了由 $t$ 到 $T$ 中所有动作与状态的随机性 \
因此拟合 $Q^(\*)$, 相当于通过学习过往的场景, 从而获得预测未来的能力

- 对于股票等场景, 环境带来的随机性极强, 过去的学习场景很少在未来复现
  - 难以快速拟合出正确的 $Q^(\*)$
  - 虽然 $Q^(\*)$ 给出了回报期望, 但回报具有极大的方差, 角色做出的操作依然可能导致失败
- 对于游戏等场景, 环境几乎没有随机性, 过去学习的场景几乎能在未来完全复现
  - 通过有限次数的学习即可拟合出 $Q^(\*)$
  - 拟合得到的 $Q^(\*)$ 往往即可确定出最优的操作

== 时序差分学习 <sec:时序差分学习>

时序差分学习 \(Temporal Difference Learning, 简称 TD 算法) 是一种特殊的神经网络学习方式, 被应用在 DQN 的训练中

下列论文讨论了线性函数近似下的梯度 TD 方法（TD 学习本身早于这些论文）：

- #link("https://papers.nips.cc/paper/2008/file/e0c641195b27425bb056ac56f8953d24-Paper.pdf")[A Convergent O(n) Algorithm for Off-policy Temporal-difference Learning with Linear Function Approximation]
- #link("https://ics.uci.edu/~dechter/courses/ics-295/winter-2018/papers/2009-sutton-Fast_gradient-descent.pdf")[Fast Gradient-Descent Methods for Temporal-Difference Learning with Linear Function Approximation]

=== 时序差分学习的示例 <sec:时序差分学习的示例>

#problem_box(
  title: [时序差分学习示例],
  problem: [
    假设需要估计汽车沿既定路线从 A 到 C 的行驶时间。实际行驶只到达中间点 B，已知用时 $t_("AB")$，模型估计剩余用时 $q_("BC")$。如何构造训练目标，并更新模型？
  ],
)[

假设现在要训练一个模型, 用于确定从给定起点到终点, 开车所需的时间

在传统的神经网络训练中

- 模型依然根据输入的目标, 即起点 $A$ 到终点 $C$ 的路线做出预测输出 $q$ \(称为预测)
- 通过实际开车计时沿路线行驶所用时间可知实际输出, 即模型需要拟合的目标 $y$ \(称为目标)

在时序差分学习中

- 模型依然根据输入的目标, 即起点 $A$ 到终点 $C$ 的路程做出预测输出 $q$
- 实际从 $A$ 出发, 沿路线行驶到中间的 $B$ 就停下来了, 得到开车时间 $t_("AB")$
- 为了得到完整的目标, 此时再通过模型预测当前位置 $B$ 出发沿原定路线到 $C$ 消耗的时间 $q_("BC")$
- 最后认为目标 $y approx t_("AB") + q_("BC")$ \(称为 TD 目标)

时序差分学习在后续的梯度下降则与一般神经网络相同

- 使用损失函数 $L = 1 / 2 (q - y)^2$ 评估模型误差
- 对损失函数求导, 有 $frac(d L, d bm(w)) = (q - y) dot.op frac(d q, d bm(w))$
- 使用梯度下降法更新模型参数 $bm(w)_(t + 1) = bm(w)_t - alpha frac(d L, d bm(w))$

]

=== 时序差分学习的分析 <sec:时序差分学习的分析>

根据#link(<sec:时序差分学习的示例>)[时序差分学习的示例]可知, 通过该方法即使没有完成整个学习过程, 也可以更新模型, 提高了训练的效率

但是如果要应用时序差分学习, 应保证

- 模型目标在一次学习到时刻 $t$ 后, 可以观测此时的实际状态
  - 例如示例中, 汽车知道自己行驶到 $B$ 所用的时间
- 并且模型 $q (t)$ 是对于时刻 $t$ 之后未来的预测
  - 例如示例中, 模型用于预测汽车当前路程中到终点所用的时间

同时具有如下特点

$
y (t) approx r (t) + C dot.op y (t + 1)
$

此时, TD 目标将满足

$
y_("td") (t) approx r (t) + C dot.op q (t + 1)
$

其中

- $C$ 为与时刻无关的常量
  - 示例中 $C = 1$, 但不总是这样
- $r (t)$ 为对于截止到 $t$ 时刻对实际的某种观测量
  - 示例中, 即汽车沿路线运动到 $B$ 所用时间

== DQN <sec:DQN>

DQN 即 Deep Q Network

使用 $q (s , a ; bm(w))$ 表示 DQN 拟合的最优动作价值函数 $Q^(\*)$

- $s$ 神经网络输入的场景
- $a$ 神经网络预测评估的动作 \(不是输入)
- $bm(w)$ 神经网络的训练参数 \(与超参数做区分)

神经网络将状态 $s_t$ 作为输入, 将当前状态 $s_t$ 下各个操作的评分作为输出, 并对最优动作价值函数 $Q^(\*) (s , a)$ 进行拟合 \(不是学习的目标)

#hl(2)[注意: DQN 中的 TD 算法实际为 Q-Learning 算法, 详细证明可参见 #cross-link("/reinforce_learning/ch7.typ", reference: <sec:Q-Learning算法>)[Q-Learning]]

=== DQN 的结构 <sec:DQN的结构>

#align(center, image("src/ch2_1.png", width: 90%))

通常 DQN 具有如图所示的结构

- 将场景如一张图片作为神经网络的输入 \(实际上, 可以将之前几个时刻的作为多个通道的输入)
- 通过卷积神经网络, 将图片转换为特征向量
- 使用全连接层, 将特征向量转变为向量 $arrow(q) (s_t , dot.op ; bm(w)_t)$, 向量中元素 $i$ 代表了特定操作 $a_i$ 的拟合最优动作价值函数值 $q (s_t , a_i ; bm(w)_t)$

=== 最优动作价值函数的特点 <sec:最优动作价值函数的特点>

根据#cross-link("/reinforce_learning/ch1.typ", reference: <sec:回报与折扣>)[回报]的递推关系

$
U_t = R_t + gamma U_(t + 1)
$

代入#cross-link("/reinforce_learning/ch1.typ", reference: <sec:动作价值函数>)[动作价值函数]的定义，得到贝尔曼期望方程

$
Q_pi (s_t , a_t) & = bb(E) [U_t \| s_t , a_t , pi]\
 & = bb(E) [R_t + gamma Q_pi (S_(t + 1) , A_(t + 1)) \| s_t , a_t , pi]
$

使用一条实际观测到的转移，可以构造关于右侧期望的单样本估计 $r_t + gamma Q_pi (s_(t + 1) , a_(t + 1))$。它是随机估计量，不等同于真实的期望值。

对于最优动作价值函数，下一状态应选择价值最大的动作，因此有贝尔曼最优方程

$
Q^(\*) (s_t , a_t) = bb(E) [R_t + gamma max_a Q^(\*) (S_(t + 1) , a) \| s_t , a_t]
$

据此，使用#cross-link("/reinforce_learning/ch6.typ", reference: <sec:蒙特卡洛期望估计>)[蒙特卡洛期望估计]的单样本思想，可得到自举目标。

=== DQN 的目标

根据#link(<sec:最优动作价值函数的特点>)[最优动作价值函数的特点]与#link(<sec:时序差分学习的分析>)[时序差分学习的分析]，DQN 通过贝尔曼最优方程构造训练目标。

对于经验 $(s_t , a_t , r_t , s_(t + 1))$，使用在线网络参数 $bm(w)_t$ 评估实际执行的动作，而不是直接取当前状态所有动作的最大值。

$
q_t = q (s_t , a_t ; bm(w)_t)
$

对于非终止状态，TD 目标为

$
y_t = r_t + gamma max_a q (s_(t + 1) , a ; bm(w)_t)
$

对于终止转移，目标为 $y_t = r_t$。更新网络时将 $y_t$ 视为常量，即停止目标分支的梯度传播。实际 DQN 通常采用独立的目标网络来提高稳定性（参见 #cross-link("/reinforce_learning/ch8.typ", reference: <sec:TargetNetwork>)[Target Network]）。

=== DQN 的学习过程 <sec:DQN的学习过程>

DQN 可以通过如下的时间差分学习, 在每一次学习的每个时刻 $t$ 更新模型

+ 将当前状态 $s_t$ 输入模型得到输出向量 $arrow(q) (s_t , a ; bm(w)_t)$
+ 通过行为策略选择动作（纯贪婪情况下为最有价值的操作 $a_t = op("arg max", limits: #true)_a q (s_t , a ; bm(w)_t)$），以及对应的预测价值 $q_t = q (s_t , a_t ; bm(w)_t)$ \(注意, 训练时模型预测使用的是 $a_t$, 而不是 $op("arg max", limits: #true)_a q (s_t)$)
+ 根据链式法则求导得到 $bm(d)_(w , t) = frac(d q (s_t , a_t ; bm(w)_t), d bm(w)) \|_(bm(w) = bm(w)_t)$
+ 角色执行操作, 进入下一状态 $s_(t + 1)$, 同时给出奖励 $r_t$
+ 对未来动作价值进行评估 $tilde(q)_(t + 1) = max_a q (s_(t + 1) , a ; bm(w)_t)$
+ 计算 TD 目标 $y_t = r_t + gamma tilde(q)_(t + 1)$ 与 TD 误差 $delta_t = q_t - y_t$
+ 使用梯度下降更新模型 $bm(w)_(t + 1) = bm(w)_t - alpha delta_t bm(d)_(w , t)$

注意 $tilde(q)_(t + 1) = max_a q (s_(t + 1) , a ; bm(w)_t)$ 中, 模型的参数为 $t$ 时刻的, 它是更新前的网络对下一状态的估计，与更新后的预测应区分
