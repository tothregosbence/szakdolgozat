"""
VHDL testbench generator.

Parses an entity's generic/port clauses straight out of its .vhd file and
builds a runnable testbench skeleton around it (signal declarations, clock
process, DUV instantiation). On top of the skeleton you script MMIO
transactions and pass/fail checks in Python instead of hand-typing the VHDL
calls, similar in spirit to test_generate.py but driven by the real port
list instead of a hardcoded bus tuple.

Library usage:

    from tb_generator import VhdlEntity, TestbenchBuilder

    entity = VhdlEntity.from_file("modulok/status_reg/registry.vhd")
    tb = TestbenchBuilder(entity)
    tb.set_generic("BASE_ADD", 'x"1000"')
    tb.set_generic("NUM_PERIF", "4")
    tb.set_generic("REG_BITS", "5")
    tb.set_generic("PRIORITY_CPU", "0")
    tb.set_signal("cpu_id", "'0'")

    tb.mmio_bus("cpu",
        clk="clk", address="address_from_cpu",
        write_data="data_from_cpu", read_data="data_2_cpu",
        write_strobe="write_strobe_from_cpu", read_strobe="read_strobe_from_cpu",
        ready="ready_2_cpu")

    tb.reset("rst")
    tb.write("cpu", 'x"1000"', 'x"0001"', checks={"cpu1_reserved": 'b"0001"'})
    tb.read("cpu", 'x"1000"', into="bfm_data", checks={"bfm_data": 'x"0001"'})

    tb.write_file("modulok/status_reg/tb_registry_generated.vhd")

CLI usage (bare skeleton, no transactions -- good starting point for a new
module's testbench):

    python tb_generator.py modulok/priomanager/modul/prio_manager.vhd
    python tb_generator.py modulok/priomanager/modul/prio_manager.vhd --out tb_prio_manager_skeleton.vhd

Running the file with no arguments regenerates the registry example above
and prints it to stdout.
"""

from __future__ import annotations

import re
import sys
from dataclasses import dataclass, field
from pathlib import Path
from typing import Dict, List, Optional, Tuple, Union


# ---------------------------------------------------------------------------
# VHDL entity parsing
# ---------------------------------------------------------------------------

_DIRECTIONS = ("inout", "in", "out", "buffer", "linkage")


def _strip_comments(text: str) -> str:
    return "\n".join(re.sub(r"--.*$", "", line) for line in text.splitlines())


def _split_top_level(s: str, sep: str) -> List[str]:
    """Split on `sep` but only at paren-depth 0, so types like
    std_logic_vector(15 downto 0) don't get chopped up."""
    parts = []
    depth = 0
    current = ""
    for ch in s:
        if ch == "(":
            depth += 1
            current += ch
        elif ch == ")":
            depth -= 1
            current += ch
        elif ch == sep and depth == 0:
            parts.append(current)
            current = ""
        else:
            current += ch
    parts.append(current)
    return [p for p in parts if p.strip()]


def _extract_paren_block(s: str, keyword: str) -> Tuple[Optional[str], int]:
    """Find `keyword (...)` and return (inner_text, index_after_close_paren).
    Returns (None, 0) if the keyword isn't present."""
    m = re.search(r"\b" + keyword + r"\s*\(", s, re.IGNORECASE)
    if not m:
        return None, 0
    start = m.end() - 1
    depth = 0
    i = start
    for i in range(start, len(s)):
        if s[i] == "(":
            depth += 1
        elif s[i] == ")":
            depth -= 1
            if depth == 0:
                break
    return s[start + 1 : i], i + 1


@dataclass
class Item:
    name: str
    type: str
    direction: Optional[str] = None  # None for generics
    default: Optional[str] = None

    def base_type(self) -> str:
        return self.type.split("(")[0].strip().lower()


