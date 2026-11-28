# Otimizações e benchmarks do JuliaTDA em novembro de 2026

A campanha de 26 e 27 de novembro melhorou a persistência exata em nuvens de pontos, imagens e volumes, o matching de diagramas e o agrupamento no Mapper e no ToMATo. Os maiores testes incluíram Mapper, DBSCAN e ToMATo com 1.048.576 pontos ou vértices, Rips até H₃ com 12.288 pontos, persistência cúbica em 256³ voxels e matching Wasserstein W₁ com até 393.216 intervalos em um dos diagramas. [Roadmap de desempenho](../../PERFORMANCE_ROADMAP.md) · [Como reproduzir os benchmarks](../../benchmarks/performance/README.md)

## Resultados das mudanças integradas

Os tempos são medianas medidas na mesma máquina, um Intel Core i9-13980HX com Julia 1.12.5. Cada linha usa a entrada e o protocolo da rodada indicada. As linhas cúbicas 3D medem o processo inteiro, enquanto as linhas de Rips, cúbica 2D e Alpha medem chamadas com o processo aquecido.

| Operação e entrada | Julia anterior | Julia otimizado | Concorrente na mesma rodada | Amostras e verificações |
|---|---:|---:|---:|---|
| Rips H₀–H₃, O(3) com 12.288 pontos | 3,706 s | **3,589 s** | Perseus 5,642 s | [Rips](2026-11-26-rips-results.jsonl#L796) |
| Cúbica H₀–H₁, Lena ampliada a 2048² | 133,39 ms | **108,01 ms** | FlashCubical 182,40 ms | [Cúbica 2D](2026-11-26-cubical-results.jsonl) |
| Cúbica H₀–H₂, volume uniforme 208³ | 8,94 s e 1,51 GiB | **8,61 s e 1,34 GiB** | FlashCubical 8,98 s e 1,20 GiB | [Cúbica 3D](2026-11-27-cubical-sorted-pairs-results.jsonl) |
| Cúbica H₀–H₂, volume uniforme 256³ | 17,76 s e 2,13 GiB | **17,30 s e 2,14 GiB** | FlashCubical 19,78 s e 2,20 GiB | [Cúbica 3D](2026-11-27-cubical-sorted-pairs-results.jsonl) |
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

- **Rips.** O colapso em ordem inversa usa vizinhanças compactadas, ordenação por chaves inteiras e interseções vetorizadas. No O(3) maior, 12 chamadas por implementação em seis blocos com dois núcleos retornaram os mesmos 22.037 intervalos. O intervalo de 95% da razão de tempo Julia/Perseus ficou entre 0,595 e 0,678. Na comparação entre as duas versões Julia, o intervalo de 95% incluiu 1. [Protocolo e resultados de Rips](../../PERFORMANCE_ROADMAP.md#vectorized-scan-of-later-common-neighbors)
- **Cúbica.** As varreduras locais em 2D reduzem eventos de ordenação. Em 3D, a redução usa ranks exatos, reserva pivôs para linhas ativas, compacta caudas com máscaras de byte e ordena os registros antes de construir os intervalos com localização. As duas versões Julia preservaram a ordem dos 6.145.975 intervalos em 256³ e todas as localizações de nascimento e morte. Em 208³, o pico mediano caiu 175 MiB. O FlashCubical mantém vantagem de memória em 208³ e levou 0,52 s no Bonsai 128³, contra 1,65 s de Julia na rodada de validação dos pivôs compactos. [Validação dos pivôs compactos](2026-11-27-cubical-compact-validation-results.jsonl) · [Validação dos registros ordenados](2026-11-27-cubical-sorted-pairs-results.jsonl)
- **Alpha.** Predicados diádicos exatos corrigiram a triangulação de entradas degeneradas. A grade 5×5×5 passou a retornar 64 intervalos finitos e nenhum essencial em H₂, em concordância com o GUDHI. As 135 combinações de entrada e limiar conferiram após filtrar intervalos do tamanho do erro de arredondamento. [Verificação de degenerescências](2026-11-26-alpha-results.jsonl#L19)
- **Matching.** Bottleneck usa busca geométrica com memória linear. Wasserstein usa atribuição retangular, fluxo convexo ordenado ou atribuição esparsa, conforme a entrada. Os tempos de W₁ na tabela são por matching completo, em lotes de 64 chamadas para O(3) e 24 para Bonsai. Na replicação O(3) com 262.144 × 393.216 intervalos, o W₁ completo levou 55,1 ms, com custo exatamente 32 vezes o original. [Lotes e verificações de custo](2026-11-27-wasserstein-ordered-results.jsonl) · [Atribuição esparsa](2026-11-27-wasserstein-sparse-results.jsonl)
- **Primeira execução.** Com o cache nativo já construído, a primeira chamada cúbica em 96³ caiu de 16,50 s para 0,81 s. Construir o cache levou 54 s na máquina de teste, e seu tamanho subiu de 3,1 para 40,9 MiB. Carregar ScientificTypes por extensão reduziu a mediana de importação de TDAPersistenceDiagrams de 0,66 s para 0,27 s. [Primeira chamada](2026-11-27-precompile-cold-results.jsonl) · [Importação](2026-11-27-cubical-memory-and-startup-results.jsonl)
- **Mapper e DBSCAN.** A cobertura usa buscas pelos limites exatos dos intervalos e o nervo guarda as incidências em memória contígua. DBSCAN reutiliza o buffer da busca de vizinhos, certifica grupos isolados e, no caso unidimensional com mínimos iguais a um, encontra os grupos ordenando as coordenadas. As partições coincidiram nas sete cargas com DBSCAN e os grafos coincidiram em todos os testes de Mapper. As comparações usam lentes fornecidas. Os lotes mais curtos das versões finais duraram 62 ms no Mapper com intervalos fixos e 42 ms na rodada de DBSCAN. Os testes usaram as seis ordens de execução com afinidade a um único núcleo. [Mapper com intervalos fixos](../../PERFORMANCE_ROADMAP.md#mapper-with-fixed-lens-intervals) · [Mapper e DBSCAN](../../PERFORMANCE_ROADMAP.md#dbscan-and-density-refined-mapper)
- **ToMATo.** O algoritmo percorre as listas de adjacência sem criar listas filtradas, guarda os vértices em que ocorrem as fusões e ordena chaves compactas de densidade com desempate exato. As partições e os diagramas completos de fusão coincidiram em todos os blocos. A execução parte de um grafo e de densidades fornecidos e mede fusões sem limite de proeminência. O lote mais curto da rodada final durou 269 ms. [Comparação do ToMATo](../../PERFORMANCE_ROADMAP.md#tomato-clustering-on-supplied-graphs)
- **ToMATo desde as coordenadas.** A busca por pares acelera grafos de raio grandes e a construção em lote reduz o custo de inserir arestas. Na nuvem 3D com 262.144 pontos, só a construção do grafo caiu de 1,070 s para 0,267 s. Julia terminou primeiro nos 24 blocos, com as mesmas arestas, densidades brutas, partições e diagramas de fusão expressos em ranks de densidade. A menor chamada medida durou 271 ms. Na maior nuvem, Julia usou 773 MiB de pico, contra 658 MiB de SciPy com GUDHI. [Resultados e método do ToMATo ponta a ponta](../../PERFORMANCE_ROADMAP.md#tomato-from-point-clouds)
- **Memória dos grafos de raio.** Uma grade espacial conta e preenche as listas de adjacência em duas passagens. Com 1.048.576 pontos e 9.847.382 arestas, o pico mediano de memória foi de 860 MiB, ante 971 MiB na versão anterior e 1.244 MiB em SciPy com GUDHI. Julia ganhou em tempo e memória nos seis blocos desse caso. Com 524.288 pontos, a construção do grafo caiu de 572 para 307 ms e o pico caiu de 781 para 653 MiB. A conversão direta da matriz em pontos estáticos passou de 113,2 para 8,4 MB de alocações por chamada em um teste separado. [Comparação de memória e reprodução](../../PERFORMANCE_ROADMAP.md#radius-graphs-without-an-intermediate-pair-list)
- **Densidade a partir dos vizinhos do grafo.** `proximity_graph_and_density` calcula o grafo e reaproveita seus vizinhos para selecionar a k-ésima distância. A busca convencional atende pontos esparsos ou com distâncias quase empatadas. Com 1.048.576 pontos, grafo e densidades juntos caíram de 1,920 para 1,449 s. Julia terminou primeiro nos 30 blocos de cinco cargas. Na nuvem 3D com 262.144 pontos, o fluxo completo levou 0,431 s em Julia e 1,167 s em SciPy com GUDHI. [Tempos e verificações de igualdade](../../PERFORMANCE_ROADMAP.md#shared-radius-neighborhoods-for-density-estimation)

As rodadas anteriores já haviam reduzido o tempo do 2-esqueleto de Mapper de 35,9 para 0,103 ms, da curva de Euler contínua em 96² de 328 para 2,56 ms, de weak witness de 56,0 para 2,35 ms e de DTM euclidiana com 16.000 pontos de 80,2 para 4,72 ms. [Amostras e condições dos sete benchmarks anteriores](2026-11-26-roadmap.md)

## Protótipos cúbicos arquivados

No branch local `experiment/cubical-compact-pivots` de TDARipserer, `94a2ef3` compacta os pivôs ativos e adia a criação de intervalos H₁. Em 256³, os seis blocos completos mediram 19,45 s e 2,37 GiB, contra 19,95 s e 2,75 GiB para a base daquela rodada. [Amostras do protótipo H₁](2026-11-27-cubical-compact-prototypes-results.jsonl)

O commit `059d159` também adia a criação dos intervalos H₀ e H₂. A rodada interrompida de 256³ completou três dos seis blocos previstos. A mediana desses blocos foi de **19,32 s e 2,11 GiB**, contra 20,67 s e 2,75 GiB para a base e 20,76 s e 2,20 GiB para FlashCubical. A rodada de 208³ completou cinco dos seis blocos. Ambos os protótipos preservaram os barcodes completos e a ordem das localizações da base nos volumes testados, e os testes de backends rápidos passaram em Julia 1.12.5 e 1.10.10. [Amostras, contagem de blocos e hashes](2026-11-27-cubical-compact-prototypes-results.jsonl)

A validação seguinte completou os seis blocos em 208³, 256³ e Bonsai 128³. O branch local `experiment/cubical-packed-tails` guarda a versão `2f67237`, usada como referência para medir a ordenação dos registros. [Validação cúbica](../../PERFORMANCE_ROADMAP.md#compact-pivots-and-deferred-interval-records)

## Revisões dos pacotes

| Pacote | Commit com as otimizações | Mudanças |
|---|---|---|
| TDARipserer.jl | `68d0e9d`, `10d26c0` | Rips exato, cúbica, Alpha e redução da memória cúbica 3D |
| TDAPersistenceDiagrams.jl | `5b5ce72`, `d6deac7` | Projeções reutilizadas no kernel, bottleneck e Wasserstein exatos |
| MetricSpaces.jl | `d4bcefa`, `c05a2fd`, `230f599`, `735bab7` | Curvas de Euler, estimativas euclidianas de densidade e conversão direta de coordenadas |
| TDAmapper.jl | `33320ec`, `fcf0014` | Nervos por incidências, coberturas indexadas e DBSCAN |
| ToMATo.jl | `0667953`, `2e45ea9`, `071bcb5`, `07f316a` | Fusões com registros adiados, grafos de raio em duas passagens e busca compartilhada para densidade |

Os arquivos de resultados das rodadas finais incluem hashes dos arquivos de produção. O branch local `experiment/mapper-indexed-pullbacks` contém `ebc950b`, a referência Julia dos testes de DBSCAN. [Comandos e revisões de referência](../../benchmarks/performance/README.md)

As suítes de TDAmapper e ToMATo passaram em Julia 1.12.5. Os testes dos backends rápidos do TDARipserer passaram em Julia 1.10.10 e 1.12.5.
