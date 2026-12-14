#import "/book.typ": book-page, cross-link, templates
#show: book-page.with(title: "策略学习")
#import "/utility/include.typ": *

= 策略学习

本文介绍强化学习中的#cross-link("/reinforce_learning/ch1.typ", reference: <sec:强化学习的方向>)[策略学习] \(Policy-Based Reinforcement Learning)

== 策略学习分析 <sec:策略学习分析>

策略学习即通过一种特殊的神经网络, 策略网络, 拟合最优的策略函数 $pi^(\*) (a \| s)$ 根据拟合得到的 $pi (a \| s)$ 与当前场景 $s_t$, 即可获得当前场景下, 各个操作的概率分布 \(对于有限的操作, 体现为一个一维向量), 通过对概率分布随机抽样, 确定当前需要执行的操作

对于状态有限的场景, 仅需要分别计算每个状态下的最优策略即可得到最优策略 \
但在普遍情况下, 场景数量接近无限个, 就需要通过神经网络来拟合这个最优策略

== 策略网络

使用 $pi (a \| s ; bm(theta))$ 表示策略网络拟合的策略

- $s$ 策略网络输入的场景
- $a$ 策略网络预测评估的动作 \(不是输入)
- $bm(theta)$ 策略网络的训练参数 \(与超参数做区分)

神经网络将状态 $s_t$ 作为输入, 将当前状态 $s_t$ 下各个操作的概率分布, 并对最优策略 $pi^(\*) (a \| s)$ 进行拟合 \(不是学习的目标)

=== 策略网络的结构 <sec:策略网络的结构>

#align(center, image("src/ch3_1.png", width: 90%))

通常策略具有如图所示的结构

- 网络的前部与 #cross-link("/reinforce_learning/ch2.typ", reference: <sec:DQN的结构>)[DQN] 基本相同
- 策略网络的输出为向量 $arrow(pi) (s_t ; bm(theta)_t)$, 向量中元素 $i$ 代表了特定操作 $a_i$ 的在拟合最优策略 $pi (a_i \| s_t ; bm(theta))$ 的概率 \(假设操作有限, $A$ 满足离散概率分布)
- 由于策略网络输出的是离散的策略, 因此还要求所有操作的概率和为 $1$, 因此还需要一个而外的 Softmax 层

=== 策略网络的目标 <sec:策略网络的目标>

由#cross-link("/reinforce_learning/ch1.typ", reference: <sec:状态价值函数>)[状态价值函数] $V_pi (s_t)$ 的特性可知, 状态价值函数可用于衡量给定策略 $pi$ 在当前状态 $s_t$ 下的效果, 因此可使用状态价值函数评估策略网络拟合的策略 $pi (a \| s ; bm(theta))$, 此时有

$
V (s ; bm(theta)) = sum_(a in cal(A)) pi (a \| s ; bm(theta)) Q_pi (s , a)
$

然而状态价值函数要求给定 $s_t$, 为了让评估策略对于所有状态的效果, 可通过求状态 $s_t$ 的期望, 从而得到策略学习的目标

$
J (bm(theta)) = bb(E)_S [V (S ; bm(theta))]
$

因此, 函数 $J (bm(theta))$ 便可以评估对于训练参数为 $bm(theta)$ 的策略网络的决策效果, 对于最优的参数 $bm(theta)^(\*)$ 满足