def _parse_decls(block: Optional[str], with_direction: bool) -> List[Item]:
    if not block:
        return []
    items = []
    for decl in _split_top_level(block, ";"):
        names_part, _, rest = decl.partition(":")
        names = [n.strip() for n in names_part.split(",") if n.strip()]
        rest = rest.strip()

        direction = None
        if with_direction:
            dm = re.match(r"(?i)^(" + "|".join(_DIRECTIONS) + r")\b\s*(.*)$", rest, re.DOTALL)
            if dm:
                direction = dm.group(1).lower()
                rest = dm.group(2).strip()

        if ":=" in rest:
            type_str, default_str = rest.split(":=", 1)
            type_str = type_str.strip()
            default_str = default_str.strip()
        else:
            type_str = rest.strip()
            default_str = None

        for name in names:
            items.append(Item(name=name, type=type_str, direction=direction, default=default_str))
    return items


@dataclass
class VhdlEntity:
    name: str
    generics: List[Item]
    ports: List[Item]
    architectures: List[str] = field(default_factory=list)
    source_path: Optional[Path] = None

    @classmethod
    def from_source(cls, text: str, source_path: Optional[Path] = None) -> "VhdlEntity":
        clean = _strip_comments(text)

        m = re.search(r"\bentity\s+(\w+)\s+is\b", clean, re.IGNORECASE)
        if not m:
            raise ValueError("no 'entity ... is' declaration found")
        name = m.group(1)

        end_re = re.compile(
            r"\bend\s+(?:entity\s+)?" + re.escape(name) + r"\s*;|\bend\s*;", re.IGNORECASE
        )
        end_m = end_re.search(clean, m.end())
        if not end_m:
            raise ValueError(f"no matching 'end entity {name};' found")
        body = clean[m.end() : end_m.start()]

        generic_block, after = _extract_paren_block(body, "generic")
        port_search_from = after if generic_block is not None else 0
        port_block, _ = _extract_paren_block(body[port_search_from:], "port")

        generics = _parse_decls(generic_block, with_direction=False)
        ports = _parse_decls(port_block, with_direction=True)

        architectures = re.findall(
            r"\barchitecture\s+(\w+)\s+of\s+" + re.escape(name) + r"\s+is\b", clean, re.IGNORECASE
        )

        return cls(name=name, generics=generics, ports=ports, architectures=architectures,
                    source_path=source_path)

    @classmethod
    def from_file(cls, path: Union[str, Path]) -> "VhdlEntity":
        path = Path(path)
        return cls.from_source(path.read_text(encoding="utf-8"), source_path=path)

    def port(self, name: str) -> Item:
        for p in self.ports:
            if p.name.lower() == name.lower():
                return p
        available = ", ".join(p.name for p in self.ports)
        raise KeyError(f"entity '{self.name}' has no port '{name}'. Available ports: {available}")

    def ports_matching(self, substring: str) -> List[str]:
        substring = substring.lower()
        return [p.name for p in self.ports if substring in p.name.lower()]

    def describe(self) -> str:
        lines = [f"entity {self.name}"]
        if self.architectures:
            lines.append(f"  architectures: {', '.join(self.architectures)}")
        lines.append("  generics:")
        for g in self.generics:
            default = f" := {g.default}" if g.default else ""
            lines.append(f"    {g.name} : {g.type}{default}")
        lines.append("  ports:")
        for p in self.ports:
            lines.append(f"    {p.name} : {p.direction} {p.type}")
        return "\n".join(lines)


def _vhdl_str(text: str) -> str:
    """Escape text for use inside a VHDL string literal (quotes are doubled)."""
    return text.replace('"', '""')


# ---------------------------------------------------------------------------
# Default signal/generic values by VHDL type
# ---------------------------------------------------------------------------

def _default_init_for_type(vhdl_type: str) -> Optional[str]:
    base = vhdl_type.split("(")[0].strip().lower()
    if base in ("std_logic", "bit"):
        return "'0'"
    if base in ("std_logic_vector", "unsigned", "signed", "bit_vector"):
        return "(others => '0')"
    if base in ("integer", "natural", "positive"):
        return "0"
    if base == "boolean":
        return "false"
    return None


# ---------------------------------------------------------------------------
# MMIO bus wiring + testbench builder
# ---------------------------------------------------------------------------

