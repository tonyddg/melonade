#import "/book.typ": book-page, cross-link, templates
#show: book-page.with(title: "Transformer 简单实现")

#import "/utility/include.typ": *

#import "@preview/codly:1.3.0": *

= Transformer 简单实现

== 分词与嵌入

本文将基于语言模型介绍 Transformer 的实现，在介绍前先说明语言模型涉及到的分词与嵌入操作。

语言模型中，对于给定的一系列文本要转化为模型的输入需要经历以下步骤
- 通过如 #link("https://github.com/openai/tiktoken")[tiktoken] 的分词器 (Tokenizer)，基于特定规则将文本切分为多个小块，每个小块使用一个整数编码表示，文本序列变为整数序列
- 整数序列依然不利于模型学习，还需要某种方式将整数转换为高维的特征向量向量，称为嵌入 (Embedding)。语言模型的 Token 即一个 `token num x embedding dim` 的查询表，给定一个 token 对应的整数 id，查询表返回其对应的特征向量，并且这个查询表中的值均为可训练参数，因此可以随着训练梯度下降而动态调整（嵌入也可以是不随训练变化的固定查询表或整数映射到向量的函数）
- 除了 Token，序列元素位置编号等整数特征也可以通过嵌入的方式转为包含位置信息的特征向量
- PyTorch 中，使用 `nn.Embedding(num_embeddings, embedding_dim)` 创建执行嵌入操作的模块，称为嵌入层

== 注意力机制基础

注意力机制本质是一种通信机制
+ 注意力机制通过注意力权重，实现序列间元素交换高效的信息交换
+ 通过#link(<sec:atten_mask>)[注意力掩码]可以约束节点间的联系，因此除了时间序列，还可以是任意具有有向图结构的数据，表示图结构的矩阵即注意力掩码
+ 注意力机制中，元素不知道自己在序列的哪个位置，通常还需要在输入时，使用基于元素位置索引的嵌入向量与特征向量相加

=== 自注意力机制

注意力机制中，序列中每个输入向量 $arrow(i)_t$ 会通过可学习的线性变换映射为三个特征向量（使用行向量）
- $arrow(q)_t=bm(W)^(q) arrow(i)_t in RR^(C)$ 称为 Query，表示这个位置的输入向量对什么样的其他向量感兴趣
- $arrow(k)_t=bm(W)^(k) arrow(i)_t in RR^(C)$ 称为 Key，表示这个位置的输入向量可以被比较的性质
- $arrow(v)_t=bm(W)^(v) arrow(i)_t in RR^(O)$ 称为 Value，表示这个位置的输入向量用于构成输出向量的成分

固定位置 $i$ 的 $arrow(q)_i$ 分别与序列上各个位置的 $arrow(k)_j$ 做点积可得到向量 $arrow(a)_(i) in RR^(T)$ 表示注意力分数，表示位置 $j$ 与 $i$ 的亲和度，亲和度越高对输出越重要。对这个注意力分数做某种归一化使其成为能用于加权平均的权重 $arrow(a)'_(i)=Phi(arrow(a))$。再用这个权重组合构成输出向量的成分得到该位置的输出 $arrow(o)_(i)=sum_(j=0)^(T)a'_(i,j) arrow(v)_t$。

写成向量形式即（这里使用特征维度位于最后，即使用行向量标准 $bm(K),bm(Q),bm(V) #sym.in RR^(T times C)$）：将序列上各个位置特征对应的 Key 与 Query 相乘得到位置间的注意力分数 $bm(A)=bm(Q) bm(K)^(T)$，再通过标准化函数转换为注意力权重 $bm(A)'=Phi_"row" (bm(A))$ 用于与 Value 加权得到输出 $bm(O)=bm(A)'bm(V)$

单头自注意力机制的实现可#link(<code:decoder_only_transformer:25>)[参考示例的 `forward` 函数]，实际会使用更高效的向量化方式。

*注意*：注意力机制本质是一种通信机制，注意力机制通过注意力权重，实现序列间元素交换高效的信息交换。

=== 注意力缩放

使用点积注意力计算注意力分数时有 $a_(i,j)=arrow(q)_i arrow(k)_j^T$，

假设在神经网络初始化时，特征向量 $arrow(q)_i, arrow(k)_j$ 的 $2C$ 个分量相互独立且采样自 $N (0,1)$ 的正态分布，则使用点积注意力计算注意力分数 $a_(i,j)=arrow(q)_i arrow(k)_j^T$ 时，单个注意力分数的方差为 $C$，这会导致训练开始时 Softmax 归一化时更容易饱和，只有少数 Value 能参与输出向量与训练。

因此在使用 Softmax 标准化前还需要对注意力分数做归一化，即乘以 $1/sqrt(C)$ 使注意力分数初始分布满足 $N (0,1)$ 正态分布。因此使用点积注意力与 Softmax 标准化时，完整的注意力机制计算方式为

