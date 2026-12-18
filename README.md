# FPGA Reaction-Time Measurement Game (EDGE Artix 7)

A reaction-time measurement game written in Verilog HDL and synthesized for the **EDGE Artix 7 FPGA Kit** (`xc7a35tftg256-1`). Press **Start** and the board waits for a random time. Then it turns on a "react now" LED and counts in **1 ms steps** until you press **React**. Your reaction time is shown in **binary on 14 LEDs**. If you press React before the LED comes on, that's a **false start**: the game stops and a warning LED turns on.

- **Language:** Verilog (behavioural style)
- **Tool:** Xilinx Vivado
- **Board:** EDGE Artix 7 (50 MHz on-board oscillator)
- **Device:** `xc7a35tftg256-1`

---

## Project Structure

```text
├── reaction_timer.v          # Main synthesizable Verilog design (14-bit LED output)
├── tb_reaction_timer.v       # Testbench for behavioral simulation (valid reaction & false start)
├── reaction_timer.xdc        # Xilinx Design Constraints for EDGE Artix 7 FPGA Kit
├── sim_waveform.png          # Behavioral simulation result
├── rtl_schematic.png         # Elaborated RTL schematic from Vivado
├── implemented_design.png    # Implemented device view from Vivado
└── README.md                 # Project documentation
```

---

## How to Play

1. Press **Reset** (centre button). All LEDs go off.
2. Press **Start** (top button). The board starts a **random waiting period**, so you can't guess when the signal will come.
3. When **LED15** lights up, press **React** (bottom button) as fast as you can.
4. Your reaction time in **milliseconds** appears in binary on **LED13 to LED0**.
5. If you press **React before LED15 lights up**, it's a **false start**. **LED14** turns on, the game stops, and you have to reset or start again.

### Reading the result
LED0 is the least significant bit. Add up the place values of the LEDs that are on:

| LED | 13 | 12 | 11 | 10 | 9 | 8 | 7 | 6 | 5 | 4 | 3 | 2 | 1 | 0 |
|-----|----|----|----|----|---|---|---|---|---|---|---|---|---|---|
| Value (ms) | 8192 | 4096 | 2048 | 1024 | 512 | 256 | 128 | 64 | 32 | 16 | 8 | 4 | 2 | 1 |

**Example:** LEDs 7, 6, 4, 3 and 1 on → 128 + 64 + 16 + 8 + 2 = **218 ms**.

14 bits can show up to **16,383 ms** (about 16 s), which is far more than any real reaction time.

---

## I/O and Pin Assignments

| Signal | Dir | Pin | Board resource | Purpose |
|--------|-----|-----|----------------|---------|
| `clk` | in | N11 | 50 MHz oscillator | System clock (20 ns period) |
| `btn_start` | in | K13 | Push button, top (pb[0]) | Start a round |
| `btn_react` | in | L14 | Push button, bottom (pb[1]) | Player's reaction |
| `rst` | in | M14 | Push button, centre (pb[4]) | Synchronous reset |
| `led_stimulus` | out | T9 | LED15 | "React now" signal |
| `led_false_start` | out | T10 | LED14 | False-start warning |
| `reaction_time_ms[13:0]` | out | R5, T5, R6, R7, P6, K5, K2, K3, L2, L3, K1, J1, H3, J3 | LED13 to LED0 | Reaction time in binary (ms) |

All buttons are **active high** with the FPGA's internal **PULLDOWN** turned on, so an unpressed button reads a clean `0`. All I/O use `LVCMOS33`.

---

## How It Works

The design has six blocks. You can see all of them in the RTL schematic further down.

```
            ┌──────────────┐   ms_tick
  clk ────► │ 1 ms tick    │──────────────┬──────────────┐
            │ generator    │              │              │
            └──────────────┘              ▼              ▼
                                   ┌────────────┐  ┌────────────┐
  btn_start ─► sync + edge ─► start│            │  │ reaction   │──► reaction_time_ms[13:0]
                     detect  pulse │    FSM     │◄─┤ counter    │
  btn_react ─► sync + edge ─► react│ (control)  │  └────────────┘
                     detect  pulse │            │──► led_stimulus
                                   │            │──► led_false_start
            ┌──────────────┐       │            │
            │ 16-bit LFSR  │──────►│ random wait│
            │ (random no.) │ target└────────────┘
            └──────────────┘
```

