from typing import Optional
import math

import torch
from torch import nn
from torch.nn import functional as F

class SingleHeadSelfAttention(nn.Module):
    def __init__(
        self,
        input_dim: int,
        head_dim: int,
        atten_dropout_rate: float = 0.0,
    ) -> None:
        super().__init__()

        # 注意力机制中一般不使用 bias
        self.key = nn.Linear(input_dim, head_dim, bias = False)
        self.query = nn.Linear(input_dim, head_dim, bias = False)
        self.value = nn.Linear(input_dim, head_dim, bias = False)

        self.atten_dropout = nn.Dropout(atten_dropout_rate)
        self.attention_scale = 1 / math.sqrt(head_dim)

    def forward(self, X: torch.Tensor, mask: Optional[torch.Tensor] = None):

        B, T, I = X.shape

        key = self.key(X)       # B, T, C
        query = self.query(X)   # B, T, C
        value = self.value(X)   # B, T, O

        # B, T, T
        score = (query @ torch.transpose(key, -1, -2)) * self.attention_scale
        # 应用 mask
        if mask is not None:
            score = torch.masked_fill(
                score, ~mask, -torch.inf
            )
        weight = F.softmax(score, dim = -1)
        # 对注意力权重应用 Dropout
        weight = self.atten_dropout(weight)

        # B, T, O
        output = weight @ value
        return output

class MultiHeadSelfAttention(nn.Module):
    def __init__(
        self,
        input_dim: int,
        head_dim: int,
        num_heads: int,
        output_dim: int,

        atten_dropout_rate: float = 0.0,
        proj_dropout_rate: float = 0.0
    ) -> None:
        super().__init__()

        self.module_list = nn.ModuleList([
            SingleHeadSelfAttention(input_dim, head_dim, atten_dropout_rate)
            for _ in range(num_heads)
        ])
        # 使输入输出特征长度相同的投影, 便于残差连接
        self.proj = nn.Sequential(
            nn.Linear(head_dim * num_heads, output_dim),
            nn.Dropout(proj_dropout_rate)
        )

    def forward(self, X: torch.Tensor, mask: Optional[torch.Tensor] = None):
        
        # 工程实现中将使用向量化方式实现, 而不是逐个头迭代
        res = torch.concat([
            _module(X, mask)
            for _module in self.module_list
        ], dim = -1) # B, T, num_head x head_output_dim

        return self.proj(res)

### Transformer Decoder

class FeedForwardNet(nn.Module):
    
    def __init__(
        self,
        feat_dim: int,
        expand_rate: float = 4.0,
        proj_dropout_rate: float = 0.0
    ) -> None:
        super().__init__()

        hidden_feat = int(feat_dim * expand_rate)

        self.ffn = nn.Sequential(
            nn.Linear(feat_dim, hidden_feat),
            nn.ReLU(),
            # 使输入输出特征长度相同的投影, 便于残差连接
            nn.Linear(hidden_feat, feat_dim),
            nn.Dropout(proj_dropout_rate)
        )

    def forward(self, X: torch.Tensor):
        return self.ffn(X)

class DecoderOnlyTransformerBlock(nn.Module):
    def __init__(
        self,
        feat_dim: int,
        num_heads: int,

        expand_rate: float = 4.0,
        dropout_rate: float = 0.0
    ) -> None:
        super().__init__()

        if feat_dim % num_heads != 0:
            raise ValueError("feat_dim 必须能够被 num_heads 整除")

        self.sa = MultiHeadSelfAttention(
            input_dim = feat_dim, 
            head_dim = feat_dim // num_heads, 
            num_heads = num_heads, 
            output_dim = feat_dim,
            atten_dropout_rate = dropout_rate, 
            proj_dropout_rate = dropout_rate
        )
        self.ffn = FeedForwardNet(
            feat_dim = feat_dim,
            expand_rate = expand_rate,
            proj_dropout_rate = dropout_rate
        )

        self.ln1 = nn.LayerNorm(feat_dim)
        self.ln2 = nn.LayerNorm(feat_dim)

    def forward(self, X: torch.Tensor, mask: Optional[torch.Tensor] = None):
        # 相比原始论文, 主流 Transformer 将 LayerNorm 放在输入位置的 Pre-Norm

        # 交换序列间元素的信息
        X = X + self.sa(self.ln1(X), mask)
        # 提取元素本身的特征
        X = X + self.ffn(self.ln2(X))
        return X

class DecoderOnlyTransformer(nn.Module):
    def __init__(
        self,
        context_size: int = 256,
        vocab_size: int = 64,
        
        num_embd: int = 384,
        num_head: int = 6,
        num_layer: int = 6,

        apply_causal_mask: bool = True,
        dropout: float = 0.2,
        expand_rate: float = 4.0

    ) -> None:
        super().__init__()

        self.context_size = context_size
        self.vocab_size = vocab_size

        self.token_embd = nn.Embedding(
            vocab_size, num_embd
        )
        self.pos_embd = nn.Embedding(
            context_size, num_embd
        )

        self.block_list = nn.ModuleList([
            DecoderOnlyTransformerBlock(
                num_embd, num_head, 
                expand_rate = expand_rate,
                dropout_rate = dropout
            )
            for _ in range(num_layer)
        ])
        self.head = nn.Sequential(
            nn.LayerNorm(num_embd),
            nn.Linear(num_embd, vocab_size)
        )

        self.apply_causal_mask = apply_causal_mask

    def forward(self, X: torch.Tensor):
        
        B, T = X.shape

        if T > self.context_size:
            raise ValueError(f"输入序列长度 {T} 不能超过上下文长度 {self.context_size}")

        if self.apply_causal_mask:
            causal_mask = torch.tril(
                torch.ones((1, T, T), dtype = torch.bool, device = X.device)
            )
        else:
            causal_mask = None

        tok_emb = self.token_embd(X) # B, T, C
        pos_emb = self.pos_embd(torch.arange(T, device = X.device)) # T, C
        X = tok_emb + pos_emb

        for block in self.block_list:
            # B, T, C
            X = block(X, causal_mask)

        # 输出为 vocab 中各个 token 的 logits, 使用交叉熵损失
        X = self.head(X) # B, T, vocab_size

        return X