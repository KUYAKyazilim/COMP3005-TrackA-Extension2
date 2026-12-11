# Extension specification — #2 LHI / LLO constant pair

Track A · μMIPS-16/8 · DRAFT v1 (2026-12-11) — to be signed off at the Dec 14–18 design session.

## 1. Difference from the base machine

The base machine can only load constants that fit in the 6-bit immediate of ADDI (−32 … +31).
A 16-bit constant needs a multi-instruction ADDI/SLLI/ORI sequence.
The extension adds two instructions that each write one byte of a register, so any 16-bit
constant is loaded in at most two instructions, and 0 … 255 in one.

| Instruction | Syntax | Operation |
|---|---|---|
| LLO | `LLO rt, imm8` | `rt ← {8'h00, imm8}` (low byte written, high byte cleared) |
| LHI | `LHI rt, imm8` | `rt ← {imm8, rt[7:0]}` (high byte written, low byte kept) |

Constant loading order is therefore always **LLO first, then LHI**.

Flags Z and C are **not changed** by either instruction.

## 2. Encoding

One free opcode, `0010`. Bit 4 selects the instruction.

```
 15        10 9   7 6  5  4  3    0
+------------+-----+----+---+------+
| imm8[7:2]  | rt  |i[1:0]|sel| 0010 |
+------------+-----+----+---+------+
sel = 0 → LLO      sel = 1 → LHI
imm8 = { inst[15:10], inst[6:5] }
```

Design reasons:

- `rt` sits in the same bits (9:7) as in every I-format instruction, so the register-file
  write address and the second read port are reused unchanged.
- The split immediate costs no logic: it is a re-wiring (Logisim splitter, Verilog concatenation).

### Example encodings

| Assembly | imm8 | Hex | Binary |
|---|---|---|---|
| `LLO $1, 0x34` | 0x34 | `0x3482` | `0011 0100 1000 0010` |
| `LHI $1, 0x12` | 0x12 | `0x10D2` | `0001 0000 1101 0010` |
| `LLO $1, 0xFF` | 0xFF | `0xFCE2` | `1111 1100 1110 0010` |
| `LHI $1, 0xFF` | 0xFF | `0xFCF2` | `1111 1100 1111 0010` |
| `LLO $0, 0xFF` | 0xFF | `0xFC62` | `1111 1100 0110 0010` |

## 3. Illegal and special encodings

| Case | Behaviour |
|---|---|
| Any word with `op = 0010` | Legal. All 4096 combinations decode to LLO or LHI. |
| `rt = $0` | Executes; the write is discarded because `$0` is hard-wired to zero. No trap. |
| Free opcodes other than `0010` | Illegal-opcode trap (same as the base machine). |

## 4. Datapath changes

New hardware:

1. **imm8 builder** — wires only: `imm8 = {inst[15:10], inst[6:5]}`.
2. **LHI/LLO unit** — one 16-bit 2:1 mux:
   `ext_out = sel ? {imm8, rt_data[7:0]} : {8'h00, imm8}`.
3. **Write-back mux** — one new input, `ext_out`, beside ALU result, memory data and PC+2.

Reused unchanged: register-file read port 2 (`rt_data`), write address = `rt`, PC+2 logic.

### Control signals for op `0010`

| Signal | Value |
|---|---|
| RegWrite | 1 |
| RegDst | rt |
| WBSrc | EXT (new) |
| MemRead / MemWrite | 0 / 0 |
| Branch / Jump | 0 / 0 |
| FlagWrite | 0 |
| ALU | don't care |

## 5. Cycle-by-cycle timing (single cycle)

| Phase in the cycle | LLO | LHI |
|---|---|---|
| Fetch | `inst ← mem[PC]` | same |
| Decode / read | control sees op `0010`, `sel = 0` | `sel = 1`, read `rt_data` on port 2 |
| Execute | `ext_out = {00, imm8}` | `ext_out = {imm8, rt_data[7:0]}` |
| Write-back (clock edge) | `rt ← ext_out`, `PC ← PC + 2` | same |

Both take **1 cycle**.

## 6. Assembler

| Source | Extension ON | Extension OFF |
|---|---|---|
| `LI rt, v` with 0 ≤ v ≤ 255 | `LLO rt, v` (1 instr) | base sequence |
| `LI rt, v` otherwise | `LLO rt, v[7:0]` ; `LHI rt, v[15:8]` (2 instr) | base sequence |
| `LA rt, label` | same as `LI` with the label's address | base sequence |

Assembler errors (with line number): `imm8` outside 0 … 255 on LLO/LHI; `LI` value outside −32768 … 65535.

## 7. Where the extension is slower (Track A negative case)

`LI $1, -1`: base machine = `ADDI $1, $0, -1` (1 instruction). With the extension the
assembler emits `LLO $1, 0xFF ; LHI $1, 0xFF` (2 instructions).
Every constant in −32 … −1 costs one extra instruction and cycle.
Measured with the Workbench "disable my extension" toggle and confirmed by the board counters.

## 8. Test vectors for the extension

| # | Program | Expected | Checks |
|---|---|---|---|
| E1 | `LLO $1, 0x00` | `$1 = 0x0000` | zero operand |
| E2 | `LLO $1, 0xFF` | `$1 = 0x00FF` | max immediate |
| E3 | `LI $1, 0xFFFF` then `LLO $1, 0x5A` | `$1 = 0x005A` | LLO clears the high byte |
| E4 | `LLO $1, 0xCD` ; `LHI $1, 0xAB` | `$1 = 0xABCD` | LHI keeps the low byte |
| E5 | `LI $1, 0x1234` | `$1 = 0x1234` | pseudo-op expansion |
| E6 | `LI $1, 0x8000` | `$1 = 0x8000` | sign bit, no sign extension |
| E7 | `LLO $0, 0xFF` | `$0 = 0x0000` | write to `$0` discarded |
| E8 | `LLO $2, 0x01` ; `LHI $2, 0x01` ; `ADD $3, $2, $2` | `$3 = 0x0202` | dependent use at distance 1 |
| E9 | `LLO $1, 0x01` ; `SUB $4, $1, $1` (Z=1) ; `LLO $5, 0x07` | Z still 1 | flags unchanged |
| E10 | `SUB` giving Z=0 ; `LLO $1, 0x00` | Z still 0 | zero result does not set Z |
| E11 | `LHI $1, 0x12` ×3 in a row | `$1 = 0x12xx` each cycle | repeated use |
| E12 | word `0x0012` (op 0010, all fields 0 except sel) | decodes as `LHI $0, 0x00` | decode boundary, no trap |
| E13 | word with op `0011` | illegal-opcode trap | neighbouring opcode still traps |

## 9. Open question for the instructor

The base ISA lists 7 I-type instructions under op `0001`, 4 branches under `1001`, JALR/JR under
`1011` and HALT/BREAK under `1111`, but the I format has no free bits to distinguish them.
This extension does not depend on the answer (it uses op `0010`), but the base decoder does.
