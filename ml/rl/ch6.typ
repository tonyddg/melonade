#import "/book.typ": book-page, cross-link, templates
#show: book-page.with(title: "蒙特卡洛算法")
#import "/utility/include.typ": *

= 蒙特卡洛算法

== 基于蒙特卡洛算法的圆周率近似 <sec:基于蒙特卡洛算法的圆周率近似>

#problem_box(
  title: [蒙特卡洛法估计圆周率],
  problem: [
    在边长为 2 的正方形区域内独立均匀采样 $n$ 个点，其中 $m$ 个落在内切单位圆内。如何估计圆周率 $pi$？
  ],
)[

+ 在 $[- 1 , 1] times [- 1 , 1]$ 的平面上随机抽样得到一个点 $(x , y)$, #hl(2)[在正方形区域内均匀且独立地抽样]
+ 如果抽样点在平面中心半径 $r = 1$ 的圆内, 则有 $x^2 + y^2 lt.eq 1$
+ 点在圆内的概率即圆与平面面积之比, $P = frac(pi r^2, s) = pi / 4$
+ 使用随机变量 $M$ 表示落入圆内的点数, 假设随机抽样产生 $n$ 个点, 则 $M$ 的期望为 $bb(E) (M) = P n = frac(pi n, 4)$
+ 统计实际落入圆内的点数为 $m$, 当 $n$ 足够大时, 观测值将接近期望, 有 $m approx bb(E) (M) = frac(pi n, 4)$, 由此可估计圆周率 $pi approx frac(4 m, n)$

]

=== 圆周率估计算法的准确性分析

记 $p = pi \/ 4$，独立抽样下 $M$ 服从二项分布，估计量为 $hat(pi) = 4 M \/ n$。

根据大数定律，当 $n arrow.r oo$ 时有 $hat(pi) arrow.r pi$（几乎必然收敛）。

由二项分布的方差可得

$
bb(E) [hat(pi)] = pi , quad bb(E) [(hat(pi) - pi)^2] = frac(16 p (1 - p), n)
$

因此估计的均方根误差为 $O (1 \/ sqrt(n))$，而非小 $o$；这不是对每次随机实验误差的确定性保证。若希望给出概率界，可利用 Hoeffding 不等式：

$
P (lr(|hat(pi) - pi|) gt.eq epsilon) lt.eq 2 exp (- n epsilon^2 \/ 8)
$

注意，区域内均匀独立抽样是上述计算的前提。

=== 圆周率估计算法

根据#link(<sec:基于蒙特卡洛算法的圆周率近似>)[基于蒙特卡洛算法的圆周率近似], 可以给出如下可运行的 Python 代码

```python
import random


def fun(n):
    if n <= 0:
        raise ValueError("n must be positive")
    m = 0
    for i in range(n):
        x = 2 * random.random() - 1
        y = 2 * random.random() - 1
        if x ** 2 + y ** 2 <= 1:
            m += 1
    return 4 * m / n
```

== 蒙特卡洛算法的应用

=== 蒙特卡洛积分估计

对于多元积分

$
I = integral_Omega f (arrow(x)) upright(d) arrow(x)
$

+ 首先在 $Omega$ 中等概率地随机抽样得到 $arrow(x)_1 , dots.h , arrow(x)_n$
+ 计算 $Q_n = sum_(i = 1)^n V / n f (arrow(x)_i)$, 其中 $V$ 为集合 $Omega$ 的体积
+ 当 $n arrow.r oo$ 有 $Q_n arrow.r I$

=== 蒙特卡洛期望估计 <sec:蒙特卡洛期望估计>

对于服从特定分布的随机变量 $arrow(X) tilde.op p (arrow(x))$, 需要估计一个关于该随机变量函数的期望 $bb(E)_(arrow(X)) [f (arrow(x))]$

该期望的表达式为

$
bb(E)_(arrow(X)) [f (arrow(x))] = integral_Omega f (arrow(x)) p (arrow(x)) upright(d) arrow(x)
$

首先对变量 $arrow(X)$ 进行随机抽样得到观测值 $arrow(x)_1 , dots.h , arrow(x)_n$ \(注意, 抽样时必须满足概率分布函数 $p (arrow(x))$)

通过蒙特卡洛算法可以估计期望满足

$
Q_n = 1 / n sum_(i = 1)^n f (arrow(x)_i)
$

在蒙特卡洛期望估计中可以发现

- 对于待求期望的随机变量 $X$, 其蒙特卡洛估计即通过 $n$ 个观测值 $x_1 , dots.h , x_n$ 的平均值作为期望的估计
- 在强化学习与机器学习中, 通常为了提高效率, 会直接使用 $n = 1$, 即仅使用一个观测值 $x$ 估计随机变量 $X$

=== 随机梯度下降

对于神经网络中的随机梯度算法 SGD 也可使用#link(<sec:蒙特卡洛期望估计>)[蒙特卡洛期望估计]解释

神经网络模型的训练目标为寻找最优参数 $bm(w)$ 使损失函数关于输入 $arrow(X)$ 的期望 $bb(E)_(arrow(X)) [L (arrow(X) ; bm(w))]$ 取得最小值

$
op("arg min", limits: #true)_(bm(w)) bb(E)_(arrow(X)) [L (arrow(X) ; bm(w))]
$

寻找 $bm(w)$ 时使用了梯度下降法, 对于神经网络参数 $bm(w)$ 严格的梯度表达式为

$
bm(g) = nabla_(bm(w)) bb(E)_(arrow(X)) [L (arrow(X) ; bm(w))] = bb(E)_(arrow(X)) [nabla_(bm(w)) L (arrow(X) ; bm(w))]
$

然而梯度 $bm(g)$ 几乎不可能严格计算得到, 但可使用蒙特卡洛算法进行估计, 根据随机抽样 $b$ 个输入 $x_i$ 分别计算梯度, 估计参数 $bm(w)$

$
bm(g) approx 1 / b sum_(i = 1)^b nabla_(bm(w)) L (arrow(x)_i ; bm(w))
$

- 当 $b = 1$，为单样本随机梯度下降（SGD）。
- 当 $1 < b < N$，为小批量随机梯度下降（Mini-Batch SGD），其中 $N$ 为数据集大小。
- 当 $b = N$ 且遍历整个数据集时，为全批量梯度下降。

=== 蒙特卡洛算法的特点

+ 蒙特卡洛算法的特点为通过重复的随机采样以获得一个数值结果
+ 蒙特卡洛算法的结果是随机估计值；在相应条件下，增加独立样本数量可提高估计精度。
