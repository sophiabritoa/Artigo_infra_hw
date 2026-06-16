# Benchmark de Eficiência Energética — Apple M3
## Cargas Single-thread vs Multi-thread (P-cores e E-cores)

Este pacote contém o código, os scripts e os dados experimentais utilizados no
artigo "Eficiência Energética em Cargas de Trabalho Single-thread e
Multi-thread em Processadores Heterogêneos: um Estudo Experimental no Apple
M3", executado em um MacBook Air com chip Apple M3.

## Arquivos

- `carga.c` — programa em C com pthreads que executa a carga sintética
  (2,5 bilhões de iterações de raiz quadrada + seno), dividida entre N threads.
- `Makefile` — compila o programa com `clang -O2` (padrão no macOS).
- `run_bench.sh` — automatiza a execução do protocolo experimental
  (1, 2, 4, 6 e 8 threads, 5 repetições cada), coletando tempo de
  execução e potência via `powermetrics`.
- `analisar_resultados.py` — lê o CSV gerado pelo `run_bench.sh` e
  calcula as médias, throughput e eficiência energética (Tabelas 1–3 do artigo).
- `resultados_testes_finais/` — dados brutos (CSV) coletados nas execuções
  reais no Apple M3, usados nos resultados finais do artigo.

## Passo a passo (macOS, Apple M3)

### 1. Compilar

```bash
make
```

Isso gera o executável `carga`.

### 2. Preparar o ambiente

- Conecte o notebook na tomada (não rodar na bateria).
- Coloque o brilho da tela no mínimo.
- Encerre aplicativos em segundo plano (navegador, Slack, etc.).
- Aguarde ~1 minuto sem uso intenso para estabilização térmica.

### 3. Executar o protocolo experimental

O script usa `powermetrics`, que exige privilégios de administrador:

```bash
chmod +x run_bench.sh
sudo ./run_bench.sh
```

O script vai:
- Executar `./carga` com 1, 2, 4, 6 e 8 threads;
- Repetir cada configuração 5 vezes, com 10 segundos de descanso entre execuções;
- Coletar o tempo de execução (impresso pelo programa) e a potência
  média do pacote da CPU via `powermetrics --samplers cpu_power` (amostragem a cada 200 ms);
- Salvar tudo em uma pasta `resultados_AAAAMMDD_HHMMSS/`, incluindo
  um `resultados.csv` consolidado.

Com N = 2,5 bilhões de iterações, o tempo total estimado do protocolo
completo é de aproximadamente 15–20 minutos (tempos de execução individuais
variam de ~2,8s a ~11,4s, dependendo do número de threads).

### 4. Analisar os resultados

```bash
python3 analisar_resultados.py resultados_AAAAMMDD_HHMMSS/resultados.csv
```

Isso imprime no terminal:
- Tabela 1: tempo médio de execução e desvio por número de threads;
- Tabela 2: potência média e energia total por número de threads;
- Tabela 3: throughput (Mit/s) e eficiência energética (Mit/J);
- Speedups em relação à execução com 1 thread.

## Resultados obtidos (Apple M3, MacBook Air, macOS Sonoma)

Dados reais coletados com o protocolo acima (médias de 5 execuções por
configuração), disponíveis em `resultados_testes_finais/resultados.csv`:

| Threads | Tempo médio (s) | Potência média (W) | Energia total (J) | Throughput (Mit/s) | Eficiência (Mit/J) |
|---|---|---|---|---|---|
| 1 | 11,393 | 7,62  | 86,83 | 219,44 | 28,793 |
| 2 | 5,856  | 10,14 | 59,38 | 426,94 | 42,105 |
| 4 | 3,545  | 12,83 | 45,54 | 705,28 | 54,902 |
| 6 | 3,031  | 13,29 | 40,30 | 824,85 | 62,038 |
| 8 | 2,778  | 13,64 | 37,89 | 899,94 | 65,981 |

**Principal achado:** a energia total consumida cai de forma monotônica em
todo o intervalo avaliado (redução de 56,4% de 1 para 8 threads), mesmo após
a entrada dos núcleos de eficiência (E-cores) a partir da 5ª thread. A taxa de
ganho de eficiência energética, porém, apresenta uma inflexão clara em 4
threads — ponto em que todos os P-cores estão ocupados —, com ganhos
proporcionalmente menores a partir desse ponto.

## Observações

- Se `clang` não estiver disponível, edite o `Makefile` e troque `CC = clang`
  por `CC = gcc` (o gcc do macOS é, na prática, um alias para o clang).
- Se `powermetrics` pedir senha repetidamente, rode o script inteiro
  com `sudo` (como indicado), e não apenas comandos individuais.
- O valor de `N` em `carga.c` (2,5 bilhões de iterações) foi calibrado para
  garantir pelo menos ~2,8s de execução mesmo com 8 threads, dando ao
  `powermetrics` (amostragem a cada 200 ms) amostras suficientes para uma
  estimativa de potência confiável. Se for usar outro hardware, ajuste `N`
  conforme necessário.
- Para checar quantos núcleos P e E o seu M3 possui:
  ```bash
  sysctl -n hw.perflevel0.physicalcpu  # P-cores
  sysctl -n hw.perflevel1.physicalcpu  # E-cores
  ```