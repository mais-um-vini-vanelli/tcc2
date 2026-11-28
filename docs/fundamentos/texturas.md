# Texturas e mipmaps

A imagem de textura em memória, a pirâmide de mipmaps (Williams, 1983) e os
filtros que leem ela.

## A pirâmide

A pirâmide de mipmaps é gerada na construção da textura: o nível 0 primeiro, e
cada um dos seguintes com metade dos lados do anterior, até 1×1. Cada texel de um
nível é a média de um bloco 2×2 do nível anterior.

::: warning 🚧 TODO Alto, estático
Imagem de pirâmide de mipmaps.
:::

## A footprint do pixel

A footprint diz quanto a uv anda quando o pixel anda um passo em `x` (`dx`) e um
em `y` (`dy`).

No rasterizador, o pixel vizinho é a próxima iteração do laço, então a derivada
da uv sai por diferença finita. Ele pode cair fora do triângulo, e tudo bem:
interessa a taxa de variação, não uma uv válida.

No ray tracer, cada raio é lançado por conta própria, sem o vizinho da iteração anterior, 
então não há diferença finita para usar. Para conseguir a footprint seria necessário usar 
outras técnicas, mas não foi implementado aqui: no modo ray
tracing a leitura fica no nível 0, sem usar os mipmaps.

## Do footprint para o nível

O nível `λ` que a gente quer é o nível em que um texel cobre o que o pixel cobre.

`dx` diz o deslocamento no plano UV que acontece quando `x` anda 1 unidade pra +
ou pra −; as coordenadas uv vão de [0, 1], então multiplicamos `u * width` e
`v * height` pra ter o deslocamento em texels:

```text
texels_em_dx = |(dx.x * width,  dx.y * height)|
texels_em_dy = |(dy.x * width,  dy.y * height)|
```

Com os dois deslocamentos, temos o quadrado de texels da textura original
(miplevel 0) que estão dentro do pixel; agora é descobrir o miplevel em que um
texel tem o tamanho desse quadrado.

```text
width_k = width_0 / 2^k    # cada miplevel tem metade da altura e largura do anterior
      1 = width_0 / 2^k    # queremos o miplevel com width_k = 1
width_0 = 2^k
      k = log2(width_0)    # aplicando log2 dos dois lados
```

Mas os dois vetores não precisam ter o mesmo tamanho, então usamos o `k` olhando
apenas para o maior entre width e height:

> λ = log2( max(texels_em_dx, texels_em_dy) )

O resultado é limitado entre 0 e o último nível da pirâmide.

<NivelDoMipmap />

## Os filtros

Os filtros com mipmap escolhem o nível pela footprint do pixel; os outros dois
ficam no nível 0 (a textura original).

| filtro            | o que faz                                                                                                |
|-------------------|----------------------------------------------------------------------------------------------------------|
| `Nearest`         | Texel mais próximo, no miplevel 0. Barato, visivelmente serrilhado.                                      |
| `Bilinear`        | Interpolação entre os quatro texels vizinhos, no miplevel 0.                                             |
| `MipmapBilinear`  | Interpolação entre os quatro texels vizinhos, no miplevel mais próximo.                                  |
| `Trilinear`       | Bilinear em miplevels, interpolados entre si. Evita mudanças bruscas de resolução na fronteira entre miplevels. |

O trilinear separa o `λ` em parte inteira e fração: a parte inteira escolhe o
nível, a fração é o peso da interpolação entre ele e o seguinte. Com fração 0, ou
no último nível da pirâmide, não há o que interpolar e sobra o bilinear de um
nível só.
