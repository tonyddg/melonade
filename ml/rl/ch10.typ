#import "/book.typ": book-page, cross-link, templates
#show: book-page.with(title: "策略学习进阶")
#import "/utility/include.typ": *

= 策略学习进阶

策略梯度相比于价值学习, 其通过策略梯度直接更新策略函数 $pi$, 可以避免当价值函数无法正确拟合最优价值函数导致策略性能无法提升的问题, 因此相比价值学习

+ 能够达到更好的最终性能, 且稳定性更高
+ 需要 Critic 收敛后才开始有效训练, 因此收敛速度往往慢于价值学习
+ 存在异策略问题

== 带有基线的 REINFORCE 模型 <sec:带有基线的REINFORCE模型>

#cross-link("/reinforce_learning/ch3.typ", reference: <sec:动作价值函数的估计>)[REINFORCE 方法]在前文中已经提及, 此处介绍其改进方法

=== 基线的引入 <sec:基线的引入>

对于原始的策略梯度计算公式为

$
frac(d V_pi (s ; bm(theta)), d bm(theta)) = bb(E)_A [frac(d ln pi (a \| s ; bm(theta)), d bm(theta)) Q_pi (A , s)]
$

定义#hl(2)[基线 (Baseline) 函数 $b$ 与随机变量 $A$ 无关], 则有带基线的策略梯度

$
frac(d V_pi (s ; bm(theta)), d bm(theta)) = bb(E)_A [bm(g) (s , A)] = bb(E)_A [frac(d ln pi (a \| s ; bm(theta)), d bm(theta)) (Q_pi (A , s) - b)]
$

现证明基线函数的引入对于策略梯度计算公式没有影响 \(推到中注意, $b , bm(theta)$ 与 $a$ 无关, 因此可以从连加中提出)

$
bb(E)_A [frac(d ln pi (a \| s ; bm(theta)), d bm(theta)) b] & = sum_(a in A) pi (a \| s ; bm(theta)) frac(d ln pi (a \| s ; bm(theta)), d bm(theta)) b\
 & = b sum_(a in A) frac(d pi (a \| s ; bm(theta)), d bm(theta))\
 & = b frac(d sum_(a in A) pi (a \| s ; bm(theta)), d bm(theta))\
 & = b dot.op frac(d 1, d bm(theta))\
 & = 0
$

虽然基线函数 $b$ 对策略梯度没有影响, 但是由于策略梯度使用了#cross-link("/reinforce_learning/ch6.typ", reference: <sec:蒙特卡洛期望估计>)[蒙特卡洛期望估计], 因此选择合适的 $b$ 降低随机变量 $bm(g) (s , A)$ 的方差, 可以提高蒙特卡洛估计的准确性

=== 基线的选择

易得, 当 $b$ 越接近 $Q_pi (s , A)$, 则随机变量 $bm(g) (s , A)$ 的方差越小

常用的基线有

