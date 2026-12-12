"""
Bit-accurate software model of the BOOTSTRAP CRC hardware:
    modulok/seged modulok/cpu/crc.vhd
    modulok/seged modulok/cpu/crc_chunk_feed_wrp.vhd

acu_assembler.py imports this module to compute the CRC byte stored in the
*_bootmem.abc image. The original module lived outside this repository.
"""


def _shift(lfsr, serial_in, code_size, generator_polynomial):
    """One enabled clock of crc.vhd (ena_lfsr = '1', reset_lfsr = '0')."""
    width_mask = (1 << (code_size + 1)) - 1                         # lfsr(code_size downto 0)
    poly = (generator_polynomial & ((1 << code_size) - 1)) << 1     # gp(i-1) lines up with lfsr(i)
    feedback = (lfsr >> code_size) & 1                              # lfsr(code_size)
    lfsr = (lfsr << 1) & width_mask                                 # lfsr(i) <= lfsr(i-1)
    if feedback:
        lfsr ^= poly                                                # ... xor gp(i-1)
    return lfsr | (serial_in & 1)                                   # lfsr(0) <= serial_in


def calculate_crc(code_size, generator_polynomial, lfsr, chunk_size, chunk, last_chunk):
    """Feed one chunk, exactly like one request to crc_chunk_feed_wrp.

    code_size            -- CRC width in bits (generic code_size)
    generator_polynomial -- generic generator_polynomial, without the implicit top term
    lfsr                 -- register state returned by the previous call (0 = reset value)
    chunk_size           -- chunk width in bits (generic chunk_size)
    chunk                -- chunk value (chunk_in)
    last_chunk           -- 1 for the closing request, 0 otherwise

    Returns (checksum, lfsr): checksum = lfsr(code_size downto 1); pass lfsr
    into the next call.
    """
    # chunk_in is shifted in MSB first: chunk_in(chunk_size-1) ... chunk_in(0)
    bits = [(chunk >> i) & 1 for i in range(chunk_size - 1, -1, -1)]
    if last_chunk:
        # On the closing request bit_counter starts from chunk_size+code_size,
        # so code_size+1 zeros follow the chunk bits.
        bits += [0] * (code_size + 1)

    for bit in bits:
        lfsr = _shift(lfsr, bit, code_size, generator_polynomial)

    checksum = (lfsr >> 1) & ((1 << code_size) - 1)
    return checksum, lfsr
