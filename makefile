# Makefile - Carga sintetica para benchmark de eficiencia energetica
# Compatível com macOS (clang)

CC = clang
CFLAGS = -O2 -Wall
LDFLAGS = -lpthread -lm

TARGET = carga
SRC = carga.c

all: $(TARGET)

$(TARGET): $(SRC)
	$(CC) $(CFLAGS) -o $(TARGET) $(SRC) $(LDFLAGS)

clean:
	rm -f $(TARGET)
	rm -f resultados_*.txt
	rm -f powermetrics_*.log

.PHONY: all clean