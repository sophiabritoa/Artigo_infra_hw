#include <stdio.h>
#include <stdlib.h>
#include <pthread.h>
#include <time.h>
#include <math.h>

/*
 * Carga de trabalho sintetica intensiva em CPU (ponto flutuante).
 * O total de iteracoes (N) e fixo, independente do numero de threads,
 * permitindo comparacao direta de tempo/energia entre configuracoes.
 */

#define N 2500000000L  /* 2,5 bilhoes de iteracoes */

typedef struct {
    long start;
    long end;
    double partial;
} ThreadArg;

void* worker(void* arg) {
    ThreadArg* t = (ThreadArg*)arg;
    double acc = 0.0;
    for (long i = t->start; i < t->end; i++) {
        acc += sqrt((double)i) * sin((double)i);
    }
    t->partial = acc;
    return NULL;
}

int main(int argc, char** argv) {
    if (argc < 2) {
        fprintf(stderr, "Uso: %s <numero_de_threads>\n", argv[0]);
        return 1;
    }

    int nthreads = atoi(argv[1]);
    if (nthreads < 1 || nthreads > 64) {
        fprintf(stderr, "Numero de threads invalido (1-64)\n");
        return 1;
    }

    pthread_t threads[64];
    ThreadArg args[64];
    long chunk = N / nthreads;

    struct timespec t_start, t_end;
    clock_gettime(CLOCK_MONOTONIC, &t_start);

    for (int i = 0; i < nthreads; i++) {
        args[i].start = i * chunk;
        args[i].end = (i == nthreads - 1) ? N : (i + 1) * chunk;
        args[i].partial = 0.0;
        pthread_create(&threads[i], NULL, worker, &args[i]);
    }

    double total = 0.0;
    for (int i = 0; i < nthreads; i++) {
        pthread_join(threads[i], NULL);
        total += args[i].partial;
    }

    clock_gettime(CLOCK_MONOTONIC, &t_end);

    double elapsed = (t_end.tv_sec - t_start.tv_sec)
                    + (t_end.tv_nsec - t_start.tv_nsec) / 1e9;

    printf("Threads: %d\n", nthreads);
    printf("Resultado (soma): %f\n", total);
    printf("Tempo de execucao: %.6f s\n", elapsed);

    return 0;
}