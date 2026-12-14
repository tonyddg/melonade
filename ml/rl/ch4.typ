#import "/book.typ": book-page, cross-link, templates
#show: book-page.with(title: "Actor-Critic 方法")
#import "/utility/include.typ": *

= Actor-Critic 方法

== Actor-Critic 方法分析

在#cross-link("/reinforce_learning/ch3.typ")[策略学习]中, 发现在计算状态价值函数 $V_pi (s) = sum_a pi (a \| s) Q_pi (s , a)$ 时, 动作价值函数 $Q_pi (s , a)$ 无法确定

在 Actor-Critic 方法中, 便通过#cross-link("/reinforce_learning/ch2.typ")[价值学习]来确定 $Q_pi$, 此时模型中便存在两个网络

- 策略网络 Actor \(相当于运动员)
  - $pi (a \| s ; bm(theta))$ 拟合最优策略 $pi^(\*)$
  - Actor 用于学习最优策略, 控制角色做出运动
- 价值网络 Critic \(相当于裁判)
  - $q (s , a ; bm(w))$ 拟合策略的动作价值函数 $Q_pi$ \(注意与经典价值网络的区别)
  - Critic 并不参与决策, 但是监督 Actor 的学习, 用于评价策略网络的决策效果

=== Actor-Critic 模型的结构 <sec:Actor-Critic模型的结构>

Actor-Critic 模型中, 包含了两个模型

首先是其中的策略网络, 具有如下的结构

#align(center, image("src/ch4_1.png", width: 90%))

对比#cross-link("/reinforce_learning/ch3.typ", reference: <sec:策略网络的结构>)[传统策略网络的结构], 可以发现二者结构基本一致

然后是其中的价值网络, 具有如下的结构

#align(center, image("src/ch4_2.png", width: 90%))

- 价值网络具有两个输入, 分别接受状态 $s_t$ 与 动作 $a_t$
- 对于输入的图像状态, 经过卷积得到状态的特征向量 \(部分情况下, 可以与策略网络共享这一特征提取的部分, 或完全独立)
- 对于输入的动作, 可使用 One-Hot 编码表示离散动作, 或归一化向量表示连续动作, 经过全连接层得到动作的特征向量
- 将两个特征向量合并, 再经过全连接层, 产生唯一的输出, 即价值网络对于当前状态 $s_t$ 下对动作 $a_t$ 的评分

=== Actor-Critic 的训练

Actor-Critic 模型的训练需要同时更新其中两个网络的参数 $bm(w)$ 与 $bm(theta)$

首先定义通过 Actor-Critic 模型估计的状态价值函数 \(假设动作 $A$ 是离散的随机变量)

$
V (s ; bm(theta) , bm(w)) = sum_a pi (a \| s ; bm(theta)) q (s , a ; bm(w))
$

对于策略网络 Actor $pi (a \| s ; bm(theta))$

- 其训练目标为使决策 $pi (a \| s ; bm(theta))$ 效果越来越好, 而决策效果可通过#cross-link("/reinforce_learning/ch3.typ", reference: <sec:策略网络的目标>)[策略网络]中的 $J (bm(theta)) = bb(E)_S [V (S ; bm(theta) , bm(w))]$ 评价, 以找到一组参数 $bm(theta)$ 使函数 $J (bm(theta))$ 有最大值为目标
- 由于 $J (bm(theta))$ 的复杂性, 同样会改用固定状态 $s$ 的状态价值函数 $V (s ; bm(theta) , bm(w))$ 评估
- 根据函数 $V (s ; bm(theta) , bm(w))$ 的定义可知, Actor 的学习需要通过 Critic 的监督信号 $q$ 才能确定评估决策效果的 $V (s ; bm(theta) , bm(w))$

对于价值网络 Critic $q (s , a ; bm(w))$

- 其训练目标为使打分 $q (s , a ; bm(w))$ 与实际动作价值函数 $Q_pi$ 越接近越好, 因此可以找到一组参数 $bm(w)$ 使模型的误差变为 $0$ 为目标
- 由于对回报的估计只能在一次学习结束后确定, 因此 Critic 的学习需要通过每次进入新场景的奖励 $r_t$, 通过#cross-link("/reinforce_learning/ch2.typ", reference: <sec:时序差分学习>)[时序差分学习]的方式, 以其为监督信号评估打分效果

#align(center, image("src/ch4_3.png", width: 90%))

因此如图所示, Actor-Critic 模型的本质为

- Actor 观察状态 $s_t$ 做出动作 $a_t$ 以迎合 Critic 的打分标准, 尽力使做出的动作能得到更高的分数
- Critic 观察环境的奖励, 状态以及 Actor 的动作, 尽力使打分标准准确

== Actor-Critic 模型

Actor-Critic 模型中, 结合了#cross-link("/reinforce_learning/ch2.typ", reference: <sec:DQN的学习过程>)[价值网络]与#cross-link("/reinforce_learning/ch3.typ", reference: <sec:策略网络的学习过程>)[策略网络]的学习过程, 在一次学习中同时更新两个模型

=== Critic 的学习过程

Critic 的更新与经典的#cross-link("/reinforce_learning/ch2.typ", reference: <sec:DQN的学习过程>)[价值网络]基本一致