@dataclass
class MmioBus:
    name: str
    clk: str
    address: str
    write_data: str
    read_data: str
    write_strobe: str
    read_strobe: str
    ready: str
    write_proc: str = "mmio_master_write_bfm"
    read_proc: str = "mmio_master_read_bfm"


class Sequence:
    """One VHDL process's worth of test statements. Every Sequence in a
    TestbenchBuilder is rendered as its own concurrent `process` block, so
    two Sequences each driving a different mmio_bus genuinely run in
    parallel in simulation -- unlike two write()/read() calls in the same
    Sequence, which still execute one after another because the BFM
    procedures block on `wait until`."""

    def __init__(self, builder: "TestbenchBuilder", label: str):
        self._builder = builder
        self.label = label
        self.statements: List[str] = []
        self.vars: Dict[str, str] = {}

    def comment(self, text: str) -> "Sequence":
        self.statements.append(f"-- {text}")
        return self

    def blank(self) -> "Sequence":
        self.statements.append("")
        return self

    def raw(self, vhdl_line: str) -> "Sequence":
        self.statements.append(vhdl_line)
        return self

    def wait_for(self, amount: Union[int, float, str], unit: str = "ns") -> "Sequence":
        self.statements.append(f"wait for {amount} {unit};")
        return self

    def set_signal(self, name: str, value: str, comment: Optional[str] = None) -> "Sequence":
        base = name.split("(", 1)[0].strip()
        self._builder.entity.port(base)  # validates the name exists (index/slice allowed)
        if base == name:
            self._builder._seed_signal_init(name, value)
        if comment:
            self.comment(comment)
        self.raw(f"{name} <= {value};")
        return self

    def reset(self, signal: str, active: str = "'1'", inactive: str = "'0'",
              pre_wait: int = 40, hold: int = 100, post_wait: int = 100,
              unit: str = "ns") -> "Sequence":
        self._builder.entity.port(signal)
        self.wait_for(pre_wait, unit)
        self.raw(f"{signal} <= {active};")
        self.wait_for(hold, unit)
        self.raw(f"{signal} <= {inactive};")
        self.wait_for(post_wait, unit)
        return self

    def check(self, signal: str, expected: str, note: Optional[str] = None) -> "Sequence":
        idx = self._builder._next_check_index()
        suffix = _vhdl_str(f" ({note})" if note else "")
        fail_msg = f'"Check #{idx} FAILED{suffix}, {signal} = " & to_string({signal})'
        on_fail = f"report {fail_msg} severity error;"
        if self._builder.error_log:
            on_fail += (
                f' log_fail(error_log, {fail_msg} & ", expected {_vhdl_str(expected)}'
                f''' at " & time'image(now));'''
            )
        self.statements.append(
            f'if ( {signal} = {expected} ) then report "Check {idx} PASSED{suffix}"; '
            f'else {on_fail} end if;'
        )
        return self

    def _emit_checks(self, checks: Optional[Dict[str, str]]) -> None:
        if not checks:
            return
        for signal, expected in checks.items():
            self.check(signal, expected)

    def _declare_var(self, name: str, vtype: str) -> None:
        existing = self.vars.get(name)
        if existing is not None and existing != vtype:
            raise ValueError(
                f"variable '{name}' already declared as '{existing}', cannot redeclare as '{vtype}'"
            )
        self.vars[name] = vtype

    def write(self, bus: str, address: str, data: str,
              checks: Optional[Dict[str, str]] = None, comment: Optional[str] = None) -> "Sequence":
        b = self._builder._bus(bus)
        self._builder._uses_bfm = True
        if comment:
            self.comment(comment)
        self.statements.append(
            f"{b.write_proc}({address}, {data}, {b.clk}, {b.address}, {b.write_data}, "
            f"{b.write_strobe}, {b.ready});"
        )
        self._emit_checks(checks)
        return self

    def read(self, bus: str, address: str, into: Union[str, Tuple[str, str]],
              checks: Optional[Dict[str, str]] = None, comment: Optional[str] = None) -> "Sequence":
        b = self._builder._bus(bus)
        self._builder._uses_bfm = True
        var_name, var_type = self._builder._resolve_into(into, b)
        self._declare_var(var_name, var_type)
        if comment:
            self.comment(comment)
        self.statements.append(
            f"{b.read_proc}({address}, {var_name}, {b.clk}, {b.address}, {b.read_data}, "
            f"{b.read_strobe}, {b.ready});"
        )
        self._emit_checks(checks)
        return self


