#!/bin/bash
# Compila burbuja.cpp (C++) y pong.s (ensamblador) para RISC-V de 32 bits
# Uso: ./compilar.sh
set -e

TOOLCHAIN="${TOOLCHAIN:-/mnt/vol_NFS_rh003/Est_Digitales_2S_2026/materiales/tools_riscv/bin}"
P="$TOOLCHAIN/riscv32-unknown-elf"

if [ -f burbuja.cpp ]; then
    echo "== Burbuja (C++) =="
    $P-g++ -O0 -S burbuja.cpp -o burbuja.s          # C++ -> ensamblador
    $P-g++ -O0 -c burbuja.cpp -o burbuja.o          # C++ -> objeto
    $P-g++ burbuja.o -o burbuja.elf                 # objeto -> ejecutable
    $P-objdump -d burbuja.elf > burbuja.dump.s      # desensamblado
    $P-objcopy -O binary  burbuja.elf burbuja.bin   # binario
    $P-objcopy -O verilog burbuja.elf burbuja.hex   # hexadecimal
fi

if [ -f pong.s ]; then
    echo "== Pong (ensamblador) =="
    # Direcciones y tamaño PROVISIONALES: sirven para ensamblar
    $P-as --defsym LED_MATRIX_0_BASE=0x10000000 \
          --defsym LED_MATRIX_0_WIDTH=35 \
          --defsym LED_MATRIX_0_HEIGHT=25 \
          --defsym D_PAD_0_BASE=0x10001000 \
          pong.s -o pong.o
    $P-ld pong.o -o pong.elf
    $P-objdump -d pong.elf > pong.dump.s
    $P-objcopy -O binary  pong.elf pong.bin
    $P-objcopy -O verilog pong.elf pong.hex
fi

echo "Listo."