$
bm(theta)^(\*) = op("arg max", limits: #true)_(bm(theta)) J (bm(theta))
$

=== 策略网络的梯度上升

策略网络与一般神经网络不同, 其目标 $J (bm(theta))$ 将随网络效果变好而增大, 而非一般神经网络以减小损失为目标, 因此需要通过梯度上升的方法训练, 此时

$
theta_(t + 1) = theta_t + beta dot.op frac(d V (s_t ; bm(theta)), d bm(theta))
$

其中

- $beta$ 为策略网络的学习率
- $frac(d V (s_t ; bm(theta)), d bm(theta))$ 为策略在当前状态 $s_t$ 下的状态价值函数梯度, 也称为策略梯度
  - 该梯度需要通过#link(<sec:策略梯度算法>)[策略梯度算法]计算
  - 由于目标 $J (bm(theta))$ 的表达式较为复杂, 此处使用了给定状态的状态价值函数的梯度代替

对于策略网络的学习过程#link(<sec:策略网络的学习过程>)[参见]

== 策略梯度算法 <sec:策略梯度算法>

策略梯度算法 \(Policy Gradient) 是一种专门用于计算与近似策略梯度 $frac(d V (s_t ; bm(theta)), d bm(theta))$ 的算法

下列论文给出了函数近似下的策略梯度定理及算法：

- #link("https://proceedings.neurips.cc/paper/1999/file/464d828b85b0bed98e80ade0a5c43b0f-Paper.pdf")[Policy Gradient Methods for Reinforcement Learning with Function Approximation]

=== 策略梯度的转化

对策略梯度进行如下的转换

$
frac(d V (s_t ; bm(theta)), d bm(theta)) & = frac(d upright(E) [Q_pi (s_t , A)], d bm(theta))\
 & = integral_a frac(d pi (a \| s_t) Q_pi (s_t , a), d bm(theta)) upright(d) a\
 & approx integral_a frac(d pi (a \| s_t), d bm(theta)) Q_pi (s_t , a) upright(d) a\
 & approx integral_a pi (a \| s_t) frac(d ln pi (a \| s_t), d bm(theta)) Q_pi (s_t , a) upright(d) a\
 & approx bb(E)_A [frac(d ln pi (A \| s_t), d bm(theta)) Q_pi (s_t , A)]
$

在以上转换过程中

- 此处将 $Q_pi$ 视为固定，得到逐状态的策略改进梯度；一般不能将被忽略的导数当作零。严格的策略梯度定理通过策略诱导的折扣状态占用度量对各状态的贡献求和。若目标取初始状态的期望回报，则其梯度为 $nabla_(bm(theta)) J = bb(E)_tau [sum_(t = 0)^oo gamma^t Q_pi (S_t , A_t) nabla_(bm(theta)) ln pi (A_t \| S_t ; bm(theta))]$，相关占用度量见 #cross-link("/reinforce_learning/mdp.typ", reference: <sec:占用度量>)[MDP]。
- 利用 $frac(d pi (a \| s_t), d bm(theta)) = pi (a \| s_t) frac(d ln pi (a \| s_t), d bm(theta))$, 提取出被积变量 $a$ 的概率分布函数
- 根据#cross-link("/reinforce_learning/ch1.typ", reference: <sec:期望>)[期望]的定义, 将策略梯度转换为关于操作 $A$ 的期望
- 对于离散的操作上式依然成立 \(证明相同, 略)

=== 策略梯度的估计

当动作 $cal(A)$ 为离散的, 并且动作数量极少 \(如小于 3) 时, 可直接计算

$
frac(d V (s_t ; bm(theta)), d bm(theta)) approx sum_a frac(d pi (a \| s_t), d bm(theta)) dot.op Q_pi (s_t , a)
$

然而, 对于连续的动作, 或动作数量极大的情况, 为了提高效率, 需要使用以下估计方法

将函数记为 $g (a , bm(theta)) = frac(d ln pi (a \| s_t), d bm(theta)) Q_pi (s_t , a)$

根据蒙特卡洛法, 通过对随机变量 $A tilde.op pi (a \| s_t)$ 进行有限次数 $m$ 的随机抽样 \($m$ 可以为 $1$, 且通常取 $1$), 得到 $hat(a)_i$, 并计算 $g (hat(a))$ 的平均值, 即可得到期望 $bb(E) [g (a)]$ 的估计, 同时也是策略梯度的估计, 有

$
frac(d V (s_t ; bm(theta)), d bm(theta)) approx bb(E) [g (a)] approx frac(sum_(hat(a)_i) g (hat(a)_i , bm(theta)), m)
$

在以上估计中

- 梯度 $frac(d ln pi (a \| s_t), d bm(theta))$ 可通过确定的算法计算得到
- 动作价值函数 $Q_pi (s_t , a)$ 依然是未知的, 需要通过#link(<sec:动作价值函数的估计>)[特定方法]进行估计

=== 策略网络的学习过程 <sec:策略网络的学习过程>

由于策略网络的梯度上升与策略梯度算法的特殊性, 策略网络使用如下的学习过程 \(其中认为蒙塔卡罗估计的随机抽样次数 $m = 1$)

+ 观察当前状态 $s_t$
+ 根据策略网络确定的策略 $pi (dot.op \| s_t ; bm(theta)_t)$ 进行随机抽样, 得到决策操作 $a_t$
+ #link(<sec:动作价值函数的估计>)[估计动作价值函数], 得到 $q_t approx Q_pi (s_t , a)$
+ 计算梯度 $bm(d)_t = frac(d ln pi (a \| s_t), d bm(theta))$
+ 确定策略梯度的蒙特卡洛估计 $frac(d V (s_t ; bm(theta)), d bm(theta)) approx g (a_t , bm(theta))$
+ 通过梯度上升更新模型参数 $theta_(t + 1) = theta_t + beta dot.op g (a_t , bm(theta))$

=== 动作价值函数的估计 <sec:动作价值函数的估计>

策略梯度估计中, 动作价值函数 $Q_pi (s_t , a)$ 依然是未知的, 通常有以下两种估计方法

- REINFORCE 方法
  - 在一次学习过程中, 不更新模型, 仅记录所有的 $r_t$, 同时计算 $u_t$
  - 由于 $Q_pi (s_t , a)$ 为 $U_t$ 的期望, 因此可使用观测值 $u_t$ 估计 $Q_pi (s_t , a)$, 有 $q_t approx u_t$
  - 此时, 可在学习结束后再通过记录的 $u_t$ 大批量的更新模型
- Actor-Critic 方法
  - 结合#cross-link("/reinforce_learning/ch2.typ")[价值学习]与#link(<sec:策略学习分析>)[策略学习], 通过价值学习估计 $Q_pi (s_t , a)$
  - 具体见下一节内容