class TestbenchBuilder:
    def __init__(self, entity: VhdlEntity, arch_name: Optional[str] = None,
                 tb_entity_name: Optional[str] = None, tb_arch_name: str = "bhv",
                 error_log: Optional[str] = ""):
        """error_log: file every FAILED check is appended to during simulation
        (path is relative to the simulator's working directory). Defaults to
        '<tb_entity_name>_errors.log'; pass None to disable. An empty file
        after the run means no check failed."""
        self.entity = entity
        self.arch_name = arch_name or (entity.architectures[0] if entity.architectures else "rtl")
        self.tb_entity_name = tb_entity_name or f"tb_{entity.name}"
        self.tb_arch_name = tb_arch_name
        self.error_log = f"{self.tb_entity_name}_errors.log" if error_log == "" else error_log

        self._generic_overrides: Dict[str, str] = {}
        self._signal_overrides: Dict[str, str] = {}
        self._buses: Dict[str, MmioBus] = {}
        self._check_index = 0
        self._uses_bfm = False
        self._extra_signals: List[Tuple[str, str, Optional[str]]] = []
        self._extra_processes: List[str] = []

        self._main = Sequence(self, "L_TEST_SEQ")
        self._sequences: List[Sequence] = [self._main]

        clk_port = next((p for p in entity.ports if p.name.lower() == "clk"), None)
        self._clock_port = clk_port.name if clk_port else None
        self._clock_enabled = clk_port is not None
        self._clock_half_period = 10
        self._clock_unit = "ns"

    # -- configuration -----------------------------------------------------

    def set_generic(self, name: str, value: str) -> "TestbenchBuilder":
        if not any(g.name == name for g in self.entity.generics):
            available = ", ".join(g.name for g in self.entity.generics)
            raise KeyError(f"entity '{self.entity.name}' has no generic '{name}'. Available: {available}")
        self._generic_overrides[name] = value
        return self

    def _seed_signal_init(self, name: str, value: str) -> None:
        self._signal_overrides.setdefault(name, value)

    def set_signal(self, name: str, value: str, comment: Optional[str] = None) -> "TestbenchBuilder":
        """Override a driven ('in') port's initial value, or emit an inline
        assignment (e.g. cpu_id <= '0';) in the main test sequence -- both are
        useful, so this does the assignment immediately in the sequence and
        also seeds the declared init value the first time it's called before
        generate()."""
        self._main.set_signal(name, value, comment)
        return self

    def clock(self, half_period: Optional[int] = None, unit: str = "ns",
              port: Optional[str] = None) -> "TestbenchBuilder":
        if port:
            self.entity.port(port)
            self._clock_port = port
        if half_period is not None:
            self._clock_half_period = half_period
        self._clock_unit = unit
        self._clock_enabled = True
        return self

    def no_clock(self) -> "TestbenchBuilder":
        self._clock_enabled = False
        return self

    def mmio_bus(self, name: str, clk: str, address: str, write_data: str, read_data: str,
                 write_strobe: str, read_strobe: str, ready: str,
                 write_proc: str = "mmio_master_write_bfm",
                 read_proc: str = "mmio_master_read_bfm") -> "TestbenchBuilder":
        for port_name in (clk, address, write_data, read_data, write_strobe, read_strobe, ready):
            self.entity.port(port_name)
        bus = MmioBus(name=name, clk=clk, address=address, write_data=write_data,
                       read_data=read_data, write_strobe=write_strobe, read_strobe=read_strobe,
                       ready=ready, write_proc=write_proc, read_proc=read_proc)
        self._buses[name] = bus
        return self

    def _bus(self, name: str) -> MmioBus:
        if name not in self._buses:
            available = ", ".join(self._buses) or "(none registered)"
            raise KeyError(f"no mmio bus named '{name}'. Registered buses: {available}")
        return self._buses[name]

    def sequence(self, name: str) -> Sequence:
        """A new, independent concurrent process. Put traffic for different
        buses into different sequences to actually run them in parallel --
        e.g. one sequence hammering 'master0' while another drives
        'master1', both live at the same simulated time. The default
        sequence used by tb.write()/tb.read()/tb.check()/... stays available
        for anything that should run before or alongside these."""
        label = f"L_SEQ_{name.upper()}"
        if any(s.label == label for s in self._sequences):
            raise ValueError(f"a sequence named '{name}' already exists")
        seq = Sequence(self, label)
        self._sequences.append(seq)
        return seq

    def _next_check_index(self) -> int:
        idx = self._check_index
        self._check_index += 1
        return idx

    def _add_extra_signal(self, name: str, vtype: str, init: Optional[str]) -> None:
        if any(p.name == name for p in self.entity.ports) or any(n == name for n, _, _ in self._extra_signals):
            raise ValueError(f"signal name '{name}' collides with an existing port or generated signal")
        self._extra_signals.append((name, vtype, init))

    def mock_slave(self, bus: str, default: Optional[str] = None,
                    responses: Optional[Dict[str, str]] = None) -> "TestbenchBuilder":
        """Attach a downstream responder to a bus the DUV itself drives as an
        MMIO master (e.g. mmio_arbiter's slave-facing port, or acm's bus_1/
        bus_2 ports). It holds `ready` high, and on a write/read strobe goes
        low for one cycle -- capturing writes into `<bus>_last_write_addr` /
        `<bus>_last_write_data`, and for reads driving back `default` (or a
        per-address value from `responses`) on the bus's read_data signal --
        mirroring the same ready/strobe protocol this project's own slaves
        (e.g. registry) implement, so a master DUV can be exercised without
        a real slave module downstream."""
        b = self._bus(bus)
        read_type = self.entity.port(b.read_data).type
        addr_type = self.entity.port(b.address).type
        write_type = self.entity.port(b.write_data).type
        default_value = default if default is not None else (_default_init_for_type(read_type) or "0")
        responses = responses or {}

        busy_sig = f"{bus}_slave_busy"
        last_addr_sig = f"{bus}_last_write_addr"
        last_data_sig = f"{bus}_last_write_data"
        self._add_extra_signal(busy_sig, "std_logic", "'0'")
        self._add_extra_signal(last_addr_sig, addr_type, None)
        self._add_extra_signal(last_data_sig, write_type, None)

        lines = [f"    L_MOCK_SLAVE_{bus.upper()}: process({b.clk})", "    begin"]
        lines.append(f"        if rising_edge({b.clk}) then")
        lines.append(f"            if {busy_sig} = '0' then")
        lines.append(f"                {b.ready} <= '1';")
        lines.append(f"                if {b.write_strobe} = '1' then")
        lines.append(f"                    {last_addr_sig} <= {b.address};")
        lines.append(f"                    {last_data_sig} <= {b.write_data};")
        lines.append(f"                    {b.ready} <= '0';")
        lines.append(f"                    {busy_sig} <= '1';")
        lines.append(f"                elsif {b.read_strobe} = '1' then")
        if responses:
            for i, (addr, data) in enumerate(responses.items()):
                lines.append(f"                    {'if' if i == 0 else 'elsif'} {b.address} = {addr} then")
                lines.append(f"                        {b.read_data} <= {data};")
            lines.append("                    else")
            lines.append(f"                        {b.read_data} <= {default_value};")
            lines.append("                    end if;")
        else:
            lines.append(f"                    {b.read_data} <= {default_value};")
        lines.append(f"                    {b.ready} <= '0';")
        lines.append(f"                    {busy_sig} <= '1';")
        lines.append("                end if;")
        lines.append("            else")
        lines.append(f"                if {b.write_strobe} = '0' and {b.read_strobe} = '0' then")
        lines.append(f"                    {b.ready} <= '1';")
        lines.append(f"                    {busy_sig} <= '0';")
        lines.append("                end if;")
        lines.append("            end if;")
        lines.append("        end if;")
        lines.append("    end process;")

        self._extra_processes.append("\n".join(lines))
        return self

    def _resolve_into(self, into: Union[str, Tuple[str, str]], bus: MmioBus) -> Tuple[str, str]:
        if isinstance(into, tuple):
            return into
        return into, self.entity.port(bus.read_data).type

    # -- main-sequence content (thin delegators to self._main; use
    # .sequence(name) instead for traffic that must run concurrently) -------

    def comment(self, text: str) -> "TestbenchBuilder":
        self._main.comment(text)
        return self

    def blank(self) -> "TestbenchBuilder":
        self._main.blank()
        return self

    def raw(self, vhdl_line: str) -> "TestbenchBuilder":
        self._main.raw(vhdl_line)
        return self

    def wait_for(self, amount: Union[int, float, str], unit: str = "ns") -> "TestbenchBuilder":
        self._main.wait_for(amount, unit)
        return self

    def reset(self, signal: str, active: str = "'1'", inactive: str = "'0'",
              pre_wait: int = 40, hold: int = 100, post_wait: int = 100,
              unit: str = "ns") -> "TestbenchBuilder":
        self._main.reset(signal, active, inactive, pre_wait, hold, post_wait, unit)
        return self

    def check(self, signal: str, expected: str, note: Optional[str] = None) -> "TestbenchBuilder":
        self._main.check(signal, expected, note)
        return self

    def write(self, bus: str, address: str, data: str,
              checks: Optional[Dict[str, str]] = None, comment: Optional[str] = None) -> "TestbenchBuilder":
        self._main.write(bus, address, data, checks, comment)
        return self

    def read(self, bus: str, address: str, into: Union[str, Tuple[str, str]],
              checks: Optional[Dict[str, str]] = None, comment: Optional[str] = None) -> "TestbenchBuilder":
        self._main.read(bus, address, into, checks, comment)
        return self

    # -- generation ----------------------------------------------------------

    def _generic_value(self, g: Item) -> str:
        if g.name in self._generic_overrides:
            return self._generic_overrides[g.name]
        if g.default is not None:
            return g.default
        return _default_init_for_type(g.type) or "0"

    def _signal_init(self, p: Item) -> Optional[str]:
        if p.name in self._signal_overrides:
            return self._signal_overrides[p.name]
        if p.direction == "in":
            return _default_init_for_type(p.type)
        return None

    @staticmethod
    def _format_map(pairs: List[Tuple[str, str]], indent: str) -> str:
        if not pairs:
            return ""
        width = max(len(formal) for formal, _ in pairs)
        lines = [f"{indent}{formal.ljust(width)} => {actual}" for formal, actual in pairs]
        return ",\n".join(lines)

    def generate(self) -> str:
        e = self.entity
        lines: List[str] = []

        lines.append("library ieee;")
        lines.append("use ieee.std_logic_1164.all;")
        lines.append("use ieee.numeric_std.all;")
        if self.error_log:
            lines.append("use std.textio.all;")
        if self._uses_bfm:
            lines.append("use work.mmio_master_bfm_pkg.all;")
            lines.append("use work.memory_map.all;")
        lines.append("")
        lines.append(f"entity {self.tb_entity_name} is")
        lines.append(f"end entity {self.tb_entity_name};")
        lines.append("")
        lines.append(f"architecture {self.tb_arch_name} of {self.tb_entity_name} is")
        lines.append("")

        for g in e.generics:
            lines.append(f"    constant {g.name} : {g.type} := {self._generic_value(g)};")
        if e.generics:
            lines.append("")

        for p in e.ports:
            init = self._signal_init(p)
            init_str = f" := {init}" if init is not None else ""
            lines.append(f"    signal {p.name} : {p.type}{init_str};")
        for name, vtype, init in self._extra_signals:
            init_str = f" := {init}" if init is not None else ""
            lines.append(f"    signal {name} : {vtype}{init_str};")
        lines.append("")

        if self.error_log:
            lines.append(f'    file error_log : text open write_mode is "{_vhdl_str(self.error_log)}";')
            lines.append("")
            lines.append("    procedure log_fail(file f : text; msg : string) is")
            lines.append("        variable l : line;")
            lines.append("    begin")
            lines.append("        write(l, msg);")
            lines.append("        writeline(f, l);")
            lines.append("        flush(f);")
            lines.append("    end procedure;")
            lines.append("")
        lines.append("begin")
        lines.append("")

        if self._clock_enabled and self._clock_port:
            lines.append("    L_CLOCK: process begin")
            lines.append(f"        wait for {self._clock_half_period} {self._clock_unit};")
            lines.append(f"        {self._clock_port} <= not {self._clock_port};")
            lines.append("    end process;")
            lines.append("")

        lines.append(f"    L_DUV: entity work.{e.name}({self.arch_name})")
        if e.generics:
            lines.append("        generic map (")
            lines.append(self._format_map([(g.name, g.name) for g in e.generics], " " * 12))
            lines.append("        )")
        lines.append("        port map (")
        lines.append(self._format_map([(p.name, p.name) for p in e.ports], " " * 12))
        lines.append("        );")
        lines.append("")

        for proc_text in self._extra_processes:
            lines.append(proc_text)
            lines.append("")

        for seq in self._sequences:
            lines.append(f"    {seq.label}: process")
            for name, vtype in seq.vars.items():
                lines.append(f"        variable {name} : {vtype};")
            lines.append("    begin")
            for stmt in seq.statements:
                lines.append(f"        {stmt}" if stmt else "")
            lines.append("        wait;")
            lines.append("    end process;")
            lines.append("")

        lines.append(f"end architecture {self.tb_arch_name};")

        return "\n".join(lines) + "\n"

    def write_file(self, path: Union[str, Path]) -> Path:
        path = Path(path)
        path.write_text(self.generate(), encoding="utf-8")
        return path


