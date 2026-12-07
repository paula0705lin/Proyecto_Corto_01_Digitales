## Parte 2: Compilación mediante scripting

### Objetivo
Compilar para RISC-V dos programas, uno en C++ (ordenamiento burbuja) y otro en ensamblador (Pong), y automatizar el proceso con un script.

### 1. Preparación del entorno (servidor Red Hat)

```bash
cd /mnt/vol_NFS_rh003/Est_Digitales_2S_2026/
mkdir <usuario>
cd <usuario>
source /mnt/vol_NFS_rh003/Est_Digitales_2S_2026/materiales/tools_riscv/riscv_tools_setup.sh
TOOLCHAIN="/mnt/vol_NFS_rh003/Est_Digitales_2S_2026/materiales/tools_riscv/bin"
```

| Comando | Para qué sirve |
|---|---|
| `cd` | Cambiar de carpeta |
| `mkdir` | Crear la carpeta de trabajo personal |
| `source` | Cargar las variables de ambiente en la terminal actual (se repite en cada terminal nueva) |
| `TOOLCHAIN=...` | Guardar la ruta de las herramientas para no repetirla |

El enunciado indica `tools_riscv` directamente en la carpeta del curso; en el servidor se encontró dentro de `materiales/`.

### 2. Ordenamiento burbuja (C++)

El programa ordena de menor a mayor el arreglo `{10, 3, 25, 7, 14}`. Resultado esperado: `3 7 10 14 25`. El archivo se creó con `nano burbuja.cpp`.

Comandos utilizados:

```bash
$TOOLCHAIN/riscv32-unknown-elf-g++ -O0 burbuja.cpp -o burbuja.elf
$TOOLCHAIN/riscv32-unknown-elf-objdump -d burbuja.elf > burbuja.s
ls -l
```

- `g++` compila el C++ y genera el ejecutable RISC-V. `-O0` desactiva las optimizaciones, así el ensamblador se parece más al código original.
- `objdump -d` desensambla el ejecutable; `>` guarda el resultado en `burbuja.s`.

### 3. Pong (ensamblador RISC-V)

El código fuente `pong.s` (802 líneas antes de agregar las constantes) se creó con `cat > pong.s` (se cierra con `Ctrl + D`) y se revisó con `wc -l pong.s`.

El primer ensamblado dio `illegal operands` porque `LED_MATRIX_0_BASE`, `LED_MATRIX_0_WIDTH`, `LED_MATRIX_0_HEIGHT` y `D_PAD_0_BASE` no estaban definidos. Se agregaron al inicio del archivo:

```bash
sed -i '1i .equ LED_MATRIX_0_BASE, 0x10000000\n.equ LED_MATRIX_0_WIDTH, 32\n.equ LED_MATRIX_0_HEIGHT, 32\n.equ D_PAD_0_BASE, 0x10001000' pong.s
```

> Estos valores son provisionales para poder ensamblar. Para ejecutar el juego hay que usar los del simulador o hardware.

Comandos utilizados:

```bash
$TOOLCHAIN/riscv32-unknown-elf-as pong.s -o pong.o
$TOOLCHAIN/riscv32-unknown-elf-ld pong.o -o pong.elf
$TOOLCHAIN/riscv32-unknown-elf-objdump -d pong.elf > pong.dump.s
$TOOLCHAIN/riscv32-unknown-elf-objcopy -O binary pong.elf pong.bin
$TOOLCHAIN/riscv32-unknown-elf-objcopy -O verilog pong.elf pong.hex
```

El enlazador advirtió `cannot find entry symbol _start`: el código no define esa etiqueta, así que usa una dirección por defecto y genera el `.elf`. `elf2hex` y `elf2bin` respondieron `unknown argument`, por lo que se usó `objcopy`.

### 4. Lectura de los archivos

```bash
less pong.s
less pong.dump.s
head -n 40 pong.hex
hexdump -C pong.bin | head -n 40
$TOOLCHAIN/riscv32-unknown-elf-readelf -h pong.elf
$TOOLCHAIN/riscv32-unknown-elf-nm pong.o
```

| Comando | Para qué sirve |
|---|---|
| `less` | Leer un texto largo por páginas (`q` para salir) |
| `head -n 40` | Ver las primeras 40 líneas |
| `hexdump -C` | Ver los bytes de un binario en hexadecimal y ASCII |
| `readelf -h` | Ver el encabezado del ELF (arquitectura, punto de entrada) |
| `nm` | Listar símbolos y etiquetas |

Para burbuja sirven los mismos comandos cambiando el nombre del archivo.

### 5. Archivos

| Archivo | Qué es |
|---|---|
| `burbuja.cpp` | Código fuente en C++ |
| `pong.s` | Código fuente en ensamblador |
| `.o` | Objeto: código máquina aún sin enlazar |
| `.elf` | Ejecutable RISC-V |
| `.dump.s` (en burbuja, `burbuja.s`) | Desensamblado legible |
| `.bin` | Código máquina en binario puro |
| `.hex` | Código máquina en hexadecimal (formato Verilog) |

### 6. Script de compilación (`compilar.sh`)

Reúne el proceso de ambos programas. Se ejecuta en la carpeta de los archivos fuente:

```bash
chmod +x compilar.sh
./compilar.sh
```

El script usa un tamaño de 35×25 (875 LED × 4 = 3500 bytes, lo que reserva `Matrix` en `pong.s`), distinto del 32×32 que se usó a mano en el servidor.

El script agrega pasos para generar también `.o`, `.bin` y `.hex` de burbuja. En él, `burbuja.s` es el ensamblador que produce el compilador (`-S`) y el desensamblado queda en `burbuja.dump.s`. Para Pong usa `--defsym` en lugar de `sed`, sin modificar el código fuente.

```bash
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
```
