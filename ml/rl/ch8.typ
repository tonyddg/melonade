#import "/book.typ": book-page, cross-link, templates
#show: book-page.with(title: "DQN 的改进")
#import "/utility/include.typ": *

= DQN 的改进

== 高估问题 <sec:高估问题>

=== 高估问题的原因

- 对含噪声的观测取最大值
  - 对于随机变量 $X$, 有观测 $x_i$ 与包含均值为 $0$ 噪声的观测 $q_i$ 显然 $m e a n (x) = bb(E) [m e a n (q)]$, 但 $max (x) lt.eq bb(E) [max (q)]$
  - 模型对 $Q^(\*) (s , a)$ 的估计 $max_a q (s , a ; bm(w))$ 中也出现了最大化 $max$ 因此也存在高估问题, 因而对最大值的估计可能存在期望意义上的正偏差，并不表示每次预测都高于真实值
- TD 目标使用了模型的预测 \(自举, Boostrapping), 而模型预测是高估的
  - 在 TD 目标中 $y_t = r_t + gamma max_a q (s_(t + 1) , a ; bm(w)_t)$ 使用了高估的预测, 因此 TD 目标也是高估的
  - 模型在训练时需要拟合高估的 TD 目标, 导致模型的预测的高估传播回自己, 导致进一步高估真实值

在以上两个因素作用下, 将形成正反馈不断增大高估误差

此外, DQN 的高估是非均匀的

- 在 TD 目标高估中, DQN 会拟合输入 $(s , a)$, 因此当输入越常被用于训练, 对输入 $(s , a)$ 的高估就越严重, 由#cross-link("/reinforce_learning/ch7.typ", reference: <sec:经验回放>)[经验回放]可知, Transition 并非均匀的, 因此高估是非均匀的

#problem_box(
  title: [DQN 高估与错误决策],
  problem: [
    给定真实动作价值 $Q^(\*) (s , a_1) = 100 , Q^(\*) (s , a_2) = 80$，以及网络预测 $q (s , a_1) = 110 , q (s , a_2) = 120$。试比较真实最优动作与网络的贪婪决策。
  ],
)[

真实最优动作是 $a_1$，因为 $100 > 80$。但是网络的贪婪决策会选择 $a_2$，因为 $120 > 110$。两种动作分别被高估了 $10$ 与 $40$，可见不均匀的高估会改变动作的相对排序。

]

=== Target Network <sec:TargetNetwork>

可以缓解高估问题, 由论文 #link("https://www.nature.com/articles/nature14236")[Human-level control through deep reinforcement learning]

Target Network 中, 除了 DQN, 还存在一个 Target Network $q (s , a ; bm(w)^(-))$, 其模型与 $q (s , a ; bm(w))$ 完全一致

Target Network 中, 通过使用 $q (s , a ; bm(w)^(-))$ 生成 TD 目标, 而不是 $q (s , a ; bm(w))$, 且 TD 目标仅用于更新 $bm(w)$, 减弱了目标值随在线网络快速变化而产生的不稳定性，但并不消除自举或最大化偏差

目标网络可定期硬更新为在线网络参数（原始 DQN 常用），也可用 Polyak 软更新公式 $bm(w)^(-) = tau bm(w) + (1 - tau) bm(w)^(-)$ 进行更新 \(通常 $tau$ 极小如 $0.005$)

=== Double DQN <sec:DoubleDQN>

可以大幅改善高估问题, 由论文 #link("https://arxiv.org/abs/1509.06461")[Deep Reinforcement Learning with Double Q-learning]

Double DQN 实际上仅是 #link(<sec:TargetNetwork>)[Target Network] 的改进, 同样存在两个完全相同的网络 DQN $bm(w)$ 与 Target Network $bm(w)^(-)$

在 Double DQN 中, 调整了 TD 目标的获取算法, 将其分解为以下两步

首先根据 DQN 获取最优动作 \(Selection)

