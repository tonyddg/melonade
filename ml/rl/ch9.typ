#import "/book.typ": book-page, cross-link, templates
#show: book-page.with(title: "多智能体强化学习")
#import "/utility/include.typ": *

= 多智能体强化学习

多智能体强化学习较为复杂, 此处推荐阅读论文综述

- #link("https://arxiv.org/abs/1911.10635")[Multi-Agent Reinforcement Learning: A Selective Overview of Theories and Algorithms]
- #link("https://arxiv.org/abs/1811.12560")[An Introduction to Deep Reinforcement Learning]

== 基本概念

=== 多智能体关系设置

- 完全合作 \(Fully cooperative)
  - 角色之间共享收益
  - 多个工业机器人协同装配汽车
  - 机械臂与 AGV 协同搬运
- 完全竞争 \(Fully competitive)
  - 一方的收益为另一方的损失
  - 机器人格斗
- 混合模型 \(Mixed cooperative & copmetitive)
  - 内部合作, 外部竞争
  - 足球机器人
- 利己主义 \(Self-interested)
  - 每个智能体相互影响但希望最大化自己的利益, 无所谓其他角色的得失
  - 股票自动交易
  - 多车辆无人驾驶

=== 状态转移

在多智能体强化学习中

- 状态依然使用随机变量 $S$ 表示
- 使用随机变量 $A^i$ 表示环境中第 $i$ 个角色的动作

因此多智能体强化学习中, 环境的状态转移函数为

$
S prime tilde.op p (s prime \| s , a^1 , dots.h , a^n)
$

这表明各个角色之间的动作会相互影响

=== 策略网络

对于第 $i$ 个角色的动作基于策略网络 $A^i tilde.op pi (a^i , s ; bm(theta)^i)$ 的概率密度函数进行决策

其中 $bm(theta^i)$ 为第 $i$ 个角色的策略网络参数

不同角色之间可能具有相同的参数 $theta^i$, 例如相同的智能车; 也可能具有不同的参数, 例如团队中发挥不同作用的角色

=== 奖励与回报

同样使用随机变量 $R^i$ 表示第 $i$ 个角色获得的奖励

- 完全合作中 $R^1 = dots.h = R^n$
- 完全竞争中 $R^1 prop - R^2$
- 奖励 $R^i$ 受所有角色动作的影响, 例如足球比赛中的乌龙球

使用随机变量 $U^i$ 表示第 $i$ 个角色的回报

$
U_t^i = sum_(m = 0)^T gamma^m R_(t + m)^i
$

=== 奖励与回报的随机性

分析奖励的随机性

- 奖励 $R_t^i$ 取决于产生新状态的所有动作 ${ A_t^i , i = 1 , dots.h , n }$ 与当前状态 $S_t$
- 当前状态 $S_t$ 的不确定性来自状态转移函数 $p$
- 所有动作 ${ A_t^i , i = 1 , dots.h , n }$ 的不确定性来自各个角色的决策网络 $pi (a^i , s ; bm(theta)^i)$

回报 $U_t^i$ 取决于时刻 $t$ 及之后所有的奖励, 因此回报的随机性取决于

- 未来所有的状态 $S_t , dots.h , S_T$
- 未来所有角色的动作 ${ A_t^i , i = 1 , dots.h , n } , dots.h , { A_T^i thin i = 1 , dots.h , n }$

=== 状态价值函数 <sec:状态价值函数>

对于多智能体强化学习的状态价值函数定义如下

$
V^i (s_t ; bm(theta)^1 , dots.h , bm(theta)^n) = bb(E) [U_t^i \| S_t = s_t]
$

根据定义可知

- 状态价值函数依然使用期望, 消除了给定状态 $s_t$ 之外的随机性
- 由于角色的回报不一定相同, 因此#hl(2)[对于每个角色都有一个自己的状态价值函数 $V^i$] 用于评估这个状态对于角色 $i$ 的价值
- 然而状态价值函数并不仅取决于角色 $i$ 自己的策略网络参数 $bm(theta)^i$, 还取决于其他所有角色的策略网络参数, 例如队友决策能力的提升也可以提高自己得到的回报, 同时降低对手的回报
- 这种相互影响也决定了多智能体强化学习的复杂性

== 多智能体强化学习分析

=== 收敛性判据

