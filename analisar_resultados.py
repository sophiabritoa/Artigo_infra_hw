#!/usr/bin/env python3
"""
analisar_resultados.py

Le o arquivo resultados.csv gerado pelo run_bench.sh, calcula as
medias por configuracao de threads e gera as tabelas (Tempo,
Potencia/Energia, Throughput/Eficiencia) usadas no artigo.

Uso:
    python3 analisar_resultados.py resultados_AAAAMMDD_HHMMSS/resultados.csv
"""

import sys
import csv
import statistics
from collections import defaultdict

N_ITERACOES = 2_500_000_000  # mesmo valor de N definido em carga.c


def main():
    if len(sys.argv) < 2:
        print("Uso: python3 analisar_resultados.py <caminho_resultados.csv>")
        sys.exit(1)

    caminho = sys.argv[1]
    dados = defaultdict(list)

    with open(caminho, newline="") as f:
        reader = csv.DictReader(f)
        for row in reader:
            threads = int(row["threads"])
            tempo = float(row["tempo_s"])
            potencia = float(row["potencia_media_w"])
            energia = float(row["energia_j"])
            dados[threads].append((tempo, potencia, energia))

    print("\n=== Tabela 1: Tempo medio de execucao por numero de threads ===")
    print(f"{'Threads':>8} | {'Tempo medio (s)':>16} | {'Desvio (s)':>10}")
    print("-" * 42)
    tempos_medios = {}
    for threads in sorted(dados.keys()):
        tempos = [d[0] for d in dados[threads]]
        media = statistics.mean(tempos)
        desvio = statistics.stdev(tempos) if len(tempos) > 1 else 0.0
        tempos_medios[threads] = media
        print(f"{threads:>8} | {media:>16.3f} | {desvio:>10.3f}")

    print("\n=== Tabela 2: Potencia media e energia total por numero de threads ===")
    print(f"{'Threads':>8} | {'Potencia media (W)':>18} | {'Energia total (J)':>18} | {'Amostras validas':>16}")
    print("-" * 70)
    potencias_medias = {}
    energias_medias = {}
    for threads in sorted(dados.keys()):
        # Descarta execucoes em que o powermetrics nao coletou amostra (energia == 0)
        validas = [(d[1], d[2]) for d in dados[threads] if d[2] > 0]
        n_validas = len(validas)
        if n_validas > 0:
            pot_media = statistics.mean([v[0] for v in validas])
            en_media = statistics.mean([v[1] for v in validas])
        else:
            pot_media = 0.0
            en_media = 0.0
        potencias_medias[threads] = pot_media
        energias_medias[threads] = en_media
        print(f"{threads:>8} | {pot_media:>18.2f} | {en_media:>18.2f} | {n_validas:>16}")

    print("\n=== Tabela 3: Throughput e eficiencia energetica por numero de threads ===")
    print(f"{'Threads':>8} | {'Throughput (Mit/s)':>18} | {'Eficiencia (Mit/J)':>18}")
    print("-" * 52)
    for threads in sorted(dados.keys()):
        tempo = tempos_medios[threads]
        energia = energias_medias[threads]
        throughput = (N_ITERACOES / tempo) / 1e6  # Mit/s
        eficiencia = (N_ITERACOES / energia) / 1e6 if energia > 0 else 0.0  # Mit/J
        print(f"{threads:>8} | {throughput:>18.2f} | {eficiencia:>18.3f}")

    # Speedups
    print("\n=== Speedup em relacao a 1 thread ===")
    base = tempos_medios.get(1)
    if base:
        for threads in sorted(dados.keys()):
            speedup = base / tempos_medios[threads]
            print(f"  {threads} thread(s): speedup = {speedup:.2f}")


if __name__ == "__main__":
    main()