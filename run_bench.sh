#!/bin/bash
#
# run_bench.sh
#
# Protocolo experimental: executa a carga sintetica (./carga) com
# diferentes numeros de threads, medindo tempo de execucao e
# coletando amostras de potencia via powermetrics (macOS).
#
# Uso:
#   chmod +x run_bench.sh
#   sudo ./run_bench.sh
#
# Requisitos:
#   - O binario "carga" deve estar compilado (rode "make" antes)
#   - powermetrics exige privilegios de root (sudo)
#

THREAD_CONFIGS=(1 2 4 6 8)
RUNS_PER_CONFIG=5
REST_SECONDS=10
SAMPLE_INTERVAL_MS=200

OUT_DIR="resultados_$(date +%Y%m%d_%H%M%S)"
mkdir -p "$OUT_DIR"

echo "Resultados serao salvos em: $OUT_DIR"
echo ""

# Cabecalho do CSV consolidado
echo "threads,execucao,tempo_s,potencia_media_w,energia_j" > "$OUT_DIR/resultados.csv"

for THREADS in "${THREAD_CONFIGS[@]}"; do
    echo "=== Configuracao: $THREADS thread(s) ==="

    for RUN in $(seq 1 $RUNS_PER_CONFIG); do
        echo "  Execucao $RUN de $RUNS_PER_CONFIG..."

        POWER_LOG="$OUT_DIR/powermetrics_t${THREADS}_run${RUN}.log"
        APP_OUT="$OUT_DIR/saida_t${THREADS}_run${RUN}.txt"

        # Inicia powermetrics em background, amostrando potencia da CPU
        sudo powermetrics --samplers cpu_power -i $SAMPLE_INTERVAL_MS \
            > "$POWER_LOG" 2>/dev/null &
        PM_PID=$!

        # Pequena espera para o powermetrics iniciar a coleta
        sleep 0.3

        # Executa a carga e captura saida (incluindo tempo de execucao)
        ./carga "$THREADS" > "$APP_OUT"

        # Pequena espera adicional para garantir que o powermetrics
        # registre pelo menos uma amostra apos o termino da carga
        sleep 0.3

        # Encerra o powermetrics
        sudo kill $PM_PID > /dev/null 2>&1
        wait $PM_PID 2>/dev/null

        # Extrai tempo de execucao da saida do programa
        TEMPO=$(grep "Tempo de execucao" "$APP_OUT" | awk '{print $4}')

        # Extrai potencia media do pacote (mW) do log do powermetrics
        # Linha tipica: "CPU Power: 4823 mW"
        N_AMOSTRAS=$(grep -c "CPU Power" "$POWER_LOG")
        POTENCIA_MW=$(grep "CPU Power" "$POWER_LOG" | awk '{print $3}' | \
            awk '{ total += $1; count++ } END { if (count > 0) print total/count; else print 0 }')

        if [ "$N_AMOSTRAS" -eq 0 ]; then
            echo "    AVISO: nenhuma amostra de potencia coletada (execucao muito rapida)."
        fi

        # Converte mW para W
        POTENCIA_W=$(echo "scale=4; $POTENCIA_MW / 1000" | bc)

        # Calcula energia total em joules (Potencia x Tempo)
        ENERGIA_J=$(echo "scale=4; $POTENCIA_W * $TEMPO" | bc)

        echo "    Tempo: ${TEMPO}s | Potencia media: ${POTENCIA_W}W | Energia: ${ENERGIA_J}J | Amostras: ${N_AMOSTRAS}"

        echo "$THREADS,$RUN,$TEMPO,$POTENCIA_W,$ENERGIA_J" >> "$OUT_DIR/resultados.csv"

        # Tempo de repouso para estabilizacao termica
        if [ "$RUN" -lt "$RUNS_PER_CONFIG" ]; then
            sleep $REST_SECONDS
        fi
    done

    echo ""
    sleep $REST_SECONDS
done

echo "Concluido. Resultados consolidados em: $OUT_DIR/resultados.csv"