$
bm(O)="Softmax"_"row" ( (bm(Q) bm(K)^(T))/sqrt(C) ) bm(V)
$

=== 注意力掩码 <sec:atten_mask>

对于自回归模型，序列第 t 个元素只能看到前 $0,dots,t$ 的子序列，因此计算输出时需要去除看不到部分的影响。即使用 $arrow(q)_t$ 查询序列时，只能看到 $arrow(k)_0 tilde arrow(k)_t$，计算与这些元素间的重要性。由于 $bm(A)$ 中第 $i, j$ 个元素体现了 $a_(i,j)=arrow(k)_i^(T) arrow(q)_j$，只要将 $j gt i$ 的部分从 $bm(A)'$ 中权重设为 0，同时保证列上剩余元素和为 1（标准化条件）即可实现剔除。

对于 Softmax 标准化函数中，会对每个元素取 $exp$ 再标准化，如果一个元素为 $-inf$ 有 $exp(-inf)=0$ 那么这个元素对标准化不会有影响且对应权重为 0。因此 $bm(A)$ 中取 $-inf$ 的部分能够被剔除出后续注意力权重的计算。

PyTorch 可以通过以下技巧实现

```py
T, B = (4, 1)

# 对于序列模型, mask 通常为一个下三角为 1 的 T x T 矩阵
mask = torch.tril(torch.ones((1, T, T)))

# 使用实际的注意力分数代替
score = torch.zeros((B, T, T))
# 通过 masked_fill 将掩码中为 0 的位置替换为 -inf
score = torch.masked_fill(score, mask == 0, -torch.inf)
# 对每行做 softmax 标准化
weight = F.softmax(score, dim = -1)

print(weight)
```

以上代码运行结果为 

```txt
tensor([[[1.0000, 0.0000, 0.0000, 0.0000],
         [0.5000, 0.5000, 0.0000, 0.0000],
         [0.3333, 0.3333, 0.3333, 0.0000],
         [0.2500, 0.2500, 0.2500, 0.2500]]])
```

*注意*：注意力掩码本质为约束节点间的联系，如果要提取整个序列的特征则不需要注意力掩码，如果数据具有特定的有向图结构，则表示图结构的矩阵即注意力掩码。

=== 自注意力机制模块的改进

相比单个注意力模块，多个并行的注意力模块能更好地建模序列不同方面的关系，称为多头注意力模块。通常并行多个注意力模块再将输出通过 concat 拼接即可构造*多头注意力模块*。相比单个 head_output_dim 的单头注意力模块，num_heads 个 head_output_dim / num_heads 的注意力模块通常性能更好。#link(<code:decoder_only_transformer:48>)[示例中的 `MultiHeadSelfAttention` 类] 属于迭代，并不是工程推荐的实现。

类似 MLP 的 Dropout，对于注意力权重也可以进行 Dropout 操作，让部分位置注意力权重取 0 防止注意力机制环节的过拟合。但剩余部分不会重新标准化而是遵循标准的 Dropout 乘以 $1/(1-p)$ 保证输出值大小不变。代码中应用 Dropout 的位置#link(<code:decoder_only_transformer:42>)[参考示例]。

=== Decoder-Only Transformer 模型结构

Decoder-Only Transformer 通常用于自回归任务，模型需要输入任意长度序列，并预测下一个元素取值，在构成完整的 Decoder-Only Transformer 模型前，还需要：

*补充残差连接与 FFN 构成 Decoder-Only Transformer Block*：
- 多头注意力模块仅实现了序列上元素间的交流，元素本身特征的提取仍然需要 MLP 完成。Transformer 中使用模块 FFN 实现这一过程，该模块即一个先升维再经过激活函数，最后降维的 MLP。一个多头注意力（SA）模块与一个 FFN 模块串联组合即构成了 Decoder-Only Transformer Block，通过多个 Block 堆叠扩展网络深度。FFN 的实现#link(<code:decoder_only_transformer:83>)[参考示例的 `FeedForwardNet` 模块]。
- 为了保证深度 Decoder-Only Transformer Block 堆叠依然能够正确传递梯度，SA 模块与 FFA 模块还会在输入时使用 LayerNorm 归一化数据（Pre-LayerNorm），再分别使用一个残差连接，将输入与投影到相同大小的输出相加。标准化方式与残差连接#link(<code:decoder_only_transformer:140>)[参考示例的 `forward` 函数]。