$
tilde(a)_(t + 1) = op("arg max", limits: #true)_a q (s_(t + 1) , a ; bm(w)_t)
$

然后根据 Target Network 估计 TD 目标中 \(Evaluation)

$
y_t = r_t + gamma q (s_(t + 1) , tilde(a)_(t + 1) ; bm(w)^(-))
$

通过分解为两步, 保证 Double DQN 做出的估计更小, 进一步减弱了目标值随在线网络快速变化而产生的不稳定性，但并不消除自举或最大化偏差问题, 但依然无法消除高估问题

$
q (s_(t + 1) , tilde(a)_(t + 1) ; bm(w)^(-)) lt.eq max_a q (s_(t + 1) , a ; bm(w)^(-))
$

== 对决网络 <sec:对决网络>

对决网络 \(Dueling Network) 同样为对价值网络 DQN 的一种改进 \
该网络由论文 #link("https://arxiv.org/abs/1511.06581")[Dueling Network Architectures for Deep Reinforcement Learning] 提出

=== 优势函数的导出

根据#cross-link("/reinforce_learning/ch1.typ", reference: <sec:术语>)[强化学习术语]可知

最优动作价值函数 $Q^(\*) (s , a)$ 衡量了状态 $s$ 下做出动作 $a$ 在最优策略下未来回报的期望

$
Q^(\*) (s , a) = max_pi Q_pi (s , a)
$

状态价值函数 $V_pi (s)$ 衡量了状态 $s$ 下使用策略 $pi$ 得到未来回报的期望

$
V_pi (s) = bb(E)_A [Q_pi (s , A)]
$

类似的可以定义最优状态价值函数

$
V^(\*) (s) = max_pi V_pi (s)
$

由此引出优势函数 \(Advantage function)

$
A^(\*) (s , a) = Q^(\*) (s , a) - V^(\*) (s)
$

使用 $V^(\*) (s)$ 衡量当前状态下能够得到回报的基准, $Q^(\*) (s , a)$ 衡量特定动作的回报, 二者的差即可体现出状态 $s$ 下做出动作 $a$ 是否具有优势

=== 优势函数的性质

根据最优状态价值函数 $V^(\*) (s)$ 的定义, 以下不做证明的给出结论

$
V^(\*) (s) = max_a Q^(\*) (s , a)
$

对优势函数定义两侧取关于动作 $a$ 的最大值有

$
max_a A^(\*) (s , a) = max_a Q^(\*) (s , a) - V^(\*) (s) = 0
$

对优势函数定义进行变形即可得到关于最优动作价值函数的另一种定义

$
Q^(\*) (s , a) = V^(\*) (s) + A^(\*) (s , a) - max_a A^(\*) (s , a)
$

=== Dueling Network 的结构

在 Dueling Network 中, 模型并不会直接计算最优动作价值函数 $Q^(\*)$, 而是计算优势函数 $A^(\*)$ 与状态价值函数 $V^(\*)$, 此时模型结构如下图所示

#align(center, image("src/ch8_1.png", width: 90%))

模型中分为两个网络, 其中

- $a (s , a ; bm(w)^A)$ 用于拟合优势函数 $A^(\*)$, 网络输出为向量 $arrow(a) (s , dot.op ; bm(w)^A)$
- $v (s ; bm(w)^V)$ 用于拟合最优状态价值函数 $V^(\*)$, 网络输出为单个标量
- 两个网络可以共享用于提取状态特征的卷积层

得到了通过模型中的两个网络 $a , v$ 即可得到模型所需近似的最优动作价值函数 $Q^(\*)$ 满足 \(记 $bm(w) = (bm(w)^a , bm(w)^v)$)

$
q (s , a ; bm(w)) = v (s ; bm(w)^v) + a (s , a ; bm(w)^a) - max_(a prime) a (s , a prime ; bm(w)^a)
$

由网络结构可以发现, Dueling Network 虽然与 #cross-link("/reinforce_learning/ch2.typ", reference: <sec:DQN的结构>)[DQN 的结构]存在差异, 但二者具有完全相同的输入与输出

在训练 Dueling Network 时也将直接针对 $q (s , a ; bm(w))$ 进行训练, 而不会单独训练 $a , v$

因此 Dueling Network 可以使用与 $D Q N$ 完全相同的算法用于训练, 也可以使用#cross-link("/reinforce_learning/ch7.typ")[改进 TD 算法]与 #link(<sec:DoubleDQN>)[Double DQN] 达到最好效果

=== Dueling Network 的分析

在 Dueling Network 中, 将单个目标 $Q^(\*)$ 拆分为 $A^(\*) , V^(\*)$ 以优化网络的结构

但如果直接使用 $Q^(\*) = A^(\*) + V^(\*)$, 当 $A^(\*)$ 与 $V^(\*)$ 出现方向相反, 大小相同的误差时, 无法被发现与抵消, 称为非唯一性问题

通过引入理论上恒等于 $0$ 的 $max_a A^(\*) (s , a)$ 则避免了这一问题

=== Dueling Network 的改进

在实践中发现, 如果使用 $m e a n$ 代替 $max$ 模型可能得到更好的效果, 但没有严格的理论依据

$
q (s , a ; bm(w)) = v (s ; bm(w)^v) + a (s , a ; bm(w)^a) - m e a n_(a prime) a (s , a prime ; bm(w)^a)
$

实际使用中更广泛使用上式。采用均值中心化时，两个分支不必严格等于最优状态价值与理论优势函数；其组合才是网络的 Q 值估计。

== 其他 DQN 改进

=== Epsilon-Greedy 决策 <sec:Epsilon-Greedy决策>

传统 DQN 在决策时, 总会选择预测价值 $Q^(\*)$ 最大的动作执行

然而在训练 DQN 时, 如果总是仅选择预测价值最大的动作, 而没有去探索其他动作, 可能导致模型陷入局部最优, 没有找到真正最优的动作

Epsilon-Greedy 决策算法中模型在学习时, 虽然在大部分情况下依然选择执行预测价值最大的动作执行, 但存在小概率选择均匀地随机抽取一个动作执行, 即

$
a_t = cases(delim: "{", op("arg max", limits: #true)_a q (s_t , a ; bm(w)_t) & , P = 1 - epsilon ,, "均匀抽样" & , P = epsilon)
$

在使用 Epsilon-Greedy 决策时

- 大的 $epsilon$ 可以让模型更倾向于探索, 从而学习到更丰富的经验, 得到更快的收敛速度
- 小的 $epsilon$ 可以保证模型更倾向于依据判断做出决策, 如果模型已经收敛则能得到更好的模型性能

因此实际的 $epsilon$ 并非固定的, 而是一个随着训练中动作决策次数减小的量, 满足

$
epsilon = epsilon_("final") + (epsilon_("start") - epsilon_("final")) exp (- s / s_("decay"))
$

其中

- $epsilon_("start")$ 模型开始时的探索倾向 $epsilon$, 通常较大, 如 $0.9$
- $epsilon_("final")$ 模型结束时的探索倾向 $epsilon$, 通常较小, 如 $0.05$
- $s$ 训练中模型做出动作的次数
- $s_("decay")$ 模型由探索转向判断的决策次数

=== 噪声网络

噪声网络 \(Noisy Network) 可以显著提高 DQN 的表现, 此外还可应用在包括 #cross-link("/reinforce_learning/ch4.typ")[Actor-Critic 算法] 在内的大部分深度强化学习网络中

在噪声网络中, 参数的值并不是使用单个值描述, 而是使用均值与标准差表示, 此时使用参数 $bm(mu) , bm(sigma)$ 代替单个参数 $bm(w)$, 三者形状完全相同

模型在正向传播时, 还需要输入量 $bm(xi)$, 输入量 $bm(xi)$ 具有与 $bm(w)$ 相同的形状, 每个位置的元素可来自标准正态分布 $N (0 , 1)$ 的随机采样；也可使用因子化噪声

此时参数 $bm(w)$ 满足

$
bm(w) = bm(mu) + bm(sigma) circle.stroked.tiny bm(xi)
$

其中运算 $circle.stroked.tiny$ 为对应位置相乘

噪声网络在

- 训练时, 使用梯度下降更新参数 $bm(mu) , bm(sigma)$, 二者分别具有独立的学习率 $alpha_mu , alpha_sigma$
- 使用时, 令 $bm(xi) = bm(0)$, 保证模型的稳定性 \(训练时正向传播依然需要 $bm(xi)$)

在强化学习中使用噪声网络

- 训练开始时, 随机的参数可以代替 #link(<sec:Epsilon-Greedy决策>)[Epsilon-Greedy 决策], 实现模型的探索, 并且由于标准差 $bm(sigma)$ 能自适应更新, 表现优于 Epsilon-Greedy 决策, 且可用于 Actor-Critic 算法
- 训练中, 参数的扰动也可以增加训练的鲁棒性, 防止参数小的扰动导致模型性能急剧变化
