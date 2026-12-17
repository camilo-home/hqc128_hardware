# Códigos Reed-Muller RM(1, *m*) con repetición — HQC-128

Esta carpeta contiene el codificador y decodificador de códigos de **Reed-Muller de primer orden** $\text{RM}(1, m)$ con parámetro de multiplicidad (`rep`), configurados por defecto para **HQC-128** ($m = 7$, `rep` $= 3$, $n_2 = 384$).

| Módulo | Archivo | Tipo / Arquitectura | Latencia | Origen |
| :--- | :--- | :--- | :--- | :--- |
| **`rm_encoder`** | `rm_encoder.vhd` | Combinacional (`Structural`) | 0 ciclos | Adaptado de `piliguori/Reed-Muller-Decoder` (GPL-3.0) |
| **`rm_decoder`** | `rm_decoder.vhd` | Pipeline FHT + `valid`/`ready` (`Rtl`) | $2m + 2$ ciclos (16 para $m = 7$) | Diseño propio (GPL-3.0) |

- **Dependencias:** Solo librerías estándar (`ieee.std_logic_1164`, `ieee.numeric_std`).

---

## 1. `rm_encoder` — Codificador RM(1, *m*)

Implementación combinacional de un codificador $\text{RM}(1, m)$ en forma canónica con replicación de salida (`rep`).

### Interfaz (`rm_encoder`)

**Generics**

| Nombre | Tipo | Por defecto | Descripción |
| :--- | :--- | :--- | :--- |
| `m` | `natural` | `7` | Parámetro $m$ del código $\text{RM}(1, m)$. Entrada de $m+1$ bits y palabra base de $2^m$ bits. |
| `rep` | `natural` | `3` | Multiplicidad: número de copias de la palabra en la salida (`rep = 1` restaura el comportamiento original). |
| `generator_matrix_01` | `boolean` | `true` | Orden de columnas de la matriz generadora canónica (ver tabla abajo). |

**Puertos**

| Puerto | Dirección | Ancho | Descripción |
| :--- | :--- | :--- | :--- |
| `data_in` | `in` | `m+1` bits | Mensaje de entrada a codificar (`m downto 0`). |
| `data_out` | `out` | `rep * 2^m` bits | Palabra codificada y repetida `rep` veces (copia 0 en los bits menos significativos). |

### Matriz generadora (`generator_matrix_01`)

Ejemplo de orden de bits en las filas para $m = 4$:

- **`generator_matrix_01 => true`**
  ```text
  1111111111111111
  0000000011111111
  0000111100001111
  0011001100110011
  0101010101010101
  ```

- **`generator_matrix_01 => false`** *(usado en HQC-128)*
  ```text
  1111111111111111
  1111111100000000
  1111000011110000
  1100110011001100
  1010101010101010
  ```

Internamente calcula `am_matrix(i) = data_in(i) and generation_matrix(m-i)`, obtiene `codeword` mediante reducción XOR de las filas y replica esa palabra `rep` veces sobre `data_out`.

### Instanciación (HQC-128)

```vhdl
u_rm_encoder : entity work.rm_encoder
    generic map (
        m                   => 7,
        rep                 => 3,
        generator_matrix_01 => false
    )
    port map (
        data_in  => rm_data_in,   -- 8 bits (7 downto 0)
        data_out => rm_data_out   -- 384 bits (383 downto 0)
    );
```

### Vectores de prueba de referencia (`rep = 1`)

**Caso `m = 3`**

| `data_in` | `data_out` | `data_in` | `data_out` |
| :---: | :---: | :---: | :---: |
| `x"0"` | `x"00"` | `x"8"` | `x"ff"` |
| `x"1"` | `x"55"` | `x"9"` | `x"aa"` |
| `x"2"` | `x"33"` | `x"a"` | `x"cc"` |
| `x"3"` | `x"66"` | `x"b"` | `x"99"` |
| `x"4"` | `x"0f"` | `x"c"` | `x"f0"` |
| `x"5"` | `x"5a"` | `x"d"` | `x"a5"` |
| `x"6"` | `x"3c"` | `x"e"` | `x"c3"` |
| `x"7"` | `x"69"` | `x"f"` | `x"96"` |

**Caso `m = 4`**

| `data_in` | `data_out` | `data_in` | `data_out` |
| :---: | :---: | :---: | :---: |
| `x"00"` | `x"0000"` | `x"10"` | `x"ffff"` |
| `x"01"` | `x"5555"` | `x"11"` | `x"aaaa"` |
| `x"02"` | `x"3333"` | `x"12"` | `x"cccc"` |
| `x"03"` | `x"6666"` | `x"13"` | `x"9999"` |
| `x"04"` | `x"0f0f"` | `x"14"` | `x"f0f0"` |
| `x"05"` | `x"5a5a"` | `x"15"` | `x"a5a5"` |
| `x"06"` | `x"3c3c"` | `x"16"` | `x"c3c3"` |
| `x"07"` | `x"6969"` | `x"17"` | `x"9696"` |
| `x"08"` | `x"00ff"` | `x"18"` | `x"ff00"` |
| `x"09"` | `x"55aa"` | `x"19"` | `x"aa55"` |
| `x"0a"` | `x"33cc"` | `x"1a"` | `x"cc33"` |
| `x"0b"` | `x"6699"` | `x"1b"` | `x"9966"` |
| `x"0c"` | `x"0ff0"` | `x"1c"` | `x"f00f"` |
| `x"0d"` | `x"5aa5"` | `x"1d"` | `x"a55a"` |
| `x"0e"` | `x"3cc3"` | `x"1e"` | `x"c33c"` |
| `x"0f"` | `x"6996"` | `x"1f"` | `x"9669"` |

