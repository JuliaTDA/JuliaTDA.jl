# Otimizações e benchmarks do JuliaTDA desde novembro de 2026

A campanha de 26 a 30 de novembro melhorou a persistência exata em nuvens de pontos, imagens e volumes, o matching de diagramas e o agrupamento no Mapper e no ToMATo. Os maiores testes incluíram Mapper, DBSCAN e ToMATo com 1.048.576 pontos ou vértices, Rips até H₃ com 12.288 pontos, persistência cúbica em 256³ voxels e matching Wasserstein W₁ com até 393.216 intervalos em um dos diagramas. [Roadmap de desempenho](../../PERFORMANCE_ROADMAP.md) · [Como reproduzir os benchmarks](../../benchmarks/performance/README.md)

## Resultados das mudanças integradas

Os tempos são medianas medidas na mesma máquina, um Intel Core i9-13980HX com Julia 1.12.5. Cada linha usa a entrada e o protocolo da rodada indicada. As rodadas cúbicas uniformes em 208³ e 256³ medem o processo inteiro. As linhas de Bonsai, Rips, cúbica 2D, cúbica 46³ e Alpha medem chamadas com o processo aquecido.

| Operação e entrada | Julia anterior | Julia otimizado | Concorrente na mesma rodada | Amostras e verificações |
|---|---:|---:|---:|---|
| Rips H₀–H₃, O(3) com 12.288 pontos | 3,706 s | **3,589 s** | Perseus 5,642 s | [Rips](2026-11-26-rips-results.jsonl#L796) |
| Rips H₀–H₃, O(3) com 12.288 pontos, processos reutilizados | 3,733 s | **3,599 s** | Perseus 6,328 s | [Mesclagem paralela](2026-11-29-rips-parallel-merge-results.jsonl) |
| Cúbica H₀–H₁, Lena ampliada a 2048² | 133,39 ms | **108,01 ms** | FlashCubical 182,40 ms | [Cúbica 2D](2026-11-26-cubical-results.jsonl) |
| Cúbica H₀–H₂, volume uniforme 208³ | 8,94 s e 1,51 GiB | **8,61 s e 1,34 GiB** | FlashCubical 8,98 s e 1,20 GiB | [Cúbica 3D](2026-11-27-cubical-sorted-pairs-results.jsonl) |
| Cúbica H₀–H₂, volume uniforme 256³ | 17,76 s e 2,13 GiB | **17,30 s e 2,14 GiB** | FlashCubical 19,78 s e 2,20 GiB | [Cúbica 3D](2026-11-27-cubical-sorted-pairs-results.jsonl) |
| Cúbica H₀–H₂, Bonsai 128³ aquecido, dois núcleos | 340 ms | **341 ms** | FlashCubical 413 ms | [Ranks cúbicos](2026-11-27-cubical-sparse-ranks-results.jsonl) |
| Cúbica H₀–H₂, volume uniforme 46³ aquecido | 54,8 ms | **47,8 ms** | FlashCubical 65,6 ms | [Reuso dos vetores de H₁](2026-11-29-cubical-projection-workspace-results.jsonl) |
| Alpha H₀–H₂, Dragon com 2.000 pontos | 48,59 ms | **44,15 ms** | GUDHI safe 58,65 ms | [Alpha](2026-11-26-alpha-results.jsonl#L19) |
| Distância bottleneck exata, 1.024 intervalos por lado | 7,543 s | **6,35 ms** | GUDHI exato 376,8 ms | [Bottleneck](2026-11-26-bottleneck-results.jsonl) |
| Matching bottleneck exato, 4.096 intervalos por lado | — | **131,7 ms** | Oineus 1,886 s | [Matching bottleneck](2026-11-26-bottleneck-results.jsonl#L25) |
| Matching W₁ exato, H₀ de O(3), 8.192 × 12.288 | — | **4,332 ms** | GUDHI + POT 8,016 s | [Wasserstein ordenado](2026-11-27-wasserstein-ordered-results.jsonl) |
| Matching W₁ exato, H₁ de Bonsai, 5.871 × 25.117 | — | **16,7 ms** | GUDHI + POT 10,034 s | [Wasserstein esparso](2026-11-27-wasserstein-sparse-results.jsonl) |
| Mapper com a mesma cobertura 2D, 262.144 pontos | 849,2 ms | **32,1 ms** | KeplerMapper 5,181 s | [Mapper](2026-11-27-mapper-cross-framework-results.jsonl) |
| Mapper com a mesma cobertura 1D, 1.048.576 pontos | 479,3 ms | **90,0 ms** | KeplerMapper 3,359 s | [Mapper](2026-11-27-mapper-cross-framework-results.jsonl) |
| DBSCAN, 1.048.576 pontos na reta | 958,9 ms | **70,8 ms** | scikit-learn 2,754 s | [DBSCAN](2026-11-27-dbscan-cross-framework-results.jsonl) |
| Mapper com DBSCAN, 65.536 pontos | 204,2 ms | **15,6 ms** | KeplerMapper 610,2 ms | [Mapper com DBSCAN](2026-11-27-dbscan-cross-framework-results.jsonl) |
| ToMATo, caminho de 1.048.576 vértices | 906,4 ms | **514,6 ms** | GUDHI 714,3 ms | [ToMATo](2026-11-27-tomato-cross-framework-results.jsonl) |
| ToMATo desde a nuvem 2D, 1.048.576 pontos | 2,695 s | **2,057 s** | SciPy + GUDHI 4,313 s | [ToMATo ponta a ponta](2026-11-27-tomato-shared-density-results.jsonl) |
| ToMATo no corte 0,5 em ranks, 1.048.576 pontos | 2,085 s | **1,901 s** | SciPy + GUDHI 4,290 s | [Cortes finitos](2026-11-27-tomato-finite-cutoff-results.jsonl) |
| ToMATo com seis cortes em ranks, 1.048.576 pontos | 4,431 s | **2,111 s** | SciPy + GUDHI 4,301 s | [Cortes repetidos](2026-11-27-tomato-repeated-cuts-results.jsonl) |
| ToMATo com preparação direta e seis cortes, 1.048.576 pontos | 2,089 s e 847 MiB | **1,740 s e 716 MiB** | SciPy + GUDHI 4,321 s e 1.240 MiB | [Preparação direta](2026-11-27-tomato-direct-preparation-results.jsonl) |

- **Rips.** O colapso em ordem inversa usa vizinhanças compactadas, ordenação por chaves inteiras e interseções vetorizadas. No O(3) maior, 12 chamadas por implementação em seis blocos com dois núcleos retornaram os mesmos 22.037 intervalos. O intervalo de 95% da razão de tempo Julia/Perseus ficou entre 0,595 e 0,678. Na comparação entre as duas versões Julia, o intervalo de 95% incluiu 1. [Protocolo e resultados de Rips](../../PERFORMANCE_ROADMAP.md#vectorized-scan-of-later-common-neighbors)
- **Validação das matrizes de distância.** Em O(3) com 8.192 pontos, conferir simetria e positividade caiu de 91,0 para 48,2 ms. Na esfera de 4.096 pontos com limiar 0,12, Vietoris–Rips até H₃ passou de 53,7 para 47,1 ms por chamada, ante 129,9 ms no Perseus 6.1.0. Foram 144 chamadas por implementação em seis blocos, com o menor lote dessa entrada acima de 1 s. [Método e verificações](../../PERFORMANCE_ROADMAP.md#vectorized-validation-of-zero-diagonal-distance-matrices) · [Amostras](2026-11-28-rips-dense-validation-results.jsonl)
- **Ranks compactos no colapso de arestas.** Na rodada da compactação, a esfera esparsa de 4.096 pontos caiu de 50,8 para 31,6 ms ante 148,6 ms no Perseus. Julia terminou primeiro nos seis blocos, com 24 chamadas por lote. O pico do processo caiu de 1.040 para 970 MiB em Julia e ficou em 330 MiB no Perseus. No O(3) esparso com 8.192 pontos, o colapso isolado caiu de 80,8 para 30,2 ms e de 148,3 para 21,1 MB alocados. As verificações entre revisões Julia preservaram o grafo ponderado e as localizações ordenadas dos 39.117 intervalos. [Método e verificações](../../PERFORMANCE_ROADMAP.md#compact-edge-ranks-for-sparse-components) · [Amostras](2026-11-28-rips-compact-ranks-results.jsonl)
- **Seleção de ranks pelo tamanho e pela densidade.** Na esfera de 4.096 pontos com limiar 0,4, Vietoris–Rips até H₃ caiu de 135,1 para 113,2 ms, ante 288,9 ms no Perseus. Julia ganhou da revisão anterior nos seis blocos de oito chamadas. Em O(3) com 8.192 pontos, o pico mediano caiu de 1.382 para 1.275 MiB, e o intervalo de 95% da razão de tempos entre as duas versões Julia incluiu 1. A verificação em sete configurações preservou 65.036 intervalos e suas localizações. [Método e controles de densidade](../../PERFORMANCE_ROADMAP.md#rank-storage-on-larger-components) · [Amostras](2026-11-28-rips-rank-scale-results.jsonl)
- **Preparação paralela de matrizes densas.** Em O(3) com 12.288 pontos, validar a matriz e preparar as chaves de aresta caiu de 405,7 para 236,1 ms em um teste alternado dentro do mesmo processo. As alocações caíram de 187,0 para 114,7 MB, com chaves idênticas. Julia terminou antes do Perseus nos 30 blocos ponta a ponta. A diferença de tempo entre as revisões Julia ficou inconclusiva nos processos novos. Dentro do mesmo processo, a esfera esparsa de 4.096 pontos caiu de 30,81 para 27,59 ms. Os commits do TDARipserer vão de `a9cc52b` a `148e608`. [Método, comparação completa e verificações](../../PERFORMANCE_ROADMAP.md#parallel-preparation-of-dense-distance-matrices) · [Amostras](2026-11-29-rips-parallel-preparation-results.jsonl)
- **Cúbica.** As varreduras locais em 2D reduzem eventos de ordenação. Em 3D, a redução usa ranks exatos, reserva pivôs para linhas ativas, compacta caudas com máscaras de byte e ordena os registros antes de construir os intervalos com localização. As duas versões Julia preservaram a ordem dos 6.145.975 intervalos em 256³ e todas as localizações de nascimento e morte. Em 208³, o pico mediano caiu 175 MiB. O FlashCubical mantém vantagem de memória em 208³ e levou 0,52 s no Bonsai 128³, contra 1,65 s de Julia na rodada de validação dos pivôs compactos. [Validação dos pivôs compactos](2026-11-27-cubical-compact-validation-results.jsonl) · [Validação dos registros ordenados](2026-11-27-cubical-sorted-pairs-results.jsonl)
- **Ranks cúbicos em volumes quantizados.** Um bitset mapeia os quadrados ativos para os ranks de H₁ no caminho de um núcleo. No Bonsai, as alocações da preparação dos ranks passaram de 49,74 para 34,72 MB. O caminho paralelo usa indexação direta para manter a velocidade da versão anterior. O Bonsai aquecido terminou antes do FlashCubical nos seis blocos com dois núcleos disponíveis. As verificações em quatro volumes totalizaram 10.973.195 intervalos, com os mesmos barcodes e localizações ordenadas em Julia. [Comparação por núcleo, memória e inicialização](../../PERFORMANCE_ROADMAP.md#compact-square-ranks-on-byte-valued-volumes)
- **Inicialização cúbica e volumes menores.** A imagem nativa caiu de 43,69 para 36,48 MiB. As chamadas com um `Cubical` já construído permanecem no cache. No Bonsai 128³, a mediana de importação foi de 804 para 727 ms e o processo inteiro passou de 1,672 para 1,511 s. O FlashCubical completou o processo em 0,506 s. O uso de ranks exatos em volumes menores reduziu a primeira chamada no Bonsai 64³ normalizado de 178 para 74 ms. Em 46³, os lotes de oito chamadas aquecidas passaram de 100 para 65 ms por chamada, ante 48 ms no FlashCubical. O lote mais curto durou 375 ms. [Tempos por etapa e verificações](../../PERFORMANCE_ROADMAP.md#smaller-native-cache-and-exact-ranks-for-smaller-volumes) · [Amostras](2026-11-27-cubical-startup-and-rank-dispatch-results.jsonl)
- **Reuso de memória na cúbica 3D.** O reuso de posições do cubemap e a tabela de ranks dos bytes normalizados reduziram as alocações. Em 46³, Julia caiu de 62,2 para 49,5 ms por chamada em lotes de oito, ante 46,3 ms do FlashCubical. Em 128³ uniforme, Julia venceu os seis blocos de um núcleo, com 1,372 s ante 1,761 s por chamada. O pico de memória de Julia caiu de 837 para 741 MiB. Com dois núcleos disponíveis, Julia venceu os 12 blocos de 96³ e 128³. Em 128³, foram 1,192 s por chamada em Julia e 1,795 s no FlashCubical. [Método e verificações](../../PERFORMANCE_ROADMAP.md#reusing-workspace-on-smaller-ranked-volumes) · [Amostras](2026-11-28-cubical-workspace-reuse-results.jsonl)
- **Reuso do cubemap entre chamadas.** Julia retém até 8 MiB para o cubemap temporário e empresta o buffer a uma chamada por vez. Na rodada com `f2292e7` como base, Bonsai 64³ normalizado caiu de 77,5 para 52,1 ms por chamada e de 21,62 para 13,42 MB alocados. O FlashCubical levou 56,5 ms, e Julia terminou primeiro nos seis blocos. Em 46³ uniforme, Julia caiu de 64,2 para 51,8 ms, ante 50,0 ms do FlashCubical. O menor lote medido durou 394 ms. A verificação em três volumes cobriu 809.149 intervalos, com barcodes iguais aos do FlashCubical e as mesmas localizações ordenadas entre as versões Julia. [Método e memória do processo](../../PERFORMANCE_ROADMAP.md#reusing-the-packed-cubemap-between-calls) · [Amostras](2026-11-28-cubical-packed-scratch-results.jsonl)
- **Alpha.** Predicados diádicos exatos corrigiram a triangulação de entradas degeneradas. A grade 5×5×5 passou a retornar 64 intervalos finitos e nenhum essencial em H₂, em concordância com o GUDHI. As 135 combinações de entrada e limiar conferiram após filtrar intervalos do tamanho do erro de arredondamento. [Verificação de degenerescências](2026-11-26-alpha-results.jsonl#L19)
- **Matching.** Bottleneck usa busca geométrica com memória linear. Wasserstein usa atribuição retangular, fluxo convexo ordenado ou atribuição esparsa, conforme a entrada. Os tempos de W₁ na tabela são por matching completo, em lotes de 64 chamadas para O(3) e 24 para Bonsai. Na replicação O(3) com 262.144 × 393.216 intervalos, o W₁ completo levou 55,1 ms, com custo exatamente 32 vezes o original. [Lotes e verificações de custo](2026-11-27-wasserstein-ordered-results.jsonl) · [Atribuição esparsa](2026-11-27-wasserstein-sparse-results.jsonl)
- **Primeira execução.** Com o cache nativo já construído, a primeira chamada cúbica em 96³ caiu de 16,50 s para 0,81 s. Construir o cache levou 54 s na máquina de teste, e seu tamanho subiu de 3,1 para 40,9 MiB. Carregar ScientificTypes por extensão reduziu a mediana de importação de TDAPersistenceDiagrams de 0,66 s para 0,27 s. [Primeira chamada](2026-11-27-precompile-cold-results.jsonl) · [Importação](2026-11-27-cubical-memory-and-startup-results.jsonl)
- **Mapper e DBSCAN.** A cobertura usa buscas pelos limites exatos dos intervalos e o nervo guarda as incidências em memória contígua. DBSCAN reutiliza o buffer da busca de vizinhos, certifica grupos isolados e, no caso unidimensional com mínimos iguais a um, encontra os grupos ordenando as coordenadas. As partições coincidiram nas sete cargas com DBSCAN e os grafos coincidiram em todos os testes de Mapper. As comparações usam lentes fornecidas. Os lotes mais curtos das versões finais duraram 62 ms no Mapper com intervalos fixos e 42 ms na rodada de DBSCAN. Os testes usaram as seis ordens de execução com afinidade a um único núcleo. [Mapper com intervalos fixos](../../PERFORMANCE_ROADMAP.md#mapper-with-fixed-lens-intervals) · [Mapper e DBSCAN](../../PERFORMANCE_ROADMAP.md#dbscan-and-density-refined-mapper)
- **ToMATo.** O algoritmo percorre as listas de adjacência sem criar listas filtradas, guarda os vértices em que ocorrem as fusões e ordena chaves compactas de densidade com desempate exato. As partições e os diagramas completos de fusão coincidiram em todos os blocos. A execução parte de um grafo e de densidades fornecidos e mede fusões sem limite de proeminência. O lote mais curto da rodada final durou 269 ms. [Comparação do ToMATo](../../PERFORMANCE_ROADMAP.md#tomato-clustering-on-supplied-graphs)
- **ToMATo desde as coordenadas.** A busca por pares acelera grafos de raio grandes e a construção em lote reduz o custo de inserir arestas. Na nuvem 3D com 262.144 pontos, só a construção do grafo caiu de 1,070 s para 0,267 s. Julia terminou primeiro nos 24 blocos, com as mesmas arestas, densidades brutas, partições e diagramas de fusão expressos em ranks de densidade. A menor chamada medida durou 271 ms. Na maior nuvem, Julia usou 773 MiB de pico, contra 658 MiB de SciPy com GUDHI. [Resultados e método do ToMATo ponta a ponta](../../PERFORMANCE_ROADMAP.md#tomato-from-point-clouds)
- **Memória dos grafos de raio.** Uma grade espacial conta e preenche as listas de adjacência em duas passagens. Com 1.048.576 pontos e 9.847.382 arestas, o pico mediano de memória foi de 860 MiB, ante 971 MiB na versão anterior e 1.244 MiB em SciPy com GUDHI. Julia ganhou em tempo e memória nos seis blocos desse caso. Com 524.288 pontos, a construção do grafo caiu de 572 para 307 ms e o pico caiu de 781 para 653 MiB. A conversão direta da matriz em pontos estáticos passou de 113,2 para 8,4 MB de alocações por chamada em um teste separado. [Comparação de memória e reprodução](../../PERFORMANCE_ROADMAP.md#radius-graphs-without-an-intermediate-pair-list)
- **Densidade a partir dos vizinhos do grafo.** `proximity_graph_and_density` calcula o grafo e reaproveita seus vizinhos para selecionar a k-ésima distância. A busca convencional atende pontos esparsos ou com distâncias quase empatadas. Com 1.048.576 pontos, grafo e densidades juntos caíram de 1,920 para 1,449 s. Julia terminou primeiro nos 30 blocos de cinco cargas. Na nuvem 3D com 262.144 pontos, o fluxo completo levou 0,431 s em Julia e 1,167 s em SciPy com GUDHI. [Tempos e verificações de igualdade](../../PERFORMANCE_ROADMAP.md#shared-radius-neighborhoods-for-density-estimation)
- **Cortes finitos no ToMATo.** Os vértices guardam a bacia original de cada ponto, e as fusões operam no conjunto menor de picos. Na nuvem de 1.048.576 pontos, o agrupamento no corte 0,5 caiu de 594 para 387 ms. Num grafo já montado com 524.288 pontos, o agrupamento nesse corte passou de 315 para 212 ms e de 26,52 para 17,05 MiB de alocações. A regra de fusão preservou os resultados anteriores em 47.264 testes. O teste de seis vértices reproduz uma diferença de composição entre Julia e GUDHI na fusão de três bacias. [Cortes finitos e contraexemplo](../../PERFORMANCE_ROADMAP.md#prominence-cuts-over-peak-basins)
- **Cortes repetidos no ToMATo.** `prepare_tomato` guarda as bacias e o primeiro contato entre cada par. Julia terminou primeiro nos 24 blocos de quatro nuvens de 131.072 a 1.048.576 pontos, com as mesmas seis partições de SciPy + GUDHI. Depois da preparação, seis cortes em 1.048.576 pontos levaram 9,65 ms em Julia e 10,92 ms no GUDHI. Com `tomato_labels!` e o mesmo vetor de rótulos, Julia levou 2,98 ms. O menor lote cronometrado durou cerca de 100 ms. Em 524.288 pontos, os seis cortes com rótulos e diagramas de fusão idênticos caíram de 1,375 s para 11,75 ms na comparação entre as versões Julia com o mesmo grafo já disponível. Na maior nuvem, o objeto preparado ocupou 7,89 MB e o grafo ocupou 207,89 MB. SciPy + GUDHI teve menor pico de memória do processo nas outras três nuvens. [Tempos, partições e tamanhos dos objetos](../../PERFORMANCE_ROADMAP.md#repeated-cuts-without-rebuilding-basins)
- **Preparação direta do ToMATo.** `prepare_tomato(X, raio)` usa adjacência contígua com índices de 32 bits nas grades elegíveis. Na nuvem de 1.048.576 pontos, o grafo intermediário passou de 207,89 para 87,17 MB. Em 262.144 pontos 3D, a primeira execução após importar o pacote caiu de 2,864 para 0,571 s. Com o processo aquecido, o fluxo caiu de 0,499 para 0,363 s e o pico de 635 para 534 MiB. SciPy + GUDHI levou 1,176 s e usou 311 MiB nesse caso. O cache nativo do ToMATo cresceu de 0,29 para 6,22 MB no teste de compilação. [Preparação direta e verificações](../../PERFORMANCE_ROADMAP.md#direct-preparation-with-compact-radius-adjacency)

As rodadas anteriores já haviam reduzido o tempo do 2-esqueleto de Mapper de 35,9 para 0,103 ms, da curva de Euler contínua em 96² de 328 para 2,56 ms, de weak witness de 56,0 para 2,35 ms e de DTM euclidiana com 16.000 pontos de 80,2 para 4,72 ms. [Amostras e condições dos sete benchmarks anteriores](2026-11-26-roadmap.md)

## Rodada com lotes cronometrados mais longos

- **Mesclagem paralela no Rips.** Em O(3) com 12.288 pontos, mesclar as chaves de arestas caiu de 16,4 para 9,7 ms com dois trabalhadores. A preparação completa caiu de 172,7 para 167,0 ms, com lotes de pelo menos 491 ms. Nos benchmarks ponta a ponta, o modo `--resident` passou de 18 para três inicializações de processos por entrada. Entradas de 8.192 e 12.288 pontos somaram 36.694 intervalos idênticos. Julia terminou primeiro nos 12 blocos contra Perseus, com lotes acima de 3 s. Os intervalos de 95% da comparação entre revisões Julia incluíram 1. [Método](../../PERFORMANCE_ROADMAP.md#parallel-merge-of-large-backward-edge-key-runs) · [Amostras](2026-11-29-rips-parallel-merge-results.jsonl)
- **Blocos retangulares na validação de Rips.** Com dois trabalhadores e ao menos 8.192 pontos, a verificação percorre blocos de 16×32. Na matriz Float32 de 12.288 pontos, a etapa caiu de 51,2 para 43,0 ms. Em 8.192 pontos, caiu de 22,4 para 19,4 ms em Float32 e de 27,5 para 23,3 ms em Float64. Os três casos ganharam nos oito blocos pareados. O menor lote desses casos durou 181 ms. [Método](../../PERFORMANCE_ROADMAP.md#rectangular-tiles-for-parallel-distance-validation) · [Amostras](2026-11-29-rips-rectangular-validation-results.jsonl)
- **Reuso dos pivôs e suportes de H₁ cúbico.** Em 46³, o tempo caiu de 54,8 para 47,8 ms e as alocações de 15,83 para 13,87 MB por chamada. Julia terminou antes de sua revisão anterior e de FlashCubical nos seis blocos, com lotes de pelo menos 759 ms. O pico de RSS subiu de 438 para 448 MiB. No Bonsai 64³, as alocações caíram de 13,42 para 11,31 MB, com diferença de tempo inconclusiva entre as revisões Julia. As verificações nos volumes 46³, 64³ e 128³ cobriram 809.149 intervalos iguais aos do FlashCubical e preservaram as localizações ordenadas em Julia. [Método](../../PERFORMANCE_ROADMAP.md#reusing-temporary-cubical-pivots-and-supports) · [Amostras](2026-11-29-cubical-projection-workspace-results.jsonl)

## Rodada de imagens, Rips esparso e matrizes de Gram

- **Extração SIMD e radix por peso no Rips.** Na matriz O(3) de 12.288 pontos, a preparação caiu de 184,4 para 143,5 ms, com as mesmas 4.777.943 chaves. A nova preparação terminou primeiro nos oito lotes pareados de cada uma das cinco entradas. Na esfera esparsa de 4.096 pontos, o Rips até H₃ caiu de 30,7 para 28,0 ms, ante 137,8 ms no Perseus. Cada bloco ponta a ponta teve 22 chamadas. [Método](../../PERFORMANCE_ROADMAP.md#simd-filtering-and-stable-grade-sorting-for-rips-keys) · [Amostras](2026-11-29-rips-grade-sort-results.jsonl)
- **Colapso de Rips esparso.** Um resumo de 64 bits por vértice permite pular palavras vazias da vizinhança. Na entrada O(3) de 8.192 pontos com limiar 0,65, a etapa de colapso caiu de 35,4 para 28,9 ms nos seis blocos, com lotes de pelo menos 420 ms. Essa rodada preservou o grafo ponderado e os intervalos e localizações ordenados. [Método](../../PERFORMANCE_ROADMAP.md#skipping-empty-neighborhood-words-in-sparse-rips-collapse) · [Amostras](2026-11-29-rips-sparse-frontier-results.jsonl)
- **Rips ponta a ponta com as duas mudanças.** Na esfera esparsa de 4.096 pontos, Julia passou de 25,5 para 20,7 ms, ante 130,6 ms no Perseus. Em O(3) com 8.192 pontos, passou de 107,1 para 92,8 ms, ante 372,4 ms. Foram seis blocos de 16 chamadas por entrada, com lotes de pelo menos 329 ms e 1,47 s, respectivamente. [Amostras](2026-11-29-rips-sparse-frontier-results.jsonl)
- **Cubemap 2D sob demanda.** Na Lena ampliada a 2048², o tempo caiu de 188,5 para 132,3 ms e as alocações de 214,5 para 113,9 MB. FlashCubical levou 210,7 ms, com os mesmos 40.615 intervalos. Na imagem de ruído 1024², Julia levou 117,1 ms e FlashCubical 97,5 ms. O controle Bonsai 128³ preservou os 48.222 intervalos e localizações, com diferença de tempo inconclusiva. [Método](../../PERFORMANCE_ROADMAP.md#deferred-cubemap-for-2d-lower-star-persistence) · [Amostras](2026-11-29-cubical-deferred-image-results.jsonl)
- **Matriz de Gram gaussiana ponderada.** Com 96 diagramas de cerca de 192 intervalos, preparar cada peso e norma uma vez reduziu o tempo de 1,245 para 0,505 s e as alocações de 527,12 para 1,45 MB. Todas as matrizes Julia coincidiram. Em uma série separada nos mesmos núcleos, GUDHI com a transformação gaussiana final em NumPy levou 2,232 s, com diferença absoluta máxima de 1,05 × 10⁻¹⁴. [Método](../../PERFORMANCE_ROADMAP.md#persistence-weighted-gaussian-gram-matrices) · [Amostras](2026-11-29-weighted-gaussian-gram-results.jsonl)

## Rodada de paralelismo em Rips, cúbica 2D e ToMATo

- **Quatro trabalhadores na preparação de Rips.** Em O(3) com 12.288 pontos, validação, extração, ordenação e mesclagem passaram de 149,0 para 104,1 ms. O consumo ficou perto de 115 MB alocados por chamada. Em 8.192 pontos, essa etapa caiu de 66,9 para 41,7 ms. Os resultados ponta a ponta das revisões Julia ficaram dentro da incerteza do teste. Julia terminou antes de Perseus nos 12 blocos, com lotes de pelo menos 3,19 s. [Método](../../PERFORMANCE_ROADMAP.md#four-worker-preparation-for-large-rips-matrices) · [Amostras](2026-11-29-rips-four-worker-results.jsonl)
- **Faixas paralelas e intervalos compactos na cúbica 2D.** No ruído uniforme 1024², Julia caiu de 101,7 para 89,8 ms em dois núcleos de desempenho, ante 101,7 ms do FlashCubical. Na repetição independente com um núcleo, Julia levou 82,7 ms e FlashCubical 90,3 ms. Na Lena ampliada 2048², a versão com dois núcleos levou 102,7 ms, ante 203,7 ms no FlashCubical. Na medição de ruído com dois núcleos, as alocações por chamada caíram de 90,85 para 80,58 MB e o pico de RSS passou de 740 para 810 MiB. [Método](../../PERFORMANCE_ROADMAP.md#parallel-lower-stars-and-compact-2d-interval-records) · [Amostras](2026-11-29-cubical-strips-and-records-results.jsonl)
- **Grade reaproveitada para completar densidades do ToMATo.** A preparação direta e seis cortes em 1.048.576 pontos passaram de 1,733 para 1,344 s, com 232,44 para 197,88 MB alocados por chamada. A revisão combinada terminou primeiro nos 24 blocos das quatro cargas, preservando as densidades, a adjacência ordenada, as partições e os diagramas de fusão. Na rodada separada com a entrada NumPy do mesmo tamanho, o tempo caiu de 1,698 para 1,312 s, ante 4,274 s no SciPy com GUDHI. As seis partições coincidiram em todos os blocos. [Método](../../PERFORMANCE_ROADMAP.md#reusing-the-radius-grid-for-missing-density-ranks) · [Amostras](2026-11-29-tomato-grid-density-results.jsonl)

## Rodada de memória no Rips e na cúbica, com Alpha em maior escala

- **Ranks simétricos em blocos no Rips.** Em 12.288 pontos de O(3), as alocações do colapso caíram de 396,82 para 246,61 MB por chamada. O cálculo completo no mesmo processo passou de 3,231 para 3,071 s, com ganho nos seis blocos. Na repetição com processos separados, os tempos Julia foram 3,156 e 3,163 s, com diferença inconclusiva. O pico de RSS caiu 104 MiB nessa repetição. [Método](../../PERFORMANCE_ROADMAP.md#tiled-symmetric-ranks-in-large-rips-components) · [Amostras](2026-11-29-rips-tiled-rank-results.jsonl)
- **Rips com ranks em blocos e decodificação integrados.** Na rodada com quatro trabalhadores em 12.288 pontos, o cálculo completo passou de 2,743 para 2,530 s, ante 4,766 s em Perseus. Julia terminou antes das duas referências nos seis blocos, com lotes de pelo menos 4,997 s. O pico caiu de 2.167 para 1.975 MiB. [Amostras](2026-11-29-rips-tiled-rank-results.jsonl)
- **Reuso dos buffers cúbicos 2D.** Em Lena 2048², o tempo passou de 87,84 para 79,16 ms e o pico de RSS de 1.084 para 775 MiB. FlashCubical levou 187,97 ms. As alocações da chamada Julia caíram de 112,79 para 41,46 MB. No ruído uniforme 1024² com dois núcleos, o pico caiu de 799 para 734 MiB. O cache guarda um conjunto de buffers de até 72 MiB entre chamadas e as verificações concorrentes preservaram os resultados. [Método](../../PERFORMANCE_ROADMAP.md#bounded-work-buffers-for-deferred-cubical-images) · [Amostras](2026-11-29-cubical-image-scratch-results.jsonl)
- **Decodificação de triângulos e tetraedros.** Em Alpha sobre 16.384 pontos, estimar o primeiro vértice e corrigi-lo com comparações inteiras reduziu o cálculo completo de 794 para 751 ms, ante 872 ms no GUDHI. Em 32.768 pontos Julia levou 1,705 s e GUDHI 1,962 s, com diferença inconclusiva entre as revisões Julia. Os extremos dos 268.143 intervalos dos dois casos concordaram com GUDHI com erro absoluto máximo de 1,03 × 10⁻¹¹. As revisões Julia também concordaram nos índices ordenados dos símplices. [Método](../../PERFORMANCE_ROADMAP.md#checked-roots-for-decoding-triangle-and-tetrahedron-indices) · [Amostras](2026-11-29-alpha-checked-roots-results.jsonl)

## Rodada de Rips, matching esparso e nuvens maiores

- **Índices nativos locais na redução de Rips.** Em O(3) com 12.288 pontos, o cálculo público de H₀ a H₃ passou de 2,564 para 2,273 s nos oito blocos, com lotes de pelo menos 4,468 s. As alocações por chamada caíram de 1.156,0 para 444,6 MB. O pico de RSS dos processos passou de 1.831 para 1.915 MiB. Os 21.965 intervalos e suas localizações ordenadas conferiram, incluindo os índices públicos Int128. A etapa isolada de redução caiu de 525 para 196 ms no piloto. Em 8.192 pontos, a primeira revisão aumentou as alocações para 243 MB por chamada em uma das configurações de compilação. O ajuste de despacho recuperou os 184 MB da referência original, com diferença de tempo inconclusiva no controle final. [Método](../../benchmarks/performance/README.md#native-simplex-indices-in-rips-component-reduction) · [Amostras](2026-11-29-rips-local-indices-results.jsonl)
- **Poda de caminhos no Wasserstein exato.** Organizar as arestas por peso permite pular grupos que já não podem melhorar o caminho. Em W₂ com 8.192 intervalos por diagrama, a mediana caiu de 2,584 para 1,556 s nos seis blocos, com lotes de pelo menos 3,077 s. As alocações subiram de 76,60 para 78,71 MB por chamada. Em 4.096 intervalos por lado, W₂ passou de 381,34 para 282,94 ms e W₁ de 115,56 para 84,06 ms. GUDHI + POT levou 2,536 s e 3,101 s nas mesmas entradas e no mesmo núcleo, em uma série separada. Cada chamada conferiu o custo ótimo e a validade do matching completo. As diferenças no Bonsai H₁ e no controle de grupos separados foram inconclusivas. [Método](../../benchmarks/performance/README.md#weight-bins-for-exact-wasserstein-paths) · [Amostras](2026-11-29-wasserstein-weight-bins-results.jsonl)
- **Distâncias euclidianas e consultas ao KD-tree.** Escrever a matriz por colunas reduziu o tempo de 505,4 para 214,5 ms em 8.192 × 8.192 pontos em 9D e de 190,3 para 83,8 ms em 8.192 × 4.096 pontos em 3D com Float32. Percorrer consultas na ordem espacial da árvore reduziu `distance_to_measure` de 2,002 para 1,267 s em 1.048.576 pontos e de 615,3 para 433,9 ms em 262.144 pontos. As duas mudanças preservaram os valores e venceram os oito blocos de cada um dos cinco casos, com lotes de pelo menos 412 ms. Algumas variantes de blocos mudaram o arredondamento e foram descartadas. [Método](../../benchmarks/performance/README.md#metricspaces-memory-locality) · [Amostras](2026-11-29-metricspaces-locality-results.jsonl)
- **DBSCAN em grade e nervo em uma passada.** Com 1.048.576 pontos e cobertura 32 × 32, o Mapper com lente fixa passou de 1,095 s para 267,0 ms e de 326,10 para 182,06 MB alocados por chamada. O DBSCAN isolado na mesma nuvem caiu de 1,024 s para 118,9 ms, ante 4,700 s no scikit-learn, com a mesma partição em 67 grupos. No anel com 262.144 pontos, Mapper caiu de 305,0 para 68,2 ms, ante 2,532 s no KeplerMapper com os mesmos 154 nós e as mesmas arestas. As revisões Julia preservaram a ordem dos rótulos, dos nós e das arestas. Foram seis blocos por entrada, com lotes de pelo menos 381 ms. [Método](../../benchmarks/performance/README.md#grid-dbscan-and-single-pass-mapper-nerve) · [Amostras](2026-11-29-mapper-grid-nerve-results.jsonl)

As suítes completas de TDAmapper, MetricSpaces e TDAPersistenceDiagrams passaram em Julia 1.12.5. Em Julia 1.10.10, passaram as verificações direcionadas de Rips, matching de diagramas e MetricSpaces.

## Rodada de busca exata, ToMATo e persistência cúbica

- **Reuso de matchings na busca do bottleneck exato.** A busca mantém pares válidos quando o raio muda e usa o custo do matching ou a obstrução de Hall para apertar os limites. Em 8.192 intervalos por lado, o matching completo passou de 1,121 s para 93,6 ms. Em 4.096 por lado, caiu de 166,4 para 16,6 ms. Oineus 0.9.31 levou 2,211 s nessa mesma entrada e no mesmo núcleo, em uma série separada. Nos diagramas H₁ do Bonsai, o tempo caiu de 13,10 para 7,96 ms. A distância exata e a validade da atribuição completa foram verificadas em todos os oito blocos de cada caso, com lotes de pelo menos 340 ms. O controle colinear H₀ de O(3) teve diferença inconclusiva. [Método](../../benchmarks/performance/README.md#reusing-matchings-across-bottleneck-radii) · [Amostras](2026-11-29-bottleneck-radius-reuse-results.jsonl)
- **Arestas orientadas por densidade no ToMATo.** A preparação compacta a adjacência temporária e visita apenas vizinhos de densidade maior ao montar as bacias. A busca de vizinhos também passou a ler trechos contíguos da grade 2D. Em 1.048.576 pontos, preparar e executar seis cortes passou de 1,595 para 1,325 s nos seis blocos, com lotes de pelo menos 1,259 s. As alocações subiram de 197,81 para 214,58 MB. Na nuvem independente de 262.144 pontos, o tempo caiu de 364,2 para 274,4 ms. A série com densidades em ranks passou de 1,911 para 1,549 s na mesma entrada em que SciPy + GUDHI levou 6,864 s. As comparações Julia conferiram as densidades, as partições e os diagramas de fusão. O protótipo que integrou o cálculo das densidades à grade recuperou a paridade numérica ao recomputar a distância escolhida. Ele aumentou o tempo em 9,5% no controle de 262.144 pontos e ficou arquivado. [Método](../../benchmarks/performance/README.md#orienting-spatial-adjacency-for-tomato-basins) · [Amostras](2026-11-29-tomato-oriented-rows-results.jsonl)
- **Menos memória na persistência cúbica 3D.** Marcar colunas no mapa de cofacetas permite agrupá-las por grau e elimina uma lista temporária de identificadores. No volume uniforme de 208³ vértices, o pico de RSS caiu 179,6 MiB e as alocações ficaram 74,4 MB menores por chamada. Os 3.293.780 intervalos mantiveram a ordem e as localizações. A diferença entre 9,036 e 9,138 s ficou dentro da variação dos seis blocos. No Bonsai 128³, reusar os buffers das florestas seriais reduziu as alocações de 171,05 para 153,08 MB. Julia levou 456 ms ante 529 ms no FlashCubical, com os mesmos 48.222 intervalos. [Método](../../benchmarks/performance/README.md#streaming-cubical-columns-and-reusing-serial-forest-buffers) · [Amostras](2026-11-29-cubical-forest-and-columns-results.jsonl)
- **Variantes para o colapso de Rips.** O perfil atribuiu a maior parte do tempo do caso O(3) com 12.288 pontos ao colapso. Oito protótipos de poda, rastreamento de mudanças e armazenamento foram medidos em lotes de pelo menos 2,08 s. A versão que usa blocos de ocupação durante as últimas passadas ficou dentro da variação nos três conjuntos. A poda por máscaras aumentou a mediana pareada em 6,3% no O(3) de 12.288 pontos. As verificações preservaram o grafo ponderado e os intervalos ordenados com suas localizações. O caso inédito de 10.240 pontos também conferiu os representantes de H₀ e H₁. [Amostras, perfis e patches](2026-11-29-rips-collapse-witness-controls-results.jsonl)

ToMATo passou nas 339 verificações do pacote em Julia 1.10.10 e 1.12.5. PersistenceDiagrams passou em 1.417 verificações em Julia 1.12.5 e nas 313 verificações direcionadas em ambas as versões. Os testes de exemplos da documentação do pacote exigem Julia 1.11. A revisão cúbica passou nas 2.064 verificações direcionadas em Julia 1.12.5 e nas 5.931 verificações cúbicas e de cubemap em Julia 1.10.10.

## Rodada de Rips esparso, curvas e inferência

- **Colapso automático e pares aparentes no Rips esparso.** A seleção de `EdgeCollapsedRips` passou a usar o colapso compactado em grafos maiores, com um limite de memória, e a processar componentes desconectados separadamente. Em O(3) inédito com 8.192 pontos, o cálculo completo caiu de 7,553 para 0,768 s nos seis blocos. As alocações subiram de 113,8 para 125,7 MB por chamada. O grafo ponderado e os 14.601 intervalos com suas localizações ordenadas coincidiram. O caminho esparso em CSC detecta pares aparentes no último grau. Em uma esfera de 5.632 pontos, o cálculo até H₂ caiu de 1,268 para 0,932 s. Na comparação com Perseus 6.1.0, Julia levou 0,168 s ante 0,444 s na esfera de 6.144 pontos e 0,921 s ante 1,009 s no O(3) de 12.288, com os mesmos extremos dos intervalos até H₃. [Método](../../benchmarks/performance/README.md#packed-forward-collapse-and-sparse-terminal-pairs) · [Amostras](2026-11-29-rips-structural-results.jsonl)
- **Curvas de Betti e paisagens.** Com 32.768 barras e 1.024 bins, a curva de Betti integrada caiu de 6,661 s para 27,68 ms. Em 32.768 barras, 16 paisagens e 512 amostras, o tempo caiu de 1,151 s para 2,903 ms. GUDHI 3.13.0 levou 316,565 ms nessa mesma grade e com a escala da paisagem ajustada na verificação. A curva de Betti amostrada com 8.192 barras e 1.024 pontos caiu de 16,16 ms para 54 μs, ante 20,89 ms no GUDHI. Os seis blocos confirmaram os valores e o menor lote foi de 370 ms. A suíte passou em 1.431 verificações em Julia 1.12.5. As 120 verificações de curvas também passaram em Julia 1.10.10. [Método](../../benchmarks/performance/README.md#grid-events-for-betti-curves-and-landscapes) · [Amostras](2026-11-29-diagram-curve-vectorization-results.jsonl)
- **Permutações e projeções no HSIC.** Um buffer denso reaproveitado preserva a ordem de soma nas permutações. A API de diagramas reaproveita as projeções de Wasserstein fatiado. Com 1.537 observações e 127 permutações, o teste completo passou de 2,061 para 0,850 s e de 5,05 GB para 248,5 MB alocados por chamada. Com duas amostras de 128 diagramas e 199 permutações, passou de 3,366 para 0,582 s e de 2,02 GB para 9,31 MB. Os oito blocos de cada caso conferiram todos os valores nulos, o p-valor e o próximo valor do gerador aleatório. [Método](../../benchmarks/performance/README.md#hsic-permutations-and-confidence-bands) · [Amostras](2026-11-29-inference-hsic-bands-results.jsonl)
- **Bandas simultâneas por bootstrap.** Reamostrar uma coluna por vez preserva a soma por coluna e evita materializar matrizes inteiras em cada réplica. Com 513 curvas, 1.537 pontos de grade e 127 réplicas, o tempo caiu de 246,3 para 40,4 ms nos oito blocos, com lotes de pelo menos 402 ms. As alocações passaram de 819,2 para 7,0 MB. A banda por multiplicadores teve diferença de tempo inconclusiva e alocou 5,95 MB a menos em 1.024 curvas. Os limites, as estatísticas das réplicas e o consumo de números aleatórios conferiram. A suíte de PersistenceInference passou em Julia 1.10.10 e 1.12.5, com 1.219 verificações em cada versão. [Amostras](2026-11-29-inference-hsic-bands-results.jsonl)
- **Paletas exatas na persistência cúbica 3D.** Volumes Float32 e Float64 com até 256 níveis distintos podem usar códigos de um byte e recuperar os graus originais. No Bonsai 128³ normalizado, a chamada aquecida caiu de 443,95 para 385,99 ms e de 161,79 para 154,24 MB alocados. O pico de RSS dos processos aquecidos passou de 800,1 para 820,6 MiB. FlashCubical levou 446,20 ms e produziu os mesmos 48.222 intervalos. As duas revisões Julia também preservaram a ordem e as localizações. No volume 96³ com paleta não normalizada, o tempo caiu de 453,89 para 429,08 ms. No Bonsai normalizado, a primeira computação passou de 504,32 para 467,54 ms. O tempo do processo inteiro ficou em cerca de 1,75 s em Julia e 0,54 s no FlashCubical. O cache nativo do pacote cresceu de 41,92 para 45,26 MB. [Método](../../benchmarks/performance/README.md#exact-byte-palettes-for-floating-point-cubical-volumes) · [Amostras](2026-11-29-cubical-exact-palettes-results.jsonl)

## Protótipos cúbicos arquivados

As repetições do protótipo de redução direta de colunas curtas em 128³ mediram 430,9 e 429,4 ms no Bonsai e 1,547 e 1,540 s no volume uniforme. As diferenças entre as revisões Julia ficaram inconclusivas. Os 811.949 intervalos e suas localizações ordenadas conferiram entre as duas revisões. [Método](../../PERFORMANCE_ROADMAP.md#short-support-reductions-in-3d-volumes) · [Amostras](2026-11-29-cubical-short-support-results.jsonl)

No branch local `experiment/cubical-compact-pivots` de TDARipserer, `94a2ef3` compacta os pivôs ativos e adia a criação de intervalos H₁. Em 256³, os seis blocos completos mediram 19,45 s e 2,37 GiB, contra 19,95 s e 2,75 GiB para a base daquela rodada. [Amostras do protótipo H₁](2026-11-27-cubical-compact-prototypes-results.jsonl)

O commit `059d159` também adia a criação dos intervalos H₀ e H₂. A rodada interrompida de 256³ completou três dos seis blocos previstos. A mediana desses blocos foi de **19,32 s e 2,11 GiB**, contra 20,67 s e 2,75 GiB para a base e 20,76 s e 2,20 GiB para FlashCubical. A rodada de 208³ completou cinco dos seis blocos. Ambos os protótipos preservaram os barcodes completos e a ordem das localizações da base nos volumes testados, e os testes de backends rápidos passaram em Julia 1.12.5 e 1.10.10. [Amostras, contagem de blocos e hashes](2026-11-27-cubical-compact-prototypes-results.jsonl)

A validação seguinte completou os seis blocos em 208³, 256³ e Bonsai 128³. O branch local `experiment/cubical-packed-tails` guarda a versão `2f67237`, usada como referência para medir a ordenação dos registros. [Validação cúbica](../../PERFORMANCE_ROADMAP.md#compact-pivots-and-deferred-interval-records)

## Persistência por pixels, diagramas e Alpha em cargas maiores

| Operação e entrada | Julia anterior | Julia otimizado | Concorrente na mesma rodada | Menor lote |
|---|---:|---:|---:|---:|
| Persistência por pixels H₀–H₁, imagem uniforme 512 × 640 | — | 41,85 ms | CubicalRipser 61,80 ms · TopoGPU 229,26 ms | 279 ms |
| Persistência por pixels H₀–H₁, Lena 1024² | — | 71,88 ms | CubicalRipser 199,08 ms · TopoGPU 213,89 ms | 471 ms |
| Alpha H₀–H₂, 16.384 pontos planares com coordenadas 3D | 76,86 ms em projeção explícita | 74,03 ms | GUDHI safe 372,91 ms | 433 ms |
| Alpha H₀–H₂, 32.768 pontos uniformes 3D | 1,706 s | **1,531 s** | GUDHI safe 2,060 s | 1,378 s |
| Alpha H₀–H₂, 65.536 pontos uniformes 3D | 4,282 s | **3,965 s** | GUDHI safe 4,554 s | 3,769 s |
| Alpha H₀–H₂, grade cartesiana 25³ | 923,52 ms | **864,26 ms** | GUDHI safe 515,39 ms | 1,005 s |
| Alpha H₀–H₂ com raio padrão, grade 32³ | 1,817 s | **1,661 s** | — | 1,551 s |
| Fisher, H₁ de Bonsai, 5.871 × 25.117 intervalos | 30,352 s | **223,26 ms** | — | 424 ms |
| Fisher, recorte de Bonsai com 1.024 × 2.048 intervalos | 219,35 ms | **17,40 ms** | GUDHI 579,91 ms | 429 ms |
| Fisher, conjunto independente com 3.072 intervalos por lado | 679,19 ms | **349,71 ms** | — | 348 ms |
| Imagem de persistência, Bonsai com 25.117 intervalos, 128² pixels | 2,760 s | **516,07 ms** | — | 503 ms |
| Imagem de persistência, 4.096 intervalos, 64² pixels | 101,64 ms | **69,06 ms** | GUDHI 162,81 ms | 405 ms |

A comparação por pixels inclui 100.984 intervalos na imagem uniforme e 40.539 na Lena. Os três programas produziram exatamente os mesmos intervalos positivos e essenciais em H₀ e H₁. As seis ordens de execução foram balanceadas. Julia 1.12.5 e CubicalRipser 0.0.38 usaram um núcleo. TopoGPU 2.0.0 usou a RTX 4070 Laptop. O tempo de Julia inclui a subdivisão para passar da filtragem por pixels à filtragem por vértices de TDARipserer `66c8bd2`. Cada célula anterior ganha um vértice no centro com a menor nota dos pixels incidentes. A Lena foi quantizada em bytes a partir do arquivo DIPHA e a mesma matriz foi entregue a todos os programas. [Amostras e hashes](2026-11-29-topogpu-top-cell-results.jsonl) · [API do TopoGPU](https://gpu-computation-of-persistent-homology-for-image-data.readthedocs.io/en/latest/quickstart.html)

O Alpha em `40b4ad5` triangula nos dois eixos ativos quando uma coordenada é constante e conserva as coordenadas 3D para localização. A projeção explícita e a versão nova retornaram os mesmos graus e localizações ordenadas. GUDHI 3.13.0 retornou os mesmos 32.642 intervalos com diferença máxima de 7,22 × 10⁻¹⁶. A versão nova terminou antes do GUDHI nos seis blocos de seis chamadas. O intervalo de 95% da razão entre as duas opções Julia incluiu 1. [Amostras, hashes e razões pareadas](2026-11-29-alpha-planar-results.jsonl)

O Alpha em `259dc96` reaproveita os índices do Qhull, combina os limites de graus de faces e escreve a adjacência diretamente no formato CSC. Em 65.536 pontos, preservou todos os graus e os 365.686 intervalos ordenados com suas localizações e reduziu as alocações gerenciadas de 575,37 para 437,63 MB. O pico de memória dos processos aquecidos não caiu nessa rodada. O GUDHI ainda levou menos tempo na grade 25³. [Amostras, hashes e razões pareadas](2026-11-29-alpha-grade-adjacency-results.jsonl)

O Alpha em `c69bcd7` calcula o raio padrão a partir dos cantos da caixa delimitadora quando todos os cantos relevantes ocorrem na nuvem. Para cada ponto, o canto oposto é um ponto observado que maximiza a distância, o que reduz a busca a uma passada pelos pontos. Na grade 32³, a chamada completa preservou o raio, todos os graus e os 125.024 intervalos com suas localizações. A versão atual terminou antes da referência nos seis blocos e manteve as mesmas alocações gerenciadas. [Amostras e hashes](2026-11-29-alpha-default-radius-results.jsonl)

O commit `d67f55a` avalia pares simétricos uma vez, reaproveita gaussianas em coordenadas repetidas e limita o trabalho aos vizinhos cujas contribuições podem ser diferentes de zero em `Float64`. No Bonsai completo, as 61.976 posições do suporte aumentado contêm 3.528 coordenadas distintas. As imagens reaproveitam os quadrados de cada eixo e visitam apenas os pixels adjacentes a vértices com contribuições possíveis. Os resultados Julia foram idênticos bit a bit em todos os lotes. A comparação de imagens com GUDHI inclui a média nos quatro vértices de cada pixel para reproduzir a mesma quadratura. A suíte do pacote passou 1.441 verificações. [Amostras, hashes e razões pareadas](2026-11-29-fisher-images-gaussian-reuse-results.jsonl)

O seletor de Fisher em `cb5e152` mede a ocupação de até 16 janelas antes de escolher o caminho esparso. Em diagramas concentrados com um ponto extremo por lado, a mediana caiu de 112,42 para 38,18 ms. A referência anterior a essa rodada levou 73,91 ms. No caso de janelas genuinamente estreitas, a versão final levou 94,53 ms ante 334,68 ms na referência, com os mesmos bits de saída. [Amostras, hashes e testes](2026-11-29-fisher-window-occupancy-results.jsonl)

O caminho rápido de imagens em `ef80461` usa a gaussiana, os pesos padrão e os tipos usuais de grade. O caminho genérico continua a executar callbacks que alteram a grade durante a avaliação. A suíte final passou 1.445 verificações em Julia 1.12.5, além dos testes direcionados em Julia 1.10.10 e 1.12.5. Os doctests do pacote são configurados para Julia 1.11. As duas linhas de imagens da tabela usam a última rodada, repetida com essa revisão. [Amostras, hashes e testes finais de imagens](2026-11-29-persistence-image-callback-results.jsonl)

## Curvas de Euler em CUDA com máscaras compactas

| Entrada `UInt8` | MetricSpaces anterior | MetricSpaces otimizado | Alocações gerenciadas por chamada |
|---|---:|---:|---:|
| 4096², máscara aleatória, limiares automáticos | 105,41 ms | **8,50 ms** | 16,79 MB → 13,87 kB |
| 2160 × 3840, quatro níveis, máscara completa, limiares automáticos | 21,81 ms | **11,86 ms** | 9,34 MB → 1,05 MB |
| 3073 × 2051, máscara aleatória, limiares explícitos | 11,89 ms | **6,88 ms** | 6,32 MB → 13,81 kB |

MetricSpaces `07796a5` transfere as máscaras `BitMatrix` em palavras de 64 bits, dispensa a transferência de uma máscara completa e limita o número de blocos concorrentes que escrevem nos mesmos bins. O commit `992eb21` encerra a descoberta de limiares quando encontra os 256 níveis de byte no prefixo, respeitando a máscara. Na imagem mascarada de 4096², o diagnóstico isolado dessa descoberta passou de 90,31 ms para 6,54 µs. Esse ganho depende da distribuição dos níveis na imagem e da máscara.

Cada uma das três entradas foi medida em oito blocos alternados de pelo menos 400 ms por revisão na RTX 4070 Laptop com CUDA.jl 5.11.3. Os tempos incluem envio da imagem, cálculo e retorno da curva para a CPU. Cada chamada produziu os limiares e os valores inteiros da referência em CPU. A suíte de MetricSpaces passou 298 verificações, e a validação CUDA passou 300 verificações com máscaras compactadas, densas e vistas, dimensões pares e ímpares e limiares automáticos e explícitos. [Amostras, hashes e intervalos das razões pareadas](2026-11-29-euler-cuda-packed-mask-results.jsonl)

## Persistência Zigzag e Vineyard

| Operação e entrada | TDARipserer anterior | TDARipserer otimizado | Alocações gerenciadas por chamada | Menor lote |
|---|---:|---:|---:|---:|
| Zigzag com representantes, 4.097 eventos | 691,94 ms | **135,77 ms** | 975,93 → 272,87 MB | 999 ms |
| Zigzag em toro, 12.056 eventos | 1,625 s | **929,43 ms** | 5,55 → 2,84 GB | 2,737 s |
| Vineyard, 700 células e 37.563 cruzamentos | 30,694 s | **2,853 s** | 26,70 → 1,99 GB | 2,742 s |

O Zigzag em `9296e8e` conserva os pivôs do prefixo de fronteiras até a primeira mudança e mescla em uma passada os históricos de representantes já ordenados. Os intervalos ordenados, a censura e os históricos completos coincidiram em todos os blocos com representantes. Em rodadas pareadas com Dionysus 2.2.3, o anel de 11.407 eventos levou 1,525 s em Julia e 5,118 s no Dionysus. O toro de 12.056 eventos levou 803,70 e 991,97 ms, respectivamente. Os endpoints em `Float32` canônico coincidiram, incluindo os intervalos infinitos. Dionysus recebeu a filtragem e os tempos já preparados. O caminho Julia inclui a construção do estado e as atualizações individuais. [Amostras e hashes](2026-11-29-zigzag-vineyard-results.jsonl) · [API do Dionysus](https://mrzv.org/software/dionysus2/API.html#dionysus.zigzag_homology_persistence)

O Vineyard em `480947a` mantém uma árvore de cruzamentos candidatos, reaproveita o vetor de pivôs e interpola apenas os valores usados nos nós das trajetórias alteradas. O conjunto independente de 700 células confirmou em seis blocos a mesma fatoração, os mesmos pares, IDs e nós, os mesmos cruzamentos em ordem e as mesmas 1.468 somas de colunas. A versão com reuso e varredura completa levou 4,306 s. Na versão com árvore, o intervalo de 95% da razão pareada contra a base foi de 0,090 a 0,100. Um controle de 2.880 células com atualizações sem cruzamentos levou 129,1 ms na base e 129,9 ms na versão atual, com a razão pareada compatível com 1. O teste de integração passou 5.329 verificações de Alpha, Zigzag e Vineyard em Julia 1.12.5. [Amostras, testes e razões pareadas](2026-11-29-zigzag-vineyard-results.jsonl)

## Alpha em grades cartesianas diádicas

| Entrada | Julia anterior | Julia com graus diretos | GUDHI safe 3.13.0 | Menor lote |
|---|---:|---:|---:|---:|
| Grade 25³, 15.625 pontos | 765,21 ms | **632,80 ms** | 448,46 ms | 788 ms |
| Grade embaralhada 32³, 32.768 pontos | 2,679 s | **2,407 s** | 1,673 s | 1,607 s |

Alpha em `b6bc1cd` certifica grades diádicas regulares e calcula os graus a partir dos eixos que variam em cada simplex. A triangulação do Qhull, todos os graus e a ordem das localizações coincidiram entre as revisões. Os graus dos intervalos coincidiram com os do GUDHI após a conversão para a escala comum. A versão com graus diretos venceu os seis blocos de cada grade e alocou 92,24 MB ante 101,54 MB em 25³. O GUDHI segue à frente nas duas grades. Os controles planar e uniforme produziram os mesmos resultados, com latência inconclusiva devido à variação entre blocos. As suítes de Alpha passaram 143 verificações em Julia 1.12.5 e 1.10.10. [Amostras, hashes e testes](2026-11-29-alpha-dyadic-cartesian-results.jsonl)

## Betti bigraduado em bifiltrações maiores

| Grau e entrada | Julia anterior | Julia desta rodada | multipers 2.6.1 + mpfree | Menor lote |
|---|---:|---:|---:|---:|
| H₀, 1.416 símplices, grade 25 × 21 | 1,642 s | **0,590 ms** | 2,418 ms | 400 ms |
| H₀, 5.091 símplices, grade 40 × 28 | 9,371 ms | **6,870 ms** | 11,684 ms | 400 ms |
| H₀, 38.175 símplices com 8.192 vértices, grade 28 × 24 | — | **73,88 ms** | 129,44 ms | 403 ms |
| H₁, 1.092 símplices, grade 16 × 14 | 601,91 ms | **3,671 ms** | 1,277 ms | 400 ms |
| H₁, anel com 1.544 símplices, grade 24 × 18 | 2,065 s | **8,929 ms** | 1,549 ms | 400 ms |
| H₂, cascas octaédricas com 636 símplices, grade 16 × 12 | 273,48 ms | **1,566 ms** | 0,814 ms | 400 ms |

O commit `74ec91b` calcula os mapas de Koszul de H₀ por componentes conexas. Nos graus superiores, mantém bases sobre F₂ ao avançar a escala e reaproveita o espaço de homologia quando o conjunto de cadeias ativas coincide com o da célula vizinha. Os mapas usam eliminação esparsa nas fronteiras, e duas linhas da grade bastam durante a varredura. O commit `8613a9b` reaproveita a construção tipada de incidências em H₀ para Betti bigraduado e para a função de Hilbert. A referência da linha de 5.091 símplices já inclui `74ec91b`.

Cada medição fez seis blocos com ordem contrabalanceada, a partir da mesma bifiltração já construída. O mpfree calculou uma resolução mínima completa e o adaptador contou os geradores, relações e sizígias na mesma grade. Os três arrays inteiros coincidiram célula a célula em cada comparação. O mpfree segue à frente nos dois casos de H₁ e no exemplo de H₂ com classes. A suíte do pacote em Julia 1.10.10 e 1.12.5 passou 128 verificações em cada versão. Outras 680 verificações compararam o resultado exato com a versão densa e com a função de Hilbert. [Amostras e hashes](2026-11-29-bigraded-koszul-mpfree-results.jsonl) · [API do multipers](https://davidlapous.github.io/multipers/source/multipers.html)

## Wasserstein W₂ exato em diagramas desbalanceados

| Intervalos nos dois diagramas | Julia anterior | Julia com seleção de colunas | GUDHI + POT | Menor lote |
|---|---:|---:|---:|---:|
| 256 × 16.384 | 511,59 ms | **41,56 ms** | 362,27 ms | 488 ms |
| 384 × 24.576, conjunto independente | 1,689 s | **105,19 ms** | 794,42 ms | 726 ms |
| 514 × 2.050, empates e intervalos essenciais | 271,41 ms | **111,82 ms** | — | 776 ms |

O commit `4741ffb` limita a matriz de custos quadráticos à união de conjuntos com as colunas mais baratas de cada linha. Com `n` linhas, pelo menos uma das `n` colunas mais baratas de uma linha fica livre entre as outras `n-1` associações. Quando essa união cresce demais, a busca usa o caminho denso. O conjunto independente reduziu as alocações gerenciadas de 78,76 para 13,83 MB e venceu os seis blocos pareados.

As revisões Julia preservaram o custo ótimo e a cobertura dos índices dos intervalos e suas projeções na diagonal. Um empate pode resultar em outro emparelhamento ótimo, conforme verificado nas duas orientações. As comparações de tempo com GUDHI 3.13.0 e POT 0.9.6.post1 usam os retângulos de intervalos finitos com os emparelhamentos verificados. No controle com intervalos essenciais, o adaptador rejeitou a cobertura de índices do concorrente e a medição ficou entre as versões Julia. Os controles quadrado, Bonsai e disperso tiveram diferenças de latência compatíveis com a variação dos blocos. A suíte do pacote passou 1.513 verificações em Julia 1.12.5 e a suíte focada passou 381 em cada uma das versões Julia 1.12.5 e 1.10.10. [Amostras, hashes, testes e empates](2026-11-29-wasserstein-rectangular-results.jsonl)

## Vietoris–Rips H₃ em matrizes densas

| Entrada e modo | Julia anterior | Julia desta rodada | Perseus 6.1.0 | Menor lote |
|---|---:|---:|---:|---:|
| Esfera de 576 pontos, cohomologia padrão | 1,045 s | **892,28 ms** | — | 1,724 s |
| Esfera de 384 pontos, cohomologia paralela | 1,462 s | **312,24 ms** | — | 883 ms |
| Toro de 448 pontos, cohomologia paralela | 247,84 ms | **97,04 ms** | — | 917 ms |
| S³ de 448 pontos, Julia com duas passadas de colapso de arestas | — | 214,73 ms | **83,49 ms** | 659 ms |

O commit `cff89d0` monta colunas em faixas paralelas e concatena as faixas na ordem da filtragem. Na última dimensão, dispensa armazenar as colunas apagadas que serviriam de faces em dimensões posteriores. O conjunto independente de 576 pontos confirmou o ganho nos seis blocos. Em S³ no modo padrão, o intervalo de 95% da razão de tempo incluiu 1. O commit `7474bf3` habilita a busca compacta de pares aparentes terminais também na cohomologia paralela para matrizes densas. Na esfera de 384 pontos, as alocações gerenciadas caíram de 1.405,94 para 157,98 MB. As versões Julia preservaram as localizações ordenadas em todos os lotes.

Perseus e o caminho Julia com colapso de arestas receberam a mesma matriz `Float32` e devolveram os mesmos 780 intervalos. A suíte dos backends rápidos passou 9.249 verificações em Julia 1.12.5 na variante medida. Os testes direcionados da revisão integrada passaram em Julia 1.12.5 e 1.10.10. [Amostras, hashes e variações testadas](2026-11-29-rips-dense-assembly-results.jsonl)

## Contração por grade no Betti bigraduado

| Entrada | Julia anterior | Julia com contração e pivôs livres | multipers + mpfree | Menor lote |
|---|---:|---:|---:|---:|
| H₁, nuvem de 1.092 símplices | 3,825 ms | **0,607 ms** | 1,259 ms | 400 ms |
| H₁, anel de 1.544 símplices | 8,920 ms | **1,404 ms** | 1,598 ms | 400 ms |
| H₁, anel independente de 15.280 símplices | 180,20 ms | **29,20 ms** | 16,73 ms | 404 ms |
| H₁, nuvem independente de 14.408 símplices | 88,55 ms | **19,76 ms** | 15,92 ms | 401 ms |
| H₂, cascas de 636 símplices | 2,799 ms | **1,143 ms** | 1,203 ms | 400 ms |

Em `6d2a9ac`, o algoritmo cancela pares de fronteira na mesma posição da grade amostrada e determina os geradores da homologia pelos pivôs livres, com construção tipada de suportes nos pequenos graus. O cancelamento preserva os mapas nas grades fornecidas. No anel independente, a cadeia de H₁ caiu de 2.333 para 340 elementos e as alocações gerenciadas de 169,70 para 33,35 MB. [Kerber e Rolle, redução de apresentações bigraduadas](https://arxiv.org/abs/2010.15623)

As três tabelas de Betti coincidiram em todos os lotes, incluindo o controle sem pares de fronteira da mesma grade. A versão Julia ganhou os seis blocos na nuvem de 1.092 símplices contra o mpfree. No anel de 1.544 e nas cascas de H₂, o intervalo de 95% da razão contra o mpfree incluiu 1. A suíte passou 134 verificações em cada uma das versões Julia 1.12.5 e 1.10.10, além de 680 verificações com a referência densa e a função de Hilbert. [Amostras, hashes e variantes](2026-11-29-bigraded-grade-contraction-results.jsonl)

A revisão `804a5b5` memoriza fronteiras que já pertencem ao espaço gerado pelas colunas anteriores. A mesma dependência permanece nos níveis subsequentes, pois eles podem apenas acrescentar colunas. Em nova rodada pareada, o anel de 15.280 símplices passou de 37,78 para 30,73 ms e de 33,35 para 26,23 MB alocados. O mpfree levou 23,32 ms. A nuvem de 14.408 símplices passou de 26,58 para 23,21 ms, com razão pareada de 0,850 contra a base e desempenho compatível com os 23,41 ms do mpfree. Os controles sem pares de mesma grade e de H₂ tiveram razões de latência compatíveis com 1. As três tabelas de Betti permaneceram idênticas em cada chamada. [Amostras, hashes e variantes de eliminação](2026-11-29-bigraded-redundant-boundaries-results.jsonl)

## Cofacetas compactas com colapso em Rips denso

| Entrada e configuração | Julia anterior | Julia com reuso de cofacetas | Perseus 6.1.0 | Menor lote |
|---|---:|---:|---:|---:|
| S³ com 448 pontos, sete passadas de colapso | 122,13 ms | **68,91 ms** | 100,81 ms | 647 ms |
| S³ independente com 640 pontos, três passadas | 1,100 s | **439,11 ms** | — | 1,250 s |
| Matriz aleatória com 288 pontos, mesmo número de passadas | 1,226 s | **710 ms** | — | 5,207 s |

A revisão `37163cc` usa a mesma vizinhança compacta durante a enumeração e a redução das dimensões intermediárias após o colapso. Em grafos de até 1.024 vértices com índices de 64 ou 128 bits, a matriz de graus densa pode ser escolhida em densidades menores. A seleção para índices estreitos preserva o caminho anterior. Dois filtros alternativos para a busca de testemunhas tiveram resultado neutro ou desfavorável.

Nas rodadas de localização, as revisões produziram os mesmos intervalos ordenados, com os mesmos símplices e o mesmo grafo colapsado ponderado. Em S³ com 640 pontos, as alocações passaram de 207,24 para 95,73 MB. Os testes direcionados passaram 29 verificações em cada uma das versões Julia 1.10.10 e 1.12.5. No comparativo de 448 pontos, o número de passadas foi ajustado para essa entrada. Julia com os parâmetros indicados e Perseus receberam a mesma matriz `Float32` e devolveram os mesmos 780 intervalos em H₀–H₃. Julia terminou primeiro nos seis blocos. [Amostras, hashes, ajustes de passadas e testes](2026-11-29-rips-dense-packed-cofacets-results.jsonl)

## Experimentos de redução em Alpha cartesiano

O commit experimental isolado `1ec2485` combina deduplicação local de faces, ordenação inteira dos graus e união por componentes no grafo dual de H₂. Preserva os graus de todos os símplices e os intervalos localizados nas oito rodadas pareadas. Em 32³ embaralhado, Julia passou de 2,726 para 2,583 s, com seis vitórias e razão pareada de 95% entre 0,912 e 0,982. O GUDHI levou 1,814 s. Na grade independente anisotrópica de 45.288 pontos, as alocações caíram de 316,41 para 295,05 MB. Os intervalos de tempo dessa grade, de 25³ e da nuvem uniforme incluem 1. A versão combinada permanece no worktree experimental devido à amplitude da mudança e à variação dos controles. A suíte de Alpha passou 153 verificações. [Amostras, perfis e hashes](2026-11-29-alpha-cartesian-reduction-experiments-results.jsonl)

## Primeira chamada cúbica no Bonsai 128³

Na rodada de atribuição com processos novos e pacotes previamente compilados, o cálculo completo em Julia levou 2,064 s, e FlashCubical levou 671 ms com os mesmos barcodes. Em Julia, a importação ocupou 1,029 s, a leitura 26 ms e a primeira redução 564 ms, dos quais 3,3 ms foram JIT. A barreira de inferência reduziu o total a 1,854 s, mas o controle com `implicit=false` passou de 0,51 para 12,62 s na primeira chamada. O pré-aquecimento direcionado levou esse controle a 11,3 ms, com intervalo pareado de tempo total no Bonsai compatível com 1. A redução de carga do Qhull e o experimento de registros compactos de florestas também tiveram intervalos de tempo total compatíveis com 1. Os dados de inicialização e as variantes permanecem disponíveis para reproduzir a atribuição do custo. [Amostras de processos novos, testes e hashes](2026-11-29-cubical-cold-experiments-results.jsonl)

## Bases compartilhadas e direção da varredura bigraduada

| Entrada | Julia anterior | Julia desta rodada | multipers + mpfree |
|---|---:|---:|---:|
| H₁, anel independente de 15.178 símplices | 25,057 ms | 24,014 ms | 16,551 ms |
| H₁, nuvem de 14.408 símplices | 17,301 ms | **16,722 ms** | 15,809 ms |
| H₁, 640 arestas em ciclos disjuntos | 2,920 ms | **2,089 ms** | 1,579 ms |
| H₁, controle sem pares da mesma grade | 2,853 ms | **1,818 ms** | 2,894 ms |
| H₂, cascas com 636 símplices | 1,047 ms | **0,815 ms** | 1,087 ms |
| H₁, anel independente com grade 12 × 128 | 16,218 ms | **9,942 ms** | 9,748 ms |
| H₁, nuvem independente com grade 9 × 80 | 6,669 ms | **4,697 ms** | 6,765 ms |

O commit `4ebbd52` compartilha as fronteiras à medida que a base cresce em cada linha da grade. Cada posição guarda a lista dos seus pivôs. A igualdade de dimensões entre espaços incluídos permite reconhecer mapas injetivos ou sobrejetivos e evita algumas eliminações. Em ciclos disjuntos, as alocações caíram de 4,31 para 3,15 MB. No controle sem pares da mesma grade, caíram de 3,66 para 2,24 MB.

O commit `5927a47` usa a simetria de Koszul em F₂ para varrer o eixo mais longo quando o segundo eixo tem mais que o dobro das posições do primeiro. As duas últimas linhas usam `4ebbd52` como referência para isolar a orientação da varredura. Na grade 12 × 128, as alocações passaram de 19,86 para 12,58 MB e o tempo foi compatível com o mpfree. No anel de 15.178 símplices, o ganho Julia de latência foi inconclusivo e o mpfree segue à frente.

Os seis blocos de cada braço duraram pelo menos 550 ms. As três tabelas coincidiram entre todas as revisões e o mpfree. As suítes passaram 135 verificações em Julia 1.10.10 e 1.12.5, além de 680 verificações contra a redução densa e a função de Hilbert. Os pilotos de colunas em tuplas de palavras e de reescritas memorizadas registraram o custo dessas alternativas. [Amostras, hashes e variantes](2026-11-29-bigraded-shared-sweep-results.jsonl)

## Colapso adaptativo de arestas em Rips

| Entrada | Configuração padrão | Sete passadas fixas | `passes=:auto` | Perseus 6.1.0 |
|---|---:|---:|---:|---:|
| S³ com 448 pontos | 365,29 ms | 59,61 ms | **62,47 ms** | 85,60 ms |
| S³ independente com 544 pontos | 1,071 s | 200,81 ms | **139,64 ms** | 253,49 ms |
| Toro independente com 672 pontos | 528,38 ms | 228,13 ms | 352,87 ms | **195,45 ms** |
| Nuvem esparsa independente com 1.152 pontos | 6,04 ms | — | **2,25 ms** | — |

A revisão `b1b3455` acrescenta `passes=:auto` ao construtor de `EdgeCollapsedRips`. A política acompanha a redução no número de arestas por passada e preserva o grafo anterior se um ensaio cruza o limiar das cofacetas compactas. A configuração padrão usa uma passada. No S³ independente de 544 pontos, a opção adaptativa produziu o mesmo grafo ponderado de dez passadas fixas, reteve 10.562 arestas ante 24.796 na configuração padrão e reduziu as alocações de 147,40 para 26,62 MB. O pico de RSS dos processos Julia aquecidos passou de 924.528 para 807.668 KiB.

Os 942 intervalos do S³ independente coincidiram em todos os braços. A opção adaptativa mudou localizações ordenadas e representantes de H₁ e H₂ em relação ao padrão. No toro e na nuvem esparsa, a opção adaptativa fez uma passada e preservou grafo, localizações e representantes. O toro expôs o custo da regra conservadora, com sete passadas fixas e Perseus mais rápidos. Os lotes duraram pelo menos 450 ms e as suítes direcionadas passaram dez verificações em Julia 1.10.10 e 1.12.5. [Amostras, hashes, RSS e verificações](2026-11-29-rips-adaptive-collapse-results.jsonl)

## Preparação de conectividade em Alpha

A revisão `8b710ba` passa os vetores estáticos ao MiniQhull sem a conversão explícita para uma matriz. Normaliza cada coluna de três ou quatro vértices e encontra a maior célula em uma passada. Os graus de todos os símplices, a conectividade nativa ordenada e os intervalos localizados coincidiram. As alocações gerenciadas por chamada caíram de 90,57 para 84,97 MB na grade 25³, de 316,41 para 299,87 MB na grade anisotrópica independente de 45.288 pontos e de 218,01 para 205,91 MB na nuvem uniforme de 32.768 pontos. Os três intervalos de razão de latência incluem 1. As suítes de Alpha passaram 151 verificações em Julia 1.10.10 e 1.12.5.

A opção `Q5` preservou a ordem nativa nos conjuntos testados e teve latência inconclusiva nos lotes longos. A troca do binário do Qhull preservou a conectividade medida e aumentou o tempo de 2,793 para 3,052 s na grade 32³ embaralhada. As duas bibliotecas se identificam como 8.1-alpha3 e foram produzidas a partir de revisões de fonte diferentes, de modo que a medição caracteriza a troca do binário como um todo. [Amostras de Alpha, hashes e controles de Qhull](2026-11-29-alpha-native-geometry-results.jsonl)

## Carregamento sob demanda e primeira chamada cúbica

Adiar as dependências espaciais reduziu o processo inteiro no Bonsai 128³ de 2,226 para 2,168 s nos seis blocos. No volume uniforme independente de 96³ com 321.442 intervalos, o processo passou de 2,239 para 2,327 s, com intervalo da razão pareada entre 0,808 e 1,110. Os barcodes, as coordenadas e a ordem dos intervalos Julia coincidiram. Os quatro protótipos ficam registrados como experimentos.

Em uma rodada com o Bonsai, o cálculo dentro do processo levou 523 ms em Julia e 520 ms no FlashCubical. O processo completo levou 1,919 s em Julia e 644 ms no FlashCubical. No volume uniforme independente, o cálculo levou 757 ms em Julia e 927 ms no FlashCubical, com o processo completo ainda mais rápido no FlashCubical. O perfil atribuiu o custo de importação principalmente à própria imagem do TDARipserer e a dependências como SparseArrays, StaticArrays e REPL.

Adiar apenas o NearestNeighbors reduziu a primeira chamada de Rips indexado de 2,675 para 2,489 s e a de Rips reduzido de 6,815 para 6,359 s, com resultados exatos e latências aquecidas inconclusivas. Adiar ProgressMeter elevou a primeira chamada com `verbose=true` de 191 para 1.478 ms. O controle espacial de Alpha preservou os intervalos localizados e teve latência inconclusiva. [Perfis, amostras e assinaturas](2026-11-29-cubical-module-load-experiments-results.jsonl)

## Vizinhanças compactas a partir do grafo Rips colapsado

| Entrada, H₀–H₃ com `passes=:auto` | Julia anterior | Julia otimizado | Perseus 6.1.0 |
|---|---:|---:|---:|
| Toro com 672 pontos | 349,04 ms | **135,69 ms** | 184,72 ms |
| Toro independente com 784 pontos | 502,16 ms | **289,33 ms** | 398,21 ms |
| S³ independente com 544 pontos | 143,61 ms | **120,84 ms** | 241,58 ms |

O commit `ed07a27` monta a máscara de vizinhanças diretamente das arestas do CSC e mantém a matriz densa para consultar os graus. O novo limiar ativa esse caminho para grafos colapsados de até 1.024 vértices com índices de 64 ou 128 bits. A política adaptativa passou de uma para cinco passadas no toro de 672 pontos e de duas para seis no toro de 784. Todos os intervalos coincidiram entre os braços. A escolha de outro grafo com `passes=:auto` pode mudar localizações e representantes. Com sete passadas fixas em 672 pontos, o CSC ponderado, as localizações ordenadas e os representantes conferiram, e a mediana passou de 228,07 para 135,34 ms.

No toro de 784 pontos, as alocações Julia por chamada caíram de 97,97 para 58,03 MB, e o pico por processo caiu de 876.332 para 841.668 KiB. O processo Perseus ocupou 50.512 KiB. Em 1.152 pontos esparsos, a comparação entre 2,47 e 2,39 ms ficou dentro da variação medida. Os lotes duraram pelo menos 450 ms com dois núcleos disponíveis para cada braço. As suítes direcionadas passaram 69 verificações em Julia 1.10.10 e 1.12.5. A suíte completa dos backends rápidos passou 9.295 verificações em 60 grupos em Julia 1.12.5. [Amostras, perfis, hashes e testes](2026-11-29-rips-collapsed-csc-results.jsonl)

## Fila de pivôs e fronteiras repetidas em Betti bigraduado

| Entrada, H₁ | Julia anterior | Julia otimizado | multipers 2.6.1 + mpfree |
|---|---:|---:|---:|
| Anel independente, 45.410 símplices | 142,85 ms | **68,05 ms** | 58,93 ms |
| Anel independente, 34.021 símplices | 73,64 ms | **36,80 ms** | 38,07 ms |
| Anel independente, 15.178 símplices | 25,29 ms | **13,54 ms** | 17,39 ms |
| Nuvem densa, 14.408 símplices | 16,08 ms | **9,62 ms** | 15,76 ms |
| Anel, grade 12 × 128 | 8,93 ms | **6,25 ms** | 9,22 ms |
| Anéis ortogonais, 4.162 símplices | 4,20 ms | **3,47 ms** | 4,27 ms |

O commit `228affe` enfileira os pivôs tocados durante a contração, atualiza a paridade apenas das linhas envolvidas e reaproveita os vetores temporários. Depois da contração, descarta uma fronteira se o mesmo suporte já está disponível numa posição da grade menor ou igual nos dois eixos. Fronteiras iguais em graus incomparáveis podem ser necessárias e têm um teste de regressão. No maior anel, as alocações por chamada passaram de 130,47 para 62,29 MB. O controle sem pares canceláveis teve latência compatível com a anterior. As alternativas com vetor contíguo e XOR de palavras ficaram registradas nas ablações.

As medianas usam seis blocos pareados de pelo menos 750 ms com um núcleo e a bifiltração já preparada. As três tabelas de Betti coincidiram em todas as chamadas. A vantagem sobre mpfree no anel de 34.021 símplices ficou dentro da variação medida. O mpfree continua à frente no maior anel. Passaram 141 verificações da suíte em cada uma das duas versões Julia e 680 contra a redução densa e a função de Hilbert. [Amostras, assinaturas, sementes e ablações](2026-11-29-bigraded-coface-frontier-results.jsonl)

## Carregamento do índice espacial em Rips e controle de Alpha

| Operação | Primeira chamada, referência | Primeira chamada, sob demanda |
|---|---:|---:|
| Grafo de raio forçado, 32.768 pontos | 2,186 s | 1,820 s |
| Grafo de raio automático, 24.576 pontos | 2,420 s | 2,229 s |
| Rips reduzido H₀–H₁, 8.192 pontos | 7,618 s | 7,034 s |

O protótipo adia o carregamento do NearestNeighbors até a primeira busca indexada. Os seis blocos de cada comparação usaram processos novos com o cache do pacote já construído, e a tabela mede a primeira chamada após importar o pacote. Os lotes aquecidos duraram pelo menos 600 ms. Os grafos ponderados, os intervalos e as localizações coincidiram.

O protótipo ficou como experimento. O controle de Alpha com 4.096 pontos repetiu o aumento de tempo aquecido em dois tipos de núcleo. No núcleo de desempenho, passou de 107,6 para 120,4 ms, com intervalo pareado da razão entre 1,005 e 1,167. Em 12 blocos somados, a mediana da razão foi 1,115. Os testes direcionados e o Aqua passaram em Julia 1.12.5 e 1.10.10. [Amostras frias e aquecidas, testes e assinaturas](2026-11-29-rips-deferred-neighbors-results.jsonl)

## Fronteiras esparsas e construção de bifiltrações

| Entrada, com bifiltração preparada | Julia anterior | Julia otimizado | multipers 2.6.1 + mpfree |
|---|---:|---:|---:|
| H₁, anel elíptico de 77.049 símplices | 142,31 ms | **44,92 ms** | 100,98 ms |
| H₁, anel de 45.410 símplices | 62,58 ms | **23,97 ms** | 56,14 ms |
| H₁, dois anéis com 30.297 símplices | 43,24 ms | **19,21 ms** | 44,42 ms |
| H₂, casca de 83.481 símplices | 251,15 ms | **82,98 ms** | 232,20 ms |

O commit `f58b1c4` representa as fronteiras curtas por tuplas de índices, identifica suportes repetidos durante a contração e reutiliza o espaço de trabalho dos ranks. Os conjuntos maiores passaram de 135,36 para 25,30 MB alocados por chamada no anel elíptico e de 171,46 para 25,54 MB na casca. Uma tabela densa para localizar arestas das faces ficou como ablação. Os seis blocos pareados por caso duraram pelo menos 780 ms, com as mesmas três tabelas de Betti em todas as chamadas. A suíte passou 141 verificações em Julia 1.10.10 e 1.12.5, além de 680 contra a redução densa e a função de Hilbert. [Amostras, sementes, assinaturas e ablações](2026-11-29-bigraded-sparse-supports-results.jsonl)

O commit `fc0e714` reaproveita os símplices e graus que os construtores de function-Rips já geram. O caminho esparso até triângulos já entrega a ordem canônica. Os demais agrupam os símplices por dimensão preservando a ordem de vértices dentro de cada dimensão. Na nuvem elíptica de 512 pontos, a construção de 70.493 símplices passou de 162,73 para 12,10 ms. O fluxo da nuvem às tabelas de Betti passou de 185,02 para 42,93 ms e de 160,00 para 32,12 MB alocados por chamada. Na casca de 45.240 símplices, o mesmo fluxo passou de 158,33 para 28,36 ms pelo caminho esparso e de 174,24 para 54,99 ms pelo denso. São comparações entre as duas revisões Julia, com seis blocos de pelo menos 800 ms. A ordem, os graus e as três tabelas coincidiram. As 159 verificações da suíte passaram em cada versão Julia. [Amostras ponta a ponta, assinaturas e testes](2026-11-29-function-rips-clique-results.jsonl)

## Índices de pivôs no Rips compactado

O commit `e807e07` usa índices inteiros como chaves dos pivôs e mantém os graus nas cadeias. No elipsoide independente de 960 pontos com três passadas fixas, as tabelas de pivôs de H₂ e H₃ ocuparam 32% menos espaço cada. As alocações por chamada passaram de 83,24 para 76,42 MB. A diferença de latência entre 331,09 e 328,80 ms ficou dentro da variação medida. O grafo ponderado, as localizações ordenadas e os representantes coincidiram. O pico de memória do processo variou entre as rodadas.

No mesmo elipsoide com `passes=:auto`, a revisão integrada levou 157,69 ms e o Perseus 6.1.0 levou 208,14 ms. Os intervalos de H₀–H₃ coincidiram. Na comparação com três passadas fixas, o Perseus ficou à frente. Os lotes duraram pelo menos 550 ms. A suíte direcionada de Rips passou 197 verificações em Julia 1.10.10 e 1.12.5. [Amostras, perfis e testes](2026-11-29-rips-pivot-workspace-results.jsonl)

## Montagem das colunas de Alpha

O commit `c0b1382` percorre o dicionário de graus diretamente durante a montagem das colunas. As alocações por chamada passaram de 196,44 para 176,96 MB na grade embaralhada de 32.768 pontos, de 298,54 para 263,26 MB na grade anisotrópica de 49.210 pontos e de 205,93 para 186,45 MB na nuvem uniforme de 32.768 pontos. A conectividade do Qhull, a adjacência, os graus e as localizações dos intervalos coincidiram.

Na repetição anisotrópica, a mediana passou de 3,876 para 3,772 s e o pico residente de 946,24 para 940,02 MiB. O intervalo de 95% da razão pareada ficou entre 0,940 e 0,997. A primeira rodada anisotrópica teve um intervalo que incluiu 1. O GUDHI 3.13.0 levou 2,681 s na repetição, com os mesmos intervalos. As suítes de Alpha, Custom e Rips passaram juntas 408 verificações em Julia 1.10.10 e 1.12.5 com os dois commits integrados. [Amostras e assinaturas de Alpha](2026-11-29-alpha-column-stream-results.jsonl) · [Validação integrada](2026-11-29-rips-pivot-workspace-results.jsonl)

## Reserva de espaço na redução cúbica 3D

| Volume, H₀–H₂ em um núcleo | Intervalos | Julia anterior | Julia com a reserva | FlashCubical 0.1.0 |
|---|---:|---:|---:|---:|
| Correlacionado 144³ | 1.076.540 | 1,930 s | 1,952 s | 2,258 s |
| Uniforme 160³ | 1.496.625 | 3,447 s | 3,441 s | 4,348 s |
| Regional 176³ | 1.987.271 | 4,106 s | 4,140 s | 4,471 s |
| Paleta de 192 níveis 176³ | 1.971.505 | 3,716 s | 3,812 s | 5,005 s |
| Ondas suaves 128³ | 38 | 0,386 s | 0,381 s | 0,217 s |

O commit `dab3872` reserva espaço para os deslocamentos e as entradas das caudas em reduções grandes por ranks. Isso reduz as cópias ao crescer os vetores. As alocações gerenciadas por chamada caíram de 599,10 para 567,67 MB no correlacionado, de 871,03 para 801,48 MB no uniforme e de 1.061,95 para 986,47 MB no regional. No regional, o pico residente dos processos aquecidos passou de 1.366.408 para 1.352.188 KiB. São medidas distintas das alocações por chamada.

A primeira rodada regional teve razão pareada de tempo de 1,013. A repetição em outro núcleo passou de 3,741 para 3,687 s, com razão pareada de 0,984. Em dois núcleos, o uniforme 160³ passou de 2,457 para 2,435 s, com intervalo pareado que incluiu 1. O FlashCubical levou 3,661 s nessa rodada. O ganho reproduzível da reserva foi nas alocações. A extração conjunta do menor pivô, o tratamento separado de caudas curtas e a materialização paralela dos intervalos ficaram registrados como experimentos.

Os lotes duraram pelo menos 800 ms e incluíram seis ou oito ordens alternadas por comparação. Os extremos dos intervalos em H₀–H₂ coincidiram com o FlashCubical. As revisões Julia também preservaram a ordem e as localizações. As suítes direcionadas passaram 5.989 verificações em Julia 1.12.5 e 5.991 em Julia 1.10.10. Das 4.512 amostras do perfil do volume suave, 723 passaram pela ordenação dos vértices e 690 pela ordenação das linhas. Materializar um `Cubical` antes da redução aumentou o tempo nos dois controles suaves. [Amostras, sementes, assinaturas e perfis](2026-11-30-cubical-tail-capacity-results.jsonl) · [Artigo do FlashCubical](https://arxiv.org/abs/2606.04801)

## Faces alcançáveis em volumes suaves

| Volume, H₀–H₂ em um núcleo | Intervalos | Julia anterior | Julia otimizado | FlashCubical 0.1.0 |
|---|---:|---:|---:|---:|
| Ondas axiais 128³ | 38 | 435,83 ms | **245,12 ms** | 232,19 ms |
| Ondas de eixos mistos 128³ | 118 | 446,07 ms | **272,37 ms** | 280,67 ms |
| Cinco modos independentes 152³ | 675 | 774,77 ms | **458,65 ms** | 416,16 ms |

O commit `548473a` segue as dependências dos pares aparentes a partir das colunas não pareadas. Resolve os redirecionamentos conforme encontra as faces e ordena as que permanecem na redução. Um limite na quantidade de faces visitadas permite voltar ao percurso completo, com restauração dos graus. No diagnóstico das ondas axiais, 142.654 das 4.145.153 faces candidatas estavam nessa lista de dependências. No volume de 152³, eram 1.383.638 de 6.954.305.

A ordenação dos vértices usa passadas radix estáveis nos bits do grau e conserva a ordem original dos índices quando os prefixos são iguais. O refinamento continua comparando os graus originais. No teste isolado, essa ordenação passou de 31,26 para 24,60 ms nas ondas axiais e de 60,86 para 51,56 ms nos cinco modos. Na comparação ponta a ponta de 152³, as alocações gerenciadas passaram de 250,84 para 265,69 MB. O controle de 176³ com apenas a mudança de ordenação teve um intervalo pareado de latência que incluiu 1.

Nas ondas de eixos mistos, Julia terminou antes do FlashCubical nos seis blocos, com razão pareada de 0,976 e intervalo de 95% entre 0,955 e 0,988. Os lotes principais da tabela duraram pelo menos 1,06 s por implementação. Os extremos dos intervalos coincidiram com o FlashCubical, e a ordem e as localizações coincidiram entre as revisões Julia. Os cinco testes ponta a ponta com limiares, cortes de persistência e dimensões diferentes também coincidiram. As suítes direcionadas passaram 5.996 verificações em Julia 1.12.5 e 5.998 em Julia 1.10.10. [Amostras, sementes, assinaturas e ablações](2026-11-30-cubical-reachable-rows-results.jsonl)

## Cofacetas indexadas e redução dual em Alpha 3D

| Entrada, H₀–H₂ em um núcleo | Intervalos | Julia anterior (`548473a`) | Julia otimizado (`90c1ff0`) | GUDHI 3.13.0 |
|---|---:|---:|---:|---:|
| Grade anisotrópica de 49.210 pontos | 188.888 | 3,817 s | 2,990 s | **2,766 s** |
| Grade independente de 59.532 pontos | 229.028 | 5,370 s | 4,286 s | **3,522 s** |
| Nuvem uniforme independente de 53.248 pontos | 295.296 | 3,064 s | **2,396 s** | 3,601 s |

O commit `90c1ff0` indexa os triângulos incidentes em cada aresta para a redução de H₁. Para H₂ terminal em F₂, percorre as incidências entre triângulos e tetraedros e encontra os mesmos pivôs por união de componentes no grafo dual. O caminho geral continua atendendo pedidos de representantes em H₂, dimensões superiores e outros campos. Na nuvem uniforme, as alocações gerenciadas por chamada passaram de 327,94 para 375,22 MB.

As medianas incluem triangulação e redução, com os processos aquecidos e os pontos já carregados. O menor bloco da tabela durou 2,246 s. Julia ficou à frente do GUDHI nos seis blocos da nuvem uniforme, com intervalo de 95% de 0,647 a 0,671 para a razão dos tempos. O GUDHI `safe` liderou nas duas grades. As revisões Julia coincidiram na conectividade ordenada do Qhull, nos graus, na estrutura da adjacência e nos intervalos com seus símplices de nascimento e morte. Os extremos do GUDHI, convertidos de raio para diâmetro, coincidiram nas grades e diferiram até 2,96 × 10⁻¹² na nuvem. Os seis controles com cortes, limiares, representantes e campos coincidiram entre revisões. A suíte de Alpha passou 175 verificações em cada versão, Julia 1.10.10 e 1.12.5.

No perfil da grade anisotrópica otimizada, a triangulação ainda consumiu 2,364 s. A indexação e a redução de H₁ somaram 0,542 s e a redução de H₂ levou 0,137 s. Em experimentos separados com a mesma revisão Julia nos dois braços, a recompilação local do Qhull reduziu a mediana de 2,505 para 2,262 s na grade de 32.768 pontos. A compilação guiada por perfil reduziu a mediana de 3,756 para 3,589 s na grade de 49.210. As duas compilações ficaram como experimentos. [Amostras, sementes, assinaturas, testes e perfis](2026-11-30-alpha-indexed-dual-results.jsonl)

## Triangulação direta em grades Alpha 3D

| Grade, H₀–H₂ em um núcleo | Intervalos | Julia com Qhull | Julia cartesiano | GUDHI 3.13.0 |
|---|---:|---:|---:|---:|
| Anisotrópica de 49.210 pontos | 188.888 | 2,644 s | **0,547 s** | 2,406 s |
| Independente de 59.532 pontos | 229.028 | 3,556 s | **0,687 s** | 3,049 s |

O commit `04a3ef4` constrói a triangulação de Freudenthal diretamente numa grade cartesiana 3D completa com espaçamentos diádicos certificados. Enumera cada simplex uma vez e calcula seu grau pela diagonal da menor face da grade que o contém. Usa-se `ripserer(Alpha, pontos; dim_max=2, triangulation=:cartesian)`. A opção explícita permite escolher essa triangulação quando as localizações dos intervalos, os representantes e os pares de duração zero podem variar. O Qhull é o padrão. As 203 verificações da suíte de Alpha passaram em Julia 1.10.10 e 1.12.5. [Triangulação de Freudenthal e Delaunay em grades](https://www.geometrie.tugraz.at/kerber/kerber_papers/ek_dccsr_11.pdf)

As medianas incluem a construção da filtração e a redução após o carregamento dos pontos. Na grade de 49.210 pontos, a razão pareada dos tempos contra o GUDHI teve intervalo de 95% entre 0,214 e 0,231. Na de 59.532, ficou entre 0,210 e 0,230. Julia venceu os seis blocos em cada grade. O perfil da primeira grade mediu 31,84 ms para a triangulação direta junto com o cálculo dos graus e 293,65 ms para a redução de H₁. No controle uniforme de 45.056 pontos com Qhull, as revisões produziram as mesmas localizações e alocações. A diferença de latência entre 1,568 e 1,564 s ficou dentro da variação medida.

## Redução de Alpha com índices de 128 bits

| Entrada, H₀–H₂ em um núcleo | Intervalos | Julia `Int128` anterior | Julia `Int128` otimizado | GUDHI 3.13.0 |
|---|---:|---:|---:|---:|
| Grade independente de 101.200 pontos, cartesiano | 391.892 | 6,939 s | **2,027 s** | 5,754 s |
| Nuvem uniforme de 69.632 pontos, Qhull | 388.927 | 9,311 s | **3,702 s** | 3,954 s |

O commit `2b3c798` disponibiliza o índice de cofacetas de H₁ e a redução dual de H₂ terminal também para `Alpha{Int128}`. As duas revisões Julia preservaram a adjacência, os graus e a ordem dos intervalos com suas localizações. Na grade, as alocações gerenciadas passaram de 5,61 para 0,98 GB por chamada. Na nuvem, passaram de 7,03 para 0,87 GB. Julia ficou à frente do GUDHI nos seis blocos de cada entrada. As extremidades coincidiram na grade e diferiram até 2,59 × 10⁻¹² na nuvem. A suíte de Alpha passou 209 verificações em Julia 1.10.10 e 1.12.5.

## Índices padrão em cargas Alpha maiores

| Entrada, H₀–H₂ em um núcleo | Julia `Int128` | Julia `Int64` corrigido | GUDHI 3.13.0 |
|---|---:|---:|---:|
| Grade independente de 101.200 pontos, cartesiano | 1,877 s | **1,299 s** | 5,509 s |
| Nuvem uniforme de 69.632 pontos, Qhull | 3,799 s | **2,984 s** | 4,063 s |

O commit `3b2de3a` evita estouros intermediários no cálculo dos índices de tetraedros e corrige a decodificação de índices grandes com verificações inteiras de 128 bits. Na versão anterior, a construção da grade de 101.200 pontos com `Int64` falhava por estouro, e o controle uniforme falhava na decodificação. A revisão corrigida terminou os dois casos com o tipo padrão e manteve exatamente os graus, a adjacência e os intervalos localizados da referência em `Int128` com a mesma triangulação.

Julia venceu os seis blocos de ambas as entradas contra o GUDHI. Na grade, os extremos coincidiram exatamente e o intervalo de 95% da razão pareada de tempos ficou entre 0,227 e 0,252. Na nuvem, a maior diferença entre extremos foi de 2,59 × 10⁻¹² e o intervalo da razão ficou entre 0,684 e 0,748. O menor bloco nas três tabelas durou 1,839 s. As suítes de Alpha e símplices passaram 1.480 verificações em cada versão, Julia 1.10.10 e 1.12.5. [Amostras, sementes, assinaturas, testes e perfis das três rodadas](2026-11-30-alpha-cartesian-triangulation-results.jsonl)

## Redução cúbica em volumes suaves maiores

| Volume, H₀–H₂ em um núcleo | Intervalos | Julia anterior | Julia otimizado | FlashCubical 0.1.0 |
|---|---:|---:|---:|---:|
| Seis modos independentes 176³ | 310 | 1,258 s | **0,701 s** | 0,741 s |
| Cinco modos independentes 196³ | 387 | 1,816 s | 1,049 s | **0,975 s** |
| Uniforme 168³ | 1.731.242 | 3,430 s | 3,470 s | 4,215 s |
| Bonsai normalizado 128³ | 48.222 | 0,375 s | 0,377 s | 0,449 s |

O caminho que segue as dependências das colunas restantes usa um limite calculado a partir das dimensões do volume e das faces eliminadas pela floresta dual. Isso permite usá-lo em volumes maiores quando os ranks ainda cabem no mapa compacto. No diagnóstico de 176³, das 10.810.625 linhas candidatas de H₁, 83.396 permaneceram após resolver as dependências. Em 196³, foram 114.271 de 14.943.825. A montagem começa por uma lista limitada de colunas e passa aos grupos por grau quando a lista atinge o limite. Com a filtração completa, a enumeração evita consultar novamente o limiar de cada face.

As florestas já ligadas por pares locais podem dispensar a enumeração de candidatos. Quando há poucas raízes e os vetores de pais têm até 24 MiB, a varredura tenta guardar os contatos em ordem estável de grau com memória limitada. Se o limite for ultrapassado, volta ao agrupamento denso. Em 196³, o agrupamento denso terminou antes da coleta esparsa nos oito blocos da comparação direta. A varredura em blocos de bits teve efeito inconclusivo. O desenrolamento do laço dual aumentou as alocações e a latência.

Em 176³, Julia ficou à frente do FlashCubical em cinco dos seis blocos. O intervalo de 95% da razão pareada dos tempos ficou entre 0,922 e 0,977. Em 196³, o FlashCubical liderou os seis blocos. As alocações gerenciadas subiram de 390,42 para 423,18 MB em 176³ e de 538,81 para 557,42 MB em 196³. No controle uniforme e no Bonsai, os intervalos pareados entre as duas revisões Julia incluíram 1.

O menor bloco da tabela durou 1,064 s. Os extremos dos intervalos coincidiram com o FlashCubical, e as revisões Julia preservaram também a ordem e as localizações. Dez controles com limiares, cortes de persistência e dimensões diferentes produziram a mesma saída localizada entre revisões. As suítes direcionadas passaram 6.010 verificações em Julia 1.12.5 e 6.012 em Julia 1.10.10. [Amostras, sementes, assinaturas e testes](2026-11-30-cubical-large-smooth-results.jsonl) · [Artigo do FlashCubical](https://arxiv.org/abs/2606.04801)

## Betti bigraduado com ciclos livres

| Entrada, bifiltração já preparada | Símplices | Julia anterior | Julia otimizado | multipers 2.6.1 + mpfree |
|---|---:|---:|---:|---:|
| H₁, toro com 9.216 faces triangulares anexadas | 50.688 | 774,59 ms | **9,41 ms** | 46,38 ms |
| H₁, 4.096 ciclos disjuntos | 57.344 | 417,24 ms | **10,73 ms** | 35,26 ms |
| H₁, 20.000 ciclos disjuntos | 320.000 | — | **87,52 ms** | 240,13 ms |
| H₂, 2.048 cascas tetraédricas disjuntas | 28.672 | 18,71 ms | **3,89 ms** | 12,03 ms |
| H₂, casca elipsoidal com 180 pontos | 350.570 | 249,49 ms | **222,48 ms** | 911,62 ms |

O commit `4fb21d6` agrupa as cadeias por graus inteiros da grade e usa chaves inteiras para localizar faces quando os rótulos de vértices cabem nelas. A varredura percorre as fatias onde as cadeias mudam e preenche a grade solicitada. Quando a matriz de fronteiras superiores fica vazia, os espaços de ciclos dos dois vizinhos se intersectam no canto do quadrado de Koszul. A primeira tabela é a diferença mista da função de Hilbert, e as outras duas são zero. Em H₁, a união de componentes calcula a dimensão dos espaços de ciclos. Nos demais graus, basta calcular o rank das fronteiras inferiores. No toro com faces, a contração elimina as 9.216 fronteiras superiores e habilita esse caminho.

As alocações por chamada no toro com faces caíram de 1.456 para 9,96 MB. Na casca elipsoidal subiram de 121,04 para 136,41 MB. A casca com 195.532 símplices na grade mais fina de 73 × 61 passou de 127,32 para 104,69 ms, ante 429,49 ms do mpfree. Esse controle usou `max_grid=100_000` para admitir os 4.453 pontos da grade. A fila de pivôs em heap teve efeito inconclusivo sobre o tempo nas duas comparações diretas.

As três tabelas inteiras coincidiram com o mpfree em todas as chamadas. Cada lote acumulou pelo menos 820 ms por implementação em um núcleo. As suítes passaram 176 verificações em Julia 1.10.10 e 1.12.5 e outras 680 verificações compararam a saída com a revisão anterior e a função de Hilbert. [Amostras, sementes, testes e perfis](2026-11-30-bigraded-free-cycles-results.jsonl) · [Algoritmos de apresentação mínima e Betti bigraduado](https://doi.org/10.1137/20M1388425)

## Ordenação de graus e índices largos na persistência cúbica

| Volume Float64, H₀–H₂ em um núcleo | Intervalos | Julia anterior | Julia otimizado | FlashCubical 0.1.0 | Blocos a favor de Julia contra FlashCubical |
|---|---:|---:|---:|---:|---:|
| Suave 196³ | 387 | 1,083 s | **0,912 s** | 1,012 s | 8/8 |
| Suave 203³ | 346 | 1,038 s | **0,898 s** | 0,993 s | 6/6 |
| Suave 216³ | 1.328 | 2,361 s | 1,271 s | **1,222 s** | 0/6 |
| Uniforme 168³ | 1.731.242 | 4,518 s | 4,404 s | 5,419 s | 6/6 |

As medianas usam processos aquecidos e o mesmo volume preparado por bloco, com pelo menos 2,430 s cronometrados por implementação e bloco. Em 196³ e 168³, a medição usou a variante com a ordenação e as florestas novas, antes da mudança de índices de H₁. Em 203³ e 216³, a medição usou o commit `0a353c5` completo. Os intervalos de 95% das razões pareadas Julia/FlashCubical foram 0,873–0,926, 0,875–0,933 e 1,016–1,083 nos três volumes suaves, respectivamente. No controle uniforme, o intervalo de 95% entre as revisões Julia incluiu 1, e as alocações gerenciadas passaram de 876,9 para 858,2 MB por chamada.

A preparação dos ranks usa prefixos monotônicos de 32 bits, ordena cada grupo com radix e desempata com os graus originais e a ordem das células. Em 203³, a etapa isolada caiu de 338 para 300 ms e produziu os mesmos ranks e graus. As florestas seriais compartilham o vetor de pais e reutilizam os contatos contados na primeira varredura quando eles cabem em um buffer limitado.

No volume de 216³, o mapa tem 80.062.991 células. Os identificadores temporários de H₁ podem ultrapassar os 26 bits reservados aos graus, mesmo quando os ranks finais cabem nesse campo. A redução esparsa separa os bytes de ligação nesses volumes e conserva os identificadores completos. Ela também permite mais redirecionamentos quando poucas linhas precisam ser retidas. Em 216³, o tempo caiu 46% em relação à revisão anterior e as alocações gerenciadas passaram de 803,2 para 901,7 MB por chamada. O FlashCubical ainda liderou os seis blocos nesse tamanho.

Os extremos coincidiram com o FlashCubical em todos os casos da tabela. Para a filtração completa, as revisões Julia também preservaram a ordem e as localizações. Em 216³, três controles com limiar finito e dois sem limiar coincidiram com a referência independente do FlashCubical, com verificação de limites ativada em Julia. As suítes direcionadas passaram 6.025 verificações em Julia 1.12.5 e 6.027 em Julia 1.10.10. [Amostras, sementes, controles e testes](2026-11-30-cubical-arithmetic-ranks-results.jsonl) · [Artigo do FlashCubical](https://arxiv.org/abs/2606.04801)

## Redirecionamentos compactos e ordenação cúbica em volumes de até 232³

| Volume Float64, H₀–H₂ em um núcleo | Intervalos | Julia anterior | Julia otimizado | FlashCubical 0.1.0 | Blocos a favor de Julia contra FlashCubical |
|---|---:|---:|---:|---:|---:|
| Suave 216³ | 1.328 | 1,379 s | **1,232 s** | 1,280 s | 7/8 |
| Suave 232³ | 337 | 1,421 s | **1,267 s** | 1,411 s | 6/6 |
| Uniforme 168³ | 1.731.242 | 3,498 s | **3,533 s** | 4,378 s | 6/6 |

A comparação usa `0a353c5` e `93660e9`, com volumes já carregados e processos aquecidos. Cada implementação acumulou pelo menos 2,28 s por bloco. Os intervalos de 95% das razões de tempos pareados Julia/FlashCubical ficaram em 0,957–0,994 para 216³ e 0,874–0,921 para 232³. O volume de 232³ contém 12.487.168 vértices e foi gerado com seis modos independentes. No uniforme de 168³, o intervalo entre as versões Julia ficou em 0,995–1,037. Na repetição de 216³ em outro núcleo, Julia levou 1,078 s e FlashCubical levou 1,157 s. O intervalo pareado foi 0,896–0,968, com 6 de 6 blocos a favor de Julia.

Com os passos lineares ímpares do cubemap, os quadrados têm identificadores lineares ímpares. A redução esparsa de H₁ armazena `(id + 1) ÷ 2` nos redirecionamentos temporários e reserva zero para um suporte vazio. A codificação mantém os 26 bits de cada grau e dispensa a cópia dos bytes de ligação nos dois volumes suaves. Volumes acima da capacidade dessa codificação usam o vetor de ligação separado. As alocações gerenciadas por chamada passaram de 901,7 para 816,4 MB em 216³ e de 1.002,0 para 896,4 MB em 232³.

O primeiro byte da chave seleciona um de 256 grupos. Os três bytes inferiores ordenam cada grupo com radix. Os prefixos que aparecem uma vez recebem o próximo rank diretamente, e os empates usam os graus originais. A expansão do cubemap de ranks inteiros usa iterações independentes para vetorizar os máximos contíguos. Usar um byte por grupo em 216³ reduziu a mediana da preparação de ranks de 475 para 444 ms, em nove chamadas por variante em um núcleo de eficiência. A assinatura dos ranks e dos graus foi a mesma.

Os extremos coincidiram com o FlashCubical em cada entrada. As revisões Julia também preservaram a ordem e as localizações. Em 216³, cinco combinações de limiar, persistência mínima e dimensão coincidiram com o FlashCubical com verificação de limites ativada em Julia. As suítes direcionadas passaram 6.031 verificações em Julia 1.12.5 e 6.033 em Julia 1.10.10. [Amostras, sementes, controles e testes](2026-11-30-cubical-compact-redirects-results.jsonl)

## Enumeração ativa de triângulos no RedZeD

| Distâncias preparadas, H₀–H₁ | Intervalos | Julia anterior | Julia otimizado | RedZeD C++ 0.1.1 | Blocos a favor de Julia | IC 95% da razão Julia/C++ |
|---|---:|---:|---:|---:|---:|---:|
| Dragon, 2.000 pontos | 2.576 | 168,5 ms | **81,6 ms** | 107,1 ms | 6/6 | 0,716–0,823 |
| O(3), 3.072 pontos | 7.469 | 0,738 s | 0,468 s | 0,474 s | 4/6 | 0,973–1,010 |
| Toro, 4.096 pontos | 5.234 | 2,288 s | **1,365 s** | 1,399 s | 6/6 | 0,948–0,988 |
| Toro elíptico, 5.632 pontos | 7.220 | 10,702 s | 6,690 s | 6,736 s | 3/6 | 0,850–1,049 |

O commit `bec20e0` mantém no grafo de H₁ apenas as arestas que aparecem antes da atual. Cada vizinho comum identifica um triângulo cujo último lado é a aresta atual, inclusive quando há empates de distância. Cada candidato guarda até dois lados ativos em um vetor de tamanho fixo, e um triângulo disponível sem outros lados ativos elimina o intervalo de comprimento zero antes de inseri-lo nas tabelas. O cálculo do raio de cone encerra a busca de um vértice quando encontra uma distância que já alcança o limite corrente. Grupos de até 32 arestas são ordenados nos próprios vetores de graus e vértices, preservando o desempate por índices. [Artigo do RedZeD](https://arxiv.org/abs/2606.06310) · [Distribuição C++](https://pypi.org/project/redzed-tda/0.1.1/)

Cada série usou processos aquecidos e as seis ordens possíveis das implementações em um núcleo. O menor lote da tabela acumulou 1,950 s. As duas implementações leram as mesmas distâncias já carregadas, representáveis exatamente em `Float32` e armazenadas em `Float64`, para acompanhar a precisão interna do RedZeD C++. Todas as chamadas verificaram a assinatura dos intervalos. As revisões Julia também coincidiram na ordem e nas localizações, inclusive no controle do toro de 4.096 pontos com os valores originais em `Float64`.

As suítes direcionadas passaram 4.042 verificações em Julia 1.12.5 com verificação de limites e 3.914 em Julia 1.10.10. As amostras incluem pilotos, ablações e repetições do O(3) e do toro de 4.096 pontos. [Amostras, sementes, perfis e testes](2026-11-30-redzed-active-edges-results.jsonl)

## Redução de suportes unitários no RedZeD

| Distâncias preparadas, H₀–H₁ | Intervalos | Julia anterior | Julia otimizado | RedZeD C++ 0.1.1 | Blocos a favor de Julia | IC 95% Julia/C++ |
|---|---:|---:|---:|---:|---:|---:|
| Dragon, 2.000 pontos | 2.576 | 96,5 ms | **93,6 ms** | 129,6 ms | 6/6 | 0,714–0,768 |
| O(3), 3.072 pontos | 7.469 | 0,598 s | **0,476 s** | 0,593 s | 6/6 | 0,773–0,803 |
| Toro elíptico, 5.632 pontos | 7.220 | 9,551 s | **4,496 s** | 9,535 s | 6/6 | 0,439–0,603 |
| Toro irregular, 6.656 pontos | 8.589 | 5,727 s | **2,803 s** | 5,337 s | 6/6 | 0,495–0,573 |

As comparações da tabela usaram `bec20e0` como referência, processos aquecidos em um núcleo e as seis ordens possíveis. Os menores lotes da tabela e do toro de 6.656 pontos foram de 2,253 s e 4,523 s, respectivamente. Os dois backends receberam as mesmas distâncias representáveis em `Float32`, armazenadas em matrizes de `Float64`.

A linha de 5.632 pontos mede a primeira variante desta rodada. Na repetição, essa variante levou 4,589 s, a revisão final levou 4,300 s e o C++ levou 8,992 s. A revisão final venceu os seis blocos contra o C++ e teve diferença inconclusiva frente à primeira variante, com intervalo pareado de 95% de 0,914–1,043. Em um teste isolado no mesmo processo, o tempo caiu de 4,061 s para 3,838 s, com seis blocos a favor da revisão final.

No toro de 5.632 pontos, 60.523 das 61.723 operações inversas amostradas tinham suportes unitários iguais. Na amostra de 65.921 mesclagens para outro vetor, pelo menos um suporte estava vazio em 59.867. Para H₁, os conjuntos vazios e unitários são identificados pelo estado de cada entrada. Quando a soma retorna um pivô único, a redução recebe o próprio rank e economiza a construção do vetor de fronteira. O commit `e7e3284` também mantém a entrada inversa do pivô disponível durante a atualização, reaproveita os ranks já ordenados e remove suportes unitários iguais diretamente.

Os barcodes coincidiram em todos os blocos, incluindo os 8.589 intervalos do toro de 6.656 pontos. As revisões Julia também preservaram a ordem e as localizações, inclusive no toro de 4.096 pontos com as distâncias originais em `Float64`. As suítes direcionadas passaram 4.042 verificações em Julia 1.12.5 com verificação de limites e 3.914 em Julia 1.10.10. [Amostras, perfis, sementes e testes](2026-11-30-redzed-singleton-supports-results.jsonl)

## Vietoris–Rips esparso até H₂ em 16.384 vértices

| Entrada | Fluxo | Julia anterior | Julia otimizado | `tda` Rust 0.4.0 | Blocos a favor de Julia | IC 95% Julia/Rust |
|---|---|---:|---:|---:|---:|---:|
| Esfera, 6.144 pontos | Colapso | 149,1 ms | **147,1 ms** | 194,0 ms | 6/6 | 0,728–0,782 |
| Esfera, 12.288 pontos | Colapso | 3,292 s | **0,458 s** | 0,819 s | 6/6 | 0,521–0,607 |
| Elipsoide, 16.384 pontos | Colapso | 5,261 s | **0,730 s** | 1,397 s | 6/6 | 0,517–0,554 |
| Esfera, 12.288 pontos | Direto | 3,593 s | 2,339 s | 2,446 s | 3/6 | 0,849–1,017 |
| Elipsoide, 16.384 pontos | Direto | 4,322 s | **2,973 s** | 3,092 s | 5/6 | 0,803–0,987 |

Os dois backends receberam as mesmas matrizes CSC já carregadas, com graus inteiros obtidos ao arredondar 65.536 vezes a distância euclidiana. A comparação de colapso inclui o pré-processamento dos dois backends. Rust usou `peel` e `collapse="auto"` nessa configuração. O fluxo direto desativou as duas opções. Cada comparação percorreu as seis ordens em processos aquecidos no mesmo núcleo, com lotes de pelo menos 1,611 s. [API e opções do pacote Rust](https://pypi.org/project/tda/0.4.0/)

Com `5b4452d`, o colapso automático passa a usar as vizinhanças compactadas entre 8.193 e 16.384 vértices quando o grafo tem pelo menos 16 arestas por vértice, após verificar os componentes menores. As duas matrizes de palavras ocupam até 64 MiB nessa faixa. Em grafos com grau médio abaixo de 256, um resumo das palavras ocupadas permite testar a cobertura usando apenas as palavras compartilhadas. A ordenação por chaves escalares mantém o desempate dos símplices. No elipsoide, as alocações Julia por chamada com colapso passaram de 200,4 para 222,8 MB.

Na montagem direta, os vizinhos comuns da aresta-pai já visitados podem testemunhar pares aparentes. Basta conferir o grau e a ligação com o vértice que completa o triângulo. Assim a montagem calcula o índice combinatório apenas para os triângulos que seguem para redução. No elipsoide, as alocações Julia no caminho direto passaram de 804,2 para 450,3 MB.

Os extremos coincidiram entre Julia e Rust, e as revisões Julia preservaram também a ordem, as localizações e os grafos colapsados com os mesmos pesos. O Dory 1.1.137 retornou os mesmos extremos nos três pilotos, que levaram 2,264 s, 6,344 s e 8,896 s. O Dory recebeu CSV ordenado e escreveu os diagramas em arquivos. A suíte completa de backends rápidos passou 11.070 verificações em Julia 1.12.5. Os testes direcionados de Rips, colapso e pares aparentes passaram 815 em Julia 1.10.10. [Amostras, hashes e testes](2026-11-30-sparse-rips-h2-peers-results.jsonl) · [Dory](https://github.com/nihcompmed/Dory)

## Índices nativos na redução de Alpha 3D até H₂

| Nuvem | Índices Julia anterior → atual | Julia anterior | Julia atual | GUDHI 3.13.0 | Blocos a favor de Julia | IC 95% Julia/GUDHI |
|---|---|---:|---:|---:|---:|---:|
| Fina ondulada, 73.728 pontos | `Int64` → `Int64` | 2,560 s | 2,535 s | 4,525 s | 6/6 | 0,540–0,576 |
| Uniforme, 114.688 pontos | `Int128` → `Int64` | 6,504 s | **5,311 s** | 7,283 s | 6/6 | 0,679–0,760 |
| Uniforme, 143.360 pontos | `Int128` → `Int128` | 7,364 s | 7,817 s | 8,918 s | 6/6 | 0,822–0,922 |

A redução dual terminal usa os índices dos tetraedros diretamente. Em coomologia implícita sobre F₂ com H₂ terminal e sem representantes em H₂, a checagem de índices compactados passa a cobrir até H₁. Quando a redução dual recorre à matriz geral, a checagem de empacotamento das cadeias volta a cobrir H₂. Os índices dos tetraedros continuam sujeitos ao limite do tipo na triangulação.

Na nuvem uniforme de 114.688 pontos, a revisão anterior exigia `Int128`. O caminho em `Int64` levou 18,3% menos tempo. O IC 95% da razão pareada entre os tempos atual e anterior foi de 0,771–0,854, e as alocações Julia por chamada caíram de 1.365,0 para 798,4 MB. Os ICs 95% entre revisões nos controles de mesma largura incluíram 1. Na nuvem de 143.360 pontos, a razão pareada mediana foi de 1,010 (IC 95% de 0,997 a 1,065). A nuvem de 143.360 pontos usa `Int128` porque os índices de tetraedros excedem a capacidade de `Int64`.

Cada medição em processo aquecido inclui a construção do complexo e a persistência de H₀ a H₂ a partir dos pontos já carregados. Cada nuvem percorreu as seis ordens possíveis dos três processos, com as medições de cada nuvem presas ao mesmo núcleo lógico de desempenho de um Intel Core i9-13980HX. O menor lote durou 2,421 s. As nuvens uniformes usaram o complexo completo e a nuvem fina ondulada usou limiar de 0,30 no diâmetro. O GUDHI usou precisão `safe`, com os extremos convertidos de raio para diâmetro. [Referência de AlphaComplex do GUDHI](https://gudhi.inria.fr/python/3.13.0/delaunay_complex_ref.html)

As revisões Julia produziram os mesmos graus e adjacências, extremos ordenados e localizações. A maior diferença absoluta nos extremos em relação ao GUDHI foi de 3,61 × 10<sup>-11</sup>. Os testes de Alpha e índices de símplices passaram 1.484 verificações em cada versão do Julia, 1.12.5 e 1.10.10. No perfil exploratório de 114.688 pontos em `Int128`, os maiores tempos foram a redução de H₁ (2,19 s), a triangulação Qhull (1,70 s) e a montagem dos graus (0,95 s). [Amostras, testes e código de reprodução](2026-11-30-alpha-native-dual-results.jsonl)

## Redução de H₁ por índices de linha ordenados em Alpha

| Nuvem | Índice Julia | Julia anterior | Julia atual | GUDHI 3.13.0 | IC 95% Julia atual/anterior | IC 95% Julia atual/GUDHI |
|---|---|---:|---:|---:|---:|---:|
| Fina ondulada, 73.728 pontos | `Int64` | 2,754 s | **2,351 s** | 4,826 s | 0,854–0,883 | 0,487–0,505 |
| Uniforme, 114.688 pontos | `Int64` | 5,703 s | **3,842 s** | 7,908 s | 0,654–0,685 | 0,469–0,492 |
| Toro ondulado, 118.784 pontos | `Int64` | 3,794 s | **3,360 s** | 7,105 s | 0,863–0,937 | 0,445–0,498 |
| Uniforme, 143.360 pontos | `Int128` | 8,748 s | **5,987 s** | 10,035 s | 0,681–0,703 | 0,573–0,621 |

Sobre F₂, a nova redução usa a ordem dos triângulos para atribuir índices de linha de 32 bits. Adiciona colunas por XOR numa árvore de bits e guarda referências às colunas originais quando já têm um pivô livre. Para as colunas que sofreram redução, armazena apenas o suporte abaixo do pivô, em máscaras de oito linhas. O limite para esse armazenamento é o número de incidências na matriz original. Pedidos de representantes em H₁ e casos que excedem esse limite usam a redução implícita. Para H₂ terminal, o algoritmo reutiliza a ordem dos triângulos após remover os pivôs de H₁.

Todas as comparações mantiveram a mesma largura de índice nas duas revisões. Cada nuvem percorreu seis blocos com ordens alternadas entre os três processos, presos ao mesmo núcleo lógico de desempenho do Intel Core i9-13980HX. O menor lote durou 2,295 s. Os tempos incluem a construção de Alpha e a persistência até H₂ a partir dos pontos já carregados. A nuvem fina e o toro usaram limiares de diâmetro 0,30 e 0,44. O GUDHI usou precisão `safe`, com conversão dos extremos de raio para diâmetro. [Referência do GUDHI](https://gudhi.inria.fr/python/3.13.0/delaunay_complex_ref.html)

O novo caminho venceu 24 blocos contra a revisão anterior e 24 contra o GUDHI, de 24 em cada comparação. As revisões Julia produziram os mesmos graus, adjacências, extremos ordenados e localizações. A maior diferença absoluta nos extremos em relação ao GUDHI foi 3,61 × 10<sup>-11</sup>. O toro teve um intervalo essencial em H₁ nas três implementações.

No perfil isolado de 114.688 pontos, a montagem do índice de incidência passou de 0,437 para 0,669 s e a redução de H₁ caiu de 2,986 para 0,312 s. Esse perfil começa com o complexo e H₀ preparados. Na mesma nuvem, o fluxo completo passou de 798,4 para 725,7 MB alocados por chamada. As suítes de Alpha e símplices passaram 1.492 verificações em Julia 1.12.5 e 1.10.10. A suíte de backends rápidos passou 11.070 verificações em Julia 1.12.5.

Num piloto da ordenação isolada, uma variante por prefixos produziu a mesma ordem e passou de 156,1 para 44,6 ms por chamada, com alocações de 24,7 e 37,0 MB, respectivamente. Os lotes desse piloto duraram pelo menos 213 ms. [Amostras, sementes, assinaturas, perfis e testes](2026-11-30-alpha-ranked-h1-results.jsonl)

## Ordenação dos triângulos e decodificação de tetraedros em Alpha 3D

| Entrada | Índice Julia | Julia anterior | Julia atual | GUDHI 3.13.0 `safe` | IC 95% Julia atual/anterior | IC 95% Julia atual/GUDHI |
|---|---|---:|---:|---:|---:|---:|
| Uniforme, 114.688 pontos | `Int64` | 4,021 s | **3,868 s** | 8,006 s | 0,950–0,975 | 0,465–0,501 |
| Uniforme, 143.360 pontos | `Int128` | 6,362 s | **5,715 s** | 10,596 s | 0,846–0,910 | 0,493–0,549 |
| Grade anisotrópica, 147.456 pontos | `Int128` | 2,220 s | **1,977 s** | 8,832 s | 0,834–0,940 | 0,209–0,252 |
| Nuvem ondulada, 196.608 pontos | `Int128` | 7,142 s | **6,707 s** | 12,573 s | 0,899–0,952 | 0,522–0,561 |

Para ordenar as linhas de H₁, a implementação combina um prefixo monotônico do grau com a posição do triângulo em uma chave de 64 bits. Dentro de cada grupo de prefixos iguais, a ordenação compara os graus completos e mantém o desempate pelo identificador do simplex. Para decodificar tetraedros de índice largo, duas raízes quadradas aproximam o maior vértice e as comparações binomiais em `Int128` corrigem a estimativa. Os testes usam `BigInt` como referência junto aos limites.

No perfil de 143.360 pontos, só a mudança de ordenação levou a preparação da incidência de H₁ de 0,933 para 0,640 s. Só a decodificação por raízes levou a incidência dual de H₂ de 0,665 para 0,418 s. As quatro variantes produziram as mesmas incidências no perfil. Na comparação de ponta a ponta da mesma nuvem, as alocações gerenciadas passaram de 1.333,4 para 1.348,8 MB por chamada.

Os tempos incluem a construção de Alpha e a persistência até H₂ em F₂, com os processos aquecidos e os pontos carregados. A grade Julia usa `triangulation=:cartesian`. Cada conjunto percorreu as seis ordens dos três processos no mesmo núcleo lógico de desempenho, com ao menos 1,729 s cronometrados por bloco. Julia venceu 24 blocos contra a revisão anterior e 24 contra o GUDHI, de 24 em cada comparação. As revisões Julia produziram os mesmos graus, adjacências, extremos ordenados e localizações.

Em 196.608 pontos, o GUDHI `safe` omitiu um intervalo de H₂ com duração de 4,65 × 10<sup>-16</sup> em Julia. Uma execução de conferência com GUDHI `exact` recuperou esse intervalo com duração de 4,68 × 10<sup>-16</sup>. Nessa conferência, a maior diferença absoluta entre extremos Julia e GUDHI foi de 1,46 × 10<sup>-16</sup>. O benchmark com GUDHI `safe` aplicou aos três processos o mesmo corte de persistência de 10<sup>-13</sup>. As demais entradas usaram corte zero. [Precisão dos graus no GUDHI](https://gudhi.inria.fr/python/latest/delaunay_complex_user.html#remarks-about-the-alphacomplex-and-the-delaunaycechcomplex)

As suítes de Alpha e símplices passaram 1.521 verificações em Julia 1.12.5 e 1.10.10. A primeira execução ativou a checagem de limites. Um piloto isolado reutilizando o vetor de chaves reduziu as alocações da ordenação de 46,3 para 30,9 MB na nuvem uniforme de 143.360 pontos. Nesse piloto, as medianas foram 59,7 e 60,9 ms, com lotes de pelo menos 347 ms. [Amostras, versões, assinaturas e código de reprodução](2026-11-30-alpha-wide-ranks-results.jsonl)

Em um piloto separado com 114.688 pontos, DioDe 1.2.2 e Dionysus 2.2.3 levaram 7,15 s de mediana em três chamadas. A construção de Alpha levou 4,74 s e a redução com `clearing` levou 2,41 s. Os extremos coincidiram exatamente após arredondar os raios quadrados do Julia para `Float32` e suprimir os intervalos de duração zero dessa representação. [DioDe](https://github.com/mrzv/diode) · [API do Dionysus](https://mrzv.org/software/dionysus2/API.html)

## Persistência cúbica em volumes suaves de até 320³

| Volume Float64 | Julia anterior | Julia com redirecionamentos compactos | FlashCubical 0.1.0 | Alocações Julia anterior → compactado | IC 95% Julia compactado/anterior |
|---|---:|---:|---:|---:|---:|
| 256³ | 1,980 s | **1,936 s** | 2,301 s | 1.268,2 MB → 1.268,2 MB | 0,957–0,999 |
| 272³ | 2,024 s | **1,975 s** | 2,331 s | 1.599,7 MB → 1.439,6 MB | 0,914–1,024 |
| 288³ | 2,580 s | **2,427 s** | 2,954 s | 1.896,2 MB → 1.706,1 MB | 0,917–0,980 |
| 320³ | 3,547 s | **3,376 s** | 3,995 s | 2.651,1 MB → 2.390,2 MB | 0,911–0,974 |

Os quadrados usam três bits para a direção do par aparente. O novo formato usa um bit livre do vínculo para estender de 26 para 27 bits o identificador temporário de redirecionamento. Isso mantém os graus e os vínculos no mesmo vetor de palavras até 2²⁸ − 3 células no mapa. Em 320³, o mapa tem 260.917.119 células e a mudança evitou alocar 260,9 MB por chamada. O volume de 256³ serve de controle para o limite anterior de codificação. Em 272³, o intervalo de confiança pareado da latência entre revisões incluiu 1.

A primeira tabela usa seis blocos por volume, em um núcleo lógico de desempenho por comparação, com processos aquecidos e dados já carregados. O menor lote durou 1,835 s. Julia venceu o FlashCubical em 24 de 24 blocos. Os extremos em H₀–H₂ sobre F₂ foram idênticos aos do FlashCubical, com a mesma ordem e as mesmas localizações entre revisões Julia. Em 288³, outros cinco controles com limiares e cortes de persistência coincidiram com o oráculo do FlashCubical. [Artigo do FlashCubical](https://arxiv.org/abs/2606.04801)

### Buffer de contatos das florestas

| Volume Float64 | Julia com redirecionamentos compactos | Julia com buffer maior | FlashCubical 0.1.0 | IC 95% Julia buffer maior/compactado |
|---|---:|---:|---:|---:|
| 256³ | 1,953 s | **1,789 s** | — | 0,892–0,939 |
| 288³ | 2,353 s | **2,136 s** | 2,791 s | 0,898–0,939 |
| 320³ | 3,372 s | **3,246 s** | 4,023 s | 0,891–0,992 |

As florestas podem armazenar os contatos durante a contagem de graus e usá-los para montar os grupos ordenados. Em 288³, a floresta primal tinha 2.206.804 contatos e a dual 1.658.539. Aumentar o teto de 8 para 32 MiB permite conservar essas duas listas e evita a varredura adicional. A escolha continua condicionada ao número de raízes locais e à quantidade de graus. O agrupamento em duas varreduras atende aos casos que ultrapassam o buffer.

A segunda tabela compara os dois commits Julia na mesma máquina, com seis blocos por volume e lotes de ao menos 1,739 s. Em 288³, as alocações gerenciadas por chamada passaram de 1.706,1 para 1.745,8 MB. Em 320³, passaram de 2.390,2 para 2.464,7 MB. A redução completa e suas localizações coincidiram entre revisões. O perfil anterior de 288³ teve 6.021 de 15.418 amostras nas florestas e 3.962 na preparação dos ranks. A suíte direcionada de cúbica passou 2.179 verificações em Julia 1.10.10 e 1.12.5. Os testes do buffer passaram seis verificações em cada versão. A rodada em 1.12.5 ativou a checagem de limites. [Amostras, sementes, assinaturas, testes e perfil](2026-11-30-cubical-wide-redirects-results.jsonl)

## Redução cúbica esparsa em volumes de até 392³

| Volume Float64 | Julia anterior | Julia atual | FlashCubical 0.1.0 | IC 95% Julia atual/anterior | IC 95% Julia atual/FlashCubical |
|---|---:|---:|---:|---:|---:|
| 320³ | 3,395 s | 3,313 s | — | 0,964–0,989 | — |
| 336³ | 9,647 s | **3,802 s** | 4,335 s | 0,391–0,408 | 0,720–0,900 |
| 392³ | 14,653 s | **5,628 s** | 7,373 s | 0,377–0,391 | 0,686–0,770 |

A montagem de H₁ agora identifica as colunas antes de ordenar os quadrados, mesmo quando o limite teórico de linhas excede a capacidade do mapa de ranks. Um redirecionamento reaproveita dois bits do vínculo do quadrado e pode guardar um identificador temporário de 28 bits. Os graus ocupam 26 bits. Se a redução precisa de uma ordenação completa e os ranks resultantes ultrapassam o campo de 26 bits, o redutor separa os vínculos das arestas e dos quadrados, preservando os identificadores já escritos nos vértices e nas células de dimensão 3.

Em 392³, com 60.236.288 vértices, o caminho esparso reteve 485.362 das 120.011.585 linhas de quadrados possíveis, a partir de 472.791 colunas. No perfil da revisão anterior, a ordenação geral e a projeção completa responderam por 19.853 e 29.803 das 80.273 amostras, respectivamente. As alocações gerenciadas por chamada em 392³ passaram de 4.665,5 para 4.275,7 MB. Os picos residentes medianos dos processos, incluindo aquecimento, foram 7,49 GiB na revisão anterior, 7,49 GiB na atual e 6,22 GiB no FlashCubical.

Cada comparação usou seis blocos em um núcleo lógico de desempenho, com dados já carregados e processos aquecidos. Os tempos incluem a persistência de H₀ a H₂ sobre F₂. O menor bloco durou 3,181 s. Em 320³, o caminho com ranks compactados já existia e o volume serve de controle. A razão mediana pareada entre as revisões foi 0,985. Julia venceu 12 dos 12 blocos contra a revisão anterior e 12 dos 12 contra o FlashCubical em 336³ e 392³. [Algoritmo do FlashCubical](https://arxiv.org/abs/2606.04801)

Os extremos coincidiram com o FlashCubical nas duas escalas maiores. As revisões Julia também produziram a mesma ordem e as mesmas localizações. Cinco controles em 336³, com limites de filtração e cortes de persistência diferentes, coincidiram com o oráculo do FlashCubical. Quatro controles em volumes de 65 × 67 × 69 forçaram a separação dos vínculos e reproduziram as assinaturas da revisão anterior, tanto para dados suaves quanto para ruído. A suíte direcionada passou 2.187 verificações em Julia 1.10.10 e 1.12.5, com checagem de limites nesta última. [Amostras, sementes, assinaturas, testes e perfil](2026-11-30-cubical-large-projection-results.jsonl)

## Reuso da memória do mapa cúbico durante a ordenação dos graus

| Volume Float64 | Julia anterior | Julia atual | FlashCubical 0.1.0 | Pico residente anterior → atual → FlashCubical |
|---|---:|---:|---:|---:|
| Uniforme, 216³ | 8,560 s | 8,234 s | 10,048 s | 2,04 GiB → 2,10 GiB → 1,35 GiB |
| Suave, 392³ | 5,693 s | 5,432 s | 7,404 s | 7,51 GiB → 4,67 GiB → 6,22 GiB |

Na ordenação por prefixos, um trecho inicial do mapa cúbico guarda uma chave temporária de 64 bits por vértice. A expansão do mapa para a redução sobrescreve esse trecho. Os ranks retornados e sua tabela de graus têm armazenamento próprio. Em 392³, o reuso reduziu as alocações gerenciadas de 4.275,7 para 3.793,8 MB por chamada. Em 216³ uniforme, passaram de 1.845,1 para 1.764,5 MB.

A tabela usa seis blocos por volume, em um núcleo lógico de desempenho, com os dados já carregados. O menor bloco durou 5,314 s. Os picos residentes dos processos incluem aquecimento e verificação. Em 392³, a razão pareada dos tempos entre as duas revisões foi 0,961, com IC 95% de 0,944–0,972. Em 216³, foi 0,971, com IC 95% de 0,935–1,015. A versão atual venceu os 12 blocos contra o FlashCubical, seis em cada volume. [Algoritmo do FlashCubical](https://arxiv.org/abs/2606.04801)

Na ordenação isolada, uma distribuição inicial em 2.048 grupos seguida de duas passadas radix produziu os mesmos ranks e graus. Os ICs das razões de tempo incluíram 1 nas duas entradas. As medianas passaram de 1,638 para 1,678 s em 392³ e de 255 para 257 ms em 216³. O commit aplica o reuso da memória à ordenação radix existente.

No perfil de 216³ uniforme, 11.558 das 21.906 amostras passaram pela projeção ou redução em árvore de H₁.

Os extremos de H₀ a H₂ sobre F₂ coincidiram com o FlashCubical nas duas entradas. As revisões Julia também preservaram a ordem e as localizações. Cinco controles com limiares e cortes em 320³ coincidiram com o oráculo do FlashCubical. As suítes direcionadas passaram 2.191 verificações em Julia 1.10.10 e 1.12.5, com checagem de limites nesta última. Os três controles em 1.10.10 com mais de um milhão de vértices verificaram também o caminho público, incluindo o caso de prefixos concentrados. [Amostras, hashes, fontes e testes](2026-11-30-cubical-rank-workspace-results.jsonl)

## Pivôs livres na redução cúbica de H₁

Em 216³ com ruído uniforme, 2.746.160 de 5.764.021 colunas de H₁ (47,6%) encontram o primeiro pivô livre. O redutor ordena os índices de até quatro quadrados incidentes, cancela os índices repetidos em F₂ e registra o suporte curto diretamente quando o primeiro pivô está livre. Se o pivô já estiver ocupado, a eliminação prossegue na árvore de bits.

Medianas da API pública de H₀ a H₂ em Float64, com os dados residentes e um núcleo de desempenho por medição no i9-13980HX. Foram seis blocos contrabalançados por cenário. A chamada mais curta da tabela levou 3,618 s. O FlashCubical 0.1.0 usa a API Python. [FlashCubical](https://arxiv.org/abs/2606.04801)

| Volume | Julia anterior | Julia com pivôs livres | FlashCubical |
| --- | ---: | ---: | ---: |
| Uniforme, 216³ | 8,964 s | 8,918 s | — |
| Uniforme, 240³ | 14,284 s | 13,726 s | 17,099 s |
| Suave, 336³ | 3,809 s | 3,726 s | — |

Em 240³, o Julia com pivôs livres venceu os seis blocos contra o FlashCubical. A razão pareada dos tempos foi 0,820, com intervalo de bootstrap de 95% de 0,784–0,843. Contra a revisão anterior, a razão foi 0,956 em 240³ (IC 0,925–1,006), 0,976 em 216³ (IC 0,966–1,006) e 0,977 no volume suave (IC 0,962–1,008). A etapa isolada de projeção e redução de H₁ em 216³ passou de 6,472 s para 6,221 s, com razão pareada de 0,953 (IC 0,921–0,994).

Em 240³, as alocações Julia por chamada passaram de 2.677,4 MB para 2.629,5 MB. O pico residente dos processos, que inclui o aquecimento e a validação, foi de 2,56 GiB na versão anterior, 2,64 GiB com pivôs livres e 1,83 GiB no FlashCubical. A decodificação de coordenadas com recíprocos, testada separadamente em 216³, apresentou razão pareada de 1,027 (IC 0,957–1,054).

Os extremos dos 5.064.351 intervalos de 240³ coincidiram com o FlashCubical. As revisões Julia também produziram a mesma ordem de intervalos e as mesmas localizações nos três volumes. Os testes cúbicos passaram 6.011 verificações em cada versão de Julia (1.10.10 e 1.12.5). O novo teste de regressão cobre cancelamentos em F₂ com pivôs livres e ocupados. [Amostras, fontes, hashes e testes](2026-11-30-cubical-initial-pivots-results.jsonl)

## Cofacetas compactas em Rips até H₃ com 2.048 vértices

Para grafos colapsados com 1.025 a 2.048 vértices e índices de 64 ou 128 bits, a redução pode construir as vizinhanças compactas a partir das arestas armazenadas. O limiar nessa faixa é de 16 entradas CSC por vértice. O mesmo índice serve à enumeração de cofacetas nas dimensões intermediárias e à detecção de pares aparentes na dimensão terminal. A escolha ocorre depois do colapso adaptativo.

Os tempos incluem a persistência exata de H₀ a H₃ sobre F₂ a partir da mesma matriz de distâncias Float32 já carregada. Julia inclui o colapso adaptativo com `passes=:auto`. Cada comparação percorreu as seis ordens dos três processos, todos presos ao mesmo núcleo lógico de desempenho. O lote mais curto das comparações entre pacotes durou 2,356 s. [Perseus 6.1.0](https://github.com/viditnanda/perseus) · [giotto-ph 0.2.4](https://arxiv.org/abs/2107.05412)

| Entrada | Julia anterior | Julia otimizado | Perseus | IC 95% atual/anterior | IC 95% atual/Perseus |
| --- | ---: | ---: | ---: | ---: | ---: |
| S³, 1.152 pontos | 0,744 s | 0,590 s | 1,066 s | 0,770–0,818 | 0,541–0,561 |
| Elipsoide, 1.280 pontos | 0,405 s | 0,341 s | 0,687 s | 0,816–0,899 | 0,493–0,522 |
| S³, 1.536 pontos | 0,822 s | 0,712 s | 1,370 s | 0,837–0,888 | 0,514–0,531 |
| Elipsoide, 1.792 pontos | 0,769 s | 0,686 s | 1,349 s | 0,853–0,909 | 0,470–0,510 |
| Elipsoide, 2.048 pontos | 0,644 s | 0,609 s | 1,253 s | 0,911–0,965 | 0,472–0,504 |

Julia venceu 30 de 30 blocos contra a revisão anterior e 30 de 30 contra o Perseus. No elipsoide de 2.048 pontos, as alocações gerenciadas por chamada passaram de 87,6 para 85,0 MB. Na segunda rodada do elipsoide de 1.280 pontos, Julia levou 0,320 s ante 10,291 s do giotto-ph com colapso e venceu os seis blocos. A razão pareada foi 0,031 (IC 0,030–0,032). O ensaio exploratório do giotto-ph com colapso desativado foi interrompido depois de 132 s de processo, durante o aquecimento.

Os barcodes coincidiram exatamente, incluindo 3.661 intervalos no maior elipsoide. As duas revisões Julia também preservaram os grafos colapsados ponderados e as localizações ordenadas. Os testes passaram 14.940 verificações de backends rápidos com checagem de limites em Julia 1.12.5 e 679 verificações direcionadas em Julia 1.10.10. No perfil isolado do colapso de 1.792 pontos, a busca pelo grau para onde deslocar a aresta apareceu em 3.188 de 7.153 amostras. Retirar a verificação inicial por palavras da vizinhança levou o colapso de 0,506 s para 0,608 s, com o mesmo grafo colapsado. [Amostras, hashes, perfis e testes](2026-11-30-rips-wide-cofacets-results.jsonl)

## Vizinhanças compactas limitadas pelo tamanho dos graus em Rips

A redução pode reutilizar as vizinhanças compactas do grafo colapsado acima de 2.048 vértices quando a matriz densa de graus cabe em 32 MiB e o grafo atende ao limiar de densidade. O limite corresponde ao tamanho anterior de uma matriz Float64 com 2.048 vértices. A escolha ocorre após o colapso adaptativo.

Os tempos incluem colapso e persistência de H₀ a H₃ sobre F₂ a partir das mesmas matrizes Float32 carregadas. Cada comparação percorreu as seis ordens dos três processos no mesmo núcleo lógico. O menor lote entre os concorrentes durou 2,924 s. O tda em Rust usou colapso e remoção de vértices dominados, com a aproximação desativada. [Perseus](https://github.com/viditnanda/perseus) · [tda](https://pypi.org/project/tda/0.4.0/)

| Entrada | Julia anterior | Julia com limite por bytes | Concorrente | IC 95% atual/anterior | IC 95% atual/concorrente |
| --- | ---: | ---: | ---: | ---: | ---: |
| S³, 2.176 pontos | 1,164 s | 1,071 s | Perseus 6.1.0, 2,140 s | 0,877–0,934 | 0,494–0,504 |
| Elipsoide, 2.560 pontos | 1,140 s | 1,122 s | Perseus 6.1.0, 2,150 s | 0,952–0,991 | 0,513–0,523 |
| Elipsoide, 2.560 pontos | 1,127 s | 1,139 s | tda 0.4.0, 6,207 s | 0,960–1,012 | 0,166–0,186 |

O Julia venceu os 18 blocos contra os concorrentes. Os extremos dos 4.550 intervalos do maior elipsoide coincidiram nos três pacotes. As revisões Julia preservaram os grafos ponderados e as localizações ordenadas. No ensaio com o tda, o intervalo da comparação entre as versões Julia incluiu 1.

Com o grafo já montado, a redução no elipsoide de 2.560 pontos passou de 0,148 s para 0,113 s (IC da razão 0,762–0,867). Em S³, passou de 0,318 s para 0,224 s (IC 0,686–0,723). Nas rodadas com o Perseus, as alocações Julia por chamada em S³ passaram de 132,2 para 115,0 MB. No elipsoide, passaram de 111,4 para 119,0 MB.

No elipsoide de 1.792 pontos, 172.455 de 326.676 deslocamentos pararam no primeiro grau testado. Carregar o vizinho que invalidou a testemunha anterior preservou o grafo, mas elevou a razão pareada do cálculo completo para 1,037 em 2.560 pontos (IC 1,008–1,095). Essa variante ficou registrada entre os experimentos. Os testes da mudança por bytes passaram 765 verificações em Julia 1.12.5 com checagem de limites e 765 em Julia 1.10.10. [Deslocamento de arestas](https://doi.org/10.4230/LIPIcs.SoCG.2022.44) · [Amostras, variantes, hashes e testes](2026-11-30-rips-cofacet-footprint-results.jsonl)

## Persistência zigzag em lote até 180.012 eventos

Vetores de eventos sem representantes usam uma filtragem cônica. Cada inserção possui uma ocorrência própria da célula e a redução ordinária sobre F₂ converte os pares em intervalos zigzag. A rotina trata o complexo inicial e os intervalos censurados no fim do fluxo. Iteradores, o estado online e pedidos de representantes usam o algoritmo incremental. [Dey e Hou, Fast Computation of Zigzag Persistence](https://doi.org/10.4230/LIPIcs.ESA.2022.43)

Julia 1.12.5 e Dionysus 2.2.3 usaram o mesmo núcleo lógico e a mesma sequência de eventos. Os dois caminhos em lote incluem a montagem do cone, a redução e a recuperação dos intervalos. O Dionysus recebeu a filtragem e as listas de tempos preparadas. Cada comparação teve seis blocos alternados e o lote mais curto durou 2,399 s. [FastZigzag no Dionysus](https://www.mrzv.org/software/dionysus2/tutorial/fast-zigzag-apex.html)

| Entrada | Eventos | Julia anterior | Julia em lote | Dionysus FastZigzag | IC 95% Julia/Dionysus |
| --- | ---: | ---: | ---: | ---: | ---: |
| Anel com 4.096 vértices | 19.981 | — | 0,139 s | 0,506 s | 0,266–0,319 |
| Toro 40 × 44 | 24.132 | 3,719 s | 6,46 ms | 27,26 ms | 0,228–0,248 |
| Toro 92 × 88 | 180.012 | — | 0,083 s | 0,319 s | 0,249–0,265 |

O TDARipserer venceu os 18 blocos contra o modo FastZigzag do Dionysus. Os extremos coincidiram, incluindo os 94.065 intervalos do maior toro. No toro de 24.132 eventos, as alocações gerenciadas por chamada passaram de 11.028,3 para 12,4 MB. Em 180.012 eventos, evitar materializar a coleção de facetas e reservar os vetores de incidência levou a versão em lote de 0,251 s para 0,083 s e de 179,5 para 81,7 MB alocados por chamada.

Os benchmarks foram executados um por vez, com limite de 4 GiB por grupo de processos e sem swap. O maior pico de um grupo foi de 1,28 GiB. A suíte direcionada passou 4.264 verificações em Julia 1.12.5 com checagem de limites e 4.237 em Julia 1.10.10. Outras 640 comparações confrontaram a redução em lote com o modo incremental nos graus de H₀ a H₄. [Amostras, hashes, testes e limites de memória](2026-11-30-zigzag-batch-results.jsonl)

## Persistência zigzag em grafos com florestas dinâmicas

Na redução cônica de um grafo, as colunas de dimensão dois mantêm uma floresta geradora mínima pela ordem original de inserção das arestas. Quando uma coluna fecha um ciclo, o pivô é a maior aresta do ciclo. Uma árvore link-cut encontra essa aresta ao longo do caminho sem materializar a cadeia inteira. Uma varredura de união e busca reduz as colunas de dimensão um. O espaço de trabalho do caminho em lote para grafos é linear no tamanho do complexo inicial mais o número de eventos, incluindo as cópias do cone. [Sleator e Tarjan, árvores dinâmicas](https://www.cs.cmu.edu/~sleator/papers/dynamic-trees.pdf) · [Dey, Hou e Parsa, persistência em grafos](https://arxiv.org/abs/2302.12796)

Os tempos incluem a montagem do cone, a redução em F₂ e a recuperação dos diagramas. Julia e Dionysus 2.2.3 usaram um núcleo lógico com os dados já carregados. O Dionysus recebeu a filtragem e os tempos por célula preparados. Cada cenário teve seis blocos contrabalançados, com pelo menos 2,189 s por lote. [FastZigzag no Dionysus](https://www.mrzv.org/software/dionysus2/tutorial/fast-zigzag-apex.html)

| Entrada | Eventos | Julia anterior | Julia com floresta | Dionysus FastZigzag | IC 95% Julia/Dionysus |
| --- | ---: | ---: | ---: | ---: | ---: |
| Anel de 4.096 vértices | 19.981 | 138,4 ms | 11,1 ms | 0,517 s | 0,021–0,023 |
| Anel de 8.192 vértices | 54.279 | — | 35,9 ms | 3,694 s | 0,0096–0,0103 |
| Grafo em escada de 12.288 vértices | 70.719 | — | 48,9 ms | 2,078 s | 0,022–0,025 |

Julia venceu 18 de 18 blocos contra o Dionysus, com os mesmos extremos de todos os intervalos. No anel de 4.096 vértices, as alocações gerenciadas por chamada passaram de 204,2 para 10,8 MB. O anel de 22.000 vértices teve 145.053 eventos, levou 121,7 ms por chamada e atingiu 0,48 GiB de pico no grupo. Seus 72.527 intervalos coincidiram com uma referência independente que calcula os extremos a partir das mudanças de conectividade no anel.

No toro de 180.012 eventos, usar a união e busca na última etapa da redução geral levou de 86,1 ms para 84,9 ms. O intervalo de 95% da razão pareada (0,951–1,043) inclui 1. Os testes passaram 4.303 verificações com checagem de limites em Julia 1.12.5 e 4.276 em Julia 1.10.10. Outras 576 comparações de grafos com vértices e arestas reinseridos conferiram o resultado contra o modo incremental. As medições rodaram um benchmark por vez, com teto de 4 GiB por grupo e sem swap. O maior pico foi de 2,81 GiB. [Amostras, referências independentes, hashes e limites de memória](2026-11-30-zigzag-forest-results.jsonl)

## Wasserstein W₂ exato com intervalos repetidos

O commit `1d0dd72` reúne os intervalos com os mesmos extremos em cada diagrama. A multiplicidade de cada ponto vira uma oferta ou demanda inteira. Uma origem e um destino adicionais representam a diagonal. Os caminhos residuais podem remanejar unidades já atribuídas. O fluxo ótimo é expandido nos índices originais para entregar o emparelhamento completo. O caminho agrupado é selecionado quando a matriz de custos fica suficientemente menor.

| Entrada | Julia anterior | Julia agrupado | GUDHI + POT | Menor lote | IC 95% Julia/GUDHI |
|---|---:|---:|---:|---:|---:|
| Sintético, 3.072 × 3.584 intervalos | 48,57 ms | **2,05 ms** | 752,90 ms | 3,252 s | 0,0027–0,0028 |
| H₁ de dois recortes de Bonsai quantizados, 2.087 × 525 intervalos | 1,793 ms | **0,175 ms** | 56,633 ms | 3,596 s | 0,0031–0,0032 |

Julia venceu 12 dos 12 blocos contra GUDHI 3.13.0 + POT 0.9.6.post1 com norma euclidiana, o mesmo custo ótimo e cobertura completa dos índices. No conjunto sintético, as alocações gerenciadas por chamada passaram de 15,25 para 0,56 MB. No controle com 1.024 pontos distintos de cada lado, a mediana passou de 51,74 ms para 50,99 ms e o intervalo da razão pareada foi de 0,965 a 1,003. [API de matching do GUDHI](https://gudhi.inria.fr/python/latest/wasserstein_distance_user.html)

No teste de 100.000 × 120.000 intervalos, cada diagrama tinha 89 pares de extremos distintos. A mediana foi de 31,12 ms com pico de 0,40 GiB no grupo. O simplex de redes do POT sobre os pontos ponderados confirmou o custo ótimo. A matriz expandida teria 96 GB só de custos. Todos os lotes tiveram pelo menos 3,252 s. O maior pico entre os grupos de benchmark foi de 1,23 GiB com teto de 4 GiB, sem swap e sem eventos de OOM.

Os testes do pacote passaram 1.536 verificações em Julia 1.12.5. A etapa do Aqua foi repetida com precompilação habilitada e uma tarefa de compilação. O teste de documentação pulou os doctests. A suíte de matching passou 404 em Julia 1.12.5 e 404 em 1.10.10 com checagem de limites. Outras 1.600 comparações verificaram os fluxos ou a cobertura de índices e o custo de diagramas com repetições contra referências expandidas. [Amostras, receitas, hashes e testes](2026-11-30-wasserstein-multiplicity-results.jsonl)

## Varredura primal antes da dual em imagens 2D

O commit `29dbc78` calcula primeiro as fusões de componentes conexas. Quando o link inferior tem `c ≥ 2` componentes, a característica de Euler determina `c − 1` uniões entre os dois grafos. O número de uniões que sobra permite pular o vértice ou encerrar a varredura dual quando ela já realizou todas as fusões necessárias. No ruído 2.048², o número de vértices com atividade dual passou de 1.137.485 para 438.257, uma redução de 61,5%. No caminho com registros compactos e corte zero, a contagem de raízes e o número de fusões permitem reservar os vetores de intervalos.

| Entrada | Julia anterior | Julia otimizado | FlashCubical 0.1.0 | IC 95% atual/anterior | IC 95% Julia/FlashCubical |
|---|---:|---:|---:|---:|---:|
| Ruído uniforme, 2.048² | 454,7 ms | 407,6 ms | 452,6 ms | 0,868–0,925 | 0,888–0,949 |
| Ruído uniforme, 3.072² | — | 1,174 s | 1,115 s | — | 0,995–1,091 |
| Lena, 2.048² | 82,4 ms | 82,6 ms | 176,8 ms | 0,975–1,013 | 0,454–0,482 |

As medianas medem a API pública em dados Float64 já carregados, de H₀ a H₁, em um núcleo lógico. Os menores lotes duraram 3,742 s. Julia terminou primeiro em 13 dos 18 blocos contra FlashCubical. No ruído 2.048², as alocações gerenciadas por chamada passaram de 236,2 para 202,3 MB. O pico residente individual nessa entrada foi de 1,21 GiB no Julia otimizado e de 0,23 GiB no FlashCubical. [FlashCubical](https://arxiv.org/abs/2606.04801)

Os extremos coincidiram com FlashCubical nas três entradas, incluindo os 2.934.005 intervalos de 3.072². A ordem e as localizações de nascimento e morte coincidiram entre as revisões Julia, com a versão anterior conferida em um grupo separado na maior imagem. O maior pico da rodada, incluindo testes e pilotos, foi de 1,91 GiB. O limite de cada grupo foi de 4 GiB, sem swap e com zero eventos de OOM.

Um ensaio de cache de até 160 MiB em 3.072² reduziu as alocações gerenciadas de 615,8 para 455,4 MB por chamada. O pico residente individual passou de 1,69 para 1,85 GiB. A mediana do ensaio foi de 1,050 s contra 1,066 s no FlashCubical, com IC de 95% da razão pareada de 0,969 a 1,004. A revisão integrada usa um teto de cache de 72 MiB.

Passaram 6.011 verificações cúbicas em Julia 1.12.5 e 6.011 em Julia 1.10.10, ambas com checagem de limites. Outras 384 comparações verificaram extremos e localizações com a mesma filtração usando limiares, cortes e empates diferentes. [Amostras, variantes, receitas e verificações](2026-11-30-cubical-primal-budget-results.jsonl)

## Vínculos duais compactos e ordenação radix em imagens 2D

O commit `be65cc8` guarda em cada raiz dual o índice do vértice que fornece o grau do quadrado. A varredura primal compacta a lista de eventos que o dual ainda precisa visitar. Os buffers que cabem no cache são reaproveitados até o teto de 72 MiB. Na ordenação, três passadas radix estáveis agrupam os prefixos de grau e os empates são resolvidos pela ordem exata. As durações alimentam as chaves diretamente.

| Entrada | Julia anterior | Julia otimizado | FlashCubical 0.1.0 | IC 95% atual/anterior | IC 95% Julia/FlashCubical |
|---|---:|---:|---:|---:|---:|
| Ruído uniforme, 3.072² | 1,181 s | 1,049 s | 1,128 s | 0,876–0,921 | 0,916–0,955 |
| Ruído uniforme, 3.584² | — | 1,418 s | 1,467 s | — | 0,956–0,981 |
| Lena, 2.048² | 75,5 ms | 75,0 ms | 157,3 ms | 0,982–0,996 | 0,475–0,480 |

As medianas medem a persistência exata de H₀ a H₁ em um núcleo, com imagens Float64 já carregadas. Julia terminou primeiro em 18 dos 18 blocos contra FlashCubical. Os menores lotes comparativos duraram 3,358 s. Em 3.072², as alocações Julia por chamada passaram de 615,8 para 469,7 MB. O pico residente individual passou de 1,69 para 1,66 GiB, ante 0,43 GiB do FlashCubical. [FlashCubical](https://arxiv.org/abs/2606.04801)

Na comparação pareada em 3.072², Julia levou 1,037 s ante 3,462 s do phlite-images 0.2.0 e terminou primeiro nos seis blocos. O IC 95% da razão Julia/phlite-images foi de 0,282–0,309. O adaptador mede os extremos finitos e essenciais materializados em Python. O pico residente do phlite-images foi de 1,13 GiB. [API do phlite-images](https://pypi.org/project/phlite-images/0.2.0/)

Julia e FlashCubical devolveram os mesmos extremos nas três imagens, incluindo os 3.997.256 intervalos de 3.584². O phlite-images também coincidiu em 3.072². As revisões Julia concordaram na ordem e nas localizações, com uma conferência separada da revisão anterior em 3.584². O maior pico de um grupo foi de 2,60 GiB com limite de 4 GiB, swap desativado e zero eventos de OOM.

Passaram 6.016 verificações cúbicas em Julia 1.12.5 com dois trabalhadores e 6.016 em Julia 1.10.10, ambas com checagem de limites. Foram conferidos mais 384 casos com empates, cortes e limiares. [Amostras, variantes, receitas e verificações](2026-11-30-cubical-compact-dual-results.jsonl)

## Localizações compactas nos intervalos cúbicos 2D

Os commits `a04e001` e `2767625` guardam em um código de 64 bits os índices dos dois vértices, a largura da imagem, o eixo e o indicador de morte finita. O acesso às células reconstrói os mesmos objetos `Cube`. Nascimento e morte permanecem nos campos numéricos do intervalo. O formato compacto atende às imagens de até 16.777.216 vértices e largura de até 8.192. A entrada do vetor continua ocupando 24 bytes no processo x86-64.

| Operação | Julia anterior | Julia otimizado | FlashCubical 0.1.0 | IC 95% atual/anterior | IC 95% Julia/FlashCubical |
|---|---:|---:|---:|---:|---:|
| Ruído uniforme, 3.072² | 967,8 ms | 851,2 ms | 1,039 s | 0,852–0,942 | 0,807–0,840 |
| Ruído uniforme, 4.096² | — | 1,714 s | 2,055 s | — | 0,820–0,850 |
| Lena, 2.048² | 78,6 ms | 78,6 ms | 164,5 ms | 0,993–1,006 | 0,464–0,493 |
| Ruído 3.072², criação e leitura das células | 3,808 s | 3,559 s | — | 0,864–0,989 | — |

As medianas medem o cálculo exato de H₀ e H₁ em Float64, em um núcleo e com as imagens já carregadas. Julia terminou primeiro em 18 dos 18 blocos contra FlashCubical. O menor lote comparativo durou 3,424 s. Na criação em 3.072², as alocações gerenciadas por chamada caíram de 469,7 para 375,8 MB e o pico residente individual passou de 1,76 para 1,31 GiB. [FlashCubical](https://arxiv.org/abs/2606.04801)

Na criação seguida da leitura de todas as células, o pico residente individual passou de 1,42 para 1,25 GiB e as alocações acumuladas passaram de 1580,4 para 1674,3 MB por chamada. A leitura materializa os metadados solicitados por cada acesso.

Julia e FlashCubical devolveram os mesmos extremos nas três imagens. Na maior, as duas revisões Julia também devolveram os mesmos 5.219.301 intervalos na mesma ordem e com as mesmas localizações. O maior pico de um grupo foi de 2,59 GiB. Cada grupo teve teto de 4 GiB, swap desativado e zero eventos de OOM.

Passaram 6.030 verificações cúbicas em Julia 1.12.5 com dois trabalhadores e 6.030 em Julia 1.10.10. As duas suítes fizeram checagem de limites. Outras 384 comparações conferiram cortes, limiares e empates. Passaram também 1.536 verificações no TDAPersistenceDiagrams em Julia 1.12.5. A configuração desse pacote pulou os doctests. Foram lidos diagramas serializados pela revisão anterior, e o TDARipserer atualizado foi testado com a revisão anterior do TDAPersistenceDiagrams. [Amostras, receitas e verificações](2026-11-30-cubical-packed-location-results.jsonl)

## Localizações compactas nos intervalos cúbicos 3D

Os intervalos obtidos pelo backend de ranks guardam as coordenadas das duas células em 64 bits. O código usa dez bits por coordenada na grade duplicada e reserva a posição zero para mortes infinitas. A representação se aplica a grades de até 512 vértices por eixo com graus Float32 ou Float64. O acesso às localizações reconstrói as células com os graus originais.

| Piloto em volume uniforme de 216³ | Tempo por chamada | Alocações por chamada | Pico RSS do processo |
|---|---:|---:|---:|
| Julia anterior | 8,589 s | 1.764,5 MB | 2,06 GiB |
| Julia com localizações compactas | 8,611–8,883 s | 1.587,4 MB | 1,82 GiB |
| FlashCubical 0.1.0 | 11,134–11,173 s | — | 1,35 GiB |

O piloto mediu H₀ a H₂ em Float64 no mesmo núcleo, sobre 10.077.696 vértices. A referência Julia foi medida uma vez em um grupo separado. A versão compacta e o FlashCubical foram medidos em dois blocos com ordem alternada. A amostragem permite registrar a redução de 177,1 MB nas alocações por chamada. A diferença de tempo entre as revisões Julia continua inconclusiva.

As três implementações devolveram os mesmos extremos dos 3.689.584 intervalos. As revisões Julia também coincidiram na ordem e nas localizações. O maior pico do grupo foi de 2,40 GiB, com teto de 4 GiB, swap desativado e zero eventos de OOM. [Amostras do piloto, hashes e comandos](2026-11-30-cubical-volume-locations-pilot.jsonl)

Passaram 189 verificações direcionadas em Julia 1.12.5 e as mesmas verificações em Julia 1.10.10, ambas com checagem de limites. Os testes rodaram em grupos separados com teto de 1 GiB e atingiram pico de 0,67 GiB. A série de volumes maiores ficou suspensa após o aviso de falta de RAM no computador.

O lançador de benchmarks agora verifica um teto padrão de 2 GiB para a árvore inteira, exige 12 GiB de RAM disponível e limita a execução a um grupo por vez. O mesmo grupo abrange a geração dos dados e a comparação dos resultados quando a receita inteira passa pelo lançador. [Lançador e instruções](../../benchmarks/performance/README.md)

## Ordenação radix dos intervalos cúbicos 3D

Para vetores com pelo menos 65.536 pares e dentro da capacidade dos deslocamentos Int32, o backend por ranks monta chaves de 64 bits com um prefixo monotônico da duração em Float64 e o índice original do par. As passadas estáveis por radix ordenam os prefixos. Empates no prefixo são resolvidos pela duração completa e pela posição original do par. A duração é calculada a partir dos graus já disponíveis, o que evita um vetor separado de durações no caminho radix.

| Ordenação de H₀ a H₂ | Pares | Julia anterior | Com radix | Alocações por chamada | IC 95% atual/anterior |
|---|---:|---:|---:|---:|---:|
| Uniforme Float64, 96³ | 321.394 | 13,07 ms | 4,69 ms | 7,71 → 5,44 MB | 0,358–0,368 |
| Float32 com empates, 78 × 94 × 82 | 217.824 | 6,27 ms | 2,89 ms | 5,23 → 3,70 MB | 0,451–0,465 |
| Pares uniformes expandidos | 2.571.152 | 132,24 ms | 89,82 ms | 61,71 → 41,58 MB | 0,672–0,683 |

As medianas cobrem a ordenação de registros já reduzidos, com um núcleo e seis blocos de ordem alternada por entrada. O menor bloco de ordenação durou 3,45 s. A entrada expandida repete os registros uniformes em oito faixas de graus. O radix venceu os 18 blocos e produziu exatamente a mesma ordem de índices que `sortperm`. [Amostras, código de verificação e hashes](2026-11-30-cubical-persistence-order-results.jsonl)

A etapa que ordena os pares e constrói os intervalos passou de 19,98 para 11,87 ms no uniforme e de 9,95 para 6,69 ms no volume com empates. Os intervalos pareados de 95% foram 0,586–0,598 e 0,633–0,690. O menor bloco de montagem durou 3,34 s. Os extremos, as células e os graus das células coincidiram em todas as posições nas duas entradas.

Passaram 192 verificações em Julia 1.12.5 e 192 em Julia 1.10.10, ambas com checagem de limites. Os testes cobrem o limiar de 65.536 registros, os empates e as durações infinitas por intervalos essenciais ou estouro aritmético. A extração dos pares, os benchmarks e os testes rodaram um grupo por vez, com teto de 1 GiB e swap desativado. O maior pico foi de 0,68 GiB e nenhum grupo registrou evento de OOM.

## Tabela gaussiana para imagens de persistência em grades inteiras

Em grades inteiras com muitos pontos inteiros, a imagem de persistência reaproveita a gaussiana pela distância ao quadrado. Cada eixo converte as distâncias para índices uma vez por intervalo. A cauda da tabela representa os valores que já arredondam para zero em Float64. O peso, a média dos quatro vértices e a ordem de soma dos intervalos são mantidos. Os valores da tabela ocupam menos de 1 MiB. Pontos de coordenadas fracionárias usam a avaliação direta.

| Imagem de persistência | Julia anterior | Com tabela gaussiana | GUDHI 3.13.0 | IC 95% atual/anterior |
|---|---:|---:|---:|---:|
| H₁ do Bonsai 128³, 25.117 intervalos, 128² pixels | 468,65 ms | 157,61 ms | 4,528 s | 0,334–0,345 |
| Inteiro independente, 65.536 intervalos, 128² pixels | 252,41 ms | 99,06 ms | — | 0,393–0,426 |
| Controle contínuo, 4.096 intervalos, 64² pixels | 65,08 ms | 64,28 ms | 155,07 ms | 0,974–1,001 |

As medianas usam seis blocos contrabalançados por entrada, em um núcleo. O menor bloco durou 4,12 s. Cada imagem Julia coincidiu bit a bit com a versão anterior. As alocações gerenciadas por chamada passaram de 0,267 para 0,363 MB no Bonsai e de 0,267 para 0,650 MB na entrada inteira independente.

O GUDHI 3.13.0 usou lotes de 256 intervalos no Bonsai e 1.024 no controle. Os tempos incluem somar as imagens dos vértices e obter a média nos quatro vértices de cada pixel. Essa divisão limita os tensores que a API usa para avaliar as gaussianas de cada lote. As diferenças absolutas máximas foram 5,6 × 10⁻¹⁴ e 6,8 × 10⁻¹³, respectivamente. [Implementação do GUDHI](https://gudhi.inria.fr/python/latest/_modules/gudhi/representations/vector_methods.html#PersistenceImage)

Passaram 61 verificações de imagens em Julia 1.12.5 e 61 em Julia 1.10.10, 160 comparações aleatórias com o caminho genérico e 176 verificações do vetorizador MLJ. Cada execução teve teto de 1 GiB e swap desativado. O maior pico foi de 0,68 GiB na extração dos intervalos do Bonsai, e o maior pico entre os grupos de benchmark foi de 0,53 GiB. Nenhum grupo registrou OOM. [Resultados, código de verificação e hashes](2026-11-30-persistence-image-integer-grid-results.jsonl)

## Alpha cartesiano com espaçamentos variáveis em 3D

`triangulation=:cartesian` atende grades completas com espaçamentos constantes decimais ou variáveis por eixo. Na triangulação de Freudenthal, cada simplex contém os extremos de uma diagonal de sua menor face retangular. A esfera com essa diagonal como diâmetro é vazia porque os níveis da grade são adjacentes. Os graus usam os espaçamentos daquela face. A certificação da grade diádica agora verifica os eixos ordenados e reaproveita as oito combinações de graus desse caso. [Triangulação de Freudenthal](https://www.geometrie.tugraz.at/kerber/kerber_papers/ek_dccsr_11.pdf)

| Grade embaralhada | Intervalos | Julia cartesiano | Julia Qhull | GUDHI 3.13.0 `safe` |
|---|---:|---:|---:|---:|
| Espaçamento fixo fora das potências de dois, 29.400 pontos | 111.953 | **0,265 s** | 1,507 s | 1,221 s |
| Espaçamentos decimais variáveis, 50.184 pontos | 192.659 | **0,432 s** | — | 8,250 s |

Os tempos incluem construir a filtração e calcular H₀ a H₂ em F₂ a partir dos pontos já carregados. O corte de persistência foi 10⁻¹⁰ na escala de diâmetro. Cada implementação teve seis blocos próprios, com pelo menos 4,37 s por bloco na rodada. As duas variantes Julia na tabela usaram `--heap-size-hint=700M`. Os extremos coincidiram exatamente na primeira grade, e a diferença máxima em relação ao GUDHI na segunda foi 1,73 × 10⁻¹⁴. [Precisão de Alpha no GUDHI](https://gudhi.inria.fr/python/latest/delaunay_complex_user.html#remarks-about-the-alphacomplex-and-the-delaunaycechcomplex)

Com `--heap-size-hint=480M`, as medianas do caminho cartesiano foram 0,999 s e 1,548 s nas grades de 29.400 e 50.184 pontos. Na primeira, Qhull levou 2,477 s com o mesmo ajuste. O controle diádico de 25.984 pontos passou de 0,753 para 0,757 s, com graus, adjacência e intervalos localizados idênticos entre revisões.

Passaram 249 verificações de Alpha em cada versão, Julia 1.12.5 e 1.10.10, com checagem de limites. Outras 379.080 verificações em 120 grades compararam os graus com `BigFloat` e conferiram a ordem das faces, inclusive em escalas que produziriam estouro ou subfluxo no quadrado da distância.

O cgroup encerrou uma tentativa inicial com Julia e GUDHI residentes juntos ao atingir o teto de 1 GiB. Todas as medições da tabela e os controles finais foram feitos com um processo de cálculo por grupo, com teto de 1 GiB e swap desativado. O maior pico entre os grupos de benchmark foi de 0,67 GiB. Incluindo os testes, foi de 0,71 GiB. Os grupos das medições finais tiveram zero eventos de OOM. [Dados brutos, limites, testes e hashes](2026-11-30-alpha-rectilinear-results.jsonl)

## Alocações e coleta de lixo na redução de Alpha

Na grade decimal de 50.184 pontos, o perfil por etapas atribuiu 46,53 MB à preparação das incidências de H₁ e 41,17 MB à redução. Copiar os triângulos que seguem para H₂ alocou 11,03 MB. O reuso dos índices eliminou quase toda essa cópia e levou as alocações da etapa dual de 28,63 para 18,49 MB no perfil.

| Experimento ponta a ponta, 700M | Grade, atual → variante | Grade, alocações da variante | Nuvem uniforme, atual → variante | Nuvem, alocações da variante |
|---|---:|---:|---:|---:|
| Reuso dos índices e buffers de H₁ em H₂ | 0,420 → 0,441 s | 200,83 MB | 1,023 → 1,057 s | 215,52 MB |
| Arestas reaproveitadas em H₀ e triângulos compactados para H₂ | 0,441 → 0,513 s | 186,94 MB | 1,018 → 1,048 s | 201,27 MB |
| Vetores de tamanho exato para arestas e triângulos de H₂ | 0,424 → 0,475 s | 205,79 MB | 1,035 → 1,041 s | 219,98 MB |

A referência alocou 226,49 MB na grade e 241,05 MB na nuvem. Na grade, a coleta de lixo da terceira variante levou 247 ms por chamada ante 187 ms na referência. Cada comparação usa a mediana de seis blocos por implementação a partir dos pontos já carregados, com grupos separados e corte de persistência de 10⁻¹⁰ no diâmetro. As variantes ficaram arquivadas com seus patches. Os graus, a adjacência, os intervalos e suas localizações coincidiram em todos os casos.

Na nuvem independente de 40.960 pontos, Julia com Qhull levou 1,023 s e GUDHI 3.13.0 `safe` levou 2,085 s. Os 225.028 intervalos até H₂ em F₂ coincidiram com diferença máxima de 6,02 × 10⁻¹² nos extremos.

Com a mesma revisão Julia e `--heap-size-hint=800M`, a grade levou 0,387 s e a nuvem 1,002 s. As referências a 700M da série de tamanho exato mediram 0,424 e 1,035 s. Na grade, a coleta passou de 187 para 146 ms por chamada. O menor bloco do estudo durou 4,50 s. Os benchmarks atingiram no máximo 0,67 GiB por grupo, e o pico incluindo as validações foi de 0,69 GiB. Cada grupo teve teto de 1 GiB, swap desativado e zero eventos de OOM. [Dados brutos, perfis e patches](2026-11-30-alpha-reduction-reuse-results.jsonl)

## Limite de memória e verificação dos benchmarks

O lançador usa um teto padrão de 1 GiB no cgroup de todo o processo, com swap desativado. Ele exige 12 GiB de RAM disponível no início e usa um bloqueio por usuário. As receitas também usam o lançador para preparar entradas e executar os pares. Uma execução de controle confirmou o limite no processo filho e a recusa de uma segunda execução simultânea.

Em 30 de novembro, às 13h21, o Linux registrou falta de memória no sistema e encerrou um Python com 14,7 GiB de RAM residente. O processo estava fora do cgroup de benchmarks. `run.py` agora confere o cgroup atual e suas propriedades de memória antes de criar entradas ou iniciar outros processos. O teste da proteção confirmou que a chamada direta é recusada antes de criar a saída, que `--help` continua acessível e que o processo pai e o filho reconhecem o cgroup real. O teste protegido atingiu 32,9 MiB, sem eventos de OOM.

O comparador verifica cada amostra assim que lê seu arquivo e guarda os detalhes de eventuais diferenças. A igualdade de dicionários trata o caso comum de contadores idênticos. A comparação de `Counter` preserva o tratamento de contagens zero. Passaram 31 comparações com a versão anterior, incluindo multiplicidades, intervalos essenciais, amostras vazias, Float32, Float64 e referências fornecidas pelo chamador.

| Validação de oito amostras de 300.000 intervalos | Mediana por bloco | Pico do cgroup |
|---|---:|---:|
| `6633d9a` | 3,430 s | 513,2 MiB |
| Verificação sequencial | 2,228 s | 242,8 MiB |

Foram seis blocos pareados, com ordem alternada, um processo por vez no núcleo lógico 8 do i9-13980HX, Python 3.12.3 e NumPy 2.4.6. Cada bloco fez duas validações completas, cronometradas com a leitura e a comparação dos arquivos. As oito amostras releram o mesmo TSV. As linhas tinham dimensão `i % 3`, nascimento `i / 8` e morte `(i + 33) / 8`, com morte infinita a cada 1.024 linhas. Os tempos por bloco foram 3,260, 3,407, 3,273, 3,483, 3,489 e 3,454 s na referência e 2,202, 2,208, 2,229, 2,227, 2,317 e 2,419 s na versão nova. Todos os grupos tiveram teto de 1 GiB e zero eventos de pressão no limite ou de OOM.

## Circunsferas de dimensão fixa em Alpha 4D

Para triângulos, tetraedros e 4-símplices em coordenadas 4D Float64, o commit `6868b22` calcula a circunsfera com uma matriz de Gram de tamanho fixo e deslocamentos a partir do primeiro vértice. O caminho genérico atende escalas extremas e pivôs pequenos. A montagem também evita repetir o cálculo das faces próprias de grau finito a partir da dimensão dois, mesmo quando ocorrem em várias células máximas.

| Entrada, H₀–H₃ em F₂ | Símplices | Intervalos | Julia anterior | Julia otimizado | GUDHI 3.13.0 `safe` |
|---|---:|---:|---:|---:|---:|
| Uniforme 4D, 2.048 pontos | 352.655 | 30.540 | 1,172 s | **0,467 s** | 0,626 s |
| Casca elipsoidal 4D, 3.072 pontos | 393.675 | 17.979 | 1,190 s | **0,595 s** | 0,714 s |

Cada mediana inclui a construção e o cálculo da persistência a partir da nuvem já carregada. Cada implementação fez seis blocos depois do aquecimento, com pelo menos 3,401 s por bloco em um núcleo lógico. A ordem das três implementações foi invertida entre as duas entradas. Na nuvem uniforme, as alocações gerenciadas por chamada passaram de 1.719 para 67,6 MB. Na casca, passaram de 1.450 para 76,3 MB. O pico do grupo na casca foi de 536,9 MiB na revisão Julia anterior, 559,5 MiB na otimizada e 153,8 MiB no GUDHI. Os picos incluem importação e compilação inicial. As execuções foram isoladas em grupos de 1 GiB com swap desativado. [API de Alpha do GUDHI](https://gudhi.inria.fr/python/latest/delaunay_complex_ref.html#alpha-complex-reference-manual)

Os 48.519 intervalos dos benchmarks e os 5.695 intervalos das duas nuvens de controle coincidiram com GUDHI `exact`, com diferença absoluta máxima de 3,34 × 10⁻¹⁶ na revisão otimizada. O corte de persistência foi 10⁻¹⁰ em unidades de diâmetro. Os controles incluem uma nuvem em coordenadas transladadas e outra com a quarta coordenada comprimida por 2⁻¹⁰. A suíte de Alpha passou 256 verificações em cada versão de Julia, 1.12.5 e 1.10.10, com checagem de limites. O pico incluindo as suítes foi de 682,1 MiB, sem nenhum evento de OOM. [Amostras, verificações e receitas](2026-11-30-alpha-4d-results.jsonl)

## Graus de Alpha por faces imediatas até 6D

Em 4D, 5D e 6D com coordenadas Float64, o commit `956eaa9` faz a montagem pelas faces imediatas de cada símplice e resolve as circunsferas com matrizes de tamanho fixo. Cada face guarda o menor grau das cofaces que já foram finalizadas e usa o bit de sinal para registrar se um vértice oposto bloqueia sua circunsfera. A ordem descendente permite finalizar cada grau e propagar o valor no mesmo percurso. Quando um raio não é finito, a implementação descarta os graus parciais e retoma a montagem geral. [Construção de complexos Alpha no GUDHI](https://gudhi.inria.fr/doc/latest/group__alpha__complex.html)

| Entrada | Símplices | Intervalos | Julia `6868b22` | Julia otimizado | GUDHI 3.13.0 `safe` |
|---|---:|---:|---:|---:|---:|
| Uniforme 5D, 640 pontos, H₀–H₄ | 654.465 | 22.169 | 2,469 s | **0,946 s** | 1,609 s |
| Casca elipsoidal 6D, 208 pontos, H₀–H₅ | 646.755 | 13.594 | 2,631 s | **1,110 s** | 1,803 s |
| Controle uniforme 4D, 2.048 pontos, H₀–H₃ | 352.655 | 30.540 | 0,455 s | **0,428 s** | — |

Os tempos incluem construção e persistência em F₂ a partir dos pontos já carregados. Cada braço fez seis blocos após o aquecimento em um núcleo lógico, com pelo menos 3,401 s cronometrados por bloco. O GUDHI obteve medianas de 2,351 s e 1,609 s em duas séries completas na nuvem 5D. A tabela usa a série mais rápida. As alocações gerenciadas passaram de 3.292,9 para 122,0 MB por chamada em 5D e de 4.023,9 para 117,0 MB em 6D. O maior pico Julia do benchmark foi de 638,2 MiB no controle 4D, ante 542,4 MiB na revisão anterior, incluindo importação e compilação inicial.

Os 66.303 intervalos das três entradas coincidiram com GUDHI `exact`, com desvio máximo de 6,67 × 10⁻¹⁶ nos extremos da revisão otimizada e corte de persistência de 10⁻¹⁰ no diâmetro. Fixando o mesmo cálculo de circunsferas, a nova montagem preservou bit a bit os graus de todos os símplices e os intervalos ordenados com suas localizações. A suíte de Alpha passou 265 verificações em cada versão de Julia, 1.12.5 e 1.10.10, com checagem de limites. As execuções rodaram uma por vez, com teto de 1 GiB por grupo e swap desativado. Incluindo as suítes, o maior pico foi de 679,0 MiB, sem eventos de OOM. [Amostras, verificações e receitas](2026-11-30-alpha-descending-faces-results.jsonl)

## Redução dual da última dimensão em Alpha 4D–6D

O commit `7767d6a` estende a redução dual implícita sobre F₂ à última dimensão em 4D, 5D ou 6D. A seleção usa chamadas silenciosas com corte de persistência não negativo e sem representantes na dimensão terminal. Cada face que sobreviveu à redução anterior vira uma aresta entre até duas células máximas. Uma varredura decrescente com união e busca escolhe os pivôs na mesma ordem da redução de colunas. O caminho geral atende às incidências com mais de duas cofaces. [Dualidade e cálculo de persistência](https://doi.org/10.1140/epjds%2Fs13688-017-0109-5)

| Etapa terminal com a matriz anterior preparada | Redução de colunas | Grafo dual | Alocações por chamada |
|---|---:|---:|---:|
| H₃, uniforme 4D com 2.048 pontos | 40,21 ms | **26,32 ms** | 13,45 → 9,20 MB |
| H₃, uniforme 4D com 4.096 pontos | 82,65 ms | **51,02 ms** | 25,98 → 18,23 MB |
| H₄, uniforme 5D com 640 pontos | 72,33 ms | **39,41 ms** | 14,29 → 8,88 MB |
| H₅, casca 6D com 208 pontos | 45,51 ms | **25,64 ms** | 8,06 → 4,55 MB |
| H₅, uniforme 6D com 240 pontos | 90,24 ms | **43,26 ms** | 15,17 → 9,03 MB |

Cada mediana da etapa terminal resume quatro blocos de pelo menos um segundo por braço. O cálculo inclui a montagem da última matriz ou do grafo e a recuperação dos intervalos. Os intervalos ordenados e suas localizações foram idênticos bit a bit entre os dois caminhos.

| Cálculo completo em nuvens inéditas | Símplices | Julia com colunas | Julia com grafo dual | GUDHI 3.13.0 `safe` | IC 95% da razão Julia dual/colunas |
|---|---:|---:|---:|---:|---:|
| Uniforme 4D, 4.096 pontos, H₀–H₃ | 732.201 | 0,989 s | **0,937 s** | 1,565 s | 0,949–0,970 |
| Uniforme 6D, 240 pontos, H₀–H₅ | 1.146.885 | 1,726 s | 1,748 s | 3,409 s | 0,998–1,040 |

A tabela usa seis blocos por braço com pelo menos 3,4 s cronometrados, um núcleo lógico e os pontos já carregados. Os braços Julia alternaram a cada chamada dentro do processo. A primeira série alternou lotes completos e mediu 0,982 e 0,996 s em 4D e 1,742 e 1,695 s em 6D. A repetição confirmou a redução de tempo total em 4D. Em 6D, o efeito ponta a ponta ficou inconclusivo entre as duas séries. As alocações gerenciadas passaram de 149,48 para 141,73 MB por chamada em 4D e de 214,01 para 207,87 MB em 6D.

Os dois caminhos Julia preservaram exatamente os intervalos ordenados e suas localizações nas nuvens inéditas. Os 82.195 intervalos coincidiram com GUDHI `exact`, com desvio máximo de 4,45 × 10⁻¹⁶ nos extremos e persistência mínima de 10⁻¹⁰ em unidades de diâmetro. A suíte de Alpha passou 278 verificações em Julia 1.12.5 e 278 em Julia 1.10.10, com checagem de limites. O maior pico foi de 675,6 MiB. As execuções rodaram uma por vez, com teto de 1 GiB e swap desativado, sem eventos de OOM. [Amostras, verificações e receitas](2026-11-30-alpha-dual-highdim-results.jsonl)

## Redução por índices de cofaces em Alpha 4D–6D

Na redução implícita sobre F₂, o commit `eb3dd84` enumera as faces das cofaces registradas e monta as incidências em vetores contíguos de índices de 32 bits. O redutor binário de H₁ passa a processar as dimensões intermediárias. As linhas sem pivô formam as colunas da dimensão seguinte, e o grafo dual atende à dimensão terminal. Limites de tamanho e de preenchimento selecionam a redução geral quando necessário. O caminho indexado atende a chamadas silenciosas com corte não negativo e sem representantes nas dimensões positivas. [Redução implícita e otimização de limpeza](https://doi.org/10.1007/s41468-021-00071-5)

| Cálculo completo | Símplices | Julia `7767d6a` | Julia com índices | GUDHI 3.13.0 `safe` | IC 95% da razão Julia com índices/anterior |
|---|---:|---:|---:|---:|---:|
| Uniforme 4D, 4.096 pontos, H₀–H₃ | 732.201 | 0,920 s | **0,680 s** | 1,565 s | 0,731–0,780 |
| Anisotrópica 5D inédita, 864 pontos, H₀–H₄ | 945.679 | 1,171 s | **0,970 s** | 2,214 s | 0,824–0,839 |
| Uniforme 6D, 240 pontos, H₀–H₅ | 1.146.885 | 1,818 s | **1,507 s** | 3,409 s | 0,754–0,868 |

Os tempos incluem a construção e a persistência sobre F₂ a partir dos pontos já carregados. O ensaio com o código final alternou os caminhos Julia a cada chamada dentro do mesmo processo. Cada braço fez seis blocos de pelo menos 3,4 s em um núcleo lógico. O GUDHI da entrada 5D rodou nesta rodada. As referências de 4D e 6D vêm da rodada anterior com as mesmas entradas e o mesmo núcleo. As alocações gerenciadas por chamada passaram de 141,73 para 157,87 MB em 4D, de 153,75 para 166,29 MB em 5D e de 207,87 para 219,07 MB em 6D.

Os 114.900 intervalos coincidiram com GUDHI `exact`, com desvio máximo de 4,45 × 10⁻¹⁶ nos extremos e corte de persistência de 10⁻¹⁰ no diâmetro. Os caminhos Julia preservaram bit a bit a ordem dos intervalos e suas localizações. A suíte passou 284 verificações em cada versão testada, Julia 1.12.5 e 1.10.10, com checagem de limites. O maior pico da rodada foi de 677,8 MiB. As execuções rodaram uma por vez, com teto de 1 GiB e swap desativado, sem eventos de OOM. [Amostras, verificações e receitas](2026-11-30-alpha-ranked-cofaces-results.jsonl)

## Reuso dos vetores da redução indexada de Alpha

O commit `70309d0` usa uma reserva por chamada para as dimensões intermediárias em 4D a 6D. A capacidade usa as contagens de símplices até o limiar da filtração. A montagem reaproveita as posições das colunas, os vetores de incidência e de ordenação e a memória que guarda as cofaces. Cada dimensão usa uma visão tipada dessa memória, e os intervalos guardam os valores dos símplices. Chamadas concomitantes usam reservas próprias. [Visões de memória em Julia](https://docs.julialang.org/en/v1/base/arrays/#Base.reinterpret)

O primeiro piloto, com crescimento dos vetores entre dimensões, passou de 219,07 para 198,86 MB alocados por chamada em 6D e de 166,29 para 160,95 MB em 5D. Em 4D, passou de 157,87 para 160,63 MB. Reservar capacidade uma vez levou as três cargas a 188,16, 143,35 e 148,14 MB, respectivamente, antes do reuso do vetor de cofaces.

Uma versão intermediária atribuía o mapa de colunas em dois ramos antes de capturá-lo na função que consulta as faces. O controle 4D passou a alocar 253,53 MB. A atribuição única restaurou o consumo do controle a 157,87 MB, e a versão com reuso alocou 144,23 MB no ensaio de verificação.

| Cálculo completo | Símplices | Alocações Julia por chamada | Tempo Julia anterior → reuso | GUDHI 3.13.0 `safe` | IC 95% da razão Julia reuso/anterior |
|---|---:|---:|---:|---:|---:|
| Uniforme 4D, 4.096 pontos | 732.201 | 157,87 → **144,23 MB** | 0,695 → **0,681 s** | 1,565 s | 0,976–0,992 |
| Anisotrópica 4D inédita, 4.608 pontos | 823.029 | 166,89 → **151,76 MB** | 0,876 → 0,850 s | 1,693 s | 0,952–1,052 |
| Anisotrópica 5D, 864 pontos | 945.679 | 166,29 → **135,80 MB** | 1,077 → 1,005 s | 2,214 s | 0,971–1,008 |
| Uniforme 6D, 240 pontos | 1.146.885 | 219,07 → **177,85 MB** | 1,595 → 1,504 s | 3,409 s | 0,836–1,092 |

O ensaio final alternou os braços Julia a cada chamada dentro do mesmo processo, com seis blocos de pelo menos 3,4 s por braço em um núcleo lógico. Os tempos incluem construção e persistência até H₃, H₄ ou H₅ sobre F₂, com os pontos já carregados. Os tempos do GUDHI nas três entradas conhecidas vêm das rodadas anteriores com as mesmas entradas e o mesmo núcleo. O menor tempo total em 4D com 4.096 pontos se repetiu nos seis blocos. Nas outras três cargas, os intervalos de confiança do efeito no tempo incluíram 1.

Os 189.643 intervalos das quatro entradas coincidiram com GUDHI `exact`, com desvio máximo de 4,45 × 10⁻¹⁶ nos extremos. O corte de persistência foi 10⁻¹⁰ no diâmetro. Um controle com limiar finito de diâmetro 0,24 na entrada 4D inédita também conferiu os 70.609 intervalos. Os caminhos Julia preservaram a ordem e as localizações. A suíte passou 284 verificações em cada versão testada, Julia 1.12.5 e 1.10.10, com checagem de limites. As execuções rodaram uma por vez, com teto de 1 GiB, swap desativado e sem eventos de OOM. O maior pico registrado, incluindo as suítes, foi de 713,0 MiB. [Amostras, verificações e receitas](2026-11-30-alpha-incidence-workspace-results.jsonl)

## Piloto do teste baricêntrico de faces em Alpha

No circuncentro de uma coface, a coordenada baricêntrica do vértice oposto à face é negativa quando esse vértice fica dentro da circunsfera da face. O protótipo usa o teste geométrico original nas decisões próximas de zero e nos casos mal condicionados. O primeiro piloto que também refatorou o cálculo dos raios alterou seu arredondamento. As variantes da tabela preservam o cálculo original dos raios.

| Entrada | Símplices | Intervalos | Mediana de referência | Mediana do protótipo | Menor bloco | GUDHI 3.13.0 `safe`, rodada anterior |
|---|---:|---:|---:|---:|---:|---:|
| Uniforme 4D, 4.096 pontos | 732.201 | 65.840 | 0,738 s | 0,704 s | 1,62 s | 1,565 s |
| Anisotrópica 5D, 864 pontos | 945.679 | 32.705 | 0,894 s | 0,838 s | 1,67 s | 2,214 s |
| Uniforme 6D, 240 pontos | 1.146.885 | 16.355 | 1,466 s | 1,274 s | 2,54 s | 3,409 s |

Foram seis blocos pareados por entrada em um núcleo lógico, com referência em `70309d0`, construção e persistência sobre F₂ até H₍D−1₎ e corte de 10⁻¹⁰ em unidades de diâmetro. Em 4D e 6D, o protótipo calcula os sinais quando há pelo menos duas faces pendentes. Em 5D, a amostra usa uma variante que restringe o cálculo às cofaces cujo grau vem da própria circunsfera. A mediana caiu nos seis blocos de cada entrada e os 114.900 intervalos preservaram os extremos, a ordem e as localizações. Os arquivos de extremos coincidem byte a byte com os da rodada anterior, já conferidos contra o GUDHI `exact`. O pico entre os três grupos foi de 701,4 MiB, com teto de 1 GiB, swap desativado e zero eventos de OOM. [Referências e entradas do ensaio anterior](2026-11-30-alpha-incidence-workspace-results.jsonl)

O commit `f14cd87` calcula os sinais a partir de duas faces pendentes e adota uma faixa de escalas mais conservadora. Foram executadas 29 verificações focadas em cada versão, Julia 1.12.5 e 1.10.10, com checagem de limites. O controle adicional em 4D a 6D cobriu escalas extremas, translações e cofaces alongadas. Os 5.524 sinais aceitos coincidiram com o predicado geométrico, e as outras 27.596 faces ficaram reservadas para o teste anterior. O maior pico dos testes foi de 576,6 MiB, com teto de 1 GiB e zero eventos de OOM. Os tempos da tabela vêm dos pilotos. [Amostras, verificações e hashes](2026-11-30-alpha-barycentric-facets-pilot.jsonl)

## Reuso de coeficientes nos índices das faces Alpha

A partir de cinco vértices, o commit `2a88278` calcula o primeiro índice de face e deriva os demais por diferenças. As faces obtidas ao omitir vértices consecutivos diferem em uma única posição. A contribuição retirada já aparece no primeiro índice. O cálculo é usado na construção dos graus e na montagem das incidências da redução.

| Entrada uniforme 6D, 92 pontos e 242.195 símplices | Julia `f14cd87` | Julia com reuso | GUDHI 3.13.0 `safe` | IC 95% da razão Julia reuso/anterior |
|---|---:|---:|---:|---:|
| Montagem dos graus a partir da triangulação | 87,11 ms | 82,53 ms | — | 0,950–0,986 |
| Construção e persistência sobre F₂ até H₅ | 179,68 ms | 176,20 ms | 536,75 ms | 0,961–0,977 |

Os tempos da tabela são medianas das chamadas. O intervalo usa bootstrap pareado da mediana das razões de tempo médio por bloco. No cálculo completo, essa razão foi de 0,967 e o reuso teve o menor tempo médio nos seis blocos. Cada braço rodou seis blocos de pelo menos 3,4 s em um núcleo lógico, com ordem alternada entre os braços Julia. O GUDHI usou a mesma entrada e o mesmo núcleo em um processo separado. O tempo completo começa com os pontos já carregados.

Os graus coincidiram bit a bit entre os braços Julia, assim como a ordem dos 4.215 intervalos e suas localizações. O GUDHI `exact` confirmou todos os extremos, com diferença máxima de 3,34 × 10⁻¹⁶ e corte de persistência de 10⁻¹⁰ no diâmetro. Passaram 59 verificações focadas em cada versão Julia, 1.12.5 e 1.10.10, com checagem de limites. O pico de toda a rodada foi de 584,5 MiB, com um grupo por vez, teto de 1 GiB, swap desativado e zero eventos de OOM.

No ensaio exploratório 4D com 850 pontos, substituir o teste das arestas por produtos escalares aumentou em 5,3% a soma dos tempos medidos. Evitar regravações idênticas reduziu essa soma em 0,7%, com sinal alternado entre os blocos. [Amostras, tempos de coleta e verificações](2026-11-30-alpha-adjacent-facet-ranks-results.jsonl)

## Reuso dos buffers de ordenação na persistência cúbica 2D

O commit `a479a0b` usa o mesmo par de vetores da ordenação radix para os eventos e para os intervalos de H₀ e H₁. Cada chamada tem vetores próprios, que saem de escopo ao montar o diagrama. Em imagens com muitos intervalos, as três ordenações aproveitam a capacidade já alocada.

| Entrada Float64, H₀–H₁ em F₂ | Intervalos | Mediana Julia anterior → reuso | Alocações por chamada | FlashCubical 0.1.0 | IC 95% da razão Julia reuso/anterior |
|---|---:|---:|---:|---:|---:|
| Ruído uniforme, 1.024 × 1.024 | 325.914 | 78,55 → 67,40 ms | 37,63 → 32,41 MB | 87,87 ms | 0,690–0,952 |
| Lena, recorte de 2.048 × 512 | 9.870 | 13,92 → 14,18 ms | 10,27 → 10,27 MB | 35,69 ms | 0,981–1,037 |

As medianas são das chamadas com os dados carregados, em um núcleo lógico. Os braços Julia alternaram a ordem em seis blocos com pelo menos 3,4 s por braço. Os intervalos de confiança são de bootstrap pareado sobre a mediana da razão dos tempos médios dos blocos. No ruído, o tempo médio caiu nos seis blocos. A coleta de lixo passou de 55,86 para 38,21 ms em média por chamada nessa série.

Em processos Julia separados, o pico de memória do grupo no ruído passou de 447,7 para 441,4 MiB, ante 86,0 MiB no grupo com FlashCubical. Nesses dois blocos por revisão para conferir o pico, as medianas Julia foram 55,70 e 76,38 ms. O efeito no tempo dependeu do protocolo de medição. Todos os grupos rodaram um por vez, com teto de 1 GiB e swap desativado. O maior pico da rodada, incluindo testes, foi de 538,9 MiB, sem eventos de OOM.

As versões Julia conferiram bit a bit os extremos, a ordem e as localizações dos 335.784 intervalos. Os extremos também coincidiram com FlashCubical 0.1.0. Passaram 65 verificações focadas em cada versão, Julia 1.12.5 e 1.10.10, com checagem de limites e controles de empates, variação do tamanho dos buffers e chamadas concorrentes. [Amostras, resumos por bloco e limites](2026-11-30-cubical-image-order-workspace-results.jsonl)

## Contagem de graus e intervalos compactos em imagens quantizadas

O commit `7ab94e9` usa contagem estável nos 256 graus possíveis para ordenar os eventos elegíveis. A ordem crescente dos índices antes da contagem dá o mesmo desempate da ordenação anterior. O caminho quantizado também adia a criação dos objetos de intervalo e usa a representação compacta das localizações. Em `UInt8`, as durações finitas positivas ocupam posições de 1 a 255. O último grupo guarda os intervalos essenciais. Em graus normalizados, a ordem usa as durações Float64 efetivamente calculadas.

| Entrada, H₀–H₁ em F₂ | Intervalos | Mediana Julia anterior → atual | Alocações Julia por chamada | FlashCubical 0.1.0 | IC 95% da razão Julia atual/anterior |
|---|---:|---:|---:|---:|---:|
| Ruído `UInt8`, 1.024 × 1.024 | 324.398 | 79,10 → 30,17 ms | 56,44 → 21,52 MB | 85,32 ms | 0,494–0,502 |
| Mesmo ruído, graus normalizados em Float64 | 324.398 | 180,52 → 66,70 ms | 68,97 → 34,85 MB | 87,13 ms | 0,623–0,646 |
| Lena `UInt8`, recorte de 2.048 × 512 | 9.870 | 7,32 → 7,24 ms | 2,77 → 2,16 MB | 36,08 ms | 0,948–0,981 |

Foram seis blocos por braço, de pelo menos 3,4 s, com dados já carregados e um núcleo lógico em todas as medições. FlashCubical recebeu os mesmos valores de entrada em Float64. O intervalo de confiança usa bootstrap pareado da mediana da razão dos tempos médios por bloco. A versão Julia atual teve menor tempo médio nos seis blocos em cada entrada. No piloto `UInt8`, a contagem dos eventos isolada poupou 1,15 MB por chamada e seu intervalo de razão de tempo incluiu 1. A compactação dos intervalos isolada baixou as alocações para 22,67 MB e a mediana para 30,35 ms.

Em grupos separados para o ruído `UInt8`, o pico passou de 481,7 para 449,3 MiB, ante 75,9 MiB no FlashCubical. O maior pico da rodada, incluindo os testes, foi de 632,3 MiB. Os grupos rodaram um por vez, com teto de 1 GiB, swap desativado e zero eventos de OOM.

Os extremos dos 658.666 intervalos das três entradas coincidiram com FlashCubical. Entre as duas versões Julia, a ordem e as localizações também coincidiram. Passaram 100 verificações focadas em Julia 1.12.5 e 100 em Julia 1.10.10, com checagem de limites. Os controles incluíram empates, zero com sinal, graus deslocados, intervalos de duração 255, intervalos essenciais e a redução cúbica em 3D. [Amostras, verificações e limites](2026-11-30-cubical-byte-events-results.jsonl)

## Checagem vetorizada no colapso de Rips denso em 1º de dezembro

No commit `683259c`, a busca de uma testemunha após deslocar uma aresta usa SIMD para verificar se sua vizinhança contém todos os vizinhos comuns da aresta. O caminho vetorizado atende tabelas densas de ranks com pelo menos 16 palavras por coluna. A verificação das arestas pelo rank e a ordem das testemunhas são as mesmas da revisão `d41c4bd`. [Algoritmo de colapso de Glisse e Pritam](https://doi.org/10.4230/LIPIcs.SoCG.2022.44)

| Entrada | Intervalos | Julia anterior | Julia vetorizado | Perseus 6.1.0 | IC 95% da razão pareada Julia atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: |
| S³, 2.176 pontos | 3.859 | 0,846 s | **0,781 s** | 1,440 s | 0,916–0,931 |
| Elipsoide, 2.560 pontos | 4.550 | 1,103 s | **1,026 s** | 1,935 s | 0,922–0,953 |

O cálculo inclui H₀–H₃ sobre F₂ a partir de matrizes Float32 já carregadas. O Julia usa colapso adaptativo e retorna as localizações junto com os extremos dos intervalos. Cada comparação entre as revisões Julia alternou oito pares de blocos com quatro chamadas por braço dentro do mesmo processo. O Perseus usou oito blocos de duas chamadas em outro processo, com a mesma afinidade a um núcleo lógico. O lote mais curto durou 2,860 s. A tabela usa medianas das chamadas e o intervalo usa bootstrap das razões entre as médias de cada par de blocos Julia. [Perseus](https://people.maths.ox.ac.uk/nanda/perseus/index.html)

A vetorização terminou primeiro nos 16 de 16 pares de blocos Julia, com as mesmas alocações gerenciadas por chamada em cada entrada. Os extremos dos 8.409 intervalos coincidiram com o Perseus. As revisões Julia também preservaram os grafos ponderados e as localizações ordenadas. O piloto de 1.792 pontos registrou a eliminação simétrica de candidatos e o de 2.560 registrou a pré-alocação do vetor de vizinhos. A vetorização isolada teve a menor razão pareada nos dois pilotos.

Passaram 686 verificações direcionadas de Rips em Julia 1.12.5 e 686 em Julia 1.10.10, com checagem de limites. Cada grupo rodou individualmente com teto de 1 GiB e swap desativado. O pico da rodada foi de 858,3 MiB, com zero eventos de OOM. [Amostras, hashes, scripts e verificações](2026-12-01-rips-dense-dominance-results.jsonl)

## Localizações compactas em volumes de paleta em 1º de dezembro

O commit `dd012ec` guarda identificadores de células e códigos de grades durante as duas florestas e a redução de H₁ dos volumes atendidos pelo caminho de paleta. Os intervalos recebem metadados compactos ao sair da redução. A ordenação usa contagem estável para graus inteiros e uma tabela de durações Float64 exatas para grandes diagramas com grades normalizadas a partir de bytes. Outras paletas recorrem à ordenação de durações decodificadas.

| Entrada | Intervalos | Julia anterior | Julia compacto | FlashCubical 0.1.0 | Alocações Julia por chamada | IC 95% compacto/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruído de bytes normalizados, 96³ | 319.089 | 0,979 s | 0,815 s | 0,595 s | 162,14 → 133,88 MB | 0,698–0,839 |
| Bonsai, graus inteiros em Float64, 128³ | 48.222 | 0,909 s | 0,902 s | 0,407 s | 153,08 → 149,91 MB | 0,988–1,001 |

Os tempos cobrem H₀–H₂ sobre F₂ a partir dos volumes residentes em Float64, com um núcleo lógico. Os seis blocos alternaram os braços Julia dentro do mesmo processo, e o FlashCubical rodou aquecido em processo separado. O menor lote durou 4,685 s. O intervalo de 95% usa bootstrap da mediana da razão dos tempos médios de cada par de blocos Julia. O Julia compacto venceu 6 blocos de ruído e 5 blocos do Bonsai. [Algoritmo do FlashCubical](https://arxiv.org/abs/2606.04801)

No ruído de 96³, a mediana do tempo de coleta de lixo passou de 0,670 para 0,528 s na série pareada, com `--heap-size-hint=525M` nos dois braços. Grupos isolados para cada versão Julia mediram picos de 621,2 MiB e 571,5 MiB. Nessas séries, as medianas foram 0,909 e 0,804 s, respectivamente. O pico do grupo inclui a compilação inicial e a verificação.

Os extremos dos 367.311 intervalos coincidiram com o FlashCubical. As duas versões Julia também preservaram a ordem e as localizações. Passaram 584 verificações focadas em Julia 1.12.5 e 584 em Julia 1.10.10, com checagem de limites. Cada grupo válido rodou individualmente com teto de 1 GiB, swap desativado e zero eventos de OOM. O maior pico entre as medições foi de 727,4 MiB. A suíte no Julia 1.10 atingiu o teto de 1.024,0 MiB e completou as verificações. [Amostras, hashes, scripts e verificações](2026-12-01-cubical-volume-palette-results.jsonl)

## Reuso dos vetores de faces e ranks em volumes de bytes

O commit `dca4083` reaproveita os vetores de faces ordenadas e ranks esparsos na redução cúbica serial de H₁. O cache guarda até 32 MiB e empresta os vetores a uma redução por vez. As duas estruturas são preenchidas de novo a cada chamada e os diagramas guardam seus próprios metadados.

| Entrada | Intervalos | Julia anterior | Julia com reuso | FlashCubical 0.1.0 | Alocações Julia por chamada | IC 95% reuso/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruído de bytes normalizados, 96³ | 319.089 | 0,392 s | 0,381 s | 0,598 s | 133,88 → 119,94 MB | 0,930–0,949 |
| Bonsai, graus inteiros em Float64, 128³ | 48.222 | 0,478 s | 0,475 s | 0,405 s | 149,91 → 116,75 MB | 0,979–0,990 |

Os tempos cobrem H₀–H₂ sobre F₂ a partir dos volumes residentes em Float64, com um núcleo lógico. As versões Julia alternaram em seis blocos no mesmo processo. Cada bloco começou com o cache vazio, seguido de aquecimento e coleta fora da medição. O FlashCubical rodou aquecido em processo separado. O menor lote durou 3,032 s. O IC usa bootstrap pareado da mediana das razões dos tempos médios dos blocos. [Algoritmo do FlashCubical](https://arxiv.org/abs/2606.04801)

O perfil de H₁ contou 456.851 colunas e 4.145.153 faces candidatas no Bonsai. Seguir as dependências ainda atingiu mais de 2.097.152 faces, acima do limite experimental. A ordenação e a preparação dos ranks alocavam 34,7 MB por chamada no perfil. Com `--heap-size-hint=650M`, a mediana da coleta de lixo no Bonsai passou de 0,215 para 0,212 s no ensaio pareado. Grupos isolados mediram picos de 551,0 MiB e 587,8 MiB, com medianas de 0,475 e 0,476 s, respectivamente. Os picos incluem o aquecimento e a verificação.

Os extremos dos 367.311 intervalos coincidiram com o FlashCubical. As versões Julia também preservaram a ordem e as localizações. Passaram 378 verificações focadas em Julia 1.12.5 e 378 em Julia 1.10.10, com checagem de limites e dois trabalhadores nos testes. Cada grupo rodou individualmente com teto de 1 GiB e swap desativado. O pico da rodada foi de 873,1 MiB, com zero eventos de OOM. [Amostras, perfil, scripts e verificações](2026-12-01-cubical-byte-row-reuse-results.jsonl)

## Contagem estável de contatos em florestas cúbicas

O commit `a53c929` usa um vetor de contatos por chamada para as florestas seriais com graus compactados. Depois das uniões locais, uma floresta que mantém até 1/64 de raízes faz uma contagem por grau, seguida de uma segunda varredura na mesma ordem. A fila agrupada preserva o desempate original e pode reaproveitar o vetor da outra floresta. As demais florestas usam a coleta em uma passada.

| Entrada | Intervalos | Julia anterior | Julia com contagem | FlashCubical 0.1.0 | Alocações Julia por chamada | IC 95% contagem/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Ruído de bytes normalizados, 96³ | 319.089 | 0,375 s | 0,376 s | 0,587 s | 119,94 → 119,94 MB | 0,996–1,031 |
| Bonsai, graus inteiros em Float64, 128³ | 48.222 | 0,470 s | 0,371 s | 0,402 s | 116,75 → 106,27 MB | 0,803–0,813 |

Os tempos cobrem H₀–H₂ sobre F₂ para volumes residentes em Float64, com um núcleo lógico. Os seis blocos alternaram as versões Julia no mesmo processo. Cada braço fez uma chamada de aquecimento fora da medição após limpar o cache de faces. As versões Julia usaram `--heap-size-hint=650M`. O FlashCubical rodou aquecido em processo separado. O menor lote durou 3,248 s. O IC usa bootstrap pareado da mediana das razões entre os tempos médios dos blocos. [Algoritmo do FlashCubical](https://arxiv.org/abs/2606.04801)

No Bonsai, o perfil registrou 15.914 de 2.097.152 raízes na floresta primal e 21.064 de 2.048.383 na dual. No ruído, as proporções foram maiores que 1/64 nas duas florestas. O piloto que forçou duas passadas também no ruído apresentou alocações menores e tempo maior. O índice empacotado de H₁ ficou como experimento, com a economia de memória registrada nos dados brutos. No Bonsai, as medianas de coleta passaram de 0,210 para 0,106 s. Grupos isolados mediram picos de 584,2 MiB e 578,7 MiB, com medianas de 0,496 e 0,380 s. Os picos incluem o aquecimento e a verificação.

Os extremos dos 367.311 intervalos coincidiram com o FlashCubical. Entre as versões Julia, a ordem e as localizações também coincidiram. Passaram 392 verificações focadas em Julia 1.12.5 e 392 em Julia 1.10.10, com checagem de limites. Cada grupo rodou individualmente com teto de 1 GiB e swap desativado. O pico da rodada foi de 672,0 MiB, com zero eventos de OOM. [Amostras, perfil, scripts e verificações](2026-12-01-cubical-counted-byte-forests-results.jsonl)

## Reserva da tabela de faces de Alpha de 4D a 6D

O commit `2f61b2a` dimensiona previamente a tabela das faces imediatas das células máximas. A capacidade inicial é metade do número de incidências, arredondada para cima, pois cada face pertence a no máximo duas células de uma triangulação.

| Nuvem uniforme | Símplices | Intervalos | Alocações na montagem dos graus | Montagem dos graus, antes → depois | Julia completo, antes → depois | GUDHI 3.13.0 `safe` |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| 4D, 4.096 pontos, H₀–H₃ | 732.201 | 65.840 | 40,15 → 34,21 MB | 0,143 → 0,139 s | 0,629 → 0,625 s | 1,565 s |
| 6D, 240 pontos, H₀–H₅ | 1.146.885 | 16.355 | 71,01 → 65,06 MB | 0,509 → 0,506 s | 1,177 → 1,176 s | 3,409 s |

Cada braço Julia fez seis blocos alternados de pelo menos 3,4 s em um núcleo lógico. Os tempos são medianas por chamada. Os intervalos de confiança de 95% da razão dos tempos médios pareados na montagem dos graus foram 0,945–0,973 em 4D e 0,991–0,997 em 6D. Os intervalos correspondentes do tempo completo incluíram 1. A medição completa começa com os pontos já carregados e inclui a triangulação e a persistência sobre F₂. Os tempos do GUDHI vêm de rodadas anteriores nas mesmas entradas e no mesmo núcleo. [Construção de complexos Alpha no GUDHI](https://gudhi.inria.fr/doc/latest/group__alpha__complex.html)

As versões Julia preservaram bit a bit os graus e os extremos ordenados dos 82.195 intervalos, com seus símplices de nascimento e morte. O GUDHI `exact` confirmou todos os extremos com desvio máximo de 4,44 × 10⁻¹⁶, após a conversão de raio ao quadrado para diâmetro e com corte de persistência de 10⁻¹⁰.

O piloto que eliminou o vetor de raios dos tetraedros poupou 2,20 MB por chamada e preservou os graus em Julia 1.12 na nuvem de 40.960 pontos. No Julia 1.10, mudou o arredondamento de alguns graus de arestas, triângulos e tetraedros em quatro nuvens de controle. A revisão anterior coincidiu com a montagem geral nos quatro controles. Esse piloto e o reuso da fatoração do circuncentro ficaram fora do commit por causa das diferenças numéricas.

Passaram 334 verificações da suíte Alpha em Julia 1.12.5 e 334 em Julia 1.10.10, com checagem de limites. Os grupos rodaram um por vez, com teto de 1 GiB, swap desativado e zero eventos de OOM. O pico medido foi de 717,4 MiB, incluindo as suítes e os pilotos. [Amostras pareadas, hashes, scripts e validação](2026-12-01-alpha-grade-allocation-results.jsonl)

## Imagens de persistência de H₀ com uma coluna

O commit `d2d13d0` reaproveita o valor da gaussiana quando as duas bordas em x coincidem, como na grade ajustada a um diagrama de H₀ com todos os nascimentos iguais. Cada vértice visitado em y é avaliado uma vez por intervalo. A soma conserva a ordem original dos quatro termos. Em eixos ordenados largos em relação ao desvio padrão, duas buscas binárias delimitam os pixels que podem receber contribuições diferentes de zero em Float64.

| Entrada | Pixels | Julia anterior | Julia atual | GUDHI 3.13.0 | IC 95% Julia atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: |
| H₀ de 65.536 pontos na reta, largura gaussiana padrão | 256 × 1 | 205,5 ms | 57,1 ms | 186,9 ms | 0,276–0,279 |
| H₀ de 98.304 pontos na reta, desvio padrão 0,02 | 384 × 1 | 416,1 ms | 36,9 ms | 470,9 ms | 0,088–0,089 |
| Controle 2D com 32.768 intervalos e nascimentos variados | 64 × 32 | 315,2 ms | 315,1 ms | — | 0,999–1,003 |

Os diagramas de H₀ usam as lacunas entre pontos consecutivos em duas amostras uniformes na reta. Cada entrada inclui um intervalo essencial, descartado durante a transformação. Os tempos incluem transformar diagramas já carregados, com as grades ajustadas antes da medição. As versões Julia alternaram em seis blocos no mesmo processo, com um núcleo lógico. O GUDHI rodou em processo separado no mesmo núcleo. O menor lote durou 3,400 s. O IC usa bootstrap pareado da mediana das razões entre os tempos médios dos blocos.

O GUDHI avaliou a densidade nos vértices em grupos de 4.096 intervalos e fez a média dos vértices adjacentes para obter os mesmos pixels. Os resultados Julia coincidiram bit a bit nas três entradas. No GUDHI, o maior desvio absoluto foi 5,97e-10 e o maior erro relativo em norma L₂ foi 1,30e-14. O somatório do GUDHI usa blocos, com outra ordem de adição. [Implementação da imagem de persistência no GUDHI](https://gudhi.inria.fr/python/latest/_modules/gudhi/representations/vector_methods.html#PersistenceImage)

Passaram 309 verificações de imagens, incluindo 240 comparações aleatórias, em Julia 1.12.5 e 309 em Julia 1.10.10, com checagem de limites. O vetorizador MLJ passou 176 verificações em Julia 1.12.5. Os grupos rodaram um por vez, com teto de 1 GiB, swap desativado e zero eventos de OOM. O pico medido foi de 591,8 MiB. [Amostras, receitas e verificações](2026-12-01-persistence-image-single-column-results.jsonl)

## Registros compactos em volumes UInt8 nativos

O commit `7aa7c12` estende a ordenação estável por duração e os registros compactos de H₀, H₁ e H₂ aos volumes que já chegam em UInt8. Os registros carregam índices de células e graus exatos. Quando as coordenadas cabem em dez bits por eixo, o intervalo guarda as duas localizações em uma palavra e reconstrói as células com os graus UInt8 originais.

| Entrada | Intervalos | Julia anterior | Julia atual | FlashCubical 0.1.0 | Alocações Julia por chamada | IC 95% Julia atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Bonsai 128³ | 48.222 | 0,480 s | 0,375 s | 0,405 s | 135,62 → 104,18 MB | 0,790–0,817 |
| Ruído uniforme 96³ | 319.089 | 0,505 s | 0,376 s | 0,585 s | 154,07 → 118,45 MB | 0,819–0,828 |

Os tempos medem H₀–H₂ sobre F₂ a partir dos volumes UInt8 já carregados. O FlashCubical converte para Float64 na sua API. Os seis blocos Julia alternaram a ordem das revisões no mesmo processo. O FlashCubical rodou aquecido num processo separado. As assinaturas dos diagramas coincidiram na rodada que mediu o FlashCubical e na confirmação da revisão Julia final. Todas as medições usaram um núcleo lógico e o menor lote durou 3,485 s. O IC usa bootstrap pareado da mediana das razões entre os tempos médios dos blocos. No piloto, compactar os registros sem compactar as localizações aumentou as alocações no ruído de 154,07 para 184,82 MB. [Algoritmo do FlashCubical](https://arxiv.org/abs/2606.04801)

Os extremos dos 367.311 intervalos coincidiram com o FlashCubical. As revisões Julia também preservaram a ordem, as localizações e os graus das células. Passaram 493 verificações focadas em Julia 1.12.5 e 493 em Julia 1.10.10, com checagem de limites na primeira implementação compacta. Após inserir a barreira de inferência, passaram outras 73 verificações direcionadas em cada versão.

Na série exploratória de três blocos de processos novos, em Bonsai, o tempo completo passou de 14,019 para 13,181 s em Julia e foi 0,478 s no FlashCubical. As cópias Julia partiram sem imagem nativa correspondente e o JIT da chamada ocupou 9,630 e 8,750 s, respectivamente. A primeira versão dos registros compactos gastou 14,664 s no JIT. A revisão final usa uma barreira de inferência para compilar a redução da largura de índice escolhida em tempo de execução. A comparação com a imagem nativa previamente construída ficou pendente. A tentativa de reconstruir o cache integral atingiu o teto de 1 GiB e foi encerrada pelo cgroup. Os grupos de cálculo e testes rodaram um por vez, com o mesmo teto, swap desativado e zero eventos de OOM. O maior pico desses grupos foi de 622,6 MiB. [Amostras, receitas e verificações](2026-12-01-cubical-native-byte-records-results.jsonl)

## Florestas de H₀ em matrizes densas de Rips

O commit `ab49891` mantém o algoritmo de Prim e constrói cada símplice quando a aresta entra na floresta. O caminho geral guarda o vértice pai e o grau de cada candidato. Em matrizes Float32 a partir de 128 vértices, quando o índice da aresta cabe em 32 bits, uma chave de 64 bits combina o grau e o índice invertido. A varredura contígua permite usar SIMD. Desempatar pelo índice invertido preserva a floresta de Kruskal e a ordem das fusões.

| Matriz e limiar | Floresta Julia anterior → atual | Chamada pública Julia anterior → atual | Ripser 1.2.1, H₀ isolado | SciPy 1.17.1, single linkage |
| --- | ---: | ---: | ---: | ---: |
| Esfera S³, 6.144 vértices, Float32, limiar infinito | 80,08 ms → 27,36 ms | 251,35 ms → 199,09 ms | 4.872,69 ms | 140,82 ms |
| Três grupos com empates, 6.144 vértices, Float32, limiar 1,125 | 60,15 ms → 27,64 ms | 231,84 ms → 198,94 ms | 359,36 ms | 128,24 ms |

As medições usaram seis blocos alternados em Julia, num único núcleo lógico. O menor lote Julia durou 3,401 s. A chamada pública recebe a matriz já carregada e inclui validação, cópia e metadados dos intervalos. Os IC de 95% das razões pareadas foram 0,360–0,362 e 0,471–0,475 na floresta, e 0,778–0,793 e 0,853–0,859 na chamada completa, respectivamente. No controle Float64 com 4.096 vértices e empates, a chamada pública passou de 190,17 ms para 183,57 ms, com IC 0,955–0,970.

O Ripser recebeu distâncias triangulares em Float32. O adaptador removeu a preparação de colunas de H₁, que a versão 1.2.1 também executa em `dim_max=0`. Sem essa alteração, o Ripser levou 887,71 ms no caso dos três grupos, com os mesmos intervalos, em três blocos. O SciPy recebeu as mesmas distâncias em formato condensado Float64 e transformou as alturas da árvore em intervalos de H₀. [Código do Ripser 1.2.1](https://github.com/Ripser/ripser/tree/v1.2.1) · [Single linkage no SciPy](https://docs.scipy.org/doc/scipy/reference/generated/scipy.cluster.hierarchy.linkage.html)

Os extremos dos 12.288 intervalos coincidiram exatamente entre os três programas. As versões Julia também preservaram a ordem dos intervalos e os IDs dos símplices. Na esfera, a versão atual ainda alocou 152,72 MB na chamada pública e teve 112,64 ms de coleta de lixo por chamada na mediana. A matriz copiada ocupa 150,99 MB.

Passaram 194 verificações focadas em Julia 1.12.5 e 194 em Julia 1.10.10, com checagem de limites. Os grupos rodaram um por vez, com teto de 1 GiB e swap desativado. O pico foi de 692,7 MiB, com zero eventos de OOM. [Amostras, scripts, hashes e verificações](2026-12-01-rips-dense-h0-results.jsonl)

## Menos cópias e passadas na preparação de Rips

O commit `df31149` reaproveita a matriz de distâncias recém-alocada para nuvens euclidianas densas em Float32 e Float64. Matrizes fornecidas diretamente continuam com uma cópia própria. Se a entrada densa já está pronta, tem pelo menos 4.096 vértices, diagonal zero e limiar automático, a cópia acumula os máximos das colunas para calcular o raio na mesma passagem. As verificações da matriz mantêm a ordem de erros anterior.

| Entrada e operação | Julia anterior | Julia atual | SciPy 1.17.1 | Ripser 1.2.1, H₀ isolado | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: |
| Matriz Float32, 6.144 vértices, preparação com raio automático | 162,01 ms | 149,23 ms | — | — | 0,916–0,926 |
| Matriz Float32, 4.096 vértices, preparação com raio automático | 120,05 ms | 115,09 ms | — | — | 0,955–0,965 |
| Esfera S³ Float32, 6.144 pontos até H₀ | 589,10 ms | 431,96 ms | 175,06 ms | 5.150,84 ms | 0,721–0,744 |
| Elipsoide Float64, 4.096 pontos até H₀ | 421,24 ms | 269,56 ms | 69,00 ms | — | 0,629–0,647 |

A chamada Julia para nuvens parte das coordenadas residentes e calcula H₀ até limiar infinito. O SciPy calcula distâncias condensadas com `pdist`, aplica single linkage e converte as alturas em intervalos. O Ripser calcula suas distâncias nativas em Float32 a partir das mesmas coordenadas. O adaptador pula a preparação de H₁. As versões Julia alternaram em seis blocos de ao menos 3,408 s em um núcleo lógico, com um trabalhador de BLAS. O IC usa bootstrap pareado das razões de tempo médio dos blocos. [Distâncias no SciPy](https://docs.scipy.org/doc/scipy/reference/generated/scipy.spatial.distance.pdist.html) · [Código do Ripser](https://github.com/Ripser/ripser/tree/v1.2.1)

As matrizes e os raios do ensaio de preparação coincidiram bit a bit, assim como os extremos ordenados e os IDs dos símplices dos 10.240 intervalos das nuvens nas duas versões Julia. Os extremos dos pares externos diferiram em até 7.06e-06 em Float32 e 3.99e-14 em Float64, com as mesmas contagens. Na esfera, as alocações gerenciadas por chamada passaram de 304,21 para 153,21 MB. No elipsoide, foram de 270,47 para 136,25 MB. No ensaio com limiar explícito em matriz pronta, fundir a validação de simetria e a cópia passou de 149,90 ms para 221,23 ms no piloto. Essa variante ficou experimental.

Em processos separados para a esfera, o pico do grupo passou de 629,4 para 492,5 MiB, incluindo importação e aquecimento. Passaram 154 verificações da suíte de Rips em cada versão Julia, 1.12.5 e 1.10.10, e 58 verificações adicionais dos grafos de raio em Julia 1.12.5. O controle de matriz de precisão mista passou 4 verificações. A suíte manteve as 2 falhas esperadas. Todos os grupos foram executados um por vez com teto de 1 GiB e swap desativado. O pico da rodada foi de 654,2 MiB, com zero eventos de OOM. [Amostras, receitas, hashes e verificações](2026-12-01-rips-owned-distances-results.jsonl)

## Conversão em blocos da matriz euclidiana de Rips

O commit `fc2408a` usa o produto triangular do BLAS e calcula as distâncias em blocos de 32 para entradas euclidianas densas Float32 ou Float64 com pelo menos 1.024 pontos e até 16 coordenadas. Cada distância é espelhada depois da conversão, e a verificação de positividade acontece enquanto o bloco está em cache. Pares que podem perder precisão são recalculados por subtração direta de coordenadas conforme a tolerância da métrica. O validador original mantém a ordem das mensagens de erro.

| Entrada e operação | Julia anterior | Julia atual | SciPy 1.17.1 | IC 95% da razão atual/anterior |
| --- | ---: | ---: | ---: | ---: |
| Esfera S³ Float32, 6.144 pontos até H₀ | 428,65 ms | 201,03 ms | 174,55 ms | 0,458–0,463 |
| Elipsoide Float64, 4.096 pontos até H₀ | 267,58 ms | 174,33 ms | 68,76 ms | 0,645–0,651 |
| Esfera S³ Float32, 6.144 pontos, preparação com raio automático | 390,12 ms | 164,59 ms | — | 0,415–0,418 |

Os dois caminhos Julia partiram das mesmas coordenadas residentes, com seis pares de blocos alternados em um núcleo lógico. O menor bloco Julia durou 3,401 s. O intervalo de confiança usa bootstrap das razões pareadas dos tempos médios dos blocos. O SciPy calcula as distâncias condensadas com `pdist`, usa a árvore geradora mínima de `linkage(..., method="single")` e converte as alturas em intervalos com limiar infinito. [Distâncias no SciPy](https://docs.scipy.org/doc/scipy/reference/generated/scipy.spatial.distance.pdist.html) · [Implementação de single linkage](https://raw.githubusercontent.com/scipy/scipy/v1.17.1/scipy/cluster/_hierarchy.pyx)

Na esfera, a matriz de distâncias e o raio coincidiram bit a bit. Os extremos e os IDs ordenados dos símplices dos 10.240 intervalos também coincidiram bit a bit. As contagens do SciPy coincidiram e a diferença dos extremos ficou dentro da tolerância definida para cada tipo. A suíte de Rips passou 172 verificações em Julia 1.12.5 e 172 em Julia 1.10.10, mantendo as duas falhas esperadas. As verificações adicionais de dimensão e seleção de backend passaram 44 casos.

No elipsoide, o coletor respondeu por 110,4 ms de mediana na revisão atual. Subtrair a coleta por chamada deixou uma mediana de 64,0 ms. Com as distâncias já construídas, o piloto do Prim em Float64 mediu 16,8 ms no caminho atual e 18,6 ms com duas passadas vetorizadas, com as mesmas arestas ordenadas.

Todas as execuções usaram teto de 1 GiB e swap desativado. O cgroup encerrou o primeiro piloto de múltiplas variantes. Cada variante foi medida em um processo próprio na repetição. Os ensaios oficiais e os testes chegaram a 556,9 MiB de pico, com zero eventos de OOM. [Amostras, scripts, hashes e picos por processo](2026-12-01-rips-triangular-distances-results.jsonl)

## H₀ euclidiano a partir das coordenadas

O commit `47530a7` usa Prim sobre distâncias ponto a ponto em `ripserer(pontos; alg=:reduced_rips, dim_max=0)`. O cálculo tem memória linear no número de pontos para uma dimensão fixa. A varredura inclui a escolha canônica do símplice nos empates e calcula o raio automático durante as mesmas leituras. O H₀ passou a aceitar de 1 a 16 coordenadas. Em 2D e 3D, limiares finitos explícitos continuam usando o KD-tree.

| Entrada | Julia anterior | Julia ponto a ponto | SciPy 1.17.1 | fastcluster 1.3.0 | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: |
| Elipsoide 4D Float64, 4.096 pontos | 177,62 ms (denso) | 20,41 ms | 68,39 ms | 22,68 ms | 0,122–0,127 |
| Esfera S³ Float32, 6.144 pontos | 205,60 ms (denso) | 47,03 ms | 173,26 ms | 50,62 ms | 0,236–0,237 |
| Nuvem 3D Float64, 8.192 pontos, raio automático | 1054,21 ms (reduced Rips) | 90,46 ms | — | — | 0,084–0,087 |
| Nuvem 4D Float64, 12.288 pontos | — | 259,38 ms | 752,18 ms | 200,95 ms | — |

Cada sequência de medição partiu de coordenadas residentes e usou seis blocos por execução. Os pares Julia alternaram a ordem, com intervalo de confiança calculado por bootstrap das razões pareadas dos tempos médios dos blocos. O bloco Julia mais curto durou 3,401 s. A tabela usa limiar infinito quando o raio automático não está indicado. O SciPy usa `pdist` com single linkage sobre distâncias condensadas. O fastcluster usa `linkage_vector` com single linkage euclidiano. Ambos incluem a conversão em intervalos H₀. [Implementação do SciPy](https://raw.githubusercontent.com/scipy/scipy/v1.17.1/scipy/cluster/_hierarchy.pyx) · [Implementação do fastcluster](https://raw.githubusercontent.com/fastcluster/fastcluster/v1.3.0/src/fastcluster.cpp)

Os 30.720 intervalos coincidiram bit a bit com a referência Julia do grafo de vizinhança relativa usando as mesmas distâncias ponto a ponto, incluindo os símplices de nascimento e morte e o limiar. As contagens dos pares externos coincidiram e os extremos ficaram dentro da tolerância de 2 × 10⁻¹². O caminho denso usa o produto de Gram, com arredondamento próprio. A suíte de reduced Rips passou 319 verificações em Julia 1.12.5 e 319 em Julia 1.10.10 com checagem de limites.

No elipsoide de 4.096 pontos, as alocações gerenciadas caíram de 136,25 para 1,84 MB por chamada. Na esfera, caíram de 153,21 para 2,57 MB. O pico isolado na primeira chamada da esfera, incluindo a inicialização, foi de 481,0 MiB no modo denso e 316,4 MiB no modo ponto a ponto. Na nuvem de 12.288 pontos, a matriz densa Float64 sozinha exigiria 1,125 GiB. Os testes e ensaios rodaram em um núcleo, um processo por vez, com teto de 1 GiB e swap desativado. O pico geral foi de 690,3 MiB, com zero eventos de OOM. [Amostras, receitas e picos por processo](2026-12-01-rips-pointwise-h0-results.jsonl)

## Uma avaliação por par no Prim euclidiano

O commit `bb2e335` mantém os vértices ainda ativos em um prefixo compacto. A remoção troca o vértice selecionado pelo último do prefixo, preservando os rótulos originais para ordenar símplices empatados. Cada par de pontos é avaliado uma vez. Com raio automático, essa distância atualiza a excentricidade dos dois extremos. O último vértice usa as distâncias já acumuladas.

| Entrada | Julia ponto a ponto anterior | Julia atual | SciPy 1.17.1 | fastcluster 1.3.0 | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: |
| Esfera S³ Float32, 6.144 pontos | 48,73 ms | 17,06 ms | 173,26 ms | 50,62 ms | 0,362–0,368 |
| Nuvem 3D Float64, 8.192 pontos, raio automático | 86,29 ms | 35,55 ms | — | — | 0,423–0,432 |
| Nuvem 4D Float64, 12.288 pontos | 187,01 ms | 65,41 ms | 752,18 ms | 200,54 ms | 0,360–0,372 |

O fastcluster foi medido novamente na nuvem de 12.288 pontos. As demais referências externas vêm da rodada anterior com as mesmas coordenadas e a mesma afinidade de CPU. Os pares Julia alternaram em seis blocos por revisão, com duração mínima de 3,400 s. Os hashes dos 26.624 intervalos, de seus símplices e dos limiares coincidiram com a referência anterior nas três nuvens. Passaram 319 verificações em Julia 1.12.5 e 319 em Julia 1.10.10, com checagem de limites. Os grupos rodaram isolados com pico de 407,6 MiB, teto de 1 GiB, swap desativado e zero eventos de OOM. [Amostras, receitas e verificações](2026-12-01-rips-single-scan-h0-results.jsonl)

## Borůvka com poda espacial para H₀ euclidiano

O commit `e0ae9d5` usa Borůvka com um percurso de pares de nós do KD-tree no backend `:reduced_rips` para nuvens elegíveis com pelo menos 16.384 pontos de duas a quatro coordenadas. A busca descarta pares de caixas quando pertencem ao mesmo componente ou quando a distância mínima já supera as melhores arestas candidatas. O critério mantém pares com graus iguais para respeitar a ordem dos símplices. No raio automático, a mesma árvore limita a busca do vizinho mais distante. Um orçamento de trabalho devolve casos desfavoráveis ao Prim. O commit `a08c66a` elevou o orçamento mínimo perto do limiar de ativação, onde a primeira versão gastava tempo na busca antes de voltar ao Prim. Esse ajuste mantém o mesmo orçamento a partir de 32.768 pontos. [Algoritmo dual-tree de March, Ram e Gray](https://www.mlpack.org/papers/emst.pdf)

| Entrada | Julia Prim | Julia espacial | mlpack 4.8.0 | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: |
| Nuvem 4D, 16.384 pontos | 114,93 ms | 35,92 ms | — | 0,344–0,356 |
| Nuvem 3D, 49.152 pontos | 976,91 ms | 53,46 ms | 96,49 ms (folha 4) | 0,077–0,088 |
| Nuvem 4D, 49.152 pontos | 1030,13 ms | 116,61 ms | 251,10 ms (folha 4) | 0,124–0,129 |
| Nuvem 4D, 49.152 pontos, raio automático | 1330,07 ms | 120,05 ms | — | 0,102–0,103 |
| Nuvem 3D, 98.304 pontos | — | 133,34 ms | 202,00 ms (folha 4) | — |

Os tempos incluem a construção da árvore e dos intervalos a partir das coordenadas residentes. O mlpack usa a ligação Python do seu Borůvka C++ e inclui ordenar os graus para produzir os intervalos H₀. Cada dimensão usou o melhor tamanho de folha entre 1, 4, 8, 16 e 32 no piloto de 49.152 pontos. Os tempos Julia usaram seis blocos por revisão, alternados quando havia dois braços. O menor bloco durou 3,402 s. Os intervalos de confiança usam bootstrap das razões pareadas dos tempos médios. A nuvem de 16.384 pontos foi medida novamente após o ajuste do orçamento. Na nuvem de 98.304 pontos, o Prim foi executado para conferir o resultado. [Implementação do mlpack 4.8.0](https://raw.githubusercontent.com/mlpack/mlpack/4.8.0/src/mlpack/methods/emst/emst_main.cpp)

Os hashes dos 262.144 intervalos, dos símplices e dos limiares coincidiram com o Prim em todos os ensaios. Os extremos retornados pelo mlpack ficaram dentro da tolerância de 2 × 10⁻¹². Passaram 355 verificações em Julia 1.12.5 e 355 em Julia 1.10.10 com checagem de limites, incluindo empates em grade, cortes finitos e esgotamento do orçamento. As 36 verificações espaciais também passaram com NearestNeighbors 0.4.20. Os grupos rodaram separados, com teto de 1 GiB e swap desativado. O pico observado foi 423,0 MiB, com zero eventos de OOM. [Amostras, receitas e verificações](2026-12-01-rips-spatial-h0-results.jsonl)

## Poda ao quadrado e limiares finitos em H₀

O commit `e0eb0aa` usa limites de distância ao quadrado durante a poda e calcula a raiz quando uma aresta ainda pode melhorar um componente. A conversão do limite arredonda para fora para preservar empates de graus. Em 4D e 5D, cada ponto também pode dispensar uma folha inteira do KD-tree. O backend `:reduced_rips` passou a tentar a busca espacial com limiar finito em 2D e 3D e com nuvens 5D a partir de 32.768 pontos. O Prim continua cobrindo a busca densa em dimensões maiores. [Consulta ponto–nó no mlpack](https://raw.githubusercontent.com/mlpack/mlpack/4.8.0/src/mlpack/methods/emst/dtb_rules_impl.hpp)

| Entrada | Julia anterior | Julia atual | mlpack 4.8.0 | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: |
| Nuvem 3D, 49.152 pontos, limiar 0,05 | 229,17 ms | 48,94 ms | 96,66 ms (folha 4) | 0,275–0,277 |
| Grade 2D embaralhada, 49.152 pontos, limiar 1 | 128,07 ms | 43,68 ms | — | 0,358–0,362 |
| Elipsoide 4D, 49.152 pontos | 116,88 ms | 94,03 ms | — | 0,804–0,830 |
| Gaussiana 4D, 49.152 pontos | 1184,24 ms | 171,79 ms | 481,48 ms (folha 1) | 0,154–0,155 |
| Elipsoide 5D, 49.152 pontos | 1142,13 ms | 239,44 ms | 647,60 ms (folha 1) | 0,221–0,223 |
| Gaussiana 5D, 49.152 pontos | 1111,84 ms | 385,48 ms | 979,76 ms (folha 1) | 0,355–0,359 |
| Gaussiana 5D, 32.768 pontos | 490,90 ms | 239,15 ms | — | 0,514–0,518 |

O braço anterior usa a busca por raio em 2D e 3D com limiar finito, Borůvka com retorno ao Prim em 4D e Prim em 5D. O mlpack calcula a árvore geradora mínima e aplica o mesmo limiar para formar os intervalos. Para cada nuvem, usamos o melhor tamanho de folha de um piloto entre 1, 4, 8 e 16. Os braços Julia alternaram em seis blocos. O bloco mais curto durou 3,402 s. O intervalo de confiança usa bootstrap das razões pareadas dos tempos médios dos blocos.

Os hashes dos 327.680 intervalos, seus símplices e seus limiares coincidiram entre as revisões Julia. As contagens de componentes do mlpack coincidiram e os extremos ficaram dentro de 2 × 10⁻¹². Passaram 380 verificações em Julia 1.12.5 e 380 em Julia 1.10.10 com checagem de limites. Os testes incluem distâncias ao quadrado distintas que arredondam para o mesmo grau. As 61 verificações espaciais também passaram com NearestNeighbors 0.4.20. Nos pilotos, as arestas iniciais tomadas da ordem do KD-tree tiveram resultados mistos e a nuvem 6D exigiu um orçamento maior. Os grupos rodaram um por vez, com teto de 1 GiB e swap desativado. O pico foi de 449,3 MiB, com zero eventos de OOM. [Amostras, receitas e verificações](2026-12-01-rips-squared-pruning-results.jsonl)

## Prim em blocos para H₀ de 6 a 16 dimensões

O commit `cc9615b` usa blocos de 64 pontos a partir de 16.384 pontos em seis a dezesseis dimensões. A projeção usa os eixos de maior dispersão interquartil em uma amostra de até 256 pontos. A distância ao quadrado na projeção permite descartar candidatos antes de calcular todas as coordenadas. O limite inclui margem para o arredondamento das somas e das raízes. O Prim mantém a ordem canônica dos símplices e resolve empates apenas nos blocos que atingem o menor grau. Em limiares finitos, a busca inicia um novo componente quando esgota as arestas dentro do corte.

No raio automático, o backend tenta primeiro a busca exata do raio pelo KD-tree. Se a busca esgotar o orçamento, os blocos acumulam as excentricidades ao quadrado durante a varredura. O ensaio automático 8D conferiu o raio retornado pelo KD-tree com o raio do Prim anterior.

| Entrada | Julia anterior | Julia atual | fastcluster 1.3.0 | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: |
| Elipsoide 6D, 49.152 pontos | 1193,28 ms | 713,18 ms | 4022,16 ms | 0,612–0,618 |
| Gaussiana 8D, 49.152 pontos, limiar 0,6 | 1473,20 ms | 654,38 ms | 4650,23 ms | 0,450–0,457 |
| Gaussiana 8D, 49.152 pontos, raio automático | 1850,87 ms | 967,38 ms | — | 0,526–0,531 |
| Gaussiana 12D, 32.768 pontos | 892,25 ms | 495,03 ms | — | 0,554–0,559 |
| Gaussiana 16D, 32.768 pontos | 1190,77 ms | 632,26 ms | 3115,35 ms | 0,547–0,562 |
| Nuvem 16D com valores extremos, 16.384 pontos | 245,54 ms | 194,61 ms | — | 0,795–0,819 |

Os tempos partem das coordenadas residentes e incluem a produção dos intervalos. O fastcluster usa a interface vetorial de single linkage em C++ e aplica o mesmo limiar aos graus. Os braços Julia alternaram em seis blocos. O menor bloco durou 3,424 s. O intervalo de confiança usa bootstrap das razões pareadas dos tempos médios dos blocos. [Código do fastcluster 1.3.0](https://raw.githubusercontent.com/fastcluster/fastcluster/v1.3.0/src/fastcluster.cpp)

Os hashes dos 229.376 intervalos, dos símplices e dos limiares coincidiram entre as revisões Julia. As contagens de componentes e os extremos finitos também coincidiram nas três comparações com fastcluster. Passaram 413 verificações em Julia 1.12.5 e 413 em Julia 1.10.10 com checagem de limites. As 33 verificações da nova varredura também passaram com NearestNeighbors 0.4.20. Outras 55 verificações compararam o Prim nas onze dimensões inteiras de 6 a 16. Os pilotos incluem a escolha de eixos pela amplitude, que piorou com valores extremos, e duas versões intermediárias com perda de inferência corrigida antes da medição oficial. Os ensaios rodaram um por vez, com teto de 1 GiB e swap desativado. O pico foi de 467,9 MiB, com zero eventos de OOM. [Amostras, receitas e verificações](2026-12-01-rips-blocked-prim-results.jsonl)

## 1 de dezembro — Wasserstein esparso com folhas SIMD

O commit `9507508` vetoriza a contagem e a escrita das arestas elegíveis em folhas de até 32 colunas. A máscara preserva a ordem das arestas e permite uma escrita contígua quando toda a folha é elegível. Cada grafo usa 320 bytes adicionais para um vetor temporário reutilizado. Em W₂, o cálculo conserva a raiz e o arredondamento antes de elevar ao quadrado. No matching, o menor peso restante permite encerrar a varredura de faixas em caminhos que já têm um terminal melhor.

| Diagramas sintéticos | Julia anterior | Julia atual | Hera 3.13.0, δ = 1% | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: |
| Diádicos 4.096 × 4.096, W₁ | 78,15 ms | 70,34 ms | 354,76 ms | 0,899–0,904 |
| Diádicos 4.096 × 4.096, W₂ | 234,87 ms | 232,05 ms | 2.590,21 ms | 0,958–1,017 |
| Diádicos 8.192 × 8.192, W₂ | 1.472,91 ms | 1.429,07 ms | 7.637,39 ms | 0,967–0,974 |
| 512 grupos, 32.768 × 40.960, W₂ | 85,73 ms | 84,68 ms | 50.452,36 ms | 0,961–0,995 |
| 128 grupos densos, 16.384 × 24.576, W₂ | 370,11 ms | 366,20 ms | — | 0,969–1,001 |

Os tempos partem dos diagramas já carregados e medem a chamada de distância. Cada revisão Julia rodou seis blocos de pelo menos 3,4 s, com ordem alternada em um núcleo. O intervalo usa reamostragem das seis razões pareadas entre medianas dos blocos. As duas revisões Julia devolveram os mesmos valores de distância e os mesmos pares de índices para as cinco entradas. O Hera fornece uma referência aproximada para distância. O erro observado ficou dentro do δ solicitado. Com δ = 10⁻⁶, as medianas do Hera foram 585,19 ms e 3.154,32 ms nos casos 4.096 × 4.096 e 9.452,49 ms em W₂ no caso 8.192 × 8.192. [Documentação do GUDHI Hera](https://gudhi.inria.fr/python/latest/wasserstein_distance_user.html)

No piloto, o grafo W₂ 32.768 × 40.960 caiu de 25,63 para 22,07 ms. Em um caso de grupos densos, subiu de 21,08 para 22,39 ms. O solver denso por grupo reduziu seu tempo isolado de 278,61 para 235,15 ms nesse caso. Sua regra de empate difere da usada pelo solver esparso, que continua no código. Acrescentar arestas com redimensionamento piorou a construção e aumentou as alocações.

Passaram 408 verificações da suíte de matching em Julia 1.12.5 e 408 em Julia 1.10.10 com checagem de limites. Os processos rodaram um por vez, com teto de 1 GiB, swap desativado e pico registrado de 689,9 MiB, sem eventos de OOM. O caso com 512 grupos retomou os pares de medição após uma interrupção, com o mesmo hash de saída. [Amostras, receitas e verificações](2026-12-01-wasserstein-sparse-speed-results.jsonl)

## 1 de dezembro — Ordem de processamento de grupos no Wasserstein

O commit `77d5af8` mantém juntas as linhas cujos intervalos de colunas se sobrepõem. Grupos com intervalos disjuntos usam colunas independentes, por isso o solver pode processá-los em sequência para melhorar a localidade dos acessos. A ordem relativa das linhas dentro de cada grupo preserva a regra de empate. A detecção usa a primeira e a última coluna de cada linha antes de distribuir as arestas por peso.

| Entrada W₂ | Julia anterior | Julia atual | IC 95% atual/anterior |
| --- | ---: | ---: | ---: |
| 128 grupos densos, 16.384 × 24.576 | 368,12 ms | 319,60 ms | 0,865–0,873 |
| 128 grupos, um de maior persistência, 16.384 × 24.576 | 297,21 ms | 253,01 ms | 0,846–0,857 |
| Diádicos misturados, 8.192 × 8.192 | 1.433,89 ms | 1.440,16 ms | 1,003–1,012 |

A chamada de distância foi medida em seis blocos pareados de pelo menos 3,4 s por revisão, em um núcleo, com os diagramas residentes. Os pares de índices e as distâncias coincidiram nos três casos. O perfil anterior à mudança atribuiu 10.505 de 11.493 amostras do caso misturado à busca de caminhos de aumento. A linha que lê o peso e o potencial da coluna apareceu em 3.303 amostras. Os pilotos com um limite de potencial por grupo e um atalho para a melhor coluna livre tiveram resultados inferiores ao de apenas agrupar as linhas. No caso misturado, filtrar as arestas em blocos de 16 ou 32 por máscara também preservou os pares, com medianas isoladas de 1,604 e 1,480 s contra 1,287 s da varredura escalar. O Hera usa consultas de proximidade em árvore k-d no algoritmo de leilão. O custo observado no solver exato concentra-se nos acessos indiretos aos potenciais da coluna e nas comparações durante a varredura. [Kerber, Morozov e Nigmetov](https://arxiv.org/abs/1606.03357)

Passaram 412 verificações em Julia 1.12.5 e 412 em Julia 1.10.10 com checagem de limites. Os processos rodaram um por vez, com teto de 1 GiB, swap desativado e pico registrado de 502,8 MiB, sem eventos de OOM. [Amostras, perfil e verificações](2026-12-01-wasserstein-component-order-results.jsonl)

## 1 de dezembro — Colunas compactas no Wasserstein esparso

O commit `872970a` guarda os índices das colunas em `UInt16` para grafos com até 65.535 colunas. A montagem das folhas e a distribuição por peso usam a mesma largura de índice. Os pesos, potenciais e comparações continuam em `Float64`. As cinco entradas devolveram os mesmos pares de índices e as mesmas distâncias.

| Entrada | Julia anterior | Julia atual | Redução da alocação por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: |
| Diádicos misturados, 4.096 × 4.096, W₁ | 68,83 ms | 68,07 ms | 3,40 MB | 0,968–0,993 |
| Diádicos misturados, 8.192 × 8.192, W₂ | 1.449,42 ms | 1.441,74 ms | 12,14 MB | 0,962–1,003 |
| Diádicos misturados, 16.384 × 16.384, W₂ | 3.301,73 ms | 3.267,46 ms | 24,81 MB | 0,958–0,996 |
| 128 grupos densos, 16.384 × 24.576, W₂ | 325,20 ms | 252,69 ms | 6,29 MB | 0,767–0,793 |
| 512 grupos, 32.768 × 40.960, W₂ | 94,09 ms | 92,70 ms | 2,76 MB | 0,974–0,992 |

Cada revisão rodou seis blocos de pelo menos 3,4 s em um núcleo, com ordem alternada e diagramas carregados. A alocação é medida pela Julia durante cada chamada. Os intervalos usam as medianas dos blocos pareados.

No grafo W₂ de 8.192 × 8.192 com 6.070.952 arestas reais, só o solver Julia passou de 1.346,53 para 1.295,80 ms. O LAPJVsp do SciPy 1.17.1 levou 8.932,47 ms no mesmo grafo residente, com uma coluna privada de exclusão por linha. O custo da exclusão foi representado pelo menor subnormal positivo para conservar a aresta no CSR do SciPy. Os dois solvers devolveram os mesmos pares e o mesmo custo calculado com os pesos originais. Em uma comparação anterior de distância completa, o Hera levou 7.637,39 ms com tolerância relativa de 1% no mesmo par de diagramas. [Documentação do LAPJVsp](https://docs.scipy.org/doc/scipy/reference/generated/scipy.sparse.csgraph.min_weight_full_bipartite_matching.html) · [Documentação do Hera](https://gudhi.inria.fr/python/latest/wasserstein_distance_user.html)

No caso dos 128 grupos densos, a fase isolada de montagem do grafo caiu de 162,28 para 94,73 ms. Distribuir as arestas por peso ficou entre 11,74 e 11,91 ms. Cada fase acumulou pelo menos 3,4 s de medição.

O piloto com um limite adicional antes de carregar o potencial da coluna aumentou o tempo do solver misturado. Agrupar potencial e ocupação na mesma célula também piorou esse caso. Guardar os custos diretamente na fila de prioridade teve resultados mistos entre entradas e larguras de índice.

Passaram 416 verificações de matching com checagem de limites em cada versão, Julia 1.10.10 e 1.12.5, incluindo a coluna 65.535 e a primeira coluna que exige o caminho de 32 bits. Os processos rodaram um por vez, com teto de 1 GiB, swap desativado, pico registrado de 447,1 MiB e zero eventos de OOM. [Amostras, receitas e verificações](2026-12-01-wasserstein-compact-columns-results.jsonl)

## 1 de dezembro — Escrita contínua e ordenação de vizinhos no ToMATo

O commit `4087709` usa um cursor contínuo para preencher a adjacência compacta na grade 2D. O vetor cresce quando os candidatos exigem mais espaço e seu comprimento é ajustado ao final. Na preparação do ToMATo, a densidade usa as linhas de vizinhos da grade e a ordenação acontece depois de remover os vizinhos de densidade menor ou igual. Os vizinhos restantes são ordenados pelo ID original antes de escolher a bacia e avaliar os contatos. Isso conserva os empates, incluindo os testes com zero sinalizado.

| Entrada, preparação e seis cortes | Julia anterior | Julia atual | SciPy + GUDHI | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: |
| Uniforme 2D, 1.048.576 pontos | 2.004,80 ms | 1.961,05 ms | — | 0,916–1,259 |
| Uniforme 2D, 262.144 pontos | 402,87 ms | 369,21 ms | — | 0,813–0,957 |
| Uniforme 2D em ranks, 262.144 pontos | 501,87 ms | 479,59 ms | 1.006,33 ms | 0,952–0,962 |
| Uniforme 3D, 262.144 pontos | 511,15 ms | 513,63 ms | — | 0,978–1,020 |
| Ilhas 2D, 131.072 pontos | 188,73 ms | 182,30 ms | — | 0,938–1,048 |

Cada revisão usou seis blocos de pelo menos 3,4 s, em um núcleo e com as coordenadas residentes. O intervalo usa as medianas dos blocos pareados. Entre as revisões Julia, coincidiram as densidades brutas, os estados preparados, os rótulos e os diagramas de fusão. A comparação externa usou vizinhança por raio e ranks estáveis da décima distância. SciPy 1.17.1 construiu a vizinhança e estimou a densidade. GUDHI 3.13.0 produziu as mesmas seis partições. [Manual de agrupamento do GUDHI](https://gudhi.inria.fr/python/latest/clustering.html)

Os pilotos compararam o cursor contínuo, a ordenação após a filtragem, uma varredura direta de distâncias e uma variante da seleção de ordem com pivô de três valores e redução vetorizada de empates. As variantes da seleção não deram ganhos consistentes. Na nuvem de um milhão de pontos, a busca da âncora após ordenar os vizinhos levou 1.898,83 ms. A variante que escolhe a âncora durante a filtragem levou 1.912,75 ms na comparação pareada do fluxo completo, com as mesmas saídas. A suíte funcional passou 330 verificações em Julia 1.10.10 e 330 em Julia 1.12.5 com checagem de limites. As duas execuções completas do Aqua atingiram o teto do cgroup ao abrir subprocessos. Passaram as verificações em um processo, incluindo detecção de ambiguidades, parâmetros de tipo, exports, extras, compatibilidade e pirataria de métodos. A análise de dependências não utilizadas e tarefas persistentes do Aqua ficou sem resultado. Os ensaios rodaram um escopo por vez com teto de 1 GiB e swap desativado. O maior pico registrado nos escopos concluídos foi de 780,8 MiB. [Amostras, receitas e verificações](2026-12-01-tomato-deferred-neighbor-sort-results.jsonl)

## 1 de dezembro — Contagem de interseções em uma passada no Mapper

O commit `625591f` reaproveita a representação das incidências do nervo simples. Quando a cobertura indexada contém até duas incidências por observação em média, a construção dos nervos com limiar atualiza as contagens à medida que encontra novos membros. A primeira incidência fica no vetor de pontos, e as próximas encadeiam as anteriores. A cobertura com mais incidências continua a usar listas contíguas. IDs fora da faixa densa seguem pelo caminho com dicionário. Cada ponto conta uma vez por conjunto e os critérios usam os comprimentos originais dos conjuntos.

| Entrada | Julia anterior | Julia atual | KeplerMapper | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: |
| Mapper 1D, MinCount, 1.048.576 pontos | 441,72 ms | 386,82 ms | — | 0,826–0,923 |
| Nervo 1D, MinCount, 1.048.576 pontos | 31,89 ms | 6,36 ms | 1.550,33 ms | 0,195–0,201 |
| Mapper 2D, Jaccard, 1.048.576 pontos | 630,73 ms | 521,56 ms | — | 0,811–0,848 |
| Nervo 2D, sobreposição moderada, 524.288 pontos | 19,69 ms | 7,85 ms | — | 0,394–0,404 |
| Nervo 2D, Percentage, sobreposição alta, 262.144 pontos | 31,60 ms | 31,01 ms | — | 0,966–1,009 |
| Nervo simples 2D, 1.048.576 pontos | 102,65 ms | 101,93 ms | — | 0,975–1,001 |

As revisões Julia devolveram os mesmos nós e arestas em todas as entradas. As duas medições do fluxo completo partem da lente residente. A comparação direta com KeplerMapper 2.1.0 passa aos dois solvers as mesmas listas de membros e exige pelo menos três pontos compartilhados por aresta. Os hashes das arestas coincidiram. Cada braço usou seis blocos de pelo menos 3,4 s em um núcleo. O intervalo usa as medianas dos blocos pareados. [GraphNerve do KeplerMapper](https://kepler-mapper.scikit-tda.org/en/latest/reference/stubs/kmapper.GraphNerve.html)

No piloto com sobreposição alta e membros repetidos, contar por listas encadeadas aumentou tempo e alocação. Empacotar as duas primeiras incidências por ponto ficou atrás da variante encadeada nos dois casos de menor sobreposição. Passaram 47 verificações focadas de nervos e integração em Julia 1.12.5, com checagem de limites e duas threads. No perfil do Mapper 1D após a mudança, 2102 de 2182 amostras passaram pela construção da cobertura. O crescimento dos vetores de membros apareceu em 2008 amostras. Contar as incidências antes de reservar os vetores é o próximo experimento indicado pelo perfil.

As medições rodaram um escopo por vez, com teto de 1 GiB, swap desativado, pico registrado de 416,9 MiB e zero OOM. [Amostras, receitas e verificações](2026-12-01-mapper-counted-nerve-results.jsonl)

## 1 de dezembro — Alocação exata das coberturas do Mapper

O commit `b741c10` conta os membros de cada intervalo ou célula em uma primeira passada e preenche vetores com comprimento exato na segunda. Em 1D, o caminho entra quando a razão entre o número de pontos da lente e o número de intervalos atinge 8.192. Em 2D, ele se aplica a grades densas indexadas a partir de 131.072 pontos. Até 262.144 pontos e 255 intervalos por eixo, a grade guarda os quatro extremos de cada busca em bytes, com até 1 MiB de memória temporária. A ordem dos intervalos, das células e dos IDs é preservada. Ambas as passadas consultam os mesmos limites fechados.

| Entrada | Julia anterior | Julia atual | Redução da alocação por chamada | KeplerMapper | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mapper 1D, 1.048.576 pontos | 199,20 ms | 128,07 ms | 16,07 MB | — | 0,632–0,657 |
| Mapper 2D, 1.048.576 pontos | 588,20 ms | 317,70 ms | 26,32 MB | — | 0,535–0,548 |
| Mapper 2D, 262.144 pontos concentrados | 13,64 ms | 12,83 ms | 4,52 MB | — | 0,929–0,970 |
| Cobertura 2D, 524.288 pontos, sobreposição alta | 852,60 ms | 308,05 ms | 61,42 MB | — | 0,357–0,370 |
| Cobertura 1D, 1.048.576 pontos, limites do KeplerMapper | 192,75 ms | 26,29 ms | 16,53 MB | 265,62 ms | 0,135–0,138 |
| Cobertura 1D, 65.536 pontos | 0,51 ms | 0,50 ms | 0,00 MB | — | 0,969–0,977 |

As duas revisões Julia usaram as mesmas lentes residentes, coberturas e parâmetros. As medições do Mapper incluem a cobertura e a montagem do grafo com o refinador trivial. A comparação da cobertura isolada com KeplerMapper 2.1.0 parte dos mesmos limites já ajustados. Coincidiram os vetores de membros, a ordem das células e, nas chamadas completas, os grafos. Os braços usaram seis blocos de pelo menos 3,4 s em um núcleo. O intervalo usa as medianas dos blocos pareados. [Coberturas do KeplerMapper](https://kepler-mapper.scikit-tda.org/en/latest/reference/stubs/kmapper.Cover.html)

Os pilotos avaliaram reservas por amostragem e armazenamento dos intervalos encontrados em pares de 16 bits e tuplas de 8 ou 16 bits. Recalcular as buscas foi mais rápido nas grades maiores e manteve menor alocação. A primeira regra de ativação perdeu tempo em 65.536 pontos em 1D e ao repetir as buscas na grade concentrada. Os seletores finais mantêm a passada única nas coberturas menores e guardam os intervalos quando o vetor temporário cabe no limite de 1 MiB. No perfil final do Mapper 2D, 2665 de 3910 amostras passaram pela construção da cobertura, com 1153 na materialização da segunda coordenada da lente. Passaram 54 verificações focadas em Julia 1.12.5, com checagem de limites e duas threads. Os processos rodaram um escopo por vez com teto de 1 GiB, swap desativado, pico registrado de 439,2 MiB e zero OOM. [Amostras, receitas e verificações](2026-12-01-mapper-exact-pullback-results.jsonl)

## 1 de dezembro — Ajuste dos eixos da cobertura 2D do Mapper

O commit `bf2e06c` usa os extremos da lente diretamente nas estratégias uniforme e logarítmica. A cobertura manual reutiliza seus intervalos. Para os quantis, o ajuste ordena em lugar a projeção temporária que já precisa materializar. A função pública de cobertura por quantis preserva o vetor recebido. Estratégias personalizadas recebem as duas projeções independentes da lente antes do ajuste.

| Entrada | Julia anterior | Julia atual | Redução da alocação por chamada | KeplerMapper | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mapper com intervalos uniformes, 1.048.576 pontos | 413,20 ms | 245,83 ms | 16,78 MB | — | 0,544–0,653 |
| Mapper com quantis, 524.288 pontos | 225,17 ms | 43,80 ms | 8,39 MB | — | 0,164–0,228 |
| Mapper com intervalos uniformes e logarítmicos, 262.144 pontos | 15,19 ms | 14,18 ms | 4,19 MB | — | 0,929–0,936 |
| Cobertura manual 2D, 262.144 pontos | 6,09 ms | 5,80 ms | 4,19 MB | 310,42 ms | 0,940–0,955 |

Nos ensaios do Mapper, as revisões Julia partiram da lente residente e usaram o refinador trivial e o nervo de Jaccard. As listas de membros e os grafos coincidiram. A cobertura manual isolada foi medida com os mesmos limites do KeplerMapper 2.1.0, com os mesmos membros em cada célula e na mesma ordem. Cada braço rodou seis blocos de pelo menos 3,4 s em um núcleo. O intervalo usa as medianas dos blocos pareados. [Coberturas do KeplerMapper](https://kepler-mapper.scikit-tda.org/en/latest/reference/stubs/kmapper.Cover.html)

No piloto com um milhão de pontos, o redutor de extremos aplicado separadamente por eixo foi mais rápido do que o laço manual que calculava os dois extremos juntos. No perfil após a mudança, reservar o vetor de ligações do nervo apareceu em 1108 de 2617 amostras. Passaram 75 verificações focadas em Julia 1.12.5 com checagem de limites e duas threads, incluindo os efeitos de um ajuste personalizado sobre a lente. Os ensaios rodaram um escopo por vez com teto de 1 GiB, swap desativado, pico de 381,2 MiB e zero OOM. [Amostras, receitas e verificações](2026-12-01-mapper-axis-fit-results.jsonl)

## 1 de dezembro — Nervo do Mapper com incidências em blocos

O commit `eebeb1f` reutiliza os vetores de incidências em blocos de 32.768 pontos e soma as contribuições de cada par de conjuntos em um vetor triangular de contagens. O caminho se aplica aos nervos simples e com limiar em coberturas ordenadas de baixa ou média sobreposição. As guardas limitam o custo do acumulador ao espaço de um vetor de índices por ponto, com até 1.024 conjuntos. Pontos repetidos no mesmo conjunto contribuem uma única vez. Listas desordenadas ou IDs fora da faixa mantêm os caminhos anteriores.

| Entrada | Julia anterior | Julia atual | Redução da alocação por chamada | KeplerMapper | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mapper 2D com Jaccard, 1.048.576 pontos | 223,64 ms | 218,12 ms | 6,25 MB | — | 0,971–0,993 |
| Mapper 2D com nervo simples, 1.048.576 pontos | 223,09 ms | 221,12 ms | 6,50 MB | — | 0,981–0,998 |
| Nervo isolado 2D, MinCount, 1.048.576 pontos | 100,68 ms | 10,98 ms | 6,51 MB | — | 0,106–0,110 |
| Nervo isolado 2D, sobreposição moderada, 524.288 pontos | 7,77 ms | 8,43 ms | 3,28 MB | — | 1,074–1,095 |
| Nervo isolado 2D, MinCount, 262.144 pontos | 2,17 ms | 2,27 ms | 1,60 MB | 1.345,18 ms | 1,042–1,051 |
| Nervo isolado 2D, alta sobreposição, 262.144 pontos | 29,10 ms | 28,97 ms | 0,00 MB | — | 0,988–1,002 |

Os ensaios completos partem da lente residente e incluem a geração dos membros e do grafo. KeplerMapper 2.1.0 recebeu as mesmas listas de membros no controle do nervo isolado e usou três pontos compartilhados como limiar. Os grafos coincidiram, incluindo seus hashes de arestas. Cada braço rodou seis blocos de pelo menos 3,4 s em um núcleo. Os tempos da tabela são medianas das medianas dos blocos. O intervalo de confiança reamostra os seis pares de blocos. [GraphNerve do KeplerMapper](https://kepler-mapper.scikit-tda.org/en/latest/reference/stubs/kmapper.GraphNerve.html)

No nervo isolado com 1.048.576 pontos, o percentil 90 ficou em 102,67 ms antes e 102,20 ms depois, pela mediana dos percentis dos blocos. Nos casos isolados de 262.144 e 524.288 pontos, economizar alocação custou cerca de 5% e 8% na mediana, respectivamente. No perfil do Mapper completo com Jaccard, a construção da cobertura apareceu em 2115 de 2453 amostras e o nervo em 312. Montar os vetores de membros da cobertura é o próximo ponto a investigar.

O piloto com as duas primeiras incidências empacotadas economizou alocação nas coberturas de menor sobreposição, com tempos parecidos. Remover a reserva inicial e crescer a lista encadeada perdeu tempo e aumentou as alocações. Passaram 84 verificações focadas em Julia 1.12.5 com checagem de limites e duas threads, incluindo pontos repetidos e interseções entre vários blocos. Os ensaios rodaram um escopo por vez com teto de 1 GiB, swap desativado, pico de 380,7 MiB e zero OOM. [Amostras, receitas e verificações](2026-12-01-mapper-blocked-nerve-results.jsonl)

## 1 de dezembro — Tabelas para localizar intervalos no Mapper 2D

O commit `6ba925f` pré-calcula as faixas de intervalos em até 4.096 posições por eixo. Cada entrada ocupa dois bytes. Posições que contêm limites preservam a busca exata pelos extremos fechados. A seleção volta à busca anterior se uma amostra da lente visitar frequentemente essas posições.

| Entrada | Julia anterior | Julia atual | Aumento da alocação por chamada | giotto-tda | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: |
| Mapper 2D uniforme, 1.048.576 pontos, heap de 700 MiB | 39,07 ms | 35,20 ms | 16,3 KiB | — | 0,901–0,908 |
| Mapper 2D uniforme, 1.048.576 pontos, heap de 425 MiB | 226,80 ms | 222,41 ms | 16,3 KiB | — | 0,977–0,989 |
| Cobertura 2D concentrada, 524.288 pontos | 18,96 ms | 9,40 ms | 16,3 KiB | — | 0,484–0,500 |
| Cobertura 2D logarítmica, 262.144 pontos | 18,88 ms | 5,49 ms | 16,2 KiB | — | 0,289–0,292 |
| Cobertura 2D com pontos nos limites, 524.288 pontos | 13,06 ms | 13,16 ms | 16,4 KiB | — | 0,995–1,009 |
| Cobertura 2D com limites do giotto-tda, 262.144 pontos | 15,11 ms | 6,97 ms | 8,2 KiB | 3.445,57 ms | 0,456–0,464 |

As duas versões Julia devolveram as mesmas listas de membros na mesma ordem e o mesmo grafo onde medido. No controle externo, o `CubicalCover.transform` do giotto-tda 0.6.2 recebeu a mesma lente e os mesmos limites por eixo. O ensaio converteu os limites abertos para os limites fechados equivalentes em Float64 antes de chamar o TDAmapper. Os hashes das listas de membros coincidiram. O giotto-tda devolve uma matriz booleana dos membros e o TDAmapper devolve os vetores de índices. Cada braço rodou seis blocos de 3,4 s ou mais em um núcleo. Os tempos são as medianas das medianas por bloco. O intervalo de confiança reamostra os pares de blocos. [Código do CubicalCover no giotto-tda 0.6.2](https://github.com/giotto-ai/giotto-tda/blob/v0.6.2/gtda/mapper/cover.py)

Com o limite sugerido de heap em 425 MiB, o coletor de lixo consumiu 81,5% do tempo acumulado na versão anterior do Mapper uniforme e 83,1% na atual. Com 700 MiB, essas frações ficaram em 9,1% e 10,3%. O valor de 700 MiB é um parâmetro do ensaio. O teto rígido de 1 GiB valeu em ambos. Empacotar as faixas para todos os pontos melhorou o piloto concentrado, com custo de cerca de 1 MiB nesse caso. A tabela por eixo obteve uma mediana menor naquele piloto com cerca de 128 KiB temporários. As tabelas compactadas do commit usam até 16 KiB para as entradas dos dois eixos.

Passaram 97 verificações focadas em Julia 1.12.5 com checagem de limites. Os ensaios rodaram um escopo por vez, com swap desativado, pico de 524,2 MiB e zero OOM. A instalação isolada do giotto-tda teve pico de 755,5 MiB sob as mesmas restrições. [Amostras, receitas e verificações](2026-12-01-mapper-grid-interval-bins-results.jsonl)

## 1 de dezembro — Vetores de membros apenas para células ocupadas no Mapper 2D

O commit `32af2d2` deixa vazias as posições das células sem membros na grade temporária. O caminho de uma passada cria um vetor na primeira ocorrência de cada célula. Os caminhos com contagem prévia alocam diretamente no tamanho final apenas quando o total é positivo. A compactação preserva a ordem das células, a ordem dos índices e a independência dos vetores devolvidos.

| Entrada | Células ocupadas / possíveis | Julia anterior | Julia atual | Redução de alocação por chamada | KeplerMapper | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Mapper 2D completo, 1.048.576 pontos | 1.534 / 262.144 | 40,32 ms | 37,20 ms | 8,352 MB | — | 0,901–0,960 |
| Cobertura diagonal, 2.097.152 pontos | 1.534 / 262.144 | 57,56 ms | 54,22 ms | 8,352 MB | — | 0,921–0,960 |
| Cobertura uniforme, 1.048.576 pontos | 16.384 / 16.384 | 28,37 ms | 28,53 ms | 0,000 MB | — | 0,991–1,018 |
| Cobertura diagonal com cache, 262.144 pontos | 574 / 36.864 | 4,97 ms | 4,57 ms | 1,166 MB | — | 0,918–0,921 |
| Cobertura diagonal em uma passada, 98.304 pontos | 382 / 16.384 | 1,62 ms | 1,52 ms | 0,515 MB | — | 0,927–0,941 |
| Cobertura uniforme em uma passada, 98.304 pontos | 16.379 / 16.384 | 3,12 ms | 3,04 ms | 0,000 MB | — | 0,959–0,974 |
| Cobertura diagonal com limites do KeplerMapper, 262.144 pontos | 142 / 2.304 | 3,86 ms | 3,68 ms | 0,070 MB | 1.950,64 ms | 0,949–0,960 |

O Mapper completo usou refinador trivial e nervo de Jaccard. As duas versões Julia devolveram listas de membros idênticas e o mesmo grafo, onde medido. No controle externo, as implementações receberam a mesma lente e os mesmos limites já ajustados. O KeplerMapper 2.1.0 devolveu o mesmo hash das listas, incluindo a ordem das células. O controle compara as rotinas de cobertura isolada. O KeplerMapper devolve linhas da lente com seus IDs e o TDAmapper devolve vetores de IDs. [Implementação de Cover no KeplerMapper](https://kepler-mapper.scikit-tda.org/en/latest/_modules/kmapper/cover.html)

Os tempos são medianas das medianas de seis blocos pareados de pelo menos 3,4 s por versão em um núcleo. O intervalo de confiança reamostra os pares de blocos. Na entrada de 2.097.152 pontos, os bytes alocados por chamada caíram de 39,91 para 31,56 MB. No Mapper completo, a alocação caiu de 35,98 para 27,63 MB. Os dados brutos também registram o tempo no coletor de lixo e os percentis 90.

Um piloto separado de construção de espaços em MetricSpaces comparou a conversão direta para vetores estáticos à implementação atual. Para 1.048.576 tuplas, as duas medições de referência ficaram entre 60,90 e 71,54 ms. A variante direta fez 3,95 ms e alocou 16,78 MB ante 134,22 MB. As saídas tinham o mesmo tipo e os mesmos pontos. Os lotes do piloto duraram pelo menos 1,5 s. O código integrado nesta rodada está no TDAmapper.

Passaram 103 verificações focadas em Julia 1.12.5 com checagem de limites. Os ensaios rodaram um escopo por vez, com teto de 1 GiB, swap desativado, pico de 569,9 MiB e zero OOM. [Amostras, receitas e verificações](2026-12-01-mapper-occupied-grid-cells-results.jsonl)

## 1 de dezembro — Conversão direta de listas de pontos no MetricSpaces

O commit `4112b0a` valida as dimensões em uma passada sem guardar um vetor de comprimentos. A construção fica em vetores estáticos e converte diretamente para o mesmo tipo de coordenada devolvido pela revisão anterior. A otimização beneficia as listas usadas para alimentar o Mapper.

| Entrada | Julia anterior | Julia atual | Alocação por chamada | KeplerMapper | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: |
| Conversão de 1.048.576 tuplas | 52,86 ms | 4,36 ms | 134,22 → 16,78 MB | — | 0,062–0,087 |
| Conversão de 524.288 vetores | 19,42 ms | 4,05 ms | 67,11 → 8,39 MB | — | 0,193–0,215 |
| Conversão de 262.144 pontos heterogêneos | 146,11 ms | 130,08 ms | 56,63 → 46,14 MB | — | 0,855–0,902 |
| Mapper desde as tuplas, 1.048.576 pontos | 155,90 ms | 40,97 ms | 161,85 → 44,40 MB | — | 0,228–0,292 |
| Mapper com limites do KeplerMapper, 262.144 pontos | 9,08 ms | 5,34 ms | 38,90 → 9,53 MB | 2,72 s | 0,584–0,593 |

O teste ponta a ponta inclui a conversão da lista de coordenadas, a construção da cobertura, o refinador trivial e o nervo simples. Na comparação com KeplerMapper 2.1.0, ambos receberam a mesma lista de pares, os mesmos limites já ajustados e uma única classe por célula. Os hashes de membros e arestas coincidiram em 142 vértices e 282 arestas. A conversão para a matriz NumPy entrou no tempo do KeplerMapper. [API do KeplerMapper](https://kepler-mapper.scikit-tda.org/en/latest/reference/stubs/kmapper.KeplerMapper.html)

Os tempos são medianas das medianas de seis blocos pareados de pelo menos 3,4 s por versão em um núcleo. O intervalo de confiança reamostra os pares de blocos. A versão Julia anterior e a atual produziram objetos do mesmo tipo e com os mesmos pontos. Nos ensaios completos, também coincidiram as coberturas e os grafos. No Mapper de 1.048.576 pontos, a fração acumulada de tempo no coletor de lixo foi de 61,5% na versão anterior e 28,0% na atual.

Rodaram 304 testes do MetricSpaces, 10 verificações da Aqua, 17 controles de compatibilidade do construtor e 103 testes focados do TDAmapper em Julia 1.12.5. O Julia 1.10.10 passou em 36 testes de tipos e de compatibilidade do construtor. O commit `4d3b217` ajusta apenas a asserção de entrada vazia. O erro de entrada vazia coincide com a revisão anterior em cada versão do Julia. O primeiro escopo de testes atingiu 1 GiB e concluiu a Aqua antes de parar na importação da dependência opcional de testes. A suíte de execução foi repetida separadamente com as dependências de testes no ambiente. Os benchmarks rodaram um escopo por vez, com teto de 1 GiB, swap desativado, pico de 583,1 MiB e zero OOM. [Amostras, receitas e verificações](2026-12-01-metricspaces-static-point-input-results.jsonl)

## 1 de dezembro — Cópia contígua de coordenadas para matrizes

Os commits `2049a7c` no MetricSpaces e `629c0e0` no TDARipserer copiam os vetores estáticos Float32 e Float64 em sequência para uma matriz independente. As séries de cópia usaram os commits `58d9728` e `7a4fa40`, com tipos de coordenadas concretos. Os commits seguintes preservam também o comportamento anterior para tipos de coordenadas que são uniões. O MetricSpaces usa o mesmo caminho ao preparar as coordenadas de referência para a matriz de distâncias e o Mapper o usa ao materializar a entrada do refinador KMeans.

| Operação | Julia anterior | Julia atual | Alocação por chamada | Comparação externa | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: |
| Matriz de 1.048.576 pontos 2D, MetricSpaces | 8,00 ms | 4,30 ms | 16,777 → 16,777 MB | NumPy 2.4.6, 0,62 ms | 0,538–0,541 |
| Matriz de 1.048.576 pontos 2D, TDARipserer | 5,50 ms | 4,33 ms | 16,777 → 16,777 MB | NumPy 2.4.6, 0,62 ms | 0,778–0,803 |
| Matriz de 262.144 pontos Float32 em 12D, MetricSpaces | 4,01 ms | 3,14 ms | 12,583 → 12,583 MB | — | 0,779–0,785 |
| Refinador KMeans do Mapper, 262.144 pontos | 7,23 ms | 6,50 ms | 23,070 → 23,070 MB | — | 0,625–1,168 |
| Filtração de Rips por raio em grade de 65.536 pontos | 42,93 ms | 42,62 ms | 52,482 → 52,482 MB | SciPy 1.17.1, 26,30 ms | 0,971–1,013 |

Os ensaios usaram seis pares de blocos de pelo menos 3,4 s por versão em um núcleo. Os tempos da tabela são medianas das medianas dos blocos. As duas revisões Julia produziram matrizes, rótulos e pesos idênticos. A comparação da cópia no NumPy usa coordenadas residentes contíguas, com pontos em linhas em Python e em colunas em Julia. A filtração em Julia e a consulta por raio seguida de CSC ponderada do SciPy retornaram as mesmas 130.560 arestas com os mesmos pesos. [Cópia no NumPy](https://numpy.org/doc/stable/reference/generated/numpy.copy.html) · [Consulta por raio do SciPy](https://docs.scipy.org/doc/scipy/reference/generated/scipy.spatial.cKDTree.query_pairs.html)

No piloto das matrizes de distâncias, algumas variantes de aritmética alteraram o último bit e uma variante por blocos falhou no controle da diagonal. A ordem por colunas ajudou o caso Float32 em 64 dimensões com o resultado pré-alocado. No caso Float64 em 64 dimensões, a mesma alteração passou de 19,69 para 86,59 ms. A mudança integrada atua na cópia das coordenadas.

Passaram 313 testes do MetricSpaces, 103 do TDAmapper e 178 testes de filtrações do TDARipserer. A suíte de Rips também registrou 2 testes já marcados como quebrados. O teste isolado de cópia e de tipos de coordenada passou em 36 verificações no Julia 1.12.5 e 36 no Julia 1.10.10. Os benchmarks finais rodaram um escopo por vez, com teto de 1 GiB, swap desativado, pico de 554,3 MiB e zero OOM. [Amostras, receitas e verificações](2026-12-01-contiguous-point-matrix-results.jsonl)

## 1 de dezembro — Pares de subárvores e CSC direta nos grafos de raio de Rips

O commit `f3c2bc8` usa a travessia de pares da KD-tree para obter candidatos em nuvens euclidianas grandes de até quatro dimensões. Cada peso aceito é calculado uma vez e inserido nas duas orientações. A CSC fica ordenada por contagem e duas passadas de propagação das arestas. A filtração assume a matriz que acabou de construir, com pesos positivos, simetria e corte já garantidos.

| Entrada | Arestas | Julia anterior | Julia atual | Alocação por chamada | SciPy 1.17.1 | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Grade 2D, 65.536 pontos | 130.560 | 44,06 ms | 15,63 ms | 51,87 → 19,65 MB | 27,10 ms | 0,342–0,364 |
| Grade 2D, 262.144 pontos | 523.264 | 353,09 ms | 85,79 ms | 230,16 → 72,59 MB | 111,84 ms | 0,226–0,254 |
| Nuvem uniforme 2D, 65.536 pontos | 242.021 | 77,74 ms | 25,00 ms | 75,25 → 28,82 MB | 39,95 ms | 0,294–0,333 |
| Grade Float32 3D com limiar exatamente 1, 64.000 pontos | 187.200 | 75,91 ms | 26,79 ms | 58,82 → 22,93 MB | — | 0,344–0,359 |
| Nuvem uniforme 4D, 32.768 pontos | 466.447 | 210,94 ms | 46,16 ms | 112,91 → 44,95 MB | — | 0,207–0,270 |
| Controle em 8D, 8.192 pontos | 25.810 | 53,84 ms | 53,29 ms | 11,02 → 10,13 MB | — | 0,966–0,999 |

Cada revisão Julia usou seis blocos pareados de pelo menos 3,4 s em um núcleo. Os tempos são medianas das medianas dos blocos. Em toda chamada, as revisões Julia produziram os mesmos limites, índices CSC e pesos bit a bit. Os ensaios externos incluem a construção da árvore, a consulta por raio e a montagem da CSC ponderada. As arestas coincidiram em todas as comparações. Os pesos coincidiram bit a bit nas grades. Na nuvem 2D, a maior diferença entre Julia e SciPy foi 8.67e-19. [Consulta por pares no SciPy](https://docs.scipy.org/doc/scipy/reference/generated/scipy.spatial.cKDTree.query_pairs.html)

No piloto na grade de 65.536 pontos, consultar ponto a ponto e preparar as coordenadas esparsas levou 32,08 ms. Converter as coordenadas em CSC levou 1,83 ms e validar e copiar a matriz levou 1,48 ms. A travessia em pares com montagem ordenada por contagem montou o grafo em 8,06 ms com a árvore residente. O controle de oito dimensões seguiu o caminho ponto a ponto e reutilizou a CSC que ele produziu.

Passaram 147 verificações com NearestNeighbors 0.4.29 e 147 com 0.4.20, incluindo limiares exatos e seus floats vizinhos. A suíte de filtrações teve 178 testes aprovados e duas expectativas já marcadas como quebradas. Os escopos de teste e benchmark rodaram um por vez, com teto de 1 GiB, swap desativado, pico de 528,8 MiB e zero OOM. [Amostras, receitas e verificações](2026-12-01-rips-paired-radius-csc-results.jsonl)

## 1 de dezembro — Caixas delimitadoras ajustadas para Rips por raio em 5–16 dimensões

O commit `36c288a` reutiliza as caixas ajustadas que já serviam ao cálculo euclidiano de H₀. Em nuvens esparsas a partir de 2.048 pontos, a travessia elimina pares de caixas e aplica um segundo limite entre o ponto e a outra folha. Cada par candidato passa pela mesma avaliação do peso e pelo limiar inclusivo antes de montar a CSC. A amostra de densidade seleciona a consulta ponto a ponto para nuvens com vizinhanças grandes.

| Entrada | Arestas | Julia anterior | Julia atual | Alocação por chamada | SciPy por pares | SciPy distância esparsa | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Nuvem 8D, 8.192 pontos | 25.810 | 54,15 ms | 22,13 ms | 10,13 → 5,31 MB | 90,92 ms | — | 0,404–0,417 |
| Nuvem 8D, 32.768 pontos | 74.610 | 286,07 ms | 149,06 ms | 36,70 → 19,14 MB | 833,51 ms | — | 0,517–0,523 |
| Nuvem 12D em Float32, 12.288 pontos | 102.377 | 532,29 ms | 158,19 ms | 26,28 → 10,65 MB | — | — | 0,289–0,300 |
| Nuvem 16D, 8.192 pontos | 10.580 | 218,02 ms | 122,76 ms | 11,98 → 7,32 MB | 133,60 ms | 273,29 ms | 0,557–0,566 |
| Controle de maior densidade em 8D, 2.048 pontos | 286.907 | 56,58 ms | 57,76 ms | 72,77 → 72,78 MB | — | — | 0,989–1,041 |

Cada versão Julia rodou seis blocos pareados de pelo menos 3,4 s em um núcleo. As duas revisões produziram as mesmas colunas, índices e pesos bit a bit em todas as chamadas. As referências do SciPy 1.17.1 incluem construir a árvore e a CSC ponderada. As arestas externas também coincidiram e a maior diferença absoluta nos pesos foi 2.22e-16. [Consulta por pares](https://docs.scipy.org/doc/scipy/reference/generated/scipy.spatial.cKDTree.query_pairs.html) · [Matriz esparsa de distâncias](https://docs.scipy.org/doc/scipy/reference/generated/scipy.spatial.cKDTree.sparse_distance_matrix.html)

Na investigação da busca 8D, consultas com pontos estáticos reduziram o tempo do grafo de 50,03 para 37,55 ms com a árvore residente. A travessia de caixas com limite adicional entre ponto e folha passou a 20,24 ms nesse piloto. Na nuvem de 12.288 pontos em 12D, essa variante caiu de 489,93 para 152,12 ms. A série principal começa pelas coordenadas residentes e inclui construir a árvore.

Passaram 221 verificações com NearestNeighbors 0.4.29, 221 com 0.4.20 e 413 verificações da suíte de Rips reduzido, incluindo os testes de H₀ que usam as mesmas caixas. Os escopos rodaram um por vez com teto de 1 GiB, swap desativado, pico de 488,3 MiB e zero OOM. [Amostras, receitas e verificações](2026-12-01-rips-tight-radius-bounds-results.jsonl)

## 1 de dezembro — Vetores topológicos truncados sem materializar os pares

O commit `8e41b8b` guarda em um heap somente os `k` maiores valores. A busca prioriza um prefixo das barras mais persistentes e termina quando a próxima meia persistência é menor ou igual ao menor valor no heap. Para cada barra, basta considerar até `k` extremos anteriores por direção do plano. Um parceiro fora da lista em sua direção de maior diferença já tem `k` concorrentes com distância limitada igual ou maior. Nos diagramas compactos em que a meia persistência mínima cobre o diâmetro, a cauda dispensa ordenação. O espaço de trabalho é linear no número de barras e no comprimento da saída. [Definição do vetor na publicação original](https://geometrica.saclay.inria.fr/Steve.Oudot/papers/coo-stbp3ds-15/coo-stbp3ds-15.pdf#page=6)

| Entrada | k | Julia anterior | Julia atual | GUDHI 3.13.0 | SciPy 1.17.1 em blocos | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Sintético disperso, 4.096 barras | 10 | 430,24 ms | 25,22 µs | 259,48 ms | 384,11 ms | 448,32 MB → 199,10 kB | 0,000058–0,000059 |
| Sintético concentrado, 4.096 barras | 10 | 413,60 ms | 92,39 µs | 295,90 ms | 554,30 ms | 448,32 MB → 231,90 kB | 0,000214–0,000242 |
| Saída longa, 1.024 barras | 512 | 14,69 ms | 30,21 µs | 8,82 ms | 25,91 ms | 22,46 MB → 48,18 kB | 0,00203–0,00213 |
| Controle pequeno, 24 barras | 10 | 3,91 µs | 0,534 µs | 39,84 µs | 19,94 µs | 15,47 kB → 1,60 kB | 0,136–0,139 |
| H₁ do Bonsai 128³, 25.117 barras | 10 | — | 169,33 µs | — | 11,401 s | 889,93 kB | — |
| Sintético disperso, 262.144 barras | 10 | — | 2,84 ms | — | — | 11,23 MB | — |
| Sintético concentrado, 65.536 barras | 10 | — | 1,83 ms | — | — | 4,11 MB | — |

Cada célula é a mediana de seis blocos de pelo menos 3,6 s, em um núcleo, com o diagrama já em memória. As revisões Julia foram pareadas em ordem alternada. Em outro escopo, o GUDHI chamou o vetorizador público após ordenar as barras por persistência decrescente. Nessa versão, o triângulo superior usa o limite da coluna, e a ordenação garante que esse seja o menor dos dois limites. O tempo inclui a ordenação. O adaptador SciPy percorreu os pares em faixas de 512 barras, com seleção parcial em NumPy. A saída coincidiu bit a bit em todas as comparações. O GUDHI foi medido até 4.096 barras, porque sua implementação materializa matrizes quadradas. Os três diagramas maiores foram verificados com uma varredura independente dos pares que podiam atingir o último valor devolvido. [Código do GUDHI](https://gudhi.inria.fr/python/latest/_modules/gudhi/representations/vector_methods.html#TopologicalVector) · [Distâncias do SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.spatial.distance.cdist.html)

Passaram 1.589 verificações do pacote em Julia 1.12.5. A verificação de tarefas persistentes do Aqua ficou pendente após atingir o teto de memória. As outras verificações do Aqua passaram. O grupo de doctests registrou zero casos pela condição de versão existente. As versões 1.12.5 e 1.10.10 também passaram em 800 comparações diferenciais cada, com checagem de limites. Os escopos rodaram um por vez com teto de 1 GiB e swap desativado. Os picos foram 512,5 MiB para Julia e 492,0 MiB para a comparação externa. As verificações concluídas usaram o ambiente resolvido pelo Pkg.test, com pico de 552,4 MiB nos escopos de teste que terminaram. [Amostras, receitas e verificações](2026-12-01-topological-vector-results.jsonl)

## 1 de dezembro — Janelas exatas no kernel de espaço de escala

O commit `776b974` aplica o limite de arredondamento da gaussiana aos pares de barras. Se a diferença ao quadrado em um único eixo dividida por `8σ` já atinge 746, a contribuição desse par em Float64 é zero. O kernel usa janelas nesse eixo e acumula os pares restantes na mesma ordem. Para diagramas densos, uma amostra de ocupação mantém a avaliação direta com coordenadas e persistências compactas. O espaço de trabalho cresce linearmente com o número de barras. [Definição do kernel de espaço de escala](https://openaccess.thecvf.com/content_cvpr_2015/papers/Reininghaus_A_Stable_Multi-Scale_2015_CVPR_paper.pdf#page=4)

| Entrada | Barras | σ | Julia anterior | Julia atual | GUDHI 3.13.0 | SciPy 1.17.1 | Alocação Julia atual por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Esparso sintético | 1.024 × 1.536 | 0,001 | 12,29 ms | 438,21 µs | 91,31 ms | 599,91 µs | 196,88 kB | 0,0351–0,0359 |
| Esparso sintético | 8.192 × 12.288 | 0,001 | 788,70 ms | 7,58 ms | — | 13,91 ms | 1,66 MB | 0,0096–0,0097 |
| Controle denso | 2.048 × 3.072 | 0,7 | 56,49 ms | 52,13 ms | 294,85 ms | 51,81 ms | 123,02 kB | 0,911–0,929 |
| Controle denso com um ponto distante | 2.048 × 3.072 | 0,7 | 57,16 ms | 53,41 ms | — | — | 196,97 kB | 0,926–0,938 |
| H₁ do Bonsai, dois recortes | 4.096 × 6.144 | 0,000125 | 135,83 ms | 4,55 ms | 1,431 s | 4,06 ms | 828,06 kB | 0,0331–0,0338 |
| Esparso sintético em escala maior | 32.768 × 49.152 | 0,001 | — | 27,36 ms | — | 48,64 ms | 6,67 MB | — |

Cada tempo é a mediana de seis blocos de pelo menos 3,6 s, em um núcleo, com os diagramas residentes. As versões Julia alternaram a ordem dos blocos pareados. A anterior fazia o produto cartesiano sem alocar buffers por chamada. Os resultados Julia coincidiram bit a bit, incluindo uma execução de referência fora do cronômetro para o maior par, com 1.610.612.736 combinações possíveis.

O GUDHI usou `bandwidth = √(4σ)`, com ajuste do fator de normalização, e lotes de até 192 barras nos dois casos maiores. O adaptador SciPy usou árvores KD e reavaliou a fórmula nos pares retornados. No controle denso usou `cdist` em blocos. As maiores diferenças relativas foram 9,97e−8 para GUDHI e 8,49e−14 para SciPy. [Kernel do GUDHI](https://gudhi.inria.fr/python/latest/_modules/gudhi/representations/kernel_methods.html#PersistenceScaleSpaceKernel) · [Busca esparsa do SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.spatial.cKDTree.sparse_distance_matrix.html)

No recorte inteiro do Bonsai, a janela no eixo da morte reteve 390.921 pares, e 107.000 coincidiam também no eixo do nascimento. O adaptador esparso do SciPy foi mais rápido nesse recorte.

Passaram 574 verificações em cada uma das versões Julia 1.12.5 e 1.10.10, incluindo 400 comparações diferenciais e checagem de limites. Os escopos rodaram um por vez sob teto de 1 GiB, com swap desativado e zero OOM. O maior pico foi de 324,9 MiB. [Amostras, receitas e verificações](2026-12-01-scale-space-windows-results.jsonl)

## 1 de dezembro — Contagem exata de coincidências no kernel de espaço de escala

O commit `1258235` usa a grade inteira quando uma diferença de uma unidade já zera a gaussiana em Float64. Cada barra fora da diagonal tem persistência de pelo menos uma unidade. Para extremos coincidentes, a gaussiana vale um e a contribuição refletida já arredonda para zero. Uma tabela de contagens por par de extremos substitui a busca por janelas e a avaliação das exponenciais. A conversão final mantém o mesmo limite de saturação da soma sequencial de unidades em Float64.

| Entrada, σ = 0,000125 | Barras | Julia com janelas | Julia atual | GUDHI 3.13.0 | SciPy 1.17.1 | Alocação Julia por chamada | IC 95% atual/janelas |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| H₁ do Bonsai, recortes | 4.096 × 6.144 | 4,38 ms | 246,40 µs | 1,431 s | 4,06 ms | 828,06 kB → 382,98 kB | 0,0557–0,0566 |
| H₁ do Bonsai completo, dividido em duas metades | 12.558 × 12.559 | 22,96 ms | 567,54 µs | — | 34,71 ms | 2,20 MB → 740,10 kB | 0,0239–0,0251 |
| Grade sintética inteira | 131.072 × 196.608 | 655,12 ms | 18,53 ms | — | 103,00 ms | 26,73 MB → 16,60 MB | 0,0261–0,0308 |
| Controle esparso fracionário | 8.192 × 12.288 | 8,05 ms | 8,05 ms | — | — | 1,66 MB → 1,66 MB | 0,9994–1,0017 |

As duas revisões Julia coincidiram bit a bit. Cada mediana usa seis blocos de pelo menos 3,6 s, em um núcleo. A comparação Julia alterna a ordem com a revisão de janelas `776b974`. Para o recorte menor do Bonsai, as referências externas são as da rodada anterior. Os dois arquivos de entrada e o resultado têm os mesmos hashes. Nos dois diagramas inteiros maiores, o SciPy construiu as árvores KD dentro da medição. [Busca esparsa do SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.spatial.cKDTree.sparse_distance_matrix.html)

A suíte de kernels e as comparações diferenciais somaram 584 verificações em cada versão Julia 1.12.5 e 1.10.10, com checagem de limites. Cada escopo teve teto de 1 GiB, swap desativado e zero OOM. O maior pico foi 398,7 MiB. [Amostras, receitas e verificações](2026-12-01-scale-space-grid-results.jsonl)

## 1 de dezembro — Kernel de espaço de escala denso em blocos e grades diádicas

A implementação de `f42b840` calcula os argumentos de `exp` e `expm1` em blocos de 64 pares para permitir vetorização. A multiplicação e a soma seguem a ordem original. Quando as coordenadas pertencem a uma grade diádica compacta, o kernel codifica os extremos e as persistências com inteiros. Duas tabelas de cerca de 1 MiB cada, no máximo, guardam as exponenciais por distância ao quadrado e por produto das persistências. A escala é uma potência de dois, de modo que a conversão dos índices para os argumentos em Float64 é exata. A busca por janelas continua atendendo os pares esparsos. O commit `d0bfc29` tornou explícito o tipo das tuplas codificadas após o primeiro ensaio revelar despacho dinâmico no laço da tabela.

| Entrada | Barras | σ | Julia anterior | Julia atual | GUDHI 3.13.0 | SciPy 1.17.1 | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Denso contínuo | 2.048 × 3.072 | 0,7 | 51,74 ms | 40,09 ms | 294,85 ms | 51,81 ms | 123,02 kB → 124,11 kB | 0,7705–0,7753 |
| Denso contínuo em escala maior | 8.192 × 12.288 | 0,7 | 856,88 ms | 663,62 ms | — | 991,22 ms | 491,66 kB → 492,75 kB | 0,7707–0,7775 |
| Denso com barras próximas da diagonal | 4.096 × 4.096 | 0,7 | 124,57 ms | 96,88 ms | — | 134,68 ms | 196,75 kB → 197,84 kB | 0,7676–0,7895 |
| H₁ do Bonsai completo em duas metades | 12.558 × 12.559 | 16,0 | 1,713 s | 129,76 ms | — | 2,026 s | 603,02 kB → 2,31 MB | 0,0753–0,0760 |
| H₁ do Bonsai, recortes divididos por 16 | 4.096 × 6.144 | 0,0625 | 267,01 ms | 20,90 ms | 1,414 s | 314,88 ms | 245,90 kB → 1,56 MB | 0,0780–0,0790 |
| Controle esparso fracionário | 8.192 × 12.288 | 0,001 | 7,73 ms | 7,71 ms | — | 13,91 ms | 1,66 MB → 1,66 MB | 0,9950–1,0011 |

Cada mediana usa seis blocos de pelo menos 3,6 s, em um núcleo, com os diagramas já em memória. As revisões Julia alternaram a ordem e coincidiram bit a bit. As referências do denso menor e do controle esparso têm os mesmos hashes de entradas e resultado da rodada de janelas. Nas novas medições densas, o SciPy calculou distâncias ao quadrado com `cdist` e usou `expm1` para as barras próximas da diagonal. O GUDHI usou lotes de até 192 barras no recorte do Bonsai, com a mesma conversão de largura de banda e normalização da rodada anterior. As maiores diferenças relativas nas novas medições foram 3,01e−13 para GUDHI e 4,12e−11 para SciPy. [Kernel do GUDHI](https://gudhi.inria.fr/python/latest/_modules/gudhi/representations/kernel_methods.html#PersistenceScaleSpaceKernel) · [Distâncias do SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.spatial.distance.cdist.html)

Passaram 594 verificações em cada versão Julia 1.12.5 e 1.10.10, com checagem de limites. Os escopos rodaram um por vez com teto de 1 GiB, swap desativado e zero OOM. O maior pico foi de 310,0 MiB. [Amostras, pilotos e receitas](2026-12-01-scale-space-dense-results.jsonl)

## 1 de dezembro — Painéis limitados para as permutações de HSIC

O commit `17d2b09` calcula e soma os produtos das matrizes de Gram em painéis de até 32.768 elementos Float64, ou 256 KiB. Cada painel corresponde a uma subárvore da redução de Julia. A soma usa os mesmos pontos de divisão e a mesma ordem dentro de cada folha, mesmo quando um painel atravessa colunas. As cópias validadas são centralizadas no próprio armazenamento e a validação espectral permanece no teste completo.

| Operação | Observações | Permutações | Julia anterior | Julia atual | R dHSIC 2.2 | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Teste completo | 257 | 63 | 5,73 ms | 4,53 ms | 19,91 ms | 7,21 MB → 2,73 MB | 0,7625–0,8060 |
| Teste completo | 1.537 | 127 | 1,071 s | 628,41 ms | 2,745 s | 248,45 MB → 79,15 MB | 0,5667–0,5997 |
| Teste completo | 3.073 | 127 | 5,792 s | 4,177 s | 11,339 s | 987,66 MB → 310,07 MB | 0,7102–0,7211 |
| Gram já centralizada | 4.097 | 63 | 1,543 s | 980,84 ms | — | 136,36 MB → 4,43 MB | 0,6322–0,6408 |

As medianas vieram de seis blocos de pelo menos 3,6 s, em um núcleo. As duas revisões Julia alternaram a ordem de execução e coincidiram bit a bit na estatística observada, na distribuição nula, no p-valor e no próximo valor do gerador. O controle com Gram já centralizada isola a estatística e as permutações da validação e da centralização.

A comparação chamou o código original de `dhsic.test(K=…)` do R com as mesmas duas matrizes e as mesmas sequências de permutação. A estatística do R foi dividida pelo número de observações para equiparar as convenções. Os p-valores coincidiram e a maior diferença absoluta nas estatísticas foi 1,73e−18. A implementação do R recebe as matrizes Gram diretamente, sem a checagem de semidefinição positiva feita pelo teste completo de Julia. [Implementação do dHSIC 2.2](https://github.com/cran/dHSIC/blob/41c09b6a50d3271de86da016cc25fd05db0c7467/R/dhsic.test.R)

Passaram 1.296 verificações em cada versão Julia 1.12.5 e 1.10.10, com checagem de limites e sem o grupo Aqua. Cada escopo teve teto de 1 GiB e swap desativado. Em processos separados com 3.073 observações, o pico passou de 662,3 para 628,7 MiB, incluindo a carga das matrizes e a primeira chamada. O maior pico entre todos os escopos foi de 909,7 MiB, com zero OOM. [Amostras, receitas e verificações](2026-12-01-hsic-panel-results.jsonl)

## 1 de dezembro — Distâncias geodésicas com adjacência compacta

O commit `137315a` guarda vértices e pesos da mesma adjacência em memória contígua e reutiliza a fila de Dijkstra entre origens. Para nuvens euclidianas de até oito dimensões e poucos vizinhos, a busca ordena o eixo de maior amplitude e só visita candidatos cujo limite inferior permite entrar nos primeiros vizinhos. Empates seguem a ordem dos índices. A saída continua sendo a matriz densa de caminhos por origem, com infinitos entre componentes desconexas.

| Nuvem | Pontos | k | Julia anterior | Julia atual | SciPy 1.17.1 | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Espiral 3D | 2.048 | 8 | 3,031 s | 258,42 ms | 328,03 ms | 334,67 MB → 35,39 MB | 0,0839–0,0862 |
| Quadrado uniforme | 3.073 | 8 | 6,441 s | 534,90 ms | 832,18 ms | 776,45 MB → 78,61 MB | 0,0828–0,0831 |
| Grupos separados | 4.096 | 5 | 3,657 s | 159,29 ms | 27,30 ms | 1.247,23 MB → 136,35 MB | 0,0433–0,0439 |
| Quadrado uniforme (Manhattan) | 1.537 | 5 | 722,16 ms | 182,09 ms | 155,18 ms | 195,44 MB → 78,58 MB | 0,2516–0,2539 |

Cada implementação rodou seis blocos de pelo menos 3,6 s em um núcleo. As revisões Julia alternaram a ordem e coincidiram bit a bit nas quatro matrizes. A comparação com SciPy incluiu a busca de vizinhos com `cKDTree`, a montagem da adjacência e a chamada de `csgraph.dijkstra`. As posições finitas e os zeros coincidiram em todas as matrizes. A maior diferença relativa foi 5,23e−16. [Busca de vizinhos no SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.spatial.cKDTree.query.html) · [Dijkstra no SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.sparse.csgraph.dijkstra.html)

O SciPy foi 5,8× mais rápido nos grupos separados, onde apenas 1,16% das entradas da matriz são finitas. A próxima hipótese é restringir a transposição aos pares de vértices de cada componente. O caso Manhattan também ficou atrás do SciPy e ainda usa a busca exaustiva por vizinhos.

Passaram 375 verificações no Julia 1.12.5, incluindo a suíte funcional sem Aqua, e 68 no Julia 1.10.10, com a suíte geodésica. As duas versões passaram pelas mesmas 51 comparações bit a bit com a implementação anterior usando Graphs. Os escopos rodaram em série, com teto de 1 GiB e swap desativado. O maior pico foi de 894,4 MiB entre os escopos concluídos. Com 6.144 pontos, as matrizes também coincidiram bit a bit. O limite de memória encerrou o escopo antes do primeiro bloco cronometrado. A alocação na tabela soma as alocações Julia de uma chamada. [Amostras, código de reprodução e verificações](2026-12-01-geodesic-results.jsonl)

## 1 de dezembro — Transposição geodésica por componente

O commit `d3c6f5c` usa os componentes conexos para restringir a transposição aos pares de vértices de cada grupo. A matriz densa começa preenchida com `Inf`. Dijkstra grava em colunas contíguas e a transposição devolve cada caminho na linha da origem, preservando a ordem de soma em ponto flutuante. Em grafos conectados, a transposição continua cobrindo a matriz inteira.

| Nuvem | Pontos | k | Julia `137315a` | Julia atual | SciPy 1.17.1 | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| Grupos separados | 4.096 | 5 | 154,99 ms | 119,56 ms | 27,04 ms | 0,7612–0,7747 |
| Grupos separados | 5.120 | 5 | 201,91 ms | 141,54 ms | 38,11 ms | 0,6938–0,7048 |
| Espiral 3D conectada | 2.048 | 8 | 253,83 ms | 255,70 ms | 323,65 ms | 0,9973–1,0114 |

Cada implementação rodou seis blocos de pelo menos 3,6 s em um núcleo, da nuvem de pontos à matriz densa. As revisões Julia alternaram a ordem dos blocos e produziram matrizes idênticas bit a bit. O SciPy usou `cKDTree` e `csgraph.dijkstra`. O padrão de entradas finitas e de zeros coincidiu em todos os casos e a maior diferença relativa foi 5,23e−16.

No diagnóstico de 4.096 pontos com o grafo pronto, a mediana dos caminhos caiu de 69,1 para 32,5 ms em cinco chamadas com coleta de lixo prévia. O preenchimento da matriz com `Inf` levou 26,6 ms sozinho. A comparação completa da tabela inclui alocação e coleta de lixo durante os blocos. Com 5.120 pontos, reservar e preencher a matriz densa de 200 MiB a cada chamada ainda pesa na comparação com o SciPy, que foi 3,7× mais rápido nesse caso.

Passaram 392 verificações no Julia 1.12.5, com a suíte funcional sem Aqua, e 85 no Julia 1.10.10, com a suíte geodésica. Os escopos rodaram em série com teto de 1 GiB e swap desativado. Entre os escopos concluídos, o maior pico foi de 870,1 MiB. Com 6.144 pontos, a paridade da matriz também foi confirmada. O teto de memória encerrou a primeira tentativa de cronometragem e uma segunda execução interrompeu a amostragem ao detectar memória ainda residente. [Amostras, código de reprodução e verificações](2026-12-01-geodesic-components-results.jsonl)

## 1 de dezembro — Poda exata para vizinhos Manhattan

O commit `f9a4df7` usa a diferença absoluta em um eixo como limite inferior para a distância Manhattan. A busca percorre os candidatos no eixo de maior amplitude e para quando o menor limite restante excede a distância do último vizinho aceito. O índice original resolve empates. A busca indexada atende nuvens Float32 e Float64 de uma a oito dimensões com poucos vizinhos, dentro dos limites numéricos já usados pela busca euclidiana.

| Nuvem | Pontos | k | Julia `d3c6f5c` | Julia atual | SciPy 1.17.1 | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Quadrado uniforme (Manhattan) | 1.537 | 5 | 256,76 ms | 95,46 ms | 154,07 ms | 78,65 MB → 19,81 MB | 0,3654–0,3774 |
| Quadrado uniforme (Manhattan) | 4.096 | 8 | 2.784,12 ms | 852,08 ms | 1.358,47 ms | 548,28 MB → 138,03 MB | 0,3047–0,3668 |
| Espiral 3D (euclidiana) | 2.048 | 8 | 265,99 ms | 264,08 ms | — | 35,45 MB → 35,45 MB | 0,9885–0,9982 |

As medianas vieram de seis blocos de pelo menos 3,6 s em um núcleo, da nuvem de pontos à matriz densa. As revisões Julia alternaram a ordem dentro de cada bloco e coincidiram bit a bit nos três casos. O SciPy montou o grafo com `cKDTree.query(p=1)` e calculou os caminhos com `csgraph.dijkstra`. As matrizes Manhattan coincidiram exatamente com o SciPy nos dois tamanhos. [Busca de vizinhos no SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.spatial.cKDTree.query.html) · [Dijkstra no SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.sparse.csgraph.dijkstra.html)

Passaram 671 verificações no Julia 1.12.5, incluindo a suíte funcional sem Aqua, e 364 no Julia 1.10.10, incluindo a suíte geodésica. Os 270 testes em comum de vizinhança e paridade Manhattan cobriram empates, duplicatas e coordenadas em escalas diferentes. Os escopos rodaram em série com teto de 1 GiB e swap desativado. O maior pico foi de 741,2 MiB, sem OOM. [Amostras, código de reprodução e verificações](2026-12-01-geodesic-manhattan-results.jsonl)

## 1 de dezembro — Distâncias geodésicas de origens selecionadas

O commit `0c70783` acrescenta `sources` a `geodesic_distance`. A função monta o grafo da nuvem inteira, executa Dijkstra apenas para as origens pedidas e devolve uma matriz com uma linha por origem. A ordem e as repetições dos índices são preservadas. O exemplo do canal dobrado passou a pedir diretamente a única linha que usa.

| Nuvem | Pontos | Origens | k | Julia anterior e recorte | Julia com `sources` | SciPy 1.17.1 com `indices` | Alocação Julia por chamada |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Grupos separados | 4.096 | 1 | 5 | 123,68 ms | 5,68 ms | 4,67 ms | 136,55 MB → 2,16 MB |
| Quadrado uniforme | 16.384 | 16 | 8 | — | 126,49 ms | 56,35 ms | 17,08 MB |

Em 4.096 pontos, a linha calculada coincidiu bit a bit com o recorte da matriz completa. O IC 95% da razão de tempo atual/anterior ficou em 0,0453–0,0463. Em 16.384 pontos, a matriz pedida tem 2 MiB. A matriz completa teria 2 GiB, acima do teto do ensaio. Os valores coincidiram exatamente com o SciPy. Cada mediana veio de seis blocos de pelo menos 3,6 s em um núcleo. [Seleção de origens no SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.sparse.csgraph.dijkstra.html)

No diagnóstico de matriz completa, com grupos separados e 4.096 pontos, a coleta de lixo consumiu 68,2% do tempo. Preencher uma matriz já alocada com `Inf` levou 7,85 ms por chamada. Esses números incluem o efeito do limite de memória e da configuração de heap do ensaio.

No diagnóstico com 16.384 pontos, a construção do grafo levou em média 84,8 ms por chamada. Calcular as 16 linhas depois que o grafo estava pronto levou 14,0 ms. A busca de vizinhos e a montagem da adjacência concentram a próxima oportunidade de ganho nesse caso.

Passaram 779 verificações no Julia 1.12.5, incluindo a suíte funcional sem Aqua, e 472 no Julia 1.10.10, incluindo a suíte geodésica. As duas versões conferiram 96 recortes distintos da matriz anterior. Os escopos rodaram em série com teto de 1 GiB e swap desativado. O maior pico foi de 407,0 MiB e nenhum escopo foi encerrado por falta de memória. [Amostras, código de reprodução e verificações](2026-12-01-geodesic-sources-results.jsonl)

## 1 de dezembro — Árvore k-d exata na montagem do grafo geodésico

O commit `deeedc3` ativa uma árvore k-d balanceada em nuvens Float32 e Float64 de 2 a 4 dimensões com pelo menos 4.096 pontos e até 32 candidatos por consulta, incluindo a própria origem. Cada nó divide pelo eixo de maior amplitude e cada folha contém até 16 pontos. A árvore mantém a ordem original para desempatar vizinhos. Ela usa a diferença num único eixo como limite inferior, em aritmética compatível com o arredondamento da métrica.

A construção seleciona a mediana com `partialsort!` e particiona explicitamente os índices que ficaram dos dois lados. No protótipo, selecionar apenas a mediana deixou intervalos sobrepostos e enfraqueceu a poda. Com a partição corrigida, a busca de todos os vizinhos no quadrado de 16.384 pontos caiu de 58,4 para 7,2 ms no diagnóstico. [Seleção parcial em Julia](https://docs.julialang.org/en/v1/base/sort/#Base.Sort.partialsort!)

| Nuvem | Pontos | Origens | Julia `0c70783` | Julia atual | SciPy 1.17.1 | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Quadrado uniforme (euclidiana) | 16.384 | 16 | 130,53 ms | 73,28 ms | 54,91 ms | 17,08 MB → 17,87 MB | 0,5542–0,5838 |
| Quadrado uniforme (euclidiana) | 32.768 | 16 | 320,27 ms | 157,29 ms | 117,69 ms | 33,16 MB → 34,78 MB | 0,4906–0,4958 |
| Hipercubo 4D (Manhattan) | 8.193 | 16 | 193,12 ms | 43,95 ms | 47,49 ms | 8,66 MB → 9,20 MB | 0,2235–0,2302 |
| Grupos separados (euclidiana) | 4.096 | 1 | 5,56 ms | 3,44 ms | 4,47 ms | 2,16 MB → 2,35 MB | 0,6055–0,6227 |

Cada mediana usou seis blocos de pelo menos 3,6 s em um núcleo. A medição inclui a construção do grafo e o cálculo das mesmas linhas nas três implementações. As revisões Julia produziram matrizes idênticas bit a bit. As matrizes também coincidiram exatamente com o SciPy. [Árvore k-d no SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.spatial.cKDTree.html) · [Dijkstra no SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.sparse.csgraph.dijkstra.html)

No diagnóstico complementar com 16.384 pontos, liberar a saída entre chamadas deixou a coleta de lixo com cerca de 51% do tempo observado no Julia sob o teto do ensaio. Usar diretamente a árvore ou passar pela função pública resultou em tempos semelhantes. Reduzir as alocações da montagem do grafo é o próximo alvo para os quadrados uniformes.

Passaram 949 verificações no Julia 1.12.5, incluindo a suíte funcional sem Aqua, e 642 no Julia 1.10.10, incluindo a suíte geodésica. As duas versões passaram pelas mesmas 168 verificações da árvore e dos caminhos, com empates, coordenadas subnormais e tamanhos irregulares. Os escopos rodaram em série com teto de 1 GiB e swap desativado. O maior pico foi de 410,9 MiB, sem OOM. [Amostras, código de reprodução e verificações](2026-12-01-geodesic-kdtree-results.jsonl)

## 1 de dezembro — Montagem direta da adjacência geodésica

O commit `982db6e` monta a adjacência ponderada diretamente a partir dos vizinhos da busca indexada. A primeira passada guarda os destinos e conta as arestas por vértice. Ela remove uma escolha recíproca quando a mesma aresta já entrou pela origem anterior. A segunda passada grava os destinos e pesos em segmentos contíguos por vértice. A ordem das arestas e os pesos zero são preservados. Os índices temporários usam 32 bits quando o número de pontos cabe nesse tipo.

Com 16.384 pontos e o índice de vizinhos pronto, a montagem alocou 3,27 MB por chamada, ante 14,06 MB. Os vetores de adjacência e pesos coincidiram bit a bit em seis cenários do diagnóstico, incluindo buscas com 64 candidatos.

| Pontos | Origens | Julia `deeedc3` | Julia atual | SciPy 1.17.1 | Alocação Julia por chamada | IC 95% atual/anterior |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 16.384 | 16 | 71,43 ms | 40,91 ms | 54,42 ms | 17,87 MB → 7,08 MB | 0,5723–0,5768 |
| 32.768 | 16 | 160,47 ms | 100,05 ms | 119,87 ms | 34,78 MB → 14,20 MB | 0,6006–0,6378 |
| 65.536 | 16 | 499,36 ms | 254,90 ms | 258,71 ms | 79,90 MB → 28,46 MB | 0,4943–0,5265 |

As entradas são nuvens euclidianas 2D com `k=8`, em um núcleo. Cada mediana veio de seis blocos de pelo menos 3,6 s. A medição inclui a montagem do grafo e as mesmas 16 linhas de distâncias nas três implementações. As revisões Julia coincidiram bit a bit. As matrizes também coincidiram exatamente com o SciPy. [Formato CSR no SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.sparse.csr_array.html) · [Dijkstra no SciPy](https://docs.scipy.org/doc/scipy-1.17.0/reference/generated/scipy.sparse.csgraph.dijkstra.html)

Em 16.384 e 32.768 pontos, o Julia ficou à frente do SciPy. Em 65.536 pontos, a diferença entre medianas foi de 3,8 ms e o IC de 95% da razão Julia/SciPy ficou em 0,9525–1,0294. Em um diagnóstico separado de 16.384 pontos, com a saída liberada após cada chamada, o tempo médio de coleta de lixo caiu de 8,7 para 4,2 ms por chamada.

Passaram 1.168 verificações no Julia 1.12.5, incluindo a suíte funcional sem Aqua, e 861 no Julia 1.10.10, incluindo a suíte geodésica. As duas versões conferiram 216 matrizes completas e recortes em nuvens Float32 e Float64. Os escopos rodaram em série com teto de 1 GiB, swap desativado e pico de 373,5 MiB, sem OOM. [Amostras, código de reprodução e verificações](2026-12-01-geodesic-csr-results.jsonl)

## 1 de dezembro — Ordem espacial para buscas e caminhos geodésicos

O commit `dcb7030` reutiliza a ordem dos pontos na árvore k-d para percorrer as consultas de vizinhança e numera os vértices da adjacência nessa mesma ordem. A montagem continua a resolver escolhas recíprocas na ordem original. Dijkstra percorre a adjacência espacial e as distâncias voltam à ordem de entrada antes do retorno. O caminho é usado a partir de 16.384 pontos e quatro origens selecionadas nas nuvens que usam a árvore.

No diagnóstico de 65.536 pontos, com a adjacência pronta e 16 origens, a fila binária levou 71,7 ms na ordem original e 54,3 ms na ordem espacial. A fila com quatro filhos e prioridades contíguas levou 51,8 ms na ordem espacial. A fila radix levou 63,7 ms nessa ordem. As distâncias coincidiram em todos os experimentos. [Filas radix e caminhos mínimos](https://doi.org/10.1145/77600.77615)

| Pontos | Origens | Julia `982db6e` | Julia atual | SciPy 1.17.1 | IC 95% atual/anterior | IC 95% Julia/SciPy |
| ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 16.384 | 16 | 40,54 ms | 35,91 ms | 54,09 ms | 0,8762–0,9002 | 0,6598–0,6679 |
| 32.768 | 4 | 76,26 ms | 46,91 ms | 76,75 ms | 0,5956–0,6388 | 0,6032–0,6218 |
| 65.536 | 16 | 264,61 ms | 194,15 ms | 257,93 ms | 0,7089–0,7481 | 0,7473–0,7563 |

Cada mediana veio de seis blocos de pelo menos 3,6 s em um núcleo. A medição cobre as mesmas linhas em nuvens euclidianas 2D com `k=8`, da construção do grafo ao retorno das distâncias. As revisões Julia coincidiram bit a bit. As saídas também coincidiram exatamente com o SciPy. Com 65.536 pontos, a alocação total por chamada foi de 28,46 MB na revisão anterior e 28,99 MB na atual. [Implementação dos caminhos mínimos no SciPy](https://github.com/scipy/scipy/blob/v1.17.1/scipy/sparse/csgraph/_shortest_path.pyx)

Passaram 1.175 verificações no Julia 1.12.5, incluindo a suíte funcional sem Aqua, e 868 no Julia 1.10.10, incluindo a suíte geodésica. A validação incluiu origens repetidas, pesos zero, componentes separados e tamanhos irregulares. Os escopos rodaram em série com teto de 1 GiB, swap desativado e pico de 364,6 MiB, sem OOM. [Amostras, código de reprodução e verificações](2026-12-01-geodesic-spatial-order-results.jsonl)

## 1 de dezembro — Montagem direta das cadeias de ciclos livres

O commit `988ef79` usa montagem direta quando o complexo acaba no grau pedido e o cálculo passa pela varredura de ciclos livres. Uma chave inteira identifica a posição da grade de cada cadeia ativa. Os totais dão as posições finais para gravar os IDs e os pares de graus em ordem estável. Grades com níveis inteiros consecutivos usam o teto do grau e conservam o mesmo resultado da busca binária, inclusive no zero sinalizado. Uma dimensão sem cofaces devolve o suporte vazio antes de construir a tabela de faces.

| Bifiltração | Grau | Símplices | Julia `4fe0c8f` | Julia atual | multipers 2.6.1 + mpfree | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 20.000 ciclos disjuntos | H1 | 320.000 | 126,97 ms | 100,61 ms | 220,59 ms | 33,19 MB → 20,53 MB | 0,7877–0,8369 |
| 2.048 cascas tetraédricas disjuntas | H2 | 28.672 | 3,76 ms | 3,38 ms | 11,57 ms | 8,32 MB → 7,23 MB | 0,8790–0,9302 |
| Anel elíptico de 704 pontos | H1 | 183.125 | 166,19 ms | 166,07 ms | 223,07 ms | 79,81 MB → 79,81 MB | 0,9961–1,0022 |

Cada mediana usou seis blocos de pelo menos 3,6 s, em um núcleo. As entradas estavam montadas antes da medição e cada implementação devolveu as três tabelas em F₂. O mpfree calculou a resolução mínima completa e o adaptador contou seus geradores por posição da grade. Os hashes das tabelas inteiras coincidiram entre as três implementações nas três entradas. [API do multipers](https://davidlapous.github.io/multipers/source/multipers.html) · [Apresentações mínimas e números de Betti bigraduados](https://doi.org/10.1137/20M1388425)

No piloto de 320.000 símplices, a montagem das cadeias passou de 28,0 para 15,3 MB por chamada. Ao estender o mesmo arranjo a complexos com cofaces, o anel elíptico passou de 168 para 208 ms. Um diagnóstico separado localizou o aumento na coleta de lixo. A implementação usa os novos buckets nos ciclos livres, onde a medição confirmou o ganho.

Passaram 860 verificações em Julia 1.12.5 e 860 em Julia 1.10.10, incluindo 680 verificações contra a revisão anterior e a função de Hilbert em cada versão. Os escopos rodaram em série com teto de 1 GiB, swap desativado e pico de 334,4 MiB, sem OOM. [Amostras, códigos e verificações](2026-12-01-bigraded-free-cycle-buckets-results.jsonl)

## 1 de dezembro — Histórico de uniões no Betti bigraduado de H₀

O commit `5b61683` conserva dois históricos de conectividade, um para o nível atual e outro para o anterior. Cada vértice registra no máximo uma mudança de pai por nível e a escala em que o vínculo surgiu. O armazenamento dos históricos cresce linearmente com o número de vértices. A varredura pula posições de eixo sem eventos e devolve zeros nessas linhas ou colunas. Quando há uma fusão na direção horizontal do nível anterior, o histórico fornece os representantes das componentes para calcular o posto do mapa de Koszul. [União e busca persistentes](https://www.cs.cmu.edu/~sleator/papers/making-data-structures-persistent.pdf)

| Grafo | Símplices | Grade | Julia `1497bab` | Julia atual | multipers 2.6.1 + mpfree | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 8.192 vértices | 38.175 | 28 × 24 | 36,56 ms | 28,48 ms | 71,16 ms | 6,40 MB → 3,05 MB | 0,7539–0,7863 |
| 8.192 vértices, grade refinada | 38.175 | 109 × 70 | 244,49 ms | 29,41 ms | 71,09 ms | 17,36 MB → 3,39 MB | 0,1187–0,1228 |
| 32.768 vértices | 152.700 | 82 × 47 | 571,30 ms | 109,74 ms | 331,44 ms | 53,94 MB → 12,26 MB | 0,1882–0,1931 |
| 65.536 vértices | 305.400 | 109 × 70 | 1.555,00 ms | 213,13 ms | 690,29 ms | 136,19 MB → 24,50 MB | 0,1351–0,1391 |

Os grafos maiores usam quatro e oito cópias disjuntas do mesmo grafo geométrico, com graus reescalados para espaçar os eventos. O caso refinado usa os mesmos 8.192 vértices e isola o efeito de acrescentar posições vazias à grade. As medianas vêm de seis blocos de pelo menos 3,6 s em um núcleo. O tempo cobre o cálculo a partir da bifiltração já montada. O mpfree calcula a resolução livre mínima completa e o adaptador conta os geradores por grau para produzir as três tabelas. Em cada caso, os hashes das três tabelas em F₂ coincidiram entre as implementações. [API do multipers](https://davidlapous.github.io/multipers/source/multipers.html)

Passaram 863 verificações em Julia 1.12.5 e 863 em Julia 1.10.10, incluindo 680 comparações com a revisão anterior e com a função de Hilbert em cada versão. Os ensaios rodaram em série com limite de 1 GiB, swap desativado e pico de 468,2 MiB, sem OOM. [Amostras, código de reprodução e verificações](2026-12-01-bigraded-h0-merge-histories-results.jsonl)

## 1 de dezembro — Fusões entre componentes consecutivas no Betti bigraduado de H₀

O commit `7362902` guarda os pares de componentes antigas que uma fusão horizontal reúne. Os pares formam uma base do núcleo do mapa horizontal. Projetá-los nas componentes da posição à esquerda dá arestas de um grafo de incidência. Cada união redundante nesse grafo acrescenta uma unidade a β₂. Uma componente conserva um representante de menor escala, inclusive quando o caminho passa por um vértice recém-ativado. Isso permite usar compressão de caminhos e dispensa consultar rótulos históricos de todos os vértices a cada fusão.

| Grafo | Símplices | Grade (posições com eventos) | Julia `4be5e5e` | Julia atual | multipers 2.6.1 + mpfree | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 8.192 vértices, grade inicial | 38.175 | 28 × 24 (28 × 23) | 29,91 ms | 8,79 ms | 73,12 ms | 3,05 MB → 2,99 MB | 0,2869–0,3323 |
| 8.192 vértices, grade fina | 38.175 | 109 × 70 (109 × 69) | 206,24 ms | 17,03 ms | 77,52 ms | 3,40 MB → 3,33 MB | 0,0808–0,0842 |
| 32.768 vértices, nuvem independente | 153.787 | 192 × 128 (192 × 127) | 3.000,03 ms | 136,00 ms | 357,82 ms | 13,33 MB → 13,07 MB | 0,0453–0,0462 |
| 65.536 vértices, oito cópias | 305.400 | 109 × 70 (28 × 23) | 220,39 ms | 104,06 ms | 735,17 ms | 24,50 MB → 23,98 MB | 0,4642–0,4796 |

Os graus das duas grades finas foram amostrados diretamente das coordenadas. O controle com 65.536 vértices usa oito cópias disjuntas do grafo da grade inicial e espaça seus graus. Cada mediana usa seis blocos de pelo menos 3,6 s, em um núcleo, a partir da bifiltração já montada. O adaptador do mpfree calcula a resolução livre mínima completa e conta seus geradores por grau. As três tabelas em F₂ coincidiram em cada entrada. [API do multipers](https://davidlapous.github.io/multipers/source/multipers.html)

A varredura ainda percorre os eventos visíveis para cada nível ocupado. O algoritmo log-linear de Morozov e Scoccola usa dendrogramas dinâmicos para calcular as tabelas esparsas de grafos bifiltrados e oferece uma referência para as grades com muitos níveis ocupados. [Artigo do SoCG](https://doi.org/10.4230/LIPIcs.SoCG.2025.69)

Passaram 864 verificações em Julia 1.12.5 e 864 em Julia 1.10.10, incluindo 680 verificações contra a revisão anterior e a função de Hilbert em cada versão. Os ensaios rodaram em série com teto de 1 GiB, swap desativado e pico de 376,2 MiB, sem OOM. [Amostras, código de reprodução e verificações](2026-12-01-bigraded-h0-kernel-links-results.jsonl)

## 1 de dezembro — Floresta dinâmica no Betti bigraduado de H₀

O commit `fb467bd` usa uma floresta geradora mínima dinâmica a partir de 192 níveis com eventos. A contração une os vértices que já pertencem a uma componente no grau em que nascem. Depois, uma árvore link-cut mantém o maior grau de nível no caminho entre os extremos de cada aresta. Uma inserção que antecipa a conexão acrescenta uma relação no grau da aresta e, se já havia caminho, uma sizígia no nível do maior grau do caminho anterior. A atualização reaproveita o nó da aresta removida. Cada aresta entra na varredura uma vez. Os eventos são acumulados nas três tabelas densas devolvidas pela API. [Algoritmo de Luo, Morozov e Scoccola](https://arxiv.org/abs/2410.22242)

| Nuvem | Símplices | Grade | Julia `86f0a30` | Julia atual | graph-mph0 | multipers 2.6.1 + mpfree | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 32.768 vértices | 153.787 | 384 × 256 | 282,45 ms | 130,43 ms | 463,29 ms | 459,25 ms | 16,62 MB → 20,19 MB | 0,4440–0,4951 |
| 16.384 vértices | 76.584 | 256 × 384 | 190,60 ms | 54,33 ms | 219,22 ms | 258,91 ms | 10,67 MB → 12,44 MB | 0,2724–0,3282 |
| 8.192 vértices | 38.175 | 28 × 24 | 9,43 ms | 9,27 ms | 68,49 ms | 76,77 ms | 2,99 MB → 2,99 MB | 0,9581–1,0188 |

As duas grades altas têm graus amostrados diretamente, com sementes diferentes. Cada mediana vem de seis blocos de pelo menos 3,6 s em um núcleo. As revisões Julia alternaram a ordem em cada bloco. O adaptador do graph-mph0 copia o grafo residente, chama a implementação C++ dos autores e acumula os graus na mesma grade. A função C++ também devolve a apresentação mínima e os nascimentos de H₁ do grafo. O adaptador do mpfree calcula a resolução livre mínima completa. As saídas das quatro implementações coincidiram em cada caso. [Código do graph-mph0 medido](https://github.com/YuanL12/graph-mph0/tree/032c75a7f78629b90bf9ed9f28355357479a7406) · [API do multipers](https://davidlapous.github.io/multipers/source/multipers.html)

Na primeira rodada, a floresta perdeu para a varredura em grades curtas. A escolha por níveis ocupados limita a nova estratégia às cargas em que revisitar os mesmos eventos custa mais. No controle de grade curta, o intervalo da razão de tempos incluiu 1. Passaram 4.067 verificações em Julia 1.12.5 e 4.067 em Julia 1.10.10, incluindo 3.200 verificações em 1.600 grafos aleatórios para a floresta em cada versão. Os ensaios rodaram em série com teto de 1 GiB, swap desativado e pico de 340,8 MiB. Incluindo a compilação do C++, o pico foi de 661,1 MiB. Nenhum dos escopos registrou OOM. [Amostras, código de reprodução e verificações](2026-12-01-bigraded-h0-dynamic-forest-results.jsonl)

## 1 de dezembro — Chaves compactas na floresta dinâmica de H₀

O commit `5d8db8d` reúne o nível e o índice da aresta em uma chave de 64 bits. Um máximo entre as chaves do nó e dos dois filhos basta para recuperar a maior aresta no caminho. As três ligações do nó cabem em índices de 32 bits. Nas rotações, o máximo do nó que desce é atualizado imediatamente, e o do nó que sobe é atualizado quando chega à raiz auxiliar.

| Nuvem | Símplices | Grade | Julia `fb1195e` | Julia atual | graph-mph0 | multipers 2.6.1 + mpfree | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 65.536 vértices, duas cópias disjuntas | 307.574 | 384 × 256 | 254,23 ms | 211,40 ms | 759,55 ms | 785,19 ms | 35,62 MB → 34,05 MB | 0,7992–0,8829 |
| 32.768 vértices | 153.787 | 384 × 256 | 137,83 ms | 115,89 ms | 400,18 ms | 429,48 ms | 20,19 MB → 19,40 MB | 0,8110–0,8774 |
| 16.384 vértices | 76.584 | 256 × 384 | 79,48 ms | 72,85 ms | 181,31 ms | 227,56 ms | 12,44 MB → 12,05 MB | 0,8740–0,9346 |

O maior grafo reúne duas cópias disjuntas da nuvem de 32.768 vértices. As medianas usam seis blocos de pelo menos 3,6 s em um núcleo. O adaptador de graph-mph0 copia o grafo residente e chama a função que também devolve a apresentação mínima e os nascimentos de H₁. O mpfree calcula a resolução livre mínima completa. Os adaptadores acumulam os graus nas mesmas tabelas densas, e as três tabelas coincidiram entre as quatro implementações em todos os casos. [Código do graph-mph0 medido](https://github.com/YuanL12/graph-mph0/tree/032c75a7f78629b90bf9ed9f28355357479a7406) · [API do multipers](https://davidlapous.github.io/multipers/source/multipers.html)

No piloto de 32.768 vértices a partir dos graus já ordenados por coordenada, guardar a chave compacta reduziu o tempo de cerca de 82 para 64 ms. A configuração final chegou a 62 ms. Um índice auxiliar por faixas de nível poupou até 8.751 das cerca de 88 mil consultas à floresta, com aumento de tempo e memória. As variantes e as amostras do piloto fazem parte do registro bruto.

Passaram 4.067 verificações em Julia 1.12.5 e 4.067 em Julia 1.10.10, incluindo as comparações da floresta em 1.600 grafos aleatórios. Os escopos rodaram em série com teto de 1 GiB, swap desativado e pico de 385,1 MiB, sem OOM. [Amostras, código de reprodução e verificações](2026-12-01-bigraded-h0-packed-forest-results.jsonl)

## 1 de dezembro — Ciclos fundamentais no Betti bigraduado de H₁

O commit `939d86f` constrói uma floresta geradora em ordem de escala a cada nível. Uma aresta que une duas componentes inverte o caminho até a raiz da árvore menor e conecta as duas árvores. Quando os extremos já estão conectados, a aresta com o caminho único na floresta dá um ciclo fundamental cujo maior índice é o da nova aresta. A varredura incorpora as cofaces antes de decidir quais ciclos materializar. Se a maior aresta já é pivô de uma fronteira, os representantes anteriores bastam para gerar o quociente e esse pivô de fronteira permanece ativo no restante do nível. [Ciclos fundamentais em grafos](https://doi.org/10.1145/363219.363232)

| Entrada | Grau | Símplices | Grade | Julia `86f0a30` | Julia atual | multipers 2.6.1 + mpfree | Alocação Julia por chamada | IC 95% atual/anterior |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| Anel de 384 pontos | H1 | 45.410 | 29 × 24 | 26,14 ms | 24,57 ms | 46,82 ms | 15,01 MB → 12,50 MB | 0,6948–0,9848 |
| Anel de 704 pontos | H1 | 183.125 | 41 × 36 | 197,01 ms | 201,33 ms | 254,69 ms | 79,81 MB → 70,56 MB | 0,9864–1,0769 |
| Anel independente, 960 pontos | H1 | 251.120 | 53 × 47 | 427,74 ms | 413,01 ms | 362,80 ms | 176,38 MB → 156,14 MB | 0,8967–0,9877 |

Todos os braços partiram da bifiltração já montada. Cada mediana usou seis blocos de pelo menos 3,6 s em um núcleo, com ordem alternada entre as revisões Julia. O adaptador do mpfree calcula a resolução livre mínima completa e conta seus geradores por posição da grade. As três tabelas em F₂ coincidiram em todas as entradas. [API do multipers](https://davidlapous.github.io/multipers/source/multipers.html)

No piloto do anel de 183.125 símplices, materializar todos os ciclos fundamentais deu pouco ganho de latência. Consultar os pivôs de fronteira antes de materializá-los reduziu a alocação de 78,31 para 69,06 MB. O piloto que também guardava as relações de contração em um vetor contínuo aumentou o tempo desse anel e ficou fora da implementação. As medições dos pilotos fazem parte do registro bruto.

Passaram 867 verificações em Julia 1.12.5 e 867 em Julia 1.10.10, incluindo 680 verificações diferenciais e contra a função de Hilbert em cada versão. Os escopos rodaram em série com teto de 1 GiB, swap desativado e pico de 333,3 MiB, sem OOM. [Amostras, código de reprodução e verificações](2026-12-01-bigraded-h1-fundamental-cycles-results.jsonl)

## Revisões dos pacotes

| Pacote | Commit com as otimizações | Mudanças |
|---|---|---|
| MultiparameterPersistence (JuliaTDA.jl) | `939d86f` | Base de ciclos fundamentais no Betti bigraduado de H₁ |
| MultiparameterPersistence (JuliaTDA.jl) | `5d8db8d` | Chaves compactas e índices de 32 bits na floresta de H₀ |
| MultiparameterPersistence (JuliaTDA.jl) | `fb467bd` | Floresta dinâmica para o Betti bigraduado de H₀ em grades altas |
| MultiparameterPersistence (JuliaTDA.jl) | `7362902` | Núcleo de Koszul de H₀ pelas fusões entre componentes consecutivas |
| MultiparameterPersistence (JuliaTDA.jl) | `5b61683` | Histórico de uniões e poda de posições vazias no Betti bigraduado de H₀ |
| MultiparameterPersistence (JuliaTDA.jl) | `988ef79` | Montagem direta das cadeias na varredura de ciclos livres |
| MetricSpaces.jl | `dcb7030` | Ordem espacial nas consultas e nos caminhos para origens selecionadas |
| MetricSpaces.jl | `982db6e` | Montagem direta da adjacência ponderada em buscas indexadas |
| MetricSpaces.jl | `deeedc3` | Árvore k-d exata na construção dos grafos geodésicos |
| MetricSpaces.jl | `0c70783` | Distâncias geodésicas limitadas às origens pedidas |
| MetricSpaces.jl | `f9a4df7` | Poda exata de vizinhos Manhattan na construção do grafo geodésico |
| MetricSpaces.jl | `d3c6f5c` | Transposição da saída geodésica restrita a componentes conexos |
| MetricSpaces.jl | `137315a` | Adjacência compacta, fila Dijkstra reutilizável e poda exata na busca geodésica |
| PersistenceInference.jl | `17d2b09` | Permutações HSIC em painéis com a mesma redução densa |
| TDAPersistenceDiagrams.jl | `d0bfc29` | Blocos e tabelas diádicas no kernel de espaço de escala denso |
| TDAPersistenceDiagrams.jl | `1258235` | Contagem exata no kernel de espaço de escala em grade inteira |
| TDAPersistenceDiagrams.jl | `776b974` | Poda exata de contribuições no kernel de espaço de escala |
| TDAPersistenceDiagrams.jl | `8e41b8b` | Busca exata dos maiores pares para vetores topológicos |
| TDAmapper.jl | `625591f` | Contagem de interseções dos nervos em uma passada em coberturas de menor sobreposição |
| TDAmapper.jl | `b741c10` | Alocação exata dos vetores de membros de coberturas ordenadas |
| TDAmapper.jl | `bf2e06c` | Ajuste de intervalos em 2D com menos cópias da lente |
| TDAmapper.jl | `eebeb1f` | Reuso de incidências em blocos nas coberturas ordenadas |
| TDAmapper.jl | `6ba925f` | Tabelas compactas para localizar intervalos em coberturas 2D |
| TDAmapper.jl | `32af2d2` | Alocação dos vetores só nas células ocupadas do Mapper 2D |
| TDARipserer.jl | `df31149` | Reuso de distâncias calculadas e raio na cópia de Rips |
| TDARipserer.jl | `ab49891` | Florestas de H₀ em matrizes densas de Rips |
| TDARipserer.jl | `7aa7c12` | Registros e localizações compactos em volumes UInt8 nativos |
| TDAPersistenceDiagrams.jl | `d2d13d0` | Avaliação gaussiana em imagens de persistência com uma coluna |
| TDAPersistenceDiagrams.jl | `9507508` | Folhas vetorizadas e poda das faixas restantes no Wasserstein esparso |
| TDAPersistenceDiagrams.jl | `77d5af8` | Ordem estável de grupos com colunas independentes no Wasserstein |
| TDAPersistenceDiagrams.jl | `872970a` | Índices compactos de colunas no grafo do Wasserstein |
| TDARipserer.jl | `2f61b2a` | Reserva da tabela de faces de Alpha de 4D a 6D |
| TDARipserer.jl | `a53c929` | Contagem estável de contatos em florestas cúbicas |
| TDARipserer.jl | `dca4083` | Reuso de vetores de faces e ranks em volumes de bytes |
| TDARipserer.jl | `dd012ec` | Intervalos compactos em volumes de paleta |
| TDARipserer.jl | `683259c` | Checagem vetorizada de testemunhas no colapso de Rips denso |
| TDARipserer.jl | `68d0e9d`, `10d26c0`, `9a1fb8d`, `eeadb56`, `4e10448`, `a070b49`, `f2292e7`, `8c04d95`, `d3b142a`, `2157481`, `e83acc0` | Rips exato, cúbica, Alpha, memória cúbica 3D, inicialização, validação de distâncias e ranks compactos |
| TDARipserer.jl | `98afb09`, `07af45b`, `ee1b06a` | Mesclagem paralela de chaves, reuso de vetores cúbicos e blocos retangulares na validação de Rips |
| TDARipserer.jl | `f11af18`, `ab37f7e`, `8f9520f` | Extração SIMD e radix por peso, cubemap 2D sob demanda e busca esparsa de vizinhos |
| TDARipserer.jl | `1251fd3`, `a9829d2`, `5e290f5` | Quatro trabalhadores no Rips, preparação cúbica em faixas e intervalos compactos |
| TDARipserer.jl | `f214f76`, `5e328cc`, `2b0a131` | Reuso de buffers cúbicos 2D, ranks simétricos em blocos e raízes verificadas para a decodificação |
| TDARipserer.jl | `af26a8b`, `910d662` | Índices locais de 64 bits em componentes de Rips e especialização do despacho |
| TDARipserer.jl | `66c8bd2` | Ordenação de colunas a partir do mapa de cofacetas e reuso de buffers de florestas 3D |
| TDARipserer.jl | `3de2a12`, `6c2200f` | Seleção do colapso compacto por componente e pares aparentes nas colunas CSC |
| TDARipserer.jl | `0278bc2` | Paletas exatas de um byte para volumes em ponto flutuante |
| TDARipserer.jl | `40b4ad5`, `259dc96` | Triangulação Alpha planar, passes de graus combinados e adjacência CSC direta |
| TDARipserer.jl | `9296e8e`, `480947a` | Pivôs e históricos reutilizados em Zigzag e árvore de cruzamentos em Vineyard |
| TDARipserer.jl | `c69bcd7` | Cálculo do raio padrão de Alpha com cantos observados |
| TDARipserer.jl | `b6bc1cd` | Graus diretos exatos nas grades cartesianas diádicas |
| TDARipserer.jl | `cff89d0`, `7474bf3` | Montagem paralela ordenada e pares aparentes terminais compactos em Rips |
| TDARipserer.jl | `37163cc` | Reuso de cofacetas compactas em dimensões intermediárias de Rips colapsado |
| TDARipserer.jl | `b1b3455`, `8b710ba` | Seleção adaptativa de passadas de Rips e menos alocações na conectividade Alpha |
| TDARipserer.jl | `ed07a27` | Vizinhanças compactas construídas a partir das arestas CSC colapsadas |
| TDARipserer.jl | `e807e07`, `c0b1382` | Chaves compactas de pivô em Rips e montagem direta de colunas em Alpha |
| TDARipserer.jl | `dab3872` | Reserva de espaço para caudas na redução cúbica 3D por ranks |
| TDARipserer.jl | `548473a` | Resolução de faces alcançáveis e ordenação estável dos prefixos dos graus |
| TDARipserer.jl | `90c1ff0` | Índice de cofacetas para H₁ e redução no grafo dual para H₂ terminal em Alpha 3D |
| TDARipserer.jl | `04a3ef4` | Triangulação direta para grades Alpha 3D certificadas |
| TDARipserer.jl | `2b3c798` | Índice de cofacetas e redução dual de Alpha com `Int128` |
| TDARipserer.jl | `3b2de3a` | Codificação e decodificação de tetraedros com índices `Int64` grandes |
| TDARipserer.jl | `d9e7a2b` | Redução cúbica por dependências em volumes maiores e seleção adaptativa de colunas |
| TDARipserer.jl | `0a353c5` | Ordenação exata por prefixos, reuso de vetores das florestas e índices de H₁ de largura completa |
| TDARipserer.jl | `93660e9` | Redirecionamentos compactos de H₁, expansão vetorizada do cubemap e ordenação dos graus |
| TDARipserer.jl | `bec20e0` | Enumeração de triângulos por ordem das arestas e preparação exata do RedZeD |
| TDARipserer.jl | `e7e3284` | Redução de suportes vazios e unitários no RedZeD e reuso de entradas inversas |
| TDARipserer.jl | `5b4452d` | Colapso compacto em grafos esparsos maiores e montagem de triângulos com vizinhos reutilizados |
| TDARipserer.jl | `7f252dd` | Índices nativos de tetraedros na redução dual terminal de Alpha 3D |
| TDARipserer.jl | `d5871f1` | Redução binária de H₁ em Alpha com índices de linha ordenados |
| TDARipserer.jl | `4a3d701` | Ordenação de triângulos por prefixos e decodificação larga de tetraedros |
| TDARipserer.jl | `ea5393d`, `a89fa18` | Redirecionamentos compactos mais largos e reuso dos contatos das florestas |
| TDARipserer.jl | `d74db16` | Redução cúbica esparsa acima do limite dos ranks compactados |
| TDARipserer.jl | `6517367` | Reuso do mapa cúbico para ordenar os graus |
| TDARipserer.jl | `32e81fb` | Registro direto de pivôs livres na redução cúbica de H₁ |
| TDARipserer.jl | `27071fc` | Vizinhanças compactas em grafos Rips colapsados com até 2.048 vértices |
| TDARipserer.jl | `e14e4c1` | Limite por bytes para graus densos em Rips colapsado |
| TDARipserer.jl | `31ab67d` | Redução zigzag em lote por filtragem cônica |
| TDARipserer.jl | `464f665` | Redução em lote de zigzag em grafos por floresta dinâmica |
| TDARipserer.jl | `29dbc78` | Poda dual após a varredura primal em imagens 2D |
| TDARipserer.jl | `be65cc8` | Vínculos duais compactos e ordenação radix para imagens 2D |
| TDARipserer.jl | `2767625` | Codificação compacta das localizações cúbicas 2D |
| TDARipserer.jl | `3ae8073` | Codificação compacta das localizações cúbicas 3D no backend de ranks |
| TDARipserer.jl | `6e42d39` | Ordenação radix estável das durações cúbicas 3D |
| TDARipserer.jl | `2cc2f4b` | Triangulação cartesiana de Alpha em grades completas com espaçamentos variáveis |
| JuliaTDA.jl | `31922cd` | Reuso dos processos aquecidos no benchmark de Rips |
| JuliaTDA.jl | `5595430` | Lançador de benchmarks com limite de RAM para a árvore inteira |
| JuliaTDA.jl | `74ec91b`, `8613a9b` | Betti bigraduado incremental e incidências tipadas de H₀ |
| JuliaTDA.jl | `6d2a9ac` | Contração filtrada por grade, fronteiras tipadas e pivôs livres |
| JuliaTDA.jl | `804a5b5` | Reuso de dependências de fronteiras entre níveis |
| JuliaTDA.jl | `4ebbd52`, `5927a47` | Bases de Koszul compartilhadas e orientação de grades alongadas |
| JuliaTDA.jl | `228affe` | Fila de pivôs e poda de fronteiras repetidas em Betti bigraduado |
| JuliaTDA.jl | `f58b1c4`, `fc0e714` | Fronteiras esparsas de Koszul e construção direta de bifiltrações de function-Rips |
| JuliaTDA.jl | `4fb21d6` | Betti de ciclos livres e varredura Koszul em graus amostrados |
| TDAPersistenceDiagrams.jl | `5b5ce72`, `d6deac7` | Projeções reutilizadas no kernel, bottleneck e Wasserstein exatos |
| TDAPersistenceDiagrams.jl | `35449a8` | Pesos e normas preparados para a matriz de Gram gaussiana |
| TDAPersistenceDiagrams.jl | `42867bc` | Poda de caminhos por faixas de peso no matching Wasserstein |
| TDAPersistenceDiagrams.jl | `4741ffb` | Seleção de colunas de custo no Wasserstein W₂ desbalanceado |
| TDAPersistenceDiagrams.jl | `1d0dd72` | Transporte inteiro em diagramas com intervalos repetidos no Wasserstein W₂ |
| TDAPersistenceDiagrams.jl | `a04e001` | Suporte interno a metadados materializados sob demanda |
| TDAPersistenceDiagrams.jl | `b462163` | Reuso de pares e limites certificados para o bottleneck exato |
| TDAPersistenceDiagrams.jl | `1c1ed79` | Eventos de grade em curvas de Betti e paisagens |
| TDAPersistenceDiagrams.jl | `d67f55a`, `cb5e152`, `ef80461` | Reuso de gaussianas, seleção por ocupação das janelas e compatibilidade de callbacks |
| TDAPersistenceDiagrams.jl | `3f45fbb` | Tabela gaussiana exata para grades inteiras em imagens de persistência |
| MetricSpaces.jl | `d4bcefa`, `c05a2fd`, `230f599`, `735bab7` | Curvas de Euler, estimativas euclidianas de densidade e conversão direta de coordenadas |
| MetricSpaces.jl | `254fc5b`, `02300ee` | Matrizes por coluna e consultas indexadas em ordem espacial |
| MetricSpaces.jl | `07796a5`, `992eb21` | Máscaras compactas no CUDA e descoberta antecipada da paleta de bytes |
| MetricSpaces.jl | `4112b0a` | Conversão direta de listas de pontos em vetores estáticos |
| MetricSpaces.jl | `2049a7c` | Cópia contígua das coordenadas para matrizes |
| TDARipserer.jl | `629c0e0` | Cópia contígua das coordenadas das filtrações |
| TDARipserer.jl | `f3c2bc8` | KD-tree em pares e CSC direta para Rips por raio |
| TDARipserer.jl | `36c288a` | Caixas delimitadoras ajustadas para Rips por raio em dimensões maiores |
| TDAmapper.jl | `33320ec`, `fcf0014` | Nervos por incidências, coberturas indexadas e DBSCAN |
| TDAmapper.jl | `3475000`, `6f883a5` | DBSCAN em grade e nervo por uma passada de incidências |
| ToMATo.jl | `0667953`, `2e45ea9`, `071bcb5`, `07f316a`, `2f2373d`, `c306493`, `c5c7398` | Grafos de raio, densidade compartilhada, cortes preparados e preparação direta com adjacência compacta |
| ToMATo.jl | `a14b35f`, `4be3fe9` | Busca de densidade na grade e escrita espacial da adjacência |
| ToMATo.jl | `5edc418`, `a7e2f80` | Adjacência orientada por densidade para as bacias e busca contígua da grade 2D |
| ToMATo.jl | `4087709` | Cursor contínuo e ordenação dos vizinhos nas bacias |
| PersistenceInference.jl | `3aa8c8b`, `6e95a76`, `2ce5849` | Permutações e projeções do HSIC e buffers de bandas simultâneas |

Os arquivos de resultados das rodadas finais incluem hashes dos arquivos de produção. O branch local `experiment/mapper-indexed-pullbacks` contém `ebc950b`, a referência Julia dos testes de DBSCAN. [Comandos e revisões de referência](../../benchmarks/performance/README.md)

A suíte de TDAmapper passou em Julia 1.12.5. A revisão `2b0a131` de TDARipserer passou nas 9.086 verificações dos backends rápidos em Julia 1.12.5. A suíte básica de símplices da revisão com raízes verificadas passou nas 1.240 verificações em Julia 1.10.10 e 1.12.5. A mudança do Gram passou nas 1.402 verificações de TDAPersistenceDiagrams em Julia 1.12.5. ToMATo passou nas 330 verificações da suíte em Julia 1.12.5 e 1.10.10. Os testes direcionados de Rips, cúbica 2D e kernels também passaram em Julia 1.10.10.
