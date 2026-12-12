library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_textio.all;
use std.textio.all;

package storage_pkg is

	type memory_content_t is array (natural range <>) of std_logic_vector;
	
	impure function mem_init (
		init:							integer;
		initfile_path, initfile_format: string;
		aw, dw:							integer range 2 to 128
	) return memory_content_t;
	
end package storage_pkg;

package body storage_pkg is
	
	impure function mem_init (
		init:							integer;
		initfile_path, initfile_format: string;
		aw, dw:							integer range 2 to 128
	) return memory_content_t is
		file initfile: text;
		variable line_buffer: line;
		variable recent_word: std_logic_vector (dw-1 downto 0);
		variable tmp: memory_content_t (0 to 2**aw-1)(dw-1 downto 0);
	begin
		if ( init /= 0 ) then
			file_open(initfile, initfile_path, read_mode);
			for i in 0 to 2**aw-1 loop
				readline(initfile, line_buffer);
				if ( initfile_format = "BIN" ) then read(line_buffer, recent_word);
				elsif ( initfile_format = "HEX" ) then hread(line_buffer, recent_word);
				else assert false report "Initfile format error" severity failure;
				end if;
				tmp(i) := recent_word;
			end loop;
			file_close(initfile);
			return tmp;
		else return tmp;
		end if;
	end function;
	
end package body storage_pkg;