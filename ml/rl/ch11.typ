#import "/book.typ": book-page, cross-link, templates
#show: book-page.with(title: "连续控制问题")
#import "/utility/include.typ": *

= 连续控制问题

之前笔记介绍的价值学习与策略学习中, 只能用于解决动作空间中具有固定数量动作的离散动作空间 $bb(A) = { a_1 , dots.h , a_n }$

此时模型决策时的输出即为一个长度为 $n$ 的向量, 表示对各个动作的打分或动作的概率质量分布

在连续控制问题中, 动作将使用一个 $n$ 维的向量表示, 每个维度的值都是连续的, 动作空间中有无数种动作, 旧的方法不再适用

== 确定策略梯度 <sec:确定策略梯度>

确定策略梯度 \(Deterministic Policy Gradient, DPG) 算法是用于解决连续控制问题的算法之一

以下论文提出了此算法

- #link("https://proceedings.mlr.press/v32/silver14.pdf")[Deterministic Policy Gradient Algorithms] 提出基础 DPG
- #link("https://arxiv.org/abs/1509.02971")[Continuous control with deep reinforcement learning] 提出基于深度学习的 DPG, 称为 DDPG

=== DPG 的结构

#align(center, image("src/ch11_1.png", width: 90%))

DPG 的结构与 #cross-link("/reinforce_learning/ch4.typ", reference: <sec:Actor-Critic模型的结构>)[Actor-Critic 算法]的结构类似, 最大的区别在于

- DPG 的策略网络表示为 $pi (s ; bm(theta))$
  - 直接输出具体动作 \(向量) 而非分布
  - 需要使用#link(<sec:确定策略梯度的计算>)[确定策略梯度]更新参数
  - 由于动作空间通常是一个固定的区间, 因此#hl(2)[策略网络一般在输出层使用 $tanh$ 激活函数]保证输出为 $[- 1 , 1]$, 然后再将输出线性映射到要求的区间
- DPG 的价值网络表示为 $q (s , a ; bm(w))$
  - 与一般价值网络相同, 直接接收具体动作并打分, #hl(2)[但此处的 $q$ 是对 $Q^(\*)$ 的拟合], 与具体策略无关
  - 依然使用 TD 算法更新参数

特别的, DPG 的策略网咯与价值网络具体结构如下图所示

#align(center, image("src/ch11_4.png", width: 90%))

#align(center, image("src/ch11_3.png", width: 90%))

=== 确定策略梯度的计算 <sec:确定策略梯度的计算>

在确定策略梯度中, 并不使用一般策略学习的目标 $J (bm(theta))$, 而是借助价值网络 $q (s , a ; bm(w))$, 此时策略网络的目标变为

