# Benchmark de Eficiência Energética — Apple M3
## Cargas Single-thread vs Multi-thread (P-cores e E-cores)

Este pacote contém o código e os scripts necessários para reproduzir
o experimento descrito no artigo, no MacBook Air com chip Apple M3.

## Arquivos

- `carga.c` — programa em C com pthreads que executa a carga sintética
  (200 milhões de iterações de raiz quadrada + seno), dividida entre N threads.
- `Makefile` — compila o programa com `clang -O2` (padrão no macOS).
- `run_bench.sh` — automatiza a execução do protocolo experimental
  (1, 2, 4, 6 e 8 threads, 5 repetições cada), coletando tempo de
  execução e potência via `powermetrics`.
- `analisar_resultados.py` — lê o CSV gerado pelo `run_bench.sh` e
  calcula as médias, throughput e eficiência energética (Tabelas 1–3 do artigo).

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
  média do pacote da CPU via `powermetrics --samplers cpu_power`;
- Salvar tudo em uma pasta `resultados_AAAAMMDD_HHMMSS/`, incluindo
  um `resultados.csv` consolidado.

Tempo total estimado: ~5–10 minutos (depende do tempo de execução de cada configuração).

### 4. Analisar os resultados

```bash
python3 analisar_resultados.py resultados_AAAAMMDD_HHMMSS/resultados.csv
```

Isso imprime no terminal:
- Tabela 1: tempo médio de execução e desvio por número de threads;
- Tabela 2: potência média e energia total por número de threads;
- Tabela 3: throughput (Mit/s) e eficiência energética (Mit/J);
- Speedups em relação à execução com 1 thread.

Use esses valores para substituir os dados das Tabelas 1, 2 e 3 no artigo.

## Observações

- Se `clang` não estiver disponível, edite o `Makefile` e troque `CC = clang`
  por `CC = gcc` (o gcc do macOS é, na prática, um alias para o clang).
- Se `powermetrics` pedir senha repetidamente, rode o script inteiro
  com `sudo` (como indicado), e não apenas comandos individuais.
- Os valores de `N` (número de iterações) podem ser ajustados em `carga.c`
  caso as execuções estejam muito rápidas para o `powermetrics` coletar
  amostras suficientes (mínimo recomendado: ~2 segundos por execução).
- Para checar quantos núcleos P e E o seu M3 possui:
  ```bash
  sysctl -n hw.perflevel0.physicalcpu  # P-cores
  sysctl -n hw.perflevel1.physicalcpu  # E-cores
  ```