*由嵌入到特征的模型输入*：
- 对于语言模型，会先通过如 #link("https://github.com/openai/tiktoken")[tiktoken] 的分词器 (Tokenizer)，基于特定规则将文本切分为多个小块，每个小块使用一个整数编码表示，文本序列变为整数序列
- 整数序列依然不利于模型学习，还需要某种方式将离散的整数迁移到连续高维的特征空间，这种操作称为嵌入 (Embedding)。语言模型的 Token 即一个 `token num x embedding dim` 的查询表，给定一个 token 对应的整数 id，查询表返回其对应的特征向量，并且这个查询表中的值均为可训练参数，因此可以随着训练梯度下降而动态调整（嵌入也可以是不随训练变化的固定查询表或整数映射到向量的函数）
- 除了 Token，序列元素位置编号等整数特征也可以通过嵌入的方式转为包含位置信息的特征向量，由于注意力机制不包含位置信息，在处理语言序列或图片时必须引入位置嵌入。位置嵌入模块可以是可学习的嵌入表，也可以是正弦位置编码等固定编码。
- 将输入的整数 Token 序列上各个元素依据 Token id 与元素位置分别通过嵌入转为特征向量再相加，得到作为模型输入的特征向量序列。将整数序列转换为特征向量序列过程#link(<code:decoder_only_transformer:204>)[参考示例关于 `tok_emb ` 与 `pos_emb` 的计算]。

*模型的输出与监督方式*：得益于注意力掩码机制避免了答案泄露，Decoder-Only Transformer 模型在训练时会先限制最大序列长度 `T`，并按这个长度从训练序列任意裁剪 `B` 个长为 `T` 的片段 $t_i,dots,t_(i+T-1)$，并将偏移一位后的片段 $t_(i+1),dots,t_(i+T)$ 作为标签。因此对于 Decoder-Only Transformer 最后输出的特征序列会通过一个 MLP 映射为序列上各个元素对应位置下一个元素的概率分布，在训练时直接对概率分布序列和目标序列做交叉熵损失，在推理时则通过自回归的方式从输出序列最后一个元素采样下一元素。

=== PyTorch 应用

在 PyTorch 中，通过以下封装好的模块构建简单的 Decoder-Only Transformer（PyTorch 依据是否有交叉注意力区分 Encoder / Decoder，因此对应的是 Encoder）



=== Decoder-Only Transformer 的代码实现

简单的自注意力模块与 Decoder-Only Transformer 的实现如下

#figure()[
    #codly()
    #raw(read("./res/decoder_only_transformer.py"), lang: "python", block: true,)
] <code:decoder_only_transformer>

== 现代 Transformer

=== 正余弦位置编码

相比于可学习的位置嵌入，正余弦位置编码属于固定位置嵌入，每个整数对应的特征向量都是固定的，可以代替可学习的嵌入层或在非渐进编码器或扩散模型中作为占位的输入序列。

将单个整数拆分为二进制，并用一个向量保存每一位的值有

```txt
0的二进制是：000
1的二进制是：001
2的二进制是：010
3的二进制是：011
4的二进制是：100
5的二进制是：101
6的二进制是：110
7的二进制是：111
```

二进制中 `0 -> 1 -> 0` 的数字循环，位数越高循环频率越高且按指数上升。正弦位置编码的构建也类似，用单位向量 $[sin(i / omega),cos(i / omega)]$ 方向随角度的变化体现循环，并让频率 $omega$ 随位数（特征向量中的位置）指数增加，从而实现了每个整数对应一个单独的向量。

具体而言，对于一个 `T x C` 的嵌入表，习惯上使用 $10000^(2/C)$ 作为频率的底数，并在特征向量上按频率从小到大排列单位向量构成特征向量，其中第 $i, j$ 个单位向量满足：

$
  arrow(a)_(i,j) = [sin(i\/10000^((2j)/C)), cos(i\/10000^((2j)/C))]
$

正弦位置编码的典型实现代码如下

```py
import math

import torch
from torch import nn

class SinusoidalPositionalEncoding(nn.Module):
    def __init__(
        self, 
        max_len: int,
        emb_dim: int
    ) -> None:
        super().__init__()

        if emb_dim % 2 != 0:
            raise ValueError("嵌入向量维度必须是 2 的倍数")
        base = math.log(10000)

        # i (T, 1)
        pos_idx = torch.arange(max_len, dtype = torch.float32).reshape(-1, 1) 
        # 通过先 log 再 exp 简化运算 1 / 10000^(2j / d) (1, C / 2)
        freq = (torch.exp(-1 * base * torch.arange(0, emb_dim, 2, dtype = torch.float32) / emb_dim)).reshape(1, -1)
        # 两个一维向量构造矩阵, 元素值为对应位置两两相乘
        theta = torch.matmul(pos_idx, freq)
        
        emb_table = torch.zeros((max_len, emb_dim))
        emb_table[:, 0::2] = torch.sin(theta)
        emb_table[:, 1::2] = torch.cos(theta)

        # 缓存到嵌入表中
        self.register_buffer("emb_table", emb_table, persistent = False)

    def forward(self, X: torch.Tensor):

        emb_table = torch.as_tensor(self.emb_table)
        return emb_table[X]
```

// === RoPE 位置编码



// === 交叉注意力机制

// === 