### 1. 1 ms Tick Generator (`ms_counter`)
Everything is measured in milliseconds, so the design needs a tick that fires once every 1 ms.

```
Cycles per ms = 50 MHz × 1 ms = 50,000
```

`ms_counter` counts from 0 to 49,999 on every clock edge. When it wraps around, it gives **`ms_tick`**, which is high for exactly one clock cycle. This is a **clock enable**, not a new clock. The whole design runs on the single 50 MHz clock and only advances its millisecond counters when `ms_tick` is high. That avoids derived clocks and the timing and clock-skew problems they cause.

### 2. Button Synchronizer and Edge Detector (`start_sync`, `react_sync`)
The push buttons are **asynchronous**: a person can press them at any moment, not in step with the clock. Feeding them straight into the logic could cause **metastability**, where a flip-flop briefly settles to an undefined value.

So each button goes through a small **shift register of flip-flops**, `start_sync_reg` and `react_sync_reg`:

- The **first two stages** synchronize the signal to `clk`, which is the standard two-flip-flop synchronizer.
- The **last stage** holds the previous value so the design can spot the moment the button goes from 0 to 1:

```
start_pulse = sync[newer] AND NOT sync[older]
```

This gives a **single-cycle pulse** (`start_pulse`, `react_pulse`) per press. Holding the button down does not count as repeated presses, and the FSM sees each press exactly once.

### 3. Pseudo-Random Delay: 16-bit LFSR (`lfsr_reg[15:0]`)
If the wait before the LED were always the same, a player could learn the rhythm and "react" before seeing anything. To prevent that, the design uses a **Linear Feedback Shift Register (LFSR)**.

- `lfsr_reg` is a 16-bit shift register. On every clock cycle it shifts by one position, and the new input bit is the **XOR of several tap bits**. These are the chain of `feedback` XOR gates in the schematic.
- With the right taps, a 16-bit LFSR goes through **65,535 different states** before it repeats. The sequence looks random even though it's fully deterministic.
- The LFSR changes every 20 ns, and nobody can time a button press to the nanosecond. So the value it holds **when Start is pressed** is effectively random.

When Start is pressed, the LFSR value is turned into a waiting time in milliseconds and stored in **`target_wait_ms_reg`**.

### 4. Wait Timer (`wait_timer_ms_reg`)
During the waiting phase, `wait_timer_ms_reg` goes up by 1 on every `ms_tick`. When it reaches `target_wait_ms`, the random delay is over and the FSM turns on the stimulus LED.

### 5. Reaction Counter (`reaction_time_ms_reg[13:0]`)
Once `led_stimulus` is on, this register goes up by 1 on every `ms_tick`, so it counts the milliseconds since the LED came on. The value drives the LEDs directly, so **you can watch it count live** until you press React. Then it **freezes** and shows your final time.

### 6. Control FSM (`state_reg`)
A finite state machine ties everything together:

| State | What happens | Leaves when |
|-------|--------------|-------------|
| **IDLE** | All LEDs off, waiting for a new game | `start_pulse` → **WAIT** |
| **WAIT** | Random delay running; `led_stimulus` off | timer reaches target → **REACT**; `react_pulse` → **FALSE START** |
| **REACT** | `led_stimulus` on; reaction counter counting each ms | `react_pulse` → **RESULT** |
| **RESULT** | Counter frozen; reaction time shown on LEDs | `start_pulse` → new round; `rst` → **IDLE** |
| **FALSE START** | `led_false_start` on; all 14 result LEDs on (`0x3FFF`) as an error pattern; game stopped | `start_pulse` → new round; `rst` → **IDLE** |

```
           start                 wait done               react
  IDLE ───────────► WAIT ─────────────────────► REACT ───────────► RESULT
                     │                                               │
                     │ react pressed too early                       │ start
                     ▼                                               ▼
                FALSE START ───────────── start / rst ──────────► (new round)
```

All outputs (`led_stimulus_reg`, `led_false_start_reg`, `reaction_time_ms_reg`) are **registered**, meaning they come straight from flip-flops. That keeps the LED outputs free of glitches.

---

## Simulation Results

![Behavioral simulation waveform](sim_waveform.png)