# ---------------------------------------------------------------------------
# CLI: bare skeleton generation, and the registry example when run with no args
# ---------------------------------------------------------------------------

def _cli() -> None:
    import argparse

    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("vhd_file", help="path to the entity's .vhd file")
    parser.add_argument("--arch", default=None, help="architecture to instantiate (default: first found)")
    parser.add_argument("--out", default=None, help="write to this file instead of stdout")
    parser.add_argument("--describe", action="store_true", help="print parsed generics/ports and exit")
    args = parser.parse_args()

    entity = VhdlEntity.from_file(args.vhd_file)
    if args.describe:
        print(entity.describe())
        return

    tb = TestbenchBuilder(entity, arch_name=args.arch)
    source = tb.generate()
    if args.out:
        Path(args.out).write_text(source, encoding="utf-8")
        print(f"wrote {args.out}")
    else:
        print(source)


def _demo_registry() -> None:
    repo_root = Path(__file__).resolve().parents[2]
    entity = VhdlEntity.from_file(repo_root / "modulok" / "status_reg" / "registry.vhd")

    tb = TestbenchBuilder(entity)
    tb.set_generic("BASE_ADD", 'x"1000"')
    tb.set_generic("NUM_PERIF", "4")
    tb.set_generic("REG_BITS", "5")
    tb.set_generic("PRIORITY_CPU", "0")

    tb.mmio_bus(
        "cpu",
        clk="clk",
        address="address_from_cpu",
        write_data="data_from_cpu",
        read_data="data_2_cpu",
        write_strobe="write_strobe_from_cpu",
        read_strobe="read_strobe_from_cpu",
        ready="ready_2_cpu",
    )

    tb.set_signal("cpu_id", "'0'")
    tb.reset("rst")

    tb.write("cpu", 'x"1000"', 'x"0001"', checks={"cpu1_reserved": 'b"0001"'})
    tb.read("cpu", 'x"1000"', into="bfm_data", checks={"bfm_data": 'x"0001"'})

    print(tb.generate())


if __name__ == "__main__":
    if len(sys.argv) > 1:
        _cli()
    else:
        _demo_registry()