- $b = y_t approx r_t + q (tilde(a)_(t + 1) , s_(t + 1))$ \(用于 #cross-link("/reinforce_learning/ch4.typ")[Actor-Critic 模型])
- $b = V_pi (s)$ \(用于 REINFORCE 方法)

=== 带有基线的 REINFORCE 方法的结构

#align(center, image("src/ch10_1.png", width: 90%))

在经典 REINFORCE 方法中

- 使用策略网络 $pi (a \| s ; bm(theta))$ 拟合最优策略, 通过策略梯度上升训练
- 在进行一个 Episode 的训练后, 使用训练轨迹确定各个时刻的回报 $u_t$ 并作为动过价值函数 $Q_pi (s_t , a_t)$ 的估计

在带有基线的 REINFORCE 模型中, 还有状态价值函数 $V_pi (s)$ 未知

为了估计状态价值函数 $V_pi (s)$, 类似 #cross-link("/reinforce_learning/ch4.typ")[Actor-Critic 模型], 通过构建一个价值网络 $v (s ; bm(w))$ 拟合状态价值函数, 最终得到如图所示类似于 Actor-Critic 模型的模型结构

=== 带有基线的 REINFORCE 方法的训练

在 REINFORCE 方法中, 训练是在一个 Episode 结束后开启的, 并将记录的训练轨迹用于更新模型参数

首先训练价值网络 $v (s ; bm(w))$

- 同样使用回报 $u_t$ 估计状态价值函数, 因此有模型目标 $y_t = u_t$ 以及误差 $delta_t = v (s_t ; bm(w)_t) - u_t$
- 对于平方误差损失函数, 则有更新模型的梯度下降公式 $bm(w)_(t + 1) = bm(w)_t - alpha delta_t frac(d v (s_t ; bm(w)), d bm(w)) \|_(bm(w) = bm(w)_t)$

然后使用策略梯度训练策略网络 $pi (a \| s ; bm(theta))$

- 使用 $u_t$ 估计 $Q_pi (s_t , a_t)$, 使用价值网络估计 $V_pi (s_t)$
- 策略梯度的蒙特卡洛估计满足 $bm(g) (s_t , a_t) = frac(d ln pi (a_t \| s_t ; bm(theta)), d bm(theta)) \|_(bm(theta) = bm(theta)_t) [u_t - v (s_t ; bm(w)_t)]$
- 有更新模型的梯度上升公式 $bm(theta)_(t + 1) = bm(theta)_t - beta delta_t frac(d ln pi (a_t \| s_t ; bm(theta)), d bm(theta)) \|_(bm(theta) = bm(theta)_t)$ \(注意 $- delta_t = u_t - v (s_t ; bm(w)_t)$)

如果不使用#cross-link("/reinforce_learning/ch7.typ", reference: <sec:基本经验回放>)[经验回放], 假设一个 Episode 共产生了 $T$ 次状态更新, 则一共可进行 $T$ 次训练

== A2C 模型 <sec:A2C模型>

A2C 模型 \(Advantage Actor-Critic, A2C), 是对基本 Actor-Critic 模型的改进

=== A2C 模型的结构

#align(center, image("src/ch10_1.png", width: 90%))

观察模型结构可以发现, A2C 模型与#link(<sec:带有基线的REINFORCE模型>)[带基线的 REINFORCE 模型]基本一致

在A2C 模型中

- Actor 策略网络结构不变, 依然为 $pi (a \| s ; bm(theta))$
- Critic 价值网络改为对状态价值函数 $V_pi (s ; bm(w))$ 进行拟合, 不再需要输入动作 $a$, 从而使网络更加简单

=== A2C 模型的训练

A2C 模型的训练则与经典 Actor-Critic 模型基本一致, 只是改用 TD 目标估计状态价值函数 $V_pi (s)$ 作为价值网络的目标, 同时取基线函数 $b = V_pi (s_t)$

首先根据 Transition ${ s_t , a_t , r_t , s_(t + 1) }$ \(可以发现 A2C 中不再需要 $tilde(a)_(t + 1)$)

- 计算 TD 目标满足 $y_t = r_t + gamma v (s_(t + 1) ; bm(w))$ \
  根据#link(<sec:A2C模型的数学解释>)[数学解释], 此处的 $y_t$ 理解为对 $V_pi (s_t)$ 的估计, 代表了模型需要拟合的真实值
- 计算价值网络的预测误差 $delta_t = v (s_t ; bm(w)) - y_t$ \
  根据#link(<sec:A2C模型的数学解释>)[数学解释], 此处的 $y_t$ 理解为对 $Q_pi (s_t , a_t)$ 的估计, 则 $- delta_t$ 即策略梯度中 $Q_pi (s_t , a_t)$ 与基线函数 $V_pi (s_t)$ 的差

根据 TD 目标使用梯度下降训练价值网络

$
bm(w)_(t + 1) = bm(w)_t - alpha delta_t frac(d v (s_t ; bm(w)), d bm(w)) \|_(bm(w) = bm(w)_t)
$

根据策略梯度的蒙特卡洛估计训练策略网络

$
bm(theta)_(t + 1) = bm(theta)_t - beta delta_t frac(d ln pi (a_t \| s_t ; bm(theta)), d bm(theta)) \|_(bm(theta) = bm(theta)_t)
$

=== A2C 模型的数学解释 <sec:A2C模型的数学解释>

首先是对于动作价值函数的蒙特卡洛估计 \(后续省略给定条件 $S_t = s_t , A_t = a_t$)

$
Q_pi (s_t , a_t) & = bb(E) [U_t \| S_t = s_t , A_t = a_t]\
 & = bb(E)_(S_(t + 1) , A_(t + 1)) [R_t + gamma Q_pi (S_(t + 1) , A_(t + 1))]\
 & = bb(E)_(S_(t + 1)) [R_t + gamma bb(E)_(A_(t + 1)) [Q_pi (S_(t + 1) , A_(t + 1))]]\
 & = bb(E)_(S_(t + 1)) [R_t + gamma V_pi (S_(t + 1)) \| S_t = s_t , A_t = a_t]\
 & approx r_t + gamma V_pi (s_(t + 1))
$

其中

- 第一步中, $U_(t + 1) = Q_pi (S_(t + 1) , A_(t + 1))$ 是由于当 $Q_pi$ 中给定的 $s_(t + 1) , a_(t + 1)$ 也成随机变量后, 二者等价
- 第二步中, 式子加号左侧的奖励 $R_t$ 仅与新状态 $S_(t + 1)$ 直接相关 \(奖励由环境状态转移的新状态直接决定)
- 第三步中, 来自状态价值函数的定义, 即根据策略取期望消除来自 $A_t$ 的随机性
- 第四步中, 即蒙特卡洛期望估计

然后是对于状态价值函数的蒙特卡洛估计也有着类似的结论

$
V_pi (S_t) & = bb(E)_(A_t) [Q_pi (s_t , A_t)]\
 & = bb(E)_(A_t , S_(t + 1)) [R_t + gamma V_pi (S_(t + 1)) \| S_t = s_t]\
 & approx r_t + gamma V_pi (s_(t + 1))
$

通过以上两个蒙特卡洛近似即可分别解释 A2C 模型中 TD 目标与策略梯度公式的合理性

而在 A2C 模型的策略梯度的蒙特卡洛估计中

$
bm(g) (s , a) & = frac(d ln pi (a_t \| s_t ; bm(theta)), d bm(theta)) \|_(bm(theta) = bm(theta)_t) [Q_pi (s_t , a_t) - V_pi (s_t)]\
 & = frac(d ln pi (a_t \| s_t ; bm(theta)), d bm(theta)) \|_(bm(theta) = bm(theta)_t) [r_t + v (s_(t + 1)) - v (s_t)]
$

- 式子 $Q_pi (s_t , a_t) - V_pi (s_t)$ 称为优势 \(Advantage) 函数, 该函数与 #cross-link("/reinforce_learning/ch8.typ", reference: <sec:对决网络>)[Dueling Network] 中的优势函数类似, 用于表示动作 $a_t$ 相对于基准的优势价值, 这也是模型名称 Advantage Actor-Critic 的来源
- 经过蒙特卡洛近似后, 优势函数部分的 $a_t$ 虽然被消去了, 但依然可以反应动作 $a_t$ 的优势
  - $r_t + v (s_(t + 1))$ 相当于给定 $s_t , s_(t + 1)$ 后对回报 $U_t$ 的估计, 收到 $a_t$ 的影响; $v (s_t)$ 相当于给定 $s_t$ 后对回报 $U_t$ 的估计, #hl(2)[与 $a_t$ 无关]
  - 当 $r_t + v (s_(t + 1)) - v (s_t) > 0$, 表示通过动作 $a_t$ 改进了角色所处的状态使期望回报增加, 反之则表明 $a_t$ 使角色所处的状态恶化
  - 因此 A2C 模型中虽然价值网络不接收 $a_t$, 但依然可通过优势 $r_t + v (s_(t + 1)) - v (s_t)$ 评价动作的好坏

=== 模型改进与比较

在 A2C 模型中, 通过使用#cross-link("/reinforce_learning/ch7.typ", reference: <sec:多步TD目标>)[多步 TD 目标], 可以显著改善模型的训练效果, 标准的 A2C 算法几乎都使用了多部 TD 目标

假设固定步数为 $m$, 则此时 A2C 的 TD 目标为

$
y_t = sum_(i = 0)^(m - 1) gamma^i r_(t + i) + gamma^m v (s_(t + m))
$

可以发现

- 当 $m = 1$, 即基础的 A2C 模型
- 当 $m = T$, 由于#cross-link("/reinforce_learning/ch7.typ", reference: <sec:最终状态的TD目标>)[最终状态的 TD 目标问题], 不再需要预测, $y_t = u_t$, 即 REINFORCE 模型

=== A3C 模型

AC 与 A2C 均为 on-policy 算法, 只能使用最新的 policy 的交互保证蒙塔卡罗估计的分布

A3C 为 A2C 的一种改进, 即将 global server 保存的参数分发到多个 worker 下, 每个 worker 交互完一轮后将梯度传递到 global server 直接加到 global server 的参数中 \(梯度下降), 每个 worker 上传完后再统一同步 global server 中的新参数

== 置信域策略优化模型 (旧)

置信域策略优化 \(trust region policy optimization，TRPO) 也是一种策略学习算法, 相比策略梯度

- 表现更加稳定, 曲线不会波动, 对学习率不敏感
- 只需要更少的经验就可以达到策略梯度相同的表现

=== 置信域方法

不同于深度学习中常用的梯度下降法, TRPO 算法中使用置信域方法寻找最优参数 $bm(theta)$

对于当前优化变量 $bm(theta)_("now")$ 定义其置信域为 $N (theta_("now"))$, 置信域是 $bm(theta)_("now")$ 的邻域, 可以是以 $bm(theta)_("now")$ 为圆心的球, 具体定义则需要由算法给出

对于优化目标 $J (bm(theta))$, 在置信域内构造函数 $L (bm(theta) \| bm(theta)_("now"))$, 函数满足

$
J (bm(theta)) approx L (bm(theta) \| bm(theta)_("now")) , forall bm(theta) in N (theta_("now"))
$

虽然 $J (bm(theta))$ 可能非常复杂, 但人为构造的 $L (bm(theta) \| bm(theta)_("now"))$ 通常能很容易求出最优值作为迭代值 $bm(theta)_("new")$

因此置信域方法中, 一次迭代分为两步

+ 做近似, 对于 $N (theta_("now"))$, 找到 $J (bm(theta)) approx L (bm(theta) \| bm(theta)_("now"))$
+ 最大化, 通过任意数值方法求出 $bm(theta)_("new") = op("arg max", limits: #true)_(bm(theta) in N (bm(theta)_("now"))) L (bm(theta) \| bm(theta)_("now"))$

=== 学习目标的近似

对于大部分策略学习算法, 目标均为函数 $J (bm(theta)) = bb(E)_S [V_pi (S)]$

为了构造 $L (bm(theta) \| bm(theta)_("now"))$ 对 $J (bm(theta))$ 进行如下近似

$
J (bm(theta)) & = bb(E)_S [V_pi (S)] = bb(E)_S [bb(E)_(A tilde.op pi (dot.op , s ; bm(theta))) Q_pi (S , A)]\
 & = bb(E)_S [sum_(a in A) pi (a \| S ; bm(theta)) Q_pi (S , A)]\
 & = bb(E)_S [sum_(a in A) pi (a \| S ; bm(theta)_("now")) frac(pi (a \| S ; bm(theta)), pi (a \| S ; bm(theta)_("now"))) Q_pi (S , A)]\
 & = bb(E)_(S , A tilde.op pi (dot.op , s ; bm(theta)_("now"))) [frac(pi (A \| S ; bm(theta)), pi (A \| S ; bm(theta)_("now"))) Q_pi (S , A)]\
 & approx 1 / T sum_(i = 0)^T frac(pi (a_i \| s_i ; bm(theta)), pi (a_i \| s_i ; bm(theta)_("now"))) u_i
$

在以上推导中

- 通过前几步的推导, 将期望中的 $A tilde.op pi (dot.op , s ; bm(theta))$ 转为了 $A tilde.op pi (dot.op , s ; bm(theta)_("now"))$, 这是因为学习轨迹中的 $a$ 来自 $pi (dot.op , s ; bm(theta)_("now"))$, 只有经过这步转换才能保证后续蒙特卡洛估计的准确性
- 在此处的#cross-link("/reinforce_learning/ch6.typ", reference: <sec:蒙特卡洛期望估计>)[蒙特卡洛期望估计]中, 使用了整个 episode 从 $t = 0$ 到 $t = T$ 的所有 Transition 的均值, 而不是随机梯度中以一个采样估计均值
- 在此处还是用了蒙特卡洛近似 $Q_pi (s_t , a_t) = u_t$ 估计动作价值函数

由此即可得到

$
L (bm(theta) \| bm(theta)_("now")) = 1 / T sum_(i = 0)^T frac(pi (a_i \| s_i ; bm(theta)), pi (a_i \| s_i ; bm(theta)_("now"))) u_i
$

=== TRPO 的训练流程

TRPO 算法与 REINFORCE 类似, 都需要在一个 Episode 结束后才开始训练, 但在训练过程中必须记录训练轨迹 ${ s_t , a_t , r_t , pi (a_i \| s_i ; bm(theta)_("now")) }_(t = 0)^T$

+ 根据训练轨迹, 计算回报 $u_t$
+ 通过训练轨迹构造函数 $L (bm(theta) \| bm(theta)_("now")) = 1 / T sum_(i = 0)^T frac(pi (a_i \| s_i ; bm(theta)), pi (a_i \| s_i ; bm(theta)_("now"))) u_i$
+ 在置信域 $N (bm(theta)_("now"))$ 内使用任意数值方法搜索 $bm(theta)_("new") = op("arg max", limits: #true)_(bm(theta) in N (bm(theta)_("now"))) L (bm(theta) \| bm(theta)_("now"))$

== 策略学习其他改进

=== 熵正则 <sec:熵正则>

策略学习中, 无法使用 #cross-link("/reinforce_learning/ch8.typ", reference: <sec:Epsilon-Greedy决策>)[Epsilon-greedy 策略]使模型能在训练早期时进行探索

如果不加干预地进行策略学习, 策略网络 $pi (dot.op \| s ; bm(theta))$ 的输出概率质量分布很有可能集中在单个动作上, 但其他动作被抽样到的概率几乎为 $0$

首先定义概率分布的熵用于评价概率分布的集中性

$
H (s ; bm(theta)) = bb(E)_(A tilde.op pi (dot.op \| s ; bm(theta))) [- ln pi (A \| s ; bm(theta))] = - sum_(a in A) pi (a \| s ; bm(theta)) dot.op ln pi (a \| s ; bm(theta))
$

当概率分布越集中则熵越小, 因此可将熵作为训练目标的正则项, 此时策略学习的目标变为 \($lambda$ 为超参数)

$
op("arg max", limits: #true)_(bm(theta)) J (bm(theta)) + lambda bb(E)_S [H (S ; bm(theta))]
$

熵 $H (s ; bm(theta))$ 的梯度有 \(注意乘法的求导法则, 基本思路与#cross-link("/reinforce_learning/ch3.typ", reference: <sec:策略梯度算法>)[策略梯度]一致)

$
frac(d H (s ; bm(theta)), d bm(theta)) & = - sum_(a in A) frac(d pi (a \| s ; bm(theta)) dot.op ln pi (a \| s ; bm(theta)), d bm(theta))\
 & = - sum_(a in A) pi (a \| s ; bm(theta)) frac(d ln pi (a \| s ; bm(theta)), d bm(theta)) [ln pi (a \| s ; bm(theta)) + 1]\
 & = - bb(E)_A [frac(d ln pi (A \| s ; bm(theta)), d bm(theta)) [ln pi (A \| s ; bm(theta)) + 1]]
$

因此熵正则下的策略梯度满足 \(函数 $b$ 为#link(<sec:基线的引入>)[基线])

$
g prime (s_t , a_t , bm(theta)_t) = frac(d ln pi (a_t \| s_t ; bm(theta)), d bm(theta)) \|_(bm(theta) = bm(theta)_t) [Q_pi (s_t , a_t) - b - lambda (ln pi (a_t \| s_t ; bm(theta)) + 1)]
$

== TRPO

此处使用了强化学习中公式常用的简单记法

- $p [pi (bm(theta))]$ 表示在使用策略 $pi (bm(theta))$ 与环境交互的条件下的概率分布 \($p$ 即概率分布函数), 此时 $T tilde.op p [pi (bm(theta))]$ 即表示交互轨迹的随机变量 $T$ \(采样结果为 $tau$) 是从概率分布 $p [pi (bm(theta))]$ 采样的 \(类似的可以是 $S , A$)
- 如果只有一个策略 $theta$, 可直接简写为 $p$, 否则可也可简写为 $p (bm(theta))$
- $bb(E)_(T tilde.op p (bm(theta))) [sum_(t = 0)^oo f (s_t , a_t)]$ 则表示从策略 $pi (bm(theta))$ 与环境所有交互轨迹中采样, 沿采样得到的交互轨迹 $tau$ 中的 $s_t , a_t$ 基于函数 $f$ 求和, 例如动作价值函数 $Q_(pi (bm(theta))) (s , a)$ 就可以表示为

$
Q_(pi (bm(theta))) (s , a) = bb(E)_(tau tilde.op p (bm(theta) , s_0 = s , a_0 = a)) [sum_(t = 0)^oo gamma^t r (s_t , a_t)]
$

- 由于 $bb(E)_(tau tilde.op p (bm(theta))) [sum_(t = 0)^oo f (s_t , a_t)]$ 表示策略 $pi (bm(theta))$ 与环境交互的所有可能性, 因此实际上以下两者等价

$
bb(E)_(tau tilde.op p (bm(theta))) [sum_(t = 0)^oo f (s_t , a_t)] = sum_(t = 0)^oo bb(E)_(s_t tilde.op p (bm(theta))) [bb(E)_(a_t tilde.op pi (dot.op \| s_t ; bm(theta))) [f (s_t , a_t)]]
$

策略学习的目标函数 $J (theta)$ 由于使用了期望消去了所有参数, 可以表示为

$
J (theta) & = sum_(t = 0)^oo bb(E)_(s_t tilde.op p (bm(theta))) [bb(E)_(a_t tilde.op pi (dot.op \| s_t ; bm(theta))) [gamma^t r (s_t , a_t)]]\
J (theta) & = bb(E)_(tau tilde.op p (bm(theta))) [sum_(t = 0)^oo gamma^t r (s_t , a_t)]\
J (theta) & = bb(E)_(s_t tilde.op p (bm(theta))) [bb(E)_(a_t tilde.op pi (dot.op \| s_t ; bm(theta))) [Q_(pi (bm(theta))) (s_t , a_t)]]\
J (theta) & = bb(E)_(s tilde.op p (bm(theta))) [V_(pi (bm(theta))) (s)]\
$

=== 策略梯度的缺点

一般神经网络中, 过大的梯度下降步长最多只会导致网络性能的暂时下降, 但在强化学习中将导致以下循环

+ 梯度错误或过大导致策略性能下降
+ 策略性能下降导致交互数据变差
+ 变差的交互数据更新网络导致梯度方向更加不正确

因此需要寻找一种方法保证梯度方向能够单调递增, 即置信域

=== 重要性采样 <sec:重要性采样>

对于给定分布 $p , q$, 现有以下待求期望

$
y = bb(E)_(X tilde.op q) f (x)
$

如果可以从分布 $q$ 中采样得到 $y_q = f (x)$, 那么就可以作为 $y$ 的蒙特卡洛估计

但是如果 $f (x)$ 计算非常复杂, 且只能得到 $p$ 分布中采样得到的 $y_p = f (x)$, 由于分布不同, 不能直接使用 $y_p$ 作为 $y$ 的蒙特卡洛估计

现将式 $y$ 使用求和形式展开 \(对于积分形式展开的连续随机变量结果相同)

$
y & = 1 / N sum_(i = 0)^N q (x_i) f (x_i)\
y & = 1 / N sum_(i = 0)^N frac(q (x_i), p (x_i)) p (x_i) f (x_i)\
y & = bb(E)_(X tilde.op p) frac(q (x), p (x)) f (x)
$

因此对于 $X tilde.op p$ 待求期望 $y$ 的蒙特卡罗估计满足

$
y = bb(E)_(X tilde.op q) f (x) approx frac(q (x), p (x)) f (x)
$

=== 策略提升计算

不同于直接对目标函数 $J (theta)$ 求导, 对于策略网络的旧参数 $theta$ 与更新后的参数 $theta prime$, TRPO 使用两个参数在目标函数衡量下的差值 $J (theta prime) - J (theta)$ 作为优化目标, 该函数直观地反映了策略性能的提升

新目标 $J (theta prime) - J (theta)$ 满足

$
J (theta prime) - J (theta) & = bb(E)_(tau tilde.op p_(pi (bm(theta) prime))) [sum_(t = 0)^oo gamma^t A_(pi (bm(theta))) (s_t , a_t)]\
J (theta prime) - J (theta) & = sum_(t = 0)^oo bb(E)_(s_t tilde.op p (bm(theta prime))) [bb(E)_(a_t tilde.op pi (dot.op \| s_t ; bm(theta) prime)) [gamma^t A_(pi (bm(theta))) (s_t , a_t)]]
$

在训练策略时, 仅收集了旧参数交互的轨迹 $tau tilde.op p (theta)$, 而没有新参数的轨迹, 因此上式 $J (theta prime) - J (theta)$ 中虽然可以确定优势函数 $A_(pi (bm(theta))) (s_t , a_t)$ 无法通过蒙特卡罗估计得到 $J (theta prime) - J (theta)$ \(注意传入优势函数的 $s , a$ 采样自新策略)

可以利用#link(<sec:重要性采样>)[重要性采样]以及部分近似估计确定 $J (theta prime) - J (theta)$ 满足

$
J (theta prime) - J (theta) & = sum_(t = 0)^oo bb(E)_(s_t tilde.op p (bm(theta prime))) [bb(E)_(a_t tilde.op pi (dot.op \| s_t ; bm(theta) prime)) [gamma^t A_(pi (bm(theta))) (s_t , a_t)]]\
J (theta prime) - J (theta) & = sum_(t = 0)^oo bb(E)_(s_t tilde.op p (bm(theta prime))) [bb(E)_(a_t tilde.op pi (dot.op \| s_t ; bm(theta))) [frac(pi (a_t \| s_t ; bm(theta) prime), pi (a_t \| s_t ; bm(theta))) gamma^t A_(pi (bm(theta))) (s_t , a_t)]]\
J (theta prime) - J (theta) & approx sum_(t = 0)^oo bb(E)_(s_t tilde.op p (bm(theta))) [bb(E)_(a_t tilde.op pi (dot.op \| s_t ; bm(theta))) [frac(pi (a_t \| s_t ; bm(theta) prime), pi (a_t \| s_t ; bm(theta))) gamma^t A_(pi (bm(theta))) (s_t , a_t)]]
$

在以上推导中

+ 第一步通过重要性采样将 $a_t$ 转化为采样自旧策略 $pi (a_t \| s_t ; bm(theta))$
+ 第二步认为不同策略下状态 $s$ 的分布近似

=== TRPO 的训练 <sec:TRPO的训练>

TRPO 除了使用 $J (theta prime) - J (theta)$ 作为训练目标, 更进一步地, 为了防止策略急剧变化, 保证每次梯度更新策略都能提升, 还约束更新后的策略与旧策略间的 KL 散度不能超过阈值 $epsilon.alt$, 有训练目标

$
& theta prime = op("arg max", limits: #true)_(theta prime) sum_(t = 0)^oo bb(E)_(s_t tilde.op p (bm(theta))) [bb(E)_(a_t tilde.op pi (dot.op \| s_t ; bm(theta))) [frac(pi (a_t \| s_t ; bm(theta) prime), pi (a_t \| s_t ; bm(theta))) gamma^t A_(pi (bm(theta))) (s_t , a_t)]]\
 & s . t . bb(E)_(s_t tilde.op p (bm(theta))) D_("KL") [pi (dot.op \| s_t ; bm(theta) prime) parallel pi (dot.op \| s_t ; bm(theta))] lt.eq epsilon.alt
$

由于优化目标中使用了约束, TRPO 无法使用梯度下降训练, 其训练方法较为复杂, 一般不会使用

=== 补充: KL 散度

KL 散度即相对熵, 用于衡量两个概率分布 $p , q$ 之间的差异, 对于随机变量 $x$ 的所有可能取值的集合 $X$, 计算方式为

$
D_("KL") [p parallel q] = sum_(x in X) p (x) log [frac(p (x), q (x))]
$

== PPO

PPO 为对 TRPO 的改进

此处将旧参数 $theta$ 记为 $theta_("old")$, 新参数 $theta prime$ 即求导变量记为 $theta$

=== 目标的损失函数

针对 #link(<sec:TRPO的训练>)[TRPO 的训练] 中目标, 如果忽略其中的约束, 并使用蒙特卡洛估计, 则可以得到

$
L_t (theta) & = bb(E)_(s_t tilde.op p (bm(theta)_("old"))) [bb(E)_(a_t tilde.op pi (dot.op \| s_t ; bm(theta)_("old"))) [frac(pi (a_t \| s_t ; bm(theta)), pi (a_t \| s_t ; bm(theta)_("old"))) A_(pi (bm(theta)_("old"))) (s_t , a_t)]]\
 & approx frac(pi (a_t \| s_t ; bm(theta)), pi (a_t \| s_t ; bm(theta)_("old"))) A_(pi (bm(theta)_("old"))) (s_t , a_t)\
 & approx frac(pi (a_t \| s_t ; bm(theta)), pi (a_t \| s_t ; bm(theta)_("old"))) [r_t + gamma v (s_(t + 1) \| w) - v (s_t \| w)]\
 & = r_t (theta) A_t
$

在上述推导过程中

+ $L_t$ 为原始目标中, 时刻 $t$ 下的损失, 完整损失为 $L (theta) = sum_(t = 0)^oo gamma^t L_t (theta)$
+ 第一步即对原始目标中期望的蒙特卡洛估计
+ 由于 PPO 仍属于 AC 结构, 因此其价值网络 $v (s \| w)$ 为对状态价值函数的估计, 关于如何使用状态价值函数估计优势函数参考 #link(<sec:A2C模型的数学解释>)[A2C 模型的数学解释]
+ 为了简便, 此处将重要性采样系数表示为 $r_t (theta) = frac(pi (a_t \| s_t ; bm(theta)), pi (a_t \| s_t ; bm(theta)_("old")))$, 将优势函数表示为 $A_t = A_(pi (bm(theta)_("old"))) (s_t , a_t)$, 梯度下降时分母为常数, 分子通过策略梯度求解, 同样的优势函数部分也视为常数

在实际使用中

+ 将不会计算 $L (theta)$, 而是将一条轨迹上所有 $L_t$ 合并为一个 batch, 通过梯度下降更新网络参数
+ 重要性采样需要用到旧网络的参数, 且当策略差别过大时即使有重要性采样蒙特卡洛估计的方差将过大, 因此一般仅使用当前策略交互得到的轨迹更新网络, 因此标准 PPO 通常归为 On-Policy 算法，使用最近一次采样的轨迹进行多个小批次更新，并通过重要性比率约束策略变化；它通常不使用长期经验回放。

这里的 $L_t$ 是需要最大化的代理目标；若使用 PyTorch 等框架的梯度下降优化器，策略损失应取其负值。PPO 的改进都基于该代理目标进行。

=== 截断损失函数

PPO 使用如下截断代理目标（最大化）

$
L_t (theta) = min [r_t (theta) A_t , "clip" (r_t (theta) , 1 - epsilon.alt , 1 + epsilon.alt) A_t]
$

+ $"clip" (r_t (theta) , 1 - epsilon.alt , 1 + epsilon.alt)$ 截断代理目标中用于比较的比率；并不硬性约束实际概率比或 KL 散度
+ 最外层的 $min$ 实际为考虑优势函数估计为正数或负数的情况
  - 当 $A_t > 0$, $"clip"$ 仅限制 $r_t$ 不能大于 $1 + epsilon.alt$, 防止 $A_t$ 高估动作是策略错误提升
  - 当 $A_t < 0$, $"clip"$ 仅限制 $r_t$ 不能小于 $1 - epsilon.alt$

=== 优势函数的多步估计与广义优势估计

在优势函数中估计 $Q_(pi (theta)) (s_t , a_t)$ 时, 仅使用了上一步的真实奖励

可以通过引入未来 $t tilde.op m - 1$ 步真实奖励与第 $m$ 步的估计奖励降低的估计误差, 有

$
Q_(pi (theta)) (s_t , a_t) approx gamma^(m - t) v (s_m \| w) + sum_(k = t)^(m - 1) gamma^(k - t) r_k
$

此时优势函数转化为 \(上标 $(m)$ 表示采用了未来 $m - 1$ 步的真实奖励)

$
A_t^((m)) = - v (s_t \| w) + gamma^(m - t) v (s_m \| w) + sum_(k = t)^m gamma^(k - t) r_k
$

#link("https://pic1.zhimg.com/v2-e6633b398d2004849fc4efabac576e0c_r.jpg")[偏差与方差关系（外部插图）]

注意到 \(参考 #link("https://zhuanlan.zhihu.com/p/345687962");)

- 使用单步#cross-link("/reinforce_learning/ch2.typ", reference: <sec:时序差分学习>)[时序差分算法] \(TD) 估计的优势函数依赖于价值网络基于当前状态的预测, 每个状态对应的预测相同但无法保证价值网络预测结果的准确性, 因此单步 TD 算法估计结果的特点是#hl(2)[低方差, 高偏差]
- 考虑最极端的情况完全不使用神经网络预测, 即 #link(<sec:带有基线的REINFORCE模型>)[REINFORCE] 算法, 其本质即通过蒙特卡洛估计真实的优势函数, 因此其特点是#hl(2)[高方差, 低偏差]
- 多步 TD 算法即两者的混合, 通过同时使用价值网络自举预测与基于未来奖励的蒙特卡洛估计均衡方差与偏差
- 如上图所示, 偏差体现为星星 \(真实值) 与采样均值 \(同心圆中心) 的距离, 方差体现为同心圆大小, 合理的偏差与方差应保证真实值在采样范围内的同时, 采样范围尽量小

广义优势估计 \(GAE), 通过计算整个轨迹下 $m = 1 tilde.op T - t - 1$ 所有可能的多步 TD 估计的加权平均值, 进一步均衡二者, 满足

$
A_t^lambda = (1 - lambda) sum_(n = 1)^oo lambda^(n - 1) A_t^((n + t))
$

其中 $lambda$ 为超参数: 当 $lambda = 0$, 上式变为单步 TD 估计, 偏差最大; 当 $lambda = 1$, 上式变为对所有步数的 TD 估计的平均值, 偏差最小

- 对于稀疏奖励, 真实值估计难度大, 即使使用大的 $lambda$ 依然存在较大偏差, 应使用小的 $lambda approx 0.9$, 等待价值网络的收敛减小偏差让训练更加稳定
- 对于稠密奖励, 真实值易于估计, 应使用大的 $lambda approx 0.98$ 让训练更加快速

基于更新价值网络计算的第 $t$ 步的 TD 误差 $delta_t = r_t + gamma v (s_(t + 1)) - v (s_t)$ 也可以表示为

$
A_t^lambda = (1 - lambda) sum_(n = 1)^oo lambda^(n - 1) A_t^((n + t))
$

=== 约束转化为惩罚

PPO 将原始的 KL 散度约束转化为惩罚形式, 此时

$
L_t (theta) = r_t (theta) A_t - beta D_("KL") [pi (dot.op \| s_t ; bm(theta)_("old")) parallel pi (dot.op \| s_t ; bm(theta))]
$

其中惩罚因子 $beta$ 基于约束值 $d_(t a r g)$ 动态调整

- 当 $D_("KL") [pi (dot.op \| s_t ; bm(theta)_("old")) parallel pi (dot.op \| s_t ; bm(theta))] > 1.5 d_(t a r g)$, $beta arrow.l 2 beta$
- 当 $D_("KL") [pi (dot.op \| s_t ; bm(theta)_("old")) parallel pi (dot.op \| s_t ; bm(theta))] < d_(t a r g) / 1.5$, $beta arrow.l 1 / 2 beta$

=== 超参数选择

对于上述优化方法带来的超参数, 通常选择 $beta_0 = 0.3 , d_(t a r g) = 0.01 , epsilon.alt = 0.2$