$
bm(theta)^(\*) = op("arg max", limits: #true)_(bm(theta)) q (s , pi (s ; bm(theta)) ; bm(w))
$

因此策略梯度的计算公式为

$
g (a , s , bm(theta) ; bm(w)) & = frac(d q (s , pi (s ; bm(theta)) ; bm(w)), d bm(theta))\
 & = frac(d q (s , pi (s ; bm(theta)) ; bm(w)), d pi (s ; bm(theta))) frac(d pi (s ; bm(theta)), d bm(theta))\
 & = frac(d q (s , a ; bm(w)), d a) frac(d a, d bm(theta))
$

同样通过梯度上升更新策略网络参数

$
bm(theta)_(t + 1) = bm(theta)_t + beta frac(d q (s_t , a ; bm(w)_t), d a) lr(|""_(a = a_t) dot.op frac(d a, d bm(theta))|)_(bm(theta) = bm(theta)_t)
$

=== DDPG 的改进算法

虽然 DPG 的没有类似 DQN 严重的高估问题, 但由于价值网络的更新使用了自举 \(Bootstrapping), 因此依然存在高估或低估问题, 解决方法同样是引入 #cross-link("/reinforce_learning/ch8.typ", reference: <sec:TargetNetwork>)[Target Network], 从而显著提高网络训练的稳定性

在 DPG 中, 分别有一个价值 Target Network $q (s , a ; bm(w)^(-))$ 以及策略 Target Network $pi (s ; bm(theta)^(-))$, 此时计算 TD 目标的算法如下

+ 通过策略 Target Network 确定下一时刻的动作 $tilde(a)_(t + 1) = pi (s_t ; bm(theta)^(-))$
+ 通过价值 Target Network 预测未来的回报 $tilde(q)_(t + 1) = q (s_(t + 1) , tilde(a)_(t + 1) ; bm(w)^(-))$
+ 确定 TD 目标 $y_t = r_t + gamma tilde(q)_(t + 1)$ 与 TD 误差 $delta_t = q_t - y_t$
+ 梯度下降更新价值网络参数 $bm(w)_(t + 1) = bm(w)_t - alpha delta_t frac(d q (s_t , a_t ; bm(w)), d bm(w)) \|_(bm(w) = bm(w)_t)$

在一次训练结束后, 通过加权平均更新参数 $bm(w)^(-) , bm(theta)^(-)$ \(通常 $bm(w) , bm(theta)$ 的权重较小)

$
cases(bm(w)^(-) = tau bm(w) + (1 - tau) bm(w)^(-),
bm(theta)^(-) = tau bm(theta) + (1 - tau) bm(theta)^(-))
$

除此之外

- 由于 DDPG 属于 #cross-link("/reinforce_learning/ch7.typ", reference: <sec:经验回放>)[off-policy] 算法, 因此可使用经验回放提高性能
- DDPG 的输出固定缺乏探索, 又无法使用传统的 #cross-link("/reinforce_learning/ch8.typ", reference: <sec:Epsilon-Greedy决策>)[epsilon-greedy 决策], 一般通过在策略网络输出加上一个正态分布 $epsilon.alt tilde.op N (0 , sigma)$ 的噪音 \($sigma$ 为超参数)

=== TD3 算法

参考自 #link("https://blog.csdn.net/weixin_45492196/article/details/107866309")

TD3 算法为对 DDPG 的进一步改进

- 其使用了两个价值网络 $q (s , a ; bm(w)_1) , q (s , a ; bm(w)_2)$ 进一步避免降低高估问题
- 延迟策略网络的更新, 因为价值网络如果不断波动, 将导致策略网络也无法很好地确定最优点而不断波动
- 估计 TD 目标时, 对未来状态预测的动作同样加上噪音

此时网络具有如下的结构

#align(center, image("src/ch11_5.png", width: 90%))

在每个 Batch 的基本算法为

+ 从经验队列中采样一个 Batch 的 Transition ${ s_t , a_t , r_t , s_(t + 1) }$
+ 根据 Target 策略网络预测 $s_(t + 1)$ 的动作 $tilde(a)_(t + 1) = pi (s_(t + 1) ; bm(theta)^(-)) + epsilon.alt$
+ 将两个 Target 价值网络中, 使用较小的一个作为对未来的预测 $tilde(q)_(t + 1) = min_(i = 1 , 2) q (s_(t + 1) , tilde(a)_(t + 1) ; bm(w)_i^(-))$, 并生成 TD 目标 $y_t = r_t + gamma tilde(q)_(t + 1)$
+ 使用均方差损失函数与梯度下降同时更新两个价值网络
+ 每训练 $d$ 个 Batch, 额外执行
  + 使用基于 $bm(w)_1$ 价值网络的确定策略梯度更新策略网络
  + 软更新三个 Target Network

== 用于连续控制的随机策略 <sec:用于连续控制的随机策略>

=== 使用参数描述分布

虽然策略网络 $pi$ 无法直接输出一个连续的概率分布, 但可以令策略网络输出特定连续概率分布的参数, 通过参数即可描述连续概率分布

假设动作为一个连续的 $n$ 维向量, 策略的概率分布为正态分布, 则策略网络 $pi (dot.op \| s)$ 需要分别使用 $n$ 维的均值 $mu (s)$ 与标准差 $sigma (s)$ 向量描述策略, 有

$
A tilde.op pi (a \| s) = product_(i = 1)^n frac(1, sqrt(2 pi) sigma_i) dot.op exp (- frac((a_i - mu_i)^2, 2 sigma_i^2))
$

在实际应用中, 通常不会直接使用标准差 $sigma$, 而是使用方差的自然对数 $rho$ 以取得更好的效果

$
rho = ln sigma^2
$

=== 策略网络的结构

#align(center, image("src/ch11_2.png", width: 90%))

由于策略网络的输出被分为了两组参数描述, 因此需要两个模型分别预测这两组参数

- 两个网络可以共享提取图片特征的卷积层, 但在全连接层有着自己独立的参数 $bm(theta) = bm(theta)^mu , bm(theta)^rho$, 此时的策略网络表示为 $pi (dot.op \| s ; bm(theta))$
- 均值网络 $mu (s ; bm(theta)^mu)$, 输入状态 $s$, 输出各个维度的均值 $hat(mu)$
- 对数方差网络 $rho (s ; bm(theta)^rho)$, 输入状态 $s$, 输出各个维度的对数方差 $hat(rho)$, 转换得到标准差 $hat(sigma) = exp (hat(rho) \/ 2)$
- 根据模型输出可对第 $i$ 维动作进行抽样 $a_i tilde.op N (hat(mu)_i , hat(sigma)_i)$

=== 策略梯度的计算 <sec:策略梯度的计算>

首先计算 $ln pi (a \| s ; bm(theta))$

$
ln pi (a \| s ; bm(theta)) & = sum_(i = 1)^n ln [frac(1, sqrt(2 pi) hat(sigma)_i) dot.op exp (- frac((a_i - hat(mu)_i)^2, 2 hat(sigma)_i^2))]\
 & = sum_(i = 1)^n [- ln hat(sigma)_i - frac((a_i - hat(mu)_i)^2, 2 hat(sigma)_i^2)] + C\
 & = sum_(i = 1)^n [- hat(rho)_i / 2 - frac((a_i - hat(mu)_i)^2, 2 exp (hat(rho)_i))] + C
$

记函数 $f (s , a , bm(theta)) = sum_(i = 1)^n [- ln hat(sigma)_i - frac((a_i - hat(mu)_i)^2, 2 hat(sigma)_i^2)]$, 由上式可知, 函数 $f (s , a , bm(theta))$ 可通过 $a , hat(rho) , hat(mu)$ 计算得到, 而 $hat(rho) , hat(mu)$ 又来自于网络 $mu (s ; bm(theta)^mu) , rho (s ; bm(theta)^rho)$

因此, 通常将 $f (s , a , bm(theta))$ 视为一个参数为 $bm(theta)$ 的网络, 称为辅助网络 \(Auxiliary Network), 通过更新 $f$ 的参数能够同时更新网络 $mu (s ; bm(theta)^mu) , rho (s ; bm(theta)^rho)$ 的参数

此时, 策略梯度满足 \($ln pi (a \| s ; bm(theta))$ 中的常数 $C$ 经过求导为 $0$)

$
g (s , a , bm(theta)) = frac(d f (s , a , bm(theta)), d bm(theta)) [Q_pi (s , a) - b]
$

其中 $Q_pi , b$ 的计算可以参考#cross-link("/reinforce_learning/ch10.typ")[策略学习]

=== 动作空间压缩 <sec:动作空间压缩>

即使动作采样自正态分布, 但依然可能遇到与 DDPG 相同的, 采样动作超出动作空间限制的问题, 因此同样需要使用 $tanh$ 调整动作

定义真实决策的动作为 $a$, 而通过策略网络输出正态分布参数采样得到的采样值为 $u$, 有

$
a = tanh (u)
$

易得此时 $ln pi (a \| s , theta)$ 的计算公式满足

$
ln pi (a \| s , theta) = sum_(i = 1)^d [ln v (u_i \| s ; theta) - ln (1 - a_i^2)]
$

其中

- $v (u_i \| s ; theta)$ 即原始网络输出的分布 $v (u_i \| s ; theta) = N (mu , sigma) , (mu , sigma) = pi (s , theta)$, 从中采样即得到 $u$
- 注意默认动作都是一个多维向量, 因此此处的 $a , u$ 均为向量, $v (u_i \| s ; theta)$ 为多维正态分布, $d$ 即动作空间的维度

== SAC 算法

参考 #link("https://zhuanlan.zhihu.com/p/566722896")

SAC 同样为一种特殊的演员评论家算法, 并与#link(<sec:用于连续控制的随机策略>)[用于连续控制的随机策略]中介绍的一样, 策略网络 $pi (s , theta)$ 将动作的分布 $(mu , sigma)$ 作为输出, 通过从中采样得到连续动作

关于#link(<sec:用于连续控制的随机策略>)[用于连续控制的随机策略]中介绍的内容

- 关于#link(<sec:策略梯度的计算>)[策略梯度的计算]与#link(<sec:动作空间压缩>)[动作空间压缩]中涉及到的关于 $ln pi (a \| s , theta)$ 计算的内容, 在此处略
- 在 SAC 中网络同样不直接预测标准差, 而是对预测结果 $rho$ 使用 $sigma = "softplus" (rho) = ln (1 + e^rho)$ 转换 \(与上文介绍的 $sigma = exp (rho / 2)$ 转换不同)

SAC 在一般演员评论家算法的基础上进一步加强了探索能力, 从而实现更好的性能, 并且被专门的用于连续控制问题 \(也可用于离散控制, 但此处略)

由论文 #link("https://arxiv.org/abs/1812.05905")[Soft Actor-Critic Algorithms and Applications] 提出

=== Soft 策略迭代

相比于确定性策略梯度下的算法 DDPG 与 TD3, 两者的策略网络只能给出确定的动作, 缺少探索的过程, 只能人工加入噪音

#align(center, image("src/ch11_6.jpg", width: 90%))

虽然上述随即策略梯度中存在随学习调整的方差项, 但在经过训练后, 依然容易陷入与确定性策略梯度一样的问题

为此 SAC 比#cross-link("/reinforce_learning/ch10.typ", reference: <sec:熵正则>)[熵正则]类似但效果更强的方式避免策略陷入局部最优解, 即不仅最大化单次决策的熵, 而是希望整个学习轨迹下策略给出的动作分布的熵 $H (s ; bm(theta))$ 最大化

$
H (s ; bm(theta)) = bb(E)_(A tilde.op pi (dot.op \| s ; bm(theta))) [- ln pi (A \| s ; bm(theta))] = - integral_A pi (a \| s ; bm(theta)) ln pi (a \| s ; bm(theta)) thin upright(d) a
$

SAC 最大化沿整条轨迹的折扣奖励与策略熵之和。也可将下一状态的熵项写入等效的软奖励，以保持下述软贝尔曼方程一致。

$
r_("soft") (s , a) = r (s , a) + gamma alpha bb(E)_(S prime tilde.op p (dot.op \| s , a)) [H (S prime , theta)]
$

考虑了熵正则的状态价值函数 $V_(s o f t , pi) (s)$ 变为

$
V_(s o f t , pi) (s) & = bb(E)_(A tilde.op pi (dot.op \| s ; bm(theta))) [Q_(s o f t , pi) (s , A)] + alpha H (s ; theta)\
 & = bb(E)_(A tilde.op pi (dot.op \| s ; bm(theta))) [Q_(s o f t , pi) (s , A) - alpha ln pi (A \| s ; theta)]
$

考虑了熵正则的动作价值函数 $Q_(s o f t , pi) (s , a)$ 变为

$
Q_(s o f t , pi) (s , a) & = r (s , a) + gamma bb(E)_(S prime , A prime) [Q_(s o f t , pi) (S prime , A prime) - alpha ln pi (A prime \| S prime ; theta)]
$

在 SAC 中, 默认使用价值网络 $q$ 估计当前策略下考虑熵正则的动作价值函数 $Q_(s o f t , pi) (s , a)$

=== SAC 的训练过程

SAC 同样使用了 DDPG 中使用的技巧

- 使用两个价值网络 $q (s , a ; bm(w)_1) , q (s , a ; bm(w)_2)$, 使用其中取值较小的价值网络估计 TD 目标
- 通过 Target 价值网络的方式软更新两个价值网络

==== 价值网络的损失

在 SAC 中, 默认使用价值网络 $q$ 估计当前策略下考虑熵正则的动作价值函数 $Q_(s o f t , pi) (s , a)$, 因此此时的 TD 目标变为 \(其中 $ln pi (a_(t + 1) \| s_(t + 1) ; theta)$ 的计算参考#link(<sec:策略梯度的计算>)[策略梯度的计算]与#link(<sec:动作空间压缩>)[动作空间压缩])

$
y_t = r_t + gamma [min_(i = 1 , 2) q (s_(t + 1) , a_(t + 1) ; w_i^(-)) - alpha ln pi (a_(t + 1) \| s_(t + 1) ; theta)]
$

注意，TD 目标使用目标价值网络的参数 $w_i^(-)$，而策略损失使用在线价值网络；真正终止的转移不含自举项。

==== 策略网络的损失

策略网络 $pi (a \| s ; theta)$ 的损失公式具体推导来自于 Soft Q-Learning, 较为复杂此处省略, 以下为策略网络损失函数

$
L_pi = bb(E)_(tilde(A)_t tilde.op pi (dot.op \| s_t ; theta) , S_t tilde.op D) [alpha ln pi (tilde(A)_t \| S_t ; theta) - min_(i = 1 , 2) q (S_t , tilde(A)_t ; w_i)]
$

注意到 $S_t tilde.op D$ 采样自经验回放队列, 但与一般的强化学习算法不同, #hl(2)[SAC 中的动作采样自最新的策略网络 $tilde(A)_t tilde.op pi (dot.op \| s_t ; theta)$], 因此其损失的蒙特卡洛估计为 \(前文给出损失的蒙特卡洛估计时通常默认 $s_t , a_t$ 采样自同一条 Transition)

$
{s_t tilde.op D\
tilde(a)_t tilde.op pi (dot.op \| s_t ; theta)\
l_pi = alpha ln pi (tilde(a)_t \| s_t ; theta) - min_(i = 1 , 2) q (s_t , tilde(a)_t ; w_i)
$

==== 重参数采样

由于策略网络的损失中 $tilde(a)_t$ 与策略网络 $pi (dot.op \| s_t ; theta)$ 有关, 直接从正态分布中采样无法将梯度传播到策略网络的参数 $theta$ 上, 为此使用了重参数采样的技巧获取动作 $tilde(a)_t$ 以保证梯度能反向传播

$
{epsilon.alt tilde.op N (0 , 1)\
(mu_t , sigma_t) = pi (s_t , theta)\
tilde(a)_t = sigma_t dot.op epsilon.alt + mu_t
$

在#link(<sec:动作空间压缩>)[动作空间压缩]中, 原始采样 $u_t$ 同样代替 $a_t$ 使用上述重参数采样的方法获得

=== 自适应熵正则系数

在 SAC 中还引入了自适应熵正则系数, 即在学习的不同阶段自动调整 $alpha$, 使策略能依据训练的过程调整探索的重要性

首先规定目标熵 $hat(H) = - dim (a)$ 作为一个理想策略应有的熵 \(以上公式为经验结论, $dim (a)$ 即动作空间的维度), 因此熵正则系数 $alpha$ 的目标即调整真实熵接近目标, 有损失

$
L_alpha = alpha bb(E)_(S_t tilde.op D) [H (S_t ; bm(theta)) - hat(H)]
$

同样使用梯度下降的方式在每步更新熵正则系数

$
alpha_(t + 1) = alpha_t - eta_alpha frac(d [alpha_t H (s_t ; bm(theta)) - alpha_t hat(H)], d alpha_t)
$

由于 $alpha > 0$, 因此为了训练稳定性通常使用 $alpha = exp (tilde(alpha))$, 其中 $tilde(alpha)$ 为梯度下降更新的参数, 并在计算损失时通过上式转换为 $alpha$

$
tilde(alpha)_(t + 1) = tilde(alpha)_t - eta_(tilde(alpha)) frac(d [exp (tilde(alpha)_t) H (s_t ; bm(theta)) - exp (tilde(alpha)_t) hat(H)], d tilde(alpha)_t)
$

在实现自适应熵正则系数时, 建议参考有关代码了解 Pytorch 中如何进行 $tilde(alpha)$ 的梯度下降

== PyTorch 实现注意

通过模块 `torch.distributions` 下的类 `dist = Normal(mu, std)` 可以方便地进行关于正态分布的运算

- `a = dist.rsample()` 使用重参数化采样的方式采样, 保证对采样值求导时可传播到两个正态分布系数上 \(具体见上方介绍)
- `dist.log_prob(a)` 计算正态分布中特定采样值的对数 $ln p (a \| mu , sigma)$, 可用于#link(<sec:策略梯度的计算>)[策略梯度的计算]中的 $f (s , a)$
