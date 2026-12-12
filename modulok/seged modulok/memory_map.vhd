library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

package memory_map is
    type addr_range_t is record 
        base_addr : unsigned(15 downto 0);
        high_addr : unsigned(15 downto 0);
    end record;
    type address_map_array_t is array (natural range <>) of addr_range_t;
end package memory_map;