---

## 2. `rm_decoder` — Decodificador ML con FHT

Decodificador de máxima verosimilitud (ML) para $\text{RM}(1, m)$ con `rep` copias, basado en la **Transformada Rápida de Hadamard (FHT)** y equipado con *handshake* `valid`/`ready`. Completamente independiente (no depende de `GenericBuffer`, `ButterflyCell` ni `MajorityVoter`).

- **Latencia:** $2m + 2$ ciclos (**16 ciclos** para $m = 7$, sin congelamientos).
- **Throughput:** 1 bloque por ciclo en flujo continuo.

### Algoritmo

1. **Conteo por posición:** $s[k] = \sum_{c=0}^{\text{rep}-1} \text{copia}_c[k]$ para $k \in [0, 2^m - 1]$.
2. **FHT de $2^m$ puntos ($m$ etapas registradas):**
   - $s'[p] = s[2p] + s[2p+1]$
   - $s'[2^{m-1}+p] = s[2p] - s[2p+1]$
3. **Corrección DC:** $s[0] \leftarrow s[0] - \text{rep} \cdot 2^{m-1}$.
4. **Decisión ML (`argmax`):**
   - Se elige el índice $j$ con mayor $\vert{}s[j]\vert{}$ mediante un árbol binario de $m$ niveles; en empate **gana el índice menor**.
   - Si $s[j] > 0$, se fija el bit más significativo $a_m = 1$.
   - Si `generator_matrix_01 => true`, $a_m$ se corrige mediante XOR con la paridad de $a_{m-1}\dots a_0$.

### Interfaz (`rm_decoder`)

**Generics**

| Nombre | Tipo | Por defecto | Descripción |
| :--- | :--- | :--- | :--- |
| `m` | `natural` | `7` | Parámetro $m$ del código $\text{RM}(1, m)$: palabra base de $2^m$ bits y salida de $m+1$ bits. |
| `rep` | `natural` | `3` | Número de copias de la palabra (HQC-128: `3`). La copia $c$ ocupa `data_in((c+1)*2**m-1 downto c*2**m)`. |
| `generator_matrix_01` | `boolean` | `false` | Mismo significado que en `rm_encoder`. HQC-128 usa `false` (tabla `HQC_RM_TAB`). |

**Puertos**

| Puerto | Dirección | Ancho | Descripción |
| :--- | :--- | :--- | :--- |
| `clock` | `in` | 1 | Reloj del sistema. |
| `reset_n` | `in` | 1 | Reset asíncrono activo en bajo. |
| `in_valid` | `in` | 1 | `'1'` = `data_in` contiene un bloque válido (aceptado cuando `in_valid = '1'` e `in_ready = '1'`). |
| `in_ready` | `out` | 1 | `'1'` = acepta un bloque este ciclo (`not out_valid or out_ready`). |
| `data_in` | `in` | `rep * 2^m` bits | Bloque de entrada con las `rep` copias concatenadas. |
| `out_valid` | `out` | 1 | `'1'` = `data_out` contiene un símbolo válido (se mantiene mientras `out_ready = '0'`). |
| `out_ready` | `in` | 1 | `'1'` = el consumidor toma `data_out`. Sin contrapresión, conectar a `'1'`. |
| `data_out` | `out` | `m+1` bits | Símbolo decodificado: bit `m` = $a_m$, bits `m-1..0` = $a_{m-1}\dots a_0$. |

### Handshake y etapas del pipeline

Todo el pipeline avanza con la señal global `advance <= (not vld(lat-1)) or out_ready;`:
- Mientras `in_ready = '0'`, `data_in` e `in_valid` deben mantenerse estables.
- Si `out_valid = '1'` y `out_ready = '0'`, el pipeline entero se congela sin pérdida de datos.

| Etapas | Registro / Lógica | Función |
| :--- | :--- | :--- |
| Etapa 0 | Combinacional (`fht(0)`) | Conteo de unos en las `rep` copias por posición $k$. |
| Etapas $1\dots m$ | `fht(1..m)` | $m$ etapas de la Transformada Rápida de Hadamard. |
| Etapa $m+1$ | `lv(0)` | Corrección de $s[0]$, valor absoluto y bit de signo. |
| Etapas $m+2\dots 2m+1$ | `lv(1..m)` | Árbol de comparación (`argmax`) con formato `[idx \| signo \| abs]`. |
| Etapa $2m+2$ | `data_out` | Registro de salida con corrección de paridad opcional. |

*(Para $m = 7$, `rep = 3`: ancho con signo `w_max = 10` bits y magnitud `abs_w = 9` bits, ya que $\vert{}s[j]\vert{} \le 384$).*

### Instanciación (HQC-128)

```vhdl
u_rm_decoder : entity work.rm_decoder
    generic map (
        m                   => 7,
        rep                 => 3,
        generator_matrix_01 => false
    )
    port map (
        clock     => clk,
        reset_n   => rst_n,
        in_valid  => rm_in_valid,
        in_ready  => rm_in_ready,
        data_in   => rm_data_in,   -- 384 bits (383 downto 0)
        out_valid => rm_out_valid,
        out_ready => rm_out_ready,
        data_out  => rm_data_out   -- 8 bits (7 downto 0)
    );
```

---

## Historial de cambios destacado

- **`rm_encoder` (`13-04-201