收敛即无法通过改变策略得到更大的期望回报

在传统的#cross-link("/reinforce_learning/ch3.typ", reference: <sec:策略网络的目标>)[策略网络]中, 目标为找到最佳参数 $bm(theta)^(\*)$ 使其满足

$
bm(theta)^(\*) = max_theta J (bm(theta))
$

因此当随着训练进行, $J (bm(theta)) = bb(E)_S [V (S ; bm(theta))]$ 不再增大, 认为网络收敛

在多智能体强化学习中, 则使用纳什均衡 \(Nash Equilibrium) 判断收敛

即收敛状态下, 所有角色都拥有了最优的的策略, 因此所有角色都没有动机改变策略 \
换句话说, 此时当所有角色固定自己的策略, 其中一个角色改变策略无法增加期望回报

=== 复杂性分析 <sec:复杂性分析>

如果依然在多智能体强化学习中, 使用经典的强化学习算法, 效果将极差甚至无法收敛

注意到多智能体强化学习中的#link(<sec:状态价值函数>)[状态价值函数]与 $bm(theta)_1 , dots.h , bm(theta)_n$ 有关, 并且#hl(2)[每个角色都有自己的状态价值函数], 同样的, 对于角色 $i$ 有学习目标 $J^i (bm(theta)_1 , dots.h , bm(theta)_n)$

如果将经典强化学习算法用于多智能体强化学习中, 不同角色之间的训练相互独立 \
与单角色不同, 虽然当前的参数 $theta_t^i$ 在当前的 $J^i$ 上达到最优, 但 #hl(2)[$J^i$ 中的参数 $theta^j , j eq.not i$ 不受训练控制] \
因此只要一个角色策略改变, 其他所有角色的目标也将发生改变, 这就可能导致算法无法收敛

这也表明了多智能体强化学习的复杂性来源: 角色只能改变自己的策略以达到更高的回报, 但是角色的回报取决于所有其他角色的策略

假设有两个角色 $1 , 2$

- 开始时角色 $1$ 训练得到了针对角色 $2$ 当前策略的最佳策略
- 进行一次训练, 角色 $1$ 的模型由于很好地针对了 $2$ 没有改变, 但角色 $2$ 同样得到了很好地针对此时的 $1$ 的策略
- 再进行一次训练, 角色 $2$ 同样没有改变但角色 $1$ 同样再次针对 $2$ 的策略进行调整
- 如此循环, 特别是在角色数量极大的情况下, 可能所有角色都在相互针对不断改变, 但永远无法达到纳什均衡所要求的收敛状态

因此, #hl(2)[设计多智能体强化学习算法时, 必须考虑到角色之间的相互影响]

== 多智能体强化学习算法

=== 算法的架构

多智能体强化学习主要用以下三种架构

- 去中心化 \(Fully decentralized)
  - 即类似#link(<sec:复杂性分析>)[复杂性分析]中描述的, 直接使用经典强化学习算法分别独立控制角色, 角色之间不会通信
- 完全中心化 \(Fully centralized)
  - 所有角色的信息由一个中央控制器管理, 由一个中央控制器决策, 角色没有自己的决策网络, 只能执行中央控制器下达的指令
- 中心化训练去中心化执行 \(Centralize training with decentralize execution)
  - 中央控制器收集角色观测, 帮助角色训练, 训练结束后, 角色使用自己的策略网络决策, 不再依赖中央控制器

=== 观测与状态

在单角色强化学习中, 角色的观测 \(Observation) $o$ 虽然不一定是环境的全部状态 $s$, 但通常认为观测等同于能够得到的全部状态, 因此不做区分

而在多智能体强化学习中, 使用 $o^i$ 表示第 $i$ 个角色的观测

与单角色不同, 多智能体强化学习分为了两种情况

- 完全观测 \(Full Observation)
  - 类似单角色强化学习, 每个角色的观测相同, 都是能得到的全部状态
  - 此时 $o^1 = dots.h = o^n = s$
- 不完全观测 \(Partial Observation)
  - 每个角色由于自己所处的环境不同, 只能观测的部分的环境
  - 此时 $o^1 eq.not dots.h eq.not o^n eq.not s$

=== 去中心化架构

#align(center, image("src/ch9_1.png", width: 90%))