+ 对于参数 $bm(w)_t$, 分别通过价值网络求出 $q_t = q (s_t , a_t ; bm(w)_t)$ 与 $tilde(q)_(t + 1) = q (s_(t + 1) , tilde(a)_(t + 1) ; bm(w)_t)$
+ 根据 $tilde(q)_(t + 1)$ 计算 TD 目标 $y_t = r_t + gamma tilde(q)_(t + 1)$
+ 根据 $q_t$ 与 $y_t$ 计算损失函数 $L = 1 / 2 (q_t - y_t)^2$
+ 梯度下降更新模型 $bm(w)_(t + 1) = bm(w)_t - alpha frac(d L, d bm(w)) \|_(bm(w) = bm(w)_t)$

其中

- 由于 Critic 中, 还接收输入 $a_t$, 因此在时序差分预测中, 还需要估计一个 $a_(t + 1)$
- $tilde(a)_(t + 1)$ 为模型通过 $t$ 时刻的策略网络参数 $bm(theta)_t$ 根据转移状态 $s_(t + 1)$ 做出的决策, 以此作为 $a_(t + 1)$ 的估计
- 显然 $tilde(a)_(t + 1)$ 相比更新后的参数做出的决策更不可靠, 因此 $tilde(a)_(t + 1)$ 并不会被实际执行, 仅用于 TD 算法
- 同理 $tilde(q)_(t + 1)$ 也不是真正的 $q_(t + 1)$, 二者都将在 $t$ 时刻的参数更新结束后被抛弃

由于 Critic 中, 每次更新都出现了五元组 $(s_t , a_t , r_t , s_(t + 1) , tilde(a)_(t + 1))$, 因此也称为 Sarsa 算法

#hl(2)[注意: Critic 中的 TD 算法实际为 SARSA 算法, 详细证明可参见 #cross-link("/reinforce_learning/ch7.typ", reference: <sec:SARSA算法>)[SARSA]]

=== Actor 的学习过程

Actor 的更新与经典的#cross-link("/reinforce_learning/ch3.typ", reference: <sec:策略网络的学习过程>)[策略网络]基本一致

+ 使用近似转化策略梯度 $frac(d V (s ; bm(theta) , bm(w)), d bm(theta)) approx bb(E)_A [g (A , s)]$
+ 由于 $a_t$ 来自 $pi (s_t , a ; bm(theta)_t)$ 的随机抽样, 因此使用蒙特卡洛估计 $bb(E)_A [g (A , s_t)] approx g (a_t , s_t) = frac(d ln pi (a_t \| s_t ; bm(theta)_t), d bm(theta)) q (s_t , a_t ; bm(w)_t)$
+ 使用梯度上升更新模型 $bm(theta)_(t + 1) = bm(theta)_t + beta g (a_t , s_t)$

=== Actor-Critic 的学习过程 <sec:Actor-Critic的学习过程>

通过整合以上两个

+ 首先观测当前环境得到状态 $s_t$
+ 根据策略网络 $pi (dot.op \| s_t ; bm(theta)_t)$ 随机抽样得到动作 $a_t$
+ 执行动作 $a_t$ 同时进入新状态 $s_(t + 1)$ 并确定奖励 $r_t$
+ 通过时序差分算法, 更新价值网络的参数 $bm(w)$
  + 正向传播价值网络参数, 评估 $t$ 时刻 Actor 决策的动作价值 $q_t = q (s_t , a_t ; bm(w)_t)$
  + 根据 $s_(t + 1)$, 通过策略网络 $pi (dot.op \| s_(t + 1) ; bm(theta)_t)$ 估计得到 $tilde(a)_(t + 1)$ \(并不会执行)
  + 使用 $tilde(a)_(t + 1)$ 估计未来的动作价值 $tilde(q)_(t + 1) = q (s_(t + 1) , tilde(a)_(t + 1) ; bm(w)_t)$
  + 计算 #hl(2)[TD 目标的误差] $delta_t = q_t - (r_t + gamma tilde(q)_(t + 1))$
  + 计算目标 $q$ 的梯度 $bm(d)_(w , t) = frac(d q (s_t , a_t ; bm(w)), d bm(w)) \|_(bm(w) = bm(w)_t)$
  + 梯度下降更新模型参数 $bm(w)_(t + 1) = bm(w)_t - alpha delta_t bm(d)_(w , t)$
+ 通过价值梯度算法, 更新策略网络的参数 $bm(theta)$
  + 计算 $g$ 函数中的梯度部分 $bm(d)_(theta , t) = frac(d ln pi (a_t \| s_t ; bm(theta)), d bm(theta)) \|_(bm(theta) = bm(theta)_t)$
  + 梯度上升更新模型参数 $bm(theta)_(t + 1) = bm(theta)_t + beta q_t bm(d)_(theta , t)$

=== 带有基线的策略梯度

注意到，以上 #link(<sec:Actor-Critic的学习过程>)[Actor-Critic 的学习过程] 中，Actor 使用动作价值估计 $q_t$ 作为策略梯度的权重。

为降低梯度估计的方差，可以减去不依赖当前动作的基线 $b (s_t)$，例如状态价值函数 $V_pi (s_t)$。此时使用优势估计 $q_t - V_pi (s_t)$。证明参见#cross-link("/reinforce_learning/ch10.typ", reference: <sec:基线的引入>)[基线的引入]。

如果 Critic 直接拟合状态价值函数 $v (s)$，则可使用 $r_t + gamma v (s_(t + 1)) - v (s_t)$ 作为优势的单步估计。注意这与上文 Critic 定义的误差符号相反，且不能把动作价值网络的自举目标直接视为与动作无关的基线。