The testbench `tb_reaction_timer.v` runs **two scenarios** in one simulation, about 2 s of simulated time.

**Scenario 1: Valid reaction (0 to ~1.5 s)**
1. `rst` is pulsed at the start. All outputs are 0.
2. `btn_start` is pressed. The design enters **WAIT** and the random delay runs. Nothing changes on the LEDs during this time.
3. At about **1,250 ms** the delay ends and `led_stimulus` goes **high**.
4. `reaction_time_ms` starts counting. You can see the low bits toggling quickly, like a binary counter: bit 3 changes every 8 ms, bit 4 every 16 ms, and so on, up to bit 7 (128 ms).
5. At about **1,500 ms**, `btn_react` is pressed. `led_stimulus` goes **low** and the counter **stops**. That's a reaction time of roughly 250 ms.

**Scenario 2: False start (~1.5 s onwards)**
1. `btn_start` is pressed again right after. A new round begins and the result clears to 0.
2. At about **1,700 ms**, `btn_react` is pressed **while the design is still in WAIT**, before the stimulus.
3. `led_false_start` goes **high** and all result bits go to **1** (`0x3FFF`). The design has correctly found the false start and stopped the game.

> **Note on bits [15:14] = `Z`:** the testbench declares `reaction_time_ms` as 16 bits, but the design only drives 14 bits (LED13 to LED0). The top two bits have nothing driving them, so the simulator shows them as `Z` (high impedance). That's why the bus reads `Z000` / `Zfff`. It's harmless, and changing the testbench wire to `[13:0]` removes it.

---

## RTL Schematic

![RTL schematic](rtl_schematic.png)

This is Vivado's elaborated view of the Verilog. Reading it from left to right:

- **Left edge:** inputs `btn_start`, `btn_react`, `clk`, `rst`.
- **Bottom left:** `ms_counter_reg` with its comparator (`ms_tick_i`), which is the 1 ms tick generator.
- **Bottom left, middle:** the `start_sync_reg` / `react_sync_reg` flip-flop chains and the AND gates that make `start_pulse` and `react_pulse`, which are the synchronizers and edge detectors.
- **Top left:** the three `feedback` XOR gates feeding `lfsr_reg[15:0]`, which is the random-number generator.
- **Centre:** `target_wait_ms_reg` and `wait_timer_ms_reg`, with their muxes and comparator, which form the random wait timer.
- **Centre right:** `state_reg` and the many multiplexers around it, which are the FSM's next-state and output logic.
- **Right edge:** the output registers `led_stimulus_reg`, `led_false_start_reg` and `reaction_time_ms_reg[13:0]` driving the output pins.

---

## Implemented Design

![Implemented design device view](implemented_design.png)

This is the **Device view after implementation**. It shows the `xc7a35t` die split into its six **clock regions** (X0Y0 to X1Y2).

- The highlighted (orange) cells are where Vivado **placed the design's logic and I/O**. They cover only a **tiny part** of the chip, because a few counters, an LFSR and a small FSM need very few LUTs and flip-flops.
- The orange marks on the edges are the **I/O pins** used for the buttons and LEDs.
- That the design implemented successfully means it **met the timing constraint** for the 50 MHz clock (`create_clock -period 20.00`) and could be turned into a bitstream.

---

## How to Run

### Simulation
1. Create a Vivado project for `xc7a35tftg256-1`.
2. Add `reaction_timer.v` as a design source and `tb_reaction_timer.v` as a simulation source.
3. Flow Navigator → **Run Simulation** → **Run Behavioral Simulation**.
4. Run for about **2 s** of simulated time (`run 2000 ms`) to see both scenarios.

### On the board
1. Add `reaction_timer.xdc` as a constraints file.
2. **Run Synthesis** → **Run Implementation** → **Generate Bitstream**.
3. Connect the EDGE Artix 7 board → **Open Hardware Manager** → **Program Device**.
4. Press **Reset** (centre), then **Start** (top), wait for **LED15**, and hit **React** (bottom).

---

## Possible Improvements

- Show the result in decimal on the board's **7-segment display** instead of in binary.
- Add a **button debounce** filter for extra robustness against mechanical contact bounce.
- Store and display the **best (lowest) time** across rounds.
- Average several rounds to get a more reliable reaction score.