每个角色都有自己独立的策略网络, 但是角色 $i$ 之间没有通信, 也导致其策略网络无法获取状态, 只能得到自己的观测 $o^i$

在 #cross-link("/reinforce_learning/ch4.typ")[Actor-Critic 模型]下

- Actor 策略网络表示为 $pi (a^i \| o^i ; bm(theta)^i)$, 仅通过自己的观测做决策
- Critic 价值网络表示为 $q (o^i , a^i ; bm(w)^i)$, 仅通过自己的观测与动作评估价值

在这种架构下

- 训练方法
  - 训练方法与传统 Actor-Critic 模型一致, 使用策略梯度训练 $pi$, 使用 TD 目标训练 $q$
- 优点
  - 可以每个角色使用一个 CPU 独立的决策与训练
- 缺点
  - 由于#link(<sec:复杂性分析>)[复杂性问题], 网络可能无法收敛

=== 中心化架构

#align(center, image("src/ch9_2.png", width: 90%))

由于角色将自己的状态回报到中央控制器, 因此中央控制器可以得到其管理的全部角色的观测 \
并且中央控制器中, 不同的角色可以共享参数, 也可以使用独立的参数

在 #cross-link("/reinforce_learning/ch4.typ")[Actor-Critic 模型]下

- 规定
  - 中央控制器收集到的观测整合表示为 $bm(o) = mat(delim: "[", o^1 , dots.h , o^k)$
  - 中央控制器下发的动作整合表示为 $bm(a) = mat(delim: "[", a^1 , dots.h , a^k)$
- Actor 策略网络表示为 $pi (a^i \| bm(o) ; bm(theta)^i)$, 每个策略网络决策时都需要所有观测
- Critic 价值网络表示为 $q (bm(o) , bm(a) ; bm(w)^i)$, 价值网络不仅用到了所有观测, 还用到所有动作

在这种架构下

- 训练方法
  - 训练在中央控制器上进行, 每个角色的网络训练方法与 Actor-Critic 模型一致
  - 训练时, 要等待所有角色将自己的观测发送到中央控制器
  - 决策时, 角色要等到中央控制器向其分发动作指令
- 优点
  - 中央控制器能掌握更多全局信息, 能做出更好的决策
- 缺点
  - 根据训练方法可知, 决策过程的通信与同步需要消耗大量时间, 可能导致不能依据最新的状态迅速做出决策

=== 中心化训练去中心化执行架构

#align(center, image("src/ch9_3.png", width: 90%))

以上两种架构都有着各自的缺陷, 为此中心化训练去中心化执行架构被提出用于改进这一问题

这一架构中的 Actor-Critic 方法分别由以下论文提出

- #link("https://arxiv.org/abs/1706.02275")[Multi-Agent Actor-Critic for Mixed Cooperative-Competitive Environments]
- #link("https://arxiv.org/abs/1705.08926")[Counterfactual Multi-Agent Policy Gradients]

在 #cross-link("/reinforce_learning/ch4.typ")[Actor-Critic 模型]下

- Actor 策略网络表示为 $pi (a^i \| o^i ; bm(theta)^i)$, 每个角色有自己独立的策略网络, 不需要与其他角色通信
- Critic 价值网络表示为 $q (bm(o) , bm(a) ; bm(w)^i)$, #hl(2)[每个角色的价值网络运行在中央控制器上], 用到了所有观测以及所有动作
- 由于 Actor-Critic 模型中, 价值网络只能用来训练策略网络, 在实际决策时没有用处, 因此这种角色管理策略网络, 中心管理价值网络的结构能够用于中心化训练去中心化执行架构

在这种架构下的训练方法为

- 角色做出决策, 同时将自己的 Transition ${ o_t , a_t , r_t , o_(t + 1) , tilde(a)_(t + 1) }^i$ 发送到中央控制器
- 中央收集信息, 使用 Transition ${ bm(o)_t , bm(a)_t , bm(o)_(t + 1) , tilde(bm(a))_(t + 1) , r_t^i }$ 分别训练角色 $i$ 的价值网络, 同时下发各自角色价值网络的预测 $q^i = q (bm(o)_t , bm(a)_t ; bm(theta)^i)$ \(注意, #hl(2)[Transition 中并不会合并奖励 $r^i$], 不同角色价值网络训练的区别也在于此)
- 角色各自根据中央控制器的评分梯度下降更新自己的策略网络
