---
name: quartus91-vhdl-flow
description: Use when creating, editing, or verifying Quartus II 9.1 FPGA projects with VHDL and the quartus91 MCP server, including MAX II EPM1270T144C5 lab board projects, MAXII数字实验板（LCM12864液晶版）, VWF/.vwf waveform generation from natural-language simulation requirements, functional or timing simulation, compile flows, project templates, pin locking/引脚锁定, board presets, programming workflows, or any digital electronics lab experiment (数电实验).
---

# Quartus II 9.1 VHDL Flow (Antigravity & Codex Edition)

## Purpose

Use this skill to take a digital design request from VHDL source through a usable Quartus II 9.1 project: create or update source files, create the project, apply board pins, generate `.vwf` stimulus from the user's simulation requirements, run simulation or compile checks, inspect reports, and optionally program hardware.

All Quartus operations go through the `quartus91` MCP server. The MCP server is configured in the client configuration (e.g. `mcp_config.json` for Antigravity, `config.toml` for Codex) and connects to the local Quartus II 9.1 installation.

- Default board preset: `maxii_epm1270t144c5_lab`
- Quartus root: `<quartus-install-path>\quartus` (configured via `QUARTUS91_ROOT` environment variable)
- MCP server entry point: `<cloned-repo>\src\server.js`
- Working directory for projects: `<workspace-root>`

## Load References

- Read `references/maxii-board-preset.md` before selecting board modules, resolving pin conflicts, or expanding `resourceBindings`.
- Read `references/mcp-workflows.md` when you need exact MCP tool-call shapes for project creation, VWF generation, pin locking, simulation, compile, or programming.

## How To Call MCP Tools

MCP clients call tools through their respective tool interface. The server name is `quartus91`. Example:

```
mcp server=quartus91 tool=quartus_info arguments={}
mcp server=quartus91 tool=quartus_create_project arguments={...}
```

All 16 available tools:

| Tool | Purpose |
|---|---|
| `quartus_info` | Detect Quartus install, version, bin paths, license |
| `quartus_list_projects` | Recursively find `.qpf` projects |
| `quartus_inspect_project` | Parse `.qpf/.qsf`, return device, top entity, sources, pins |
| `quartus_extract_project_template` | Extract reusable template from existing project |
| `quartus_create_project` | Create or update project/revision via Quartus Tcl |
| `quartus_list_board_presets` | List built-in board presets and bindable resources |
| `quartus_set_pins` | Set direct pin assignments or board preset resource pins |
| `quartus_generate_vwf` | Generate `.vwf` from signals, clocks, pulses, events, sequences |
| `quartus_simulate_vwf` | Run functional or timing simulation with `.vwf` |
| `quartus_run_flow` | Run `quartus_sh --flow` (e.g. `compile`) |
| `quartus_run_stage` | Run single stage (map, fit, asm, sta, tan, sim) |
| `quartus_run_tcl` | Execute Quartus Tcl commands or scripts |
| `quartus_read_report` | Read and summarize Quartus report/summary files |
| `quartus_list_hardware` | List JTAG hardware and cables |
| `quartus_program_device` | Program device through `quartus_pgm` |
| `quartus_open_gui` | Launch Quartus GUI, optionally opening a project |

## End-To-End Workflow

1. **Determine project shape.** Use the user's requested top entity, files, board modules, reset polarity, clock period, and simulation duration. If details are missing, choose conservative defaults: VHDL top entity equals project name, `clk` on the board clock, active-high `reset` unless the source names `rst_n`, nanosecond VWF units, and functional simulation before full compile.

2. **Write or edit VHDL source.** Keep Quartus II 9.1 compatibility: use VHDL-93 constructs, `ieee.std_logic_1164`, `ieee.numeric_std`, explicit widths, simple file/entity names. Avoid VHDL-2008-only features.

3. **Create or update the project.** Use `quartus_create_project` with `projectDir`, `projectName`, `revision`, `topLevelEntity`, source files, `boardPreset: "maxii_epm1270t144c5_lab"`, and `resourceBindings`.

4. **Lock pins.** Prefer `resourceBindings` for board modules (`clock`, `reset`, `leds`, `switches`, `seven_segment_digits`, `lcd12864`, etc.). Check shared pins before binding VGA, LEDs, I2C devices, or alternate seven-segment mappings.

5. **Generate VWF.** Translate the user's natural-language simulation request into structured `signals`, `clocks`, `pulses`, `events`, `sequences`, and `waveforms`; then call `quartus_generate_vwf` with `attachToProject: true`.

6. **Simulate.** Start with `quartus_simulate_vwf` using `dryRun: true` when paths or generated vectors are uncertain; then run functional simulation. Use timing simulation only after a successful compile or when the user specifically asks for post-fit timing.

7. **Compile and inspect.** Use `quartus_run_flow` for full compile, or `quartus_run_stage` for targeted stages. Then use `quartus_read_report` to report errors, warnings, device, top entity, fitted pins, and output files.

8. **Program only on explicit user intent.** Call `quartus_list_hardware` first; then use `quartus_program_device`, preferably with `dryRun: true` before actual programming.

## VWF Translation Rules

- Put every signal in `signals` with direction, width, radix, and default value when known.
- Use `clocks` for periodic clocks rather than manual point events.
- Use `pulses` for reset/start/enable pulses with clear active and inactive values.
- Use `sequences` for bus data changing at a fixed step.
- Use `events` for isolated changes such as `valid` high/low or mode selection.
- Keep output-only signals as `OUTPUT`; do not drive them.
- Preserve the user's timing units. If omitted, use `ns`.
- If reset polarity is ambiguous, infer from the name: `rst_n`/`reset_n` active low, `rst`/`reset` active high.

## Pin And Board Rules

- Use `maxii_epm1270t144c5_lab` for the MAX II EPM1270T144C5 digital experiment board (LCM12864 液晶版).
- For named resources, the MCP treats the provided signal as a prefix. Example: binding `lcd12864_control` to `lcd` expands to `lcd_rd`, `lcd_wr`, `lcd_a0`, `lcd_rst`, `lcd_cs`.
- For bus resources without suffixes, the MCP expands to indexed signals. Example: `switches` bound to `sw` expands to `sw[0]..sw[7]`.
- Avoid assigning the same physical pin twice. Key conflicts:
  - VGA shares pins with LEDs LD8–LD15
  - DS1775 temperature sensor and 24LC02 EEPROM share I2C pins
  - `reset` is BTN0 on `PIN_61`; single `button` resource is BTN1 on `PIN_20`
  - `logic_output_5`, `pwm_output`, and low LEDs all start at `PIN_80`
- The seven-segment mapping: `seven_segment_segments` is `seg[0..6]` without decimal point; `seven_segment_pdf_segments` includes decimal point `AP`.

## Output Discipline

For completed work, tell the user:

- Where the VHDL, `.qpf/.qsf`, and `.vwf` files are.
- Which board preset resources or direct pins were used.
- Whether simulation or compile was actually run, and the result.
- Any remaining warnings, report findings, or license/tool limitations.

## Common Digital Lab Experiments

This skill supports typical 数电实验 projects including:

- Combinational: multiplexer (MUX), decoder, encoder, full adder, comparator
- Sequential: counters (8421, Johnson, ring), shift registers, frequency dividers
- Display: seven-segment decoder, LED patterns, dot matrix
- PWM: dimmer, motor control
- State machines: traffic lights, vending machines, sequence detectors
- Timing: debounce, clock dividers, pulse generators

When the user describes a lab experiment in Chinese or English, extract the design requirements and follow the end-to-end workflow above.
