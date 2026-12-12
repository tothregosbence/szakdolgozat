#---------------------------------------------------------------------------------------------------
import logic_vector_utility as lvutil
import acu_utility as autil
import re
import sys
sys.path.insert(1, "C:/Dropbox/WORK_RTL/00_core_functions/04_dsp/crc/sw")
import crc_calculator
#---------------------------------------------------------------------------------------------------
class acu_assembler(object):
    
    def __init__(self, asm_path, destination_imem):
        self.asm_path = asm_path
        self.destination_imem = destination_imem
        self.aliases = []
        self.instructions = []
        self.warnings = []
        self.highest_physical_address = 0
        
        
        
    def parse(self, pseudo_instructions_on):
        
        try:
            asm_source = open(self.asm_path, 'r')
        except Exception as e:
            print('ACU asm source file opening error')
            raise Exception('ACU asm source file opening error')
        
        # Read lines of the source
        line_buffer_1 = asm_source.readlines()
        asm_source.close()
            
        # Remove EOLs and unnecessary whitespaces
        line_buffer_2 = []
        for line in line_buffer_1:
            line_buffer_2.append(' '.join(line.rstrip('\n').split()))
        
        # Replace end-line comments by source line numbers
        del line_buffer_1[:]
        for i in range(len(line_buffer_2)):
            if ( (line_buffer_2[i].find(';') != -1) ): line_buffer_1.append(line_buffer_2[i][0:line_buffer_2[i].index(';')-1] + ' ;' + str(i+1))
            else: line_buffer_1.append(line_buffer_2[i] + ' ;' + str(i+1))
            
        # Remove full-line comments and empty lines
        del line_buffer_2[:]
        for line in line_buffer_1:
            if ( line[0] != ';' and line[0] != ' ' ): line_buffer_2.append(line)
        
        # Collect aliases and move the other lines to line_buffer_2
        del line_buffer_1[:]
        for line in line_buffer_2:
            if ( line.startswith('alias') ):
                search_results = re.search(r'alias (\w*) (\S*) (\S*)', line)
                if ( search_results is None ): raise Exception('Syntax error in line #' + str(line[line.find(';') + 1:]))
                else: self.aliases.append( { 'name': search_results.group(1), 'value': search_results.group(2) } )
            else:
                line_buffer_1.append(line)
        
        # Read ACU instructions and build a list of dictionaries
        hardware_mnemonics_list = 'i2rfl|load|store|add|sub|and|or|xor|shl|shr|bnz|bnn|jmp|call|ret|ei'
        pseudo_mnemonics_list = 'inc|dec|i2rfh|i2rf|nop|addi|subi|andi|ori|xori|shli|shri|shra|shrai|bz|bn|beq|bne|beqi|bnei|not|cpy|ldd|lddi|std|stdi|calleq|callne|calleqi|callnei|push|pop|delay|delayr'
        if ( pseudo_instructions_on == True ): regex_instruction = '(@\w*:)?\s*(\w*:)?\s*(' + hardware_mnemonics_list + '|' + pseudo_mnemonics_list + ')\s*((\$?\S*)\s*(,\s*(\$?\S*)\s*(,\s*(\$?\S*))?)?)?\s*;\s*(\S*)'
        else: regex_instruction = '(@\w*:)?\s*(\w*:)?\s*(' + hardware_mnemonics_list + ')\s*((\$?\S*)\s*(,\s*(\$?\S*)\s*(,\s*(\$?\S*))?)?)?\s*;\s*(\S*)'
        recent_instruction = { 'explicit_address': '', 'label': '', 'mnemonic': '', 'operand_1': '', 'operand_2': '', 'operand_3': '', 'source_line_number': '' }
        
        for line in line_buffer_1:
            
            recent_instruction['physical_address'] = 0
            recent_instruction['explicit_address'] = ''
            recent_instruction['label'] = ''
            recent_instruction['mnemonic'] = ''
            recent_instruction['operand_1'] = ''
            recent_instruction['operand_2'] = ''
            recent_instruction['operand_3'] = ''
            recent_instruction['source_line_number'] = ''
            search_results = re.search(regex_instruction, line)
            
            if ( search_results is None ):
                raise Exception('Syntax error in line #' + str(line[line.find(';') + 1:]))
            else:
                if ( search_results.group(1) != None ): recent_instruction['explicit_address'] = search_results.group(1)[1:-1]
                if ( search_results.group(2) != None ): recent_instruction['label'] = search_results.group(2)[:-1]
                recent_instruction['mnemonic'] = search_results.group(3)
                if ( search_results.group(5) != None ): recent_instruction['operand_1'] = search_results.group(5)
                if ( search_results.group(7) != None ): recent_instruction['operand_2'] = search_results.group(7)
                if ( search_results.group(9) != None ): recent_instruction['operand_3'] = search_results.group(9)
                recent_instruction['source_line_number'] = search_results.group(10)
                self.instructions.append( { 'physical_address': 0,
                                            'explicit_address': recent_instruction['explicit_address'],
                                            'label': recent_instruction['label'].strip(),
                                            'mnemonic': recent_instruction['mnemonic'],
                                            'operand_1': recent_instruction['operand_1'],
                                            'operand_2': recent_instruction['operand_2'],
                                            'operand_3': recent_instruction['operand_3'],
                                            'source_line_number': recent_instruction['source_line_number'],
                                            'pseudo_generated': False} )
        
        
        
    def handle_pseudo_instructions(self):
        for instruction in self.instructions:
            
            
            # inc $D, $R:
            #   i2rfl $15, 1
            #   add $D, $R, $15
            # REGS: $15
            if ( instruction['mnemonic'] == 'inc' ): # INC -------------------------------------------------------------------------------------------------------------------------
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                
                # i2rfl $15, 1
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '1', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                # add $D, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'add', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                del self.instructions[self.instructions.index(instruction)]
                
            
            
            # dec $D, $R:
            #   i2rfl $15, 1
            #   sub $D, $R, $15
            # REGS: $15
            if ( instruction['mnemonic'] == 'dec' ): # DEC -------------------------------------------------------------------------------------------------------------------------
                    
                    if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                    if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                    if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                
                    # i2rfl $15, 1
                    self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                       'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '1', 'operand_3': '',
                                                                                       'source_line_number': instruction['source_line_number'],
                                                                                       'pseudo_generated': True})
                    # sub $D, $R, $15
                    self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                       'mnemonic': 'sub', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                       'source_line_number': instruction['source_line_number'],
                                                                                       'pseudo_generated': True})                    
                    del self.instructions[self.instructions.index(instruction)]
            
            
            
            # i2rfh $D, 0xIJ:
            #   i2rfl $D, 0xIJ
            #   i2rfl $15, 8
            #   shl $D, $D, $15
            # REGS: $15
            if ( instruction['mnemonic'] == 'i2rfh' ): # I2RFH ---------------------------------------------------------------------------------------------------------------------
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                
                # i2rfl $D, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                # i2rfl $15, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                # shl $D, $D, $15
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # i2rf $D, 0xIJ, 0xKL:
            #   i2rfl $D, 0xIJ
            #   i2rfl $15, 8
            #   shl $D, $D, $15
            #   i2rfl $15, 0xKL
            #   or $D, $D, $15
            # REGS: $15
            if ( instruction['mnemonic'] == 'i2rf' ): # I2RF -----------------------------------------------------------------------------------------------------------------------
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
                
                # i2rfl $D, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $15, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $D, $D, $15
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $15, 0xKL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_3'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or $D, $D, $15
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'or', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # nop:
            #   jmp 1
            # REGS: none
            if ( instruction['mnemonic'] == 'nop' ): # NOP -------------------------------------------------------------------------------------------------------------------------
                
                if ( len(instruction['operand_1']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                if ( len(instruction['operand_2']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                
                # jmp 1
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'jmp', 'operand_1': '1', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # addi $R, 0xIJ, 0xKL
            #   i2rfl $15, 0xIJ
            #   i2rfl $14, 8
            #   shl $15, $15, $14
            #   i2rfl $14, 0xKL
            #   or $15, $15, $14
            #   add $R, $R, $15
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'addi' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
            
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0xKL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': instruction['operand_3'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'or', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # add $R, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+6, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'add', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # subi $R, 0xIJ, 0xKL
            #   i2rfl $15, 0xIJ
            #   i2rfl $14, 8
            #   shl $15, $15, $14
            #   i2rfl $14, 0xKL
            #   or $15, $15, $14
            #   sub $R, $R, $15
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'subi' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
            
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0xKL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': instruction['operand_3'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'or', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # sub $R, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+6, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'sub', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # andi $R, 0xIJ, 0xKL
            #   i2rfl $15, 0xIJ
            #   i2rfl $14, 8
            #   shl $15, $15, $14
            #   i2rfl $14, 0xKL
            #   or $15, $15, $14
            #   and $R, $R, $15
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'andi' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
            
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0xKL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': instruction['operand_3'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'or', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # and $R, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+6, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'and', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]            
            
            
            
            # ori $R, 0xIJ, 0xKL
            #   i2rfl $15, 0xIJ
            #   i2rfl $14, 8
            #   shl $15, $15, $14
            #   i2rfl $14, 0xKL
            #   or $15, $15, $14
            #   or $R, $R, $15
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'ori' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
            
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0xKL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': instruction['operand_3'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'or', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or $R, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+6, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'or', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]            
            
            
            
            # xori $R, 0xIJ, 0xKL
            #   i2rfl $15, 0xIJ
            #   i2rfl $14, 8
            #   shl $15, $15, $14
            #   i2rfl $14, 0xKL
            #   or $15, $15, $14
            #   xor $R, $R, $15
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'xori' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
            
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0xKL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': instruction['operand_3'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'or', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # xor $R, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+6, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'xor', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # shli $R, 0xIJ
            #   i2rfl $15, 0xIJ
            #   shl $R, $R, $15
            # REGS: $15
            if ( instruction['mnemonic'] == 'shli' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
            
                # i2rfl $15, 0xIJ                
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $R, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            # shri $R, 0xIJ
            #   i2rfl $15, 0xIJ
            #   shr $R, $R, $15
            # REGS: $15       
            if ( instruction['mnemonic'] == 'shri' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
            
                # i2rfl $15, 0xIJ                
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shr $R, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shr', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # shra $D, $R1, $R2
            #   i2rfl $15, 0x80      -> $15: 0x0080
            #   i2rfl $14, 8         -> $14: 8
            #   shl $15, $15, $14    -> $15: 0x8000
            #   and $15, $15, $R1
            #   bnz 3
            #   shr $D, $R1, $R2     -> $D: $R1 >> $R2
            #   jmp 8
            #   EXTEND: i2rfl $15, 0xFF     -> $15: 0x00FF
            #           shl $15, $15, $14   -> $15: 0xFF00
            #           i2rfl $14, 0xFF     -> $14: 0x00FF
            #           or $15, $15, $14    -> $15: 0xFFFF
            #           xor $14, $R1, $15   -> $14: not $R1
            #           shr $D, $14, $R2    -> $D: (not $R1) >> $R2
            #           xor $D, $D, $15     -> $D: not $D
            #   EXIT: ...
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'shra' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
            
                # i2rfl $15, 0x80
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '0x80', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # and $15, $15, $R1
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'and', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': instruction['operand_2'],
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                # bnz 3
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': '3', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shr $D, $R1, $R2
                self.instructions.insert(self.instructions.index(instruction)+6, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shr', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_2'], 'operand_3': instruction['operand_3'],
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # jmp 8
                self.instructions.insert(self.instructions.index(instruction)+7, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'jmp', 'operand_1': '8', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $15, 0xFF
                self.instructions.insert(self.instructions.index(instruction)+8, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '0xFF', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+9, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0xFF
                self.instructions.insert(self.instructions.index(instruction)+10,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '0xFF', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+11,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'or', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # xor $14, $R1, $15
                self.instructions.insert(self.instructions.index(instruction)+12,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'xor', 'operand_1': '$14', 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shr $D, $14, $R2
                self.instructions.insert(self.instructions.index(instruction)+13,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shr', 'operand_1': instruction['operand_1'], 'operand_2': '$14', 'operand_3': instruction['operand_3'],
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # xor $D, $D, $15
                self.instructions.insert(self.instructions.index(instruction)+14,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'xor', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # shrai $D, $R1, 0xIJ
            #   i2rfl $15, 0x80      -> $15: 0x0080
            #   i2rfl $14, 8         -> $14: 8
            #   shl $15, $15, $14    -> $15: 0x8000
            #   and $15, $15, $R1
            #   bnz 4
            #   i2rfl $15, 0xIJ
            #   shr $D, $R1, $15     -> $D: $R1 >> $R2
            #   jmp 9
            #   EXTEND: i2rfl $15, 0xFF     -> $15: 0x00FF
            #           shl $15, $15, $14   -> $15: 0xFF00
            #           i2rfl $14, 0xFF     -> $14: 0x00FF
            #           or $15, $15, $14    -> $15: 0xFFFF
            #           xor $14, $R1, $15   -> $14: not $R1
            #           i2rfl $D, 0xIJ      -> $D: 0xIJ
            #           shr $D, $14, $D     -> $D: (not $R1) >> 0xIJ
            #           xor $D, $D, $15     -> $D: not $D
            #   EXIT: ...
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'shrai' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
            
                # i2rfl $15, 0x80
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '0x80', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # and $15, $15, $R1
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'and', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': instruction['operand_2'],
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                # bnz 4
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': '4', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+6, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_3'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                # shr $D, $R1, $15
                self.instructions.insert(self.instructions.index(instruction)+7, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shr', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # jmp 9
                self.instructions.insert(self.instructions.index(instruction)+8, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'jmp', 'operand_1': '9', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $15, 0xFF
                self.instructions.insert(self.instructions.index(instruction)+9, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '0xFF', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+10,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0xFF
                self.instructions.insert(self.instructions.index(instruction)+11,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '0xFF', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+12,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'or', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # xor $14, $R1, $15
                self.instructions.insert(self.instructions.index(instruction)+13,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'xor', 'operand_1': '$14', 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $D, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+14,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_3'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                # shr $D, $14, $D
                self.instructions.insert(self.instructions.index(instruction)+15,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shr', 'operand_1': instruction['operand_1'], 'operand_2': '$14', 'operand_3': instruction['operand_1'],
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # xor $D, $D, $15
                self.instructions.insert(self.instructions.index(instruction)+16,{ 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'xor', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]            
            
            
            
            # bz LABEL:
            #   bnz 2
            #   jmp LABEL
            #   EXIT: ...
            # REGS: none
            if ( instruction['mnemonic'] == 'bz' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
            
                # bnz 2
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'bnz', 'operand_1': '2', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # jmp LABEL
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'jmp', 'operand_1': instruction['operand_1'], 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                del self.instructions[self.instructions.index(instruction)]            
            
            
            
            # bn LABEL:
            #    bnn 2
            #    jmp LABEL
            #    EXIT: ...
            # REGS: none
            if ( instruction['mnemonic'] == 'bn' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
            
                # bnn 2
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'bnn', 'operand_1': '2', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # jmp LABEL
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'jmp', 'operand_1': instruction['operand_1'], 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                del self.instructions[self.instructions.index(instruction)]                        
            
            
            
            # beq $R1, $R2, LABEL
            #   sub $15, $R1, $R2
            #   bnz 2
            #   jmp LABEL
            #   EXIT: ...
            # REGS: $15
            if ( instruction['mnemonic'] == 'beq' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
                
                # sub $15, $R1, $R2
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'sub', 'operand_1': '$15', 'operand_2': instruction['operand_1'], 'operand_3': instruction['operand_2'],
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # bnz 2
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': '2', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # jmp LABEL
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'jmp', 'operand_1': instruction['operand_3'], 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # bne $R1, $R2, LABEL
            #   sub $15, $R1, $R2
            #   bnz LABEL
            # REGS: $15
            if ( instruction['mnemonic'] == 'bne' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
            
                # sub $15, $R1, $R2
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'sub', 'operand_1': '$15', 'operand_2': instruction['operand_1'], 'operand_3': instruction['operand_2'],
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
            
                # bnz LABEL
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': instruction['operand_3'], 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
            
                del self.instructions[self.instructions.index(instruction)]
                
                
                
            # beqi $R, 0xIJ, LABEL
            #   i2rfl $15, 0xIJ
            #   sub $14, $R, $15
            #   bnz 2
            #   jmp LABEL
            # L_EXIT: ...
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'beqi' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')                
                
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                # sub $14, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'sub', 'operand_1': '$14', 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # bnz 2
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': '2', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # jmp LABEL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'jmp', 'operand_1': instruction['operand_3'], 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # bnei $R, 0xIJ, LABEL
            #   i2rfl $15, 0xIJ
            #   sub $14, $R, $15
            #   bnz LABEL
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'bnei' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')                
            
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
            
                # sub $14, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'sub', 'operand_1': '$14', 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
            
                # bnz LABEL
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': instruction['operand_3'], 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # not $R
            #   i2rfl $15, 0xFF
            #   i2rfl $14, 8
            #   shl $15, $15, $14
            #   i2rfl $14, 0xFF
            #   or $15, $15, $14
            #   xor $R, $R, $15
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'not' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                
                # i2rfl $15, 0xFF
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '0xFF', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0xFF
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '0xFF', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'or', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # xor $R, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+6, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'xor', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
                
                
                
            # cpy $D, $R
            #   i2rfl $15, 0
            #   add $D, $R, $15
            # REGS: $15
            if ( instruction['mnemonic'] == 'cpy' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')                
                
                # i2rfl $15, 0
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '0', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # add $D, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'add', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                del self.instructions[self.instructions.index(instruction)]
                
                
                
            # ldd $D, $R
            #   i2rfl $15, 0
            #   load $D, $R, $15
            # REGS: $15
            if ( instruction['mnemonic'] == 'ldd' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')                     
                
                # i2rfl $15, 0
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '0', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                # load $D, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'load', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
                
                
                
            # lddi $D, 0xIJ, 0xKL:
            #   i2rfl $15, 0xIJ
            #   i2rfl $14, 8
            #   shl   $15, $15, $14
            #   i2rfl $14, 0xKL
            #   or    $15, $15, $14
            #   i2rfl $14, 0
            #   load  $D, $15, $14
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'lddi' ): # LDDI -----------------------------------------------------------------------------------------------------------------------
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
                
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl   $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0xKL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': instruction['operand_3'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or    $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'or', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0
                self.instructions.insert(self.instructions.index(instruction)+6, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '0', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                # load  $D, $15, $14                    
                self.instructions.insert(self.instructions.index(instruction)+7, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'load', 'operand_1': instruction['operand_1'], 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]            
            
            
            
            # std $S, $R
            #   i2rfl $15, 0
            #   store $S, $R, $15
            # REGS: $15
            if ( instruction['mnemonic'] == 'std' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')                     
                
                # i2rfl $15, 0
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '0', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                # store $S, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'store', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
                
                
                
            # stdi $D, 0xIJ, 0xKL:
            #   i2rfl $15, 0xIJ
            #   i2rfl $14, 8
            #   shl   $15, $15, $14
            #   i2rfl $14, 0xKL
            #   or    $15, $15, $14
            #   i2rfl $14, 0
            #   store  $D, $15, $14
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'stdi' ): # STDI -----------------------------------------------------------------------------------------------------------------------
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
                
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl   $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'shl', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0xKL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': instruction['operand_3'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or    $15, $15, $14
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'or', 'operand_1': '$15', 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $14, 0
                self.instructions.insert(self.instructions.index(instruction)+6, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': '0', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                # store  $D, $15, $14                    
                self.instructions.insert(self.instructions.index(instruction)+7, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'store', 'operand_1': instruction['operand_1'], 'operand_2': '$15', 'operand_3': '$14',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]            
                
                
                
            # calleq $R1, $R2, LABEL
            #   sub $15, $R1, $R2
            #   bnz 2
            #   call LABEL
            #   L_EXIT: ...
            # REGS: $15
            if ( instruction['mnemonic'] == 'calleq' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')                     
            
                # sub $15, $R1, $R2
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'sub', 'operand_1': '$15', 'operand_2': instruction['operand_1'], 'operand_3': instruction['operand_2'],
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                                
                
                # bnz 2
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': '2', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # call LABEL
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'call', 'operand_1': instruction['operand_3'], 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
            
            
            
            # callne $R1, $R2, LABEL
            #   sub $15, $R1, $R2
            #   bnz 2
            #   jmp 2
            #   L_CALL: call LABEL
            #   L_EXIT: ...
            # REGS: $15
            if ( instruction['mnemonic'] == 'callne' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')                     
            
                # sub $15, $R1, $R2
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'sub', 'operand_1': '$15', 'operand_2': instruction['operand_1'], 'operand_3': instruction['operand_2'],
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                                
                
                # bnz 2
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': '2', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # jmp 2
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'jmp', 'operand_1': '2', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # call LABEL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'call', 'operand_1': instruction['operand_3'], 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                del self.instructions[self.instructions.index(instruction)]
                
                
                
            # calleqi $R, 0xIJ, LABEL
            #   i2rfl $15, 0xIJ
            #   sub $14, $R, $15
            #   bnz 2
            #   call LABEL
            #   L_EXIT: ...
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'calleqi' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')                     
            
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # sub $14, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'sub', 'operand_1': '$14', 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # bnz 2
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': '2', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # call LABEL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'call', 'operand_1': instruction['operand_3'], 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
                
            
            
            
            # callnei $R, 0xIJ, LABEL
            #   i2rfl $15, 0xIJ
            #   sub $14, $R, $15
            #   bnz 2
            #   jmp 2
            #   L_CALL: call LABEL
            #   L_EXIT: ...
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'callnei' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')                     
            
                # i2rfl $15, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # sub $14, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'sub', 'operand_1': '$14', 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # bnz 2
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': '2', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # jmp 2
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'jmp', 'operand_1': '2', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                    
                
                # call LABEL
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'call', 'operand_1': instruction['operand_3'], 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
                
                
                
            # push $R, $SP
            #   i2rfl $15, 0
            #   store $R, $SP, $15
            #   i2rfl $15, 0x01
            #   add $SP, $SP, $15
            # REGS: $15
            if ( instruction['mnemonic'] == 'push' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')                     
            
                # i2rfl $15, 0
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '0', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # store $R, $SP, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'store', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $15, 0x01
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '0x01', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # add $SP, $SP, $15
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'add', 'operand_1': instruction['operand_2'], 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
                
                
                
            # pop $R, $SP
            #   i2rfl $15, 1
            #   sub $SP, $SP, $15
            #   i2rfl $15, 0
            #   load $R, $SP, $15
            # REGS: $15
            if ( instruction['mnemonic'] == 'pop' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')                     
            
                # i2rfl $15, 1
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '1', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # sub $SP, $SP, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'sub', 'operand_1': instruction['operand_2'], 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $15, 0
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '0', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # load $R, $SP, $15
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'load', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_2'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
                
                
                
            # delay 0xIJ, 0xKL
            #   i2rfl $14, 0xIJ
            #   i2rfl $15, 8
            #   shl $14, $14, $15
            #   i2rfl $15, 0xKL
            #   or $14, $14, $15
            #   i2rfl $15, 1
            #   sub $14, $14, $15
            #   bnz -1
            #   EXIT: ...
            # REGS: $14, $15
            if ( instruction['mnemonic'] == 'delay' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')                
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
            
                # i2rfl $14, 0xIJ
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$14', 'operand_2': instruction['operand_1'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $15, 8
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '8', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # shl $14, $14, $15
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'shl', 'operand_1': '$14', 'operand_2': '$14', 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $15, 0xKL
                self.instructions.insert(self.instructions.index(instruction)+4, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': instruction['operand_2'], 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # or $14, $14, $15
                self.instructions.insert(self.instructions.index(instruction)+5, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'or', 'operand_1': '$14', 'operand_2': '$14', 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # i2rfl $15, 1
                self.instructions.insert(self.instructions.index(instruction)+6, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '1', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})                
                
                # sub $14, $14, $15
                self.instructions.insert(self.instructions.index(instruction)+7, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'sub', 'operand_1': '$14', 'operand_2': '$14', 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # bnz -1
                self.instructions.insert(self.instructions.index(instruction)+8, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': '-1', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
                
                
            # delayr $R
            #   i2rfl $15, 1
            #   sub $R, $R, $15
            #   bnz -1
            #   EXIT: ...
            # REGS: $15
            if ( instruction['mnemonic'] == 'delayr' ):
                
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                if ( len(instruction['operand_2']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')                
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                
                # i2rfl $15, 1
                self.instructions.insert(self.instructions.index(instruction)+1, { 'physical_address': 0, 'explicit_address': instruction['explicit_address'], 'label': instruction['label'],
                                                                                   'mnemonic': 'i2rfl', 'operand_1': '$15', 'operand_2': '1', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # sub $R, $R, $15
                self.instructions.insert(self.instructions.index(instruction)+2, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'sub', 'operand_1': instruction['operand_1'], 'operand_2': instruction['operand_1'], 'operand_3': '$15',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                # bnz -1
                self.instructions.insert(self.instructions.index(instruction)+3, { 'physical_address': 0, 'explicit_address': '', 'label': '',
                                                                                   'mnemonic': 'bnz', 'operand_1': '-1', 'operand_2': '', 'operand_3': '',
                                                                                   'source_line_number': instruction['source_line_number'],
                                                                                   'pseudo_generated': True})
                
                del self.instructions[self.instructions.index(instruction)]
    
    
    
    def check_semantics(self, pseudo_instructions_on):
        for instruction in self.instructions:
            # Check explicit address
            if ( len(instruction['explicit_address']) != 0 ):
                try:
                    instruction['physical_address'] = int(instruction['explicit_address'], 0)
                except Exception as e:
                    raise Exception('Syntax error in line #' + instruction['source_line_number'] + ': explicit address is invalid')
                
                # Check explicit address value
                if ( instruction['physical_address'] < 0 or instruction['physical_address'] > 65535 ):
                    raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': explicit address is out of range 0-65535')
                
            # Check label
            # The labels cannot be wrong...
            
            # Check mnemonic
            # Mnemonics are already checked by parser()
            
            # type A instructions: i2rfl -------------------------------------------------------------------------------------------------------------------------------------------
            if ( instruction['mnemonic'] == 'i2rfl' ):
                    
                # Check operand #1
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                
                # Replace alias
                for alias in self.aliases:
                    if ( alias['name'] == instruction['operand_1'] ):
                        instruction['operand_1'] = alias['value']
                        break
                    
                if ( instruction['operand_1'][0] != '$' ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 shall be a register index')
                
                try: instruction['operand_1'] = int(instruction['operand_1'][1:], 0)
                except Exception as e: raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is invalid')
                
                if ( instruction['operand_1'] < 0 or instruction['operand_1'] > 15 ): raise Exception('Syntax error in line #' + instruction['source_line_number'] + ': operand #1 is out of range 0-15')
                
                if ( pseudo_instructions_on == True and instruction['pseudo_generated'] == False and (instruction['operand_1'] == 14 or instruction['operand_1'] == 15) ):
                    self.warnings.append('Warning in line #' + instruction['source_line_number'] + ': $14 or $15 used while pseudo-instructions are enabled')
                        
                # Check operand #2
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                
                # Replace alias
                for alias in self.aliases:
                    if ( alias['name'] == instruction['operand_2'] ):
                        instruction['operand_2'] = alias['value']
                        break
                    
                try: instruction['operand_2'] = int(instruction['operand_2'], 0) & 0xFF
                except Exception as e: raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is invalid')
                
                if ( instruction['operand_2'] < -128 or instruction['operand_2'] > 255 ): raise Exception('Syntax error in line #' + instruction['source_line_number'] + ': operand #2 is out of range -128-255')
                
                # Check operand #3
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
            
            # type B instructions: load, store, add, sub, and, or, xor, shl, shr ---------------------------------------------------------------------------------------------------
            elif ( instruction['mnemonic'] == 'load' or 
                   instruction['mnemonic'] == 'store' or
                   instruction['mnemonic'] == 'add' or
                   instruction['mnemonic'] == 'and' or
                   instruction['mnemonic'] == 'sub' or
                   instruction['mnemonic'] == 'or' or
                   instruction['mnemonic'] == 'xor' or
                   instruction['mnemonic'] == 'shl' or
                   instruction['mnemonic'] == 'shr'):
                
                # Check operand #1
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                
                # Replace alias
                for alias in self.aliases:
                    if ( alias['name'] == instruction['operand_1'] ):
                        instruction['operand_1'] = alias['value']
                        break
                    
                if ( instruction['operand_1'][0] != '$' ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 shall be a register index')
                
                try: instruction['operand_1'] = int(instruction['operand_1'][1:], 0)
                except Exception as e: raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is invalid')
                
                if ( instruction['operand_1'] < 0 or instruction['operand_1'] > 15 ): raise Exception('Syntax error in line #' + instruction['source_line_number'] + ': operand #1 is out of range 0-15')
                
                if ( pseudo_instructions_on == True and instruction['pseudo_generated'] == False and (instruction['operand_1'] == 14 or instruction['operand_1'] == 15) ):
                    self.warnings.append('Warning in line #' + instruction['source_line_number'] + ': $14 or $15 used while pseudo-instructions are enabled')                
                
                # Check operand #2
                if ( len(instruction['operand_2']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is missing')
                
                # Replace alias
                for alias in self.aliases:
                    if ( alias['name'] == instruction['operand_2'] ):
                        instruction['operand_2'] = alias['value']
                        break
                    
                if ( instruction['operand_2'][0] != '$' ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 shall be a register index')
                
                try: instruction['operand_2'] = int(instruction['operand_2'][1:], 0)
                except Exception as e: raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #2 is invalid')
                
                if ( instruction['operand_2'] < 0 or instruction['operand_2'] > 15 ): raise Exception('Syntax error in line #' + instruction['source_line_number'] + ': operand #2 is out of range 0-15')
                
                if ( pseudo_instructions_on == True and instruction['pseudo_generated'] == False and (instruction['operand_2'] == 14 or instruction['operand_2'] == 15) ):
                    self.warnings.append('Warning in line #' + instruction['source_line_number'] + ': $14 or $15 used while pseudo-instructions are enabled')                
                
                #Check operand #3
                if ( len(instruction['operand_3']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is missing')
                
                # Replace alias
                for alias in self.aliases:
                    if ( alias['name'] == instruction['operand_3'] ):
                        instruction['operand_3'] = alias['value']
                        break
                    
                if ( instruction['operand_3'][0] != '$' ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 shall be a register index')
                
                try: instruction['operand_3'] = int(instruction['operand_3'][1:], 0)
                except Exception as e: raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #3 is invalid')
                
                if ( instruction['operand_3'] < 0 or instruction['operand_3'] > 15 ): raise Exception('Syntax error in line #' + instruction['source_line_number'] + ': operand #3 is out of range 0-15')
                
                if ( pseudo_instructions_on == True and instruction['pseudo_generated'] == False and (instruction['operand_3'] == 14 or instruction['operand_3'] == 15) ):
                    self.warnings.append('Warning in line #' + instruction['source_line_number'] + ': $14 or $15 used while pseudo-instructions are enabled')                
            
            # type C instructions: bnz, bnn, jmp, call -----------------------------------------------------------------------------------------------------------------------------
            elif ( instruction['mnemonic'] == 'bnz' or
                   instruction['mnemonic'] == 'bnn' or
                   instruction['mnemonic'] == 'jmp' or
                   instruction['mnemonic'] == 'call'):
                
                # Check operand #1
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                
                # The operand of the instruction can be a number
                try: instruction['operand_1'] = int(instruction['operand_1'], 0) & 0xFFF
                except Exception: pass
                
                # Replace alias
                for alias in self.aliases:
                    if ( alias['name'] == instruction['operand_1'] ):
                        instruction['operand_1'] = alias['value']
                        break
                
                # Check operand #2
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                
                # Check operand #3
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
        
            # type D instructions: ret ---------------------------------------------------------------------------------------------------------------------------------------------
            elif ( instruction['mnemonic'] == 'ret'):
                if ( len(instruction['operand_1']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                if ( len(instruction['operand_2']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
            
            # type E instructions: ei ----------------------------------------------------------------------------------------------------------------------------------------------
            else: # ei
                # Check operand #1
                if ( len(instruction['operand_1']) == 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is missing')
                
                # Replace alias
                for alias in self.aliases:
                    if ( alias['name'] == instruction['operand_1'] ):
                        instruction['operand_1'] = alias['value']
                        break                
                    
                try: instruction['operand_1'] = int(instruction['operand_1'], 0) & 0x01
                except Exception as e: raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': operand #1 is invalid')
                
                if ( instruction['operand_1'] != 0 and instruction['operand_1'] != 1 ): raise Exception('Syntax error in line #' + instruction['source_line_number'] + ': operand #1 is out of range 0-1')
                
                # Check operand #2
                if ( len(instruction['operand_2']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                
                # Check operand #3
                if ( len(instruction['operand_3']) != 0 ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': too much operands')
                
            self.instructions[len(self.instructions)-1]['label'] = 'STOP'
                
                
                
    def handle_physical_addresses(self):
        
        address_counter = 0
        
        for instruction in self.instructions:
            if ( len(instruction['explicit_address']) != 0 ):
                if ( instruction['physical_address'] < address_counter ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': explicit address (' + str(instruction['explicit_address']) + ') lower than expected')
                address_counter = instruction['physical_address']
            else:
                instruction['physical_address'] = address_counter
            
            address_counter = address_counter + 1
            
            
            
    def handle_labels(self):
        
        ip_displacement = 0
        for instruction in self.instructions:
            if ( type(instruction['operand_1']) == str and len(instruction['operand_1']) != 0 ):
                label_found = False
                for instruction_inner in self.instructions:
                    if ( instruction_inner['label'] == instruction['operand_1'] ):
                        label_found = True
                        
                        # Check physical address difference!!! Must be between -2048 and 2047
                        ip_displacement = int(instruction_inner['physical_address'] - instruction['physical_address'])
                        if ( ip_displacement < -2048 or ip_displacement > 2047 ):
                            print("Reference found: " + instruction['operand_1'] + "; IP displacement: " + str(ip_displacement))
                            raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': reference too far away: ' + str(ip_displacement))                        
                        
                        instruction['operand_1'] = int(instruction_inner['physical_address'] - instruction['physical_address'])
                        break
                
                if ( label_found == False ): raise Exception('Semantic error in line #' + instruction['source_line_number'] + ': label '+ instruction['label'] + ' cannot be found')
                
                
                
    def make_imem(self, pseudo_instructions_on):
        
        self.parse(pseudo_instructions_on)
        if ( pseudo_instructions_on == True ): self.handle_pseudo_instructions()
        self.check_semantics(pseudo_instructions_on)
        self.handle_physical_addresses()
        self.handle_labels()
        
        recent_acu_instruction = autil.acu_instruction()
        for instruction in self.instructions:
            recent_acu_instruction.address = instruction['physical_address']
            
            if ( instruction['physical_address'] >= self.highest_physical_address ):
                self.highest_physical_address = instruction['physical_address']
            
            recent_acu_instruction.label = instruction['label']
            recent_acu_instruction.opcode = autil.acu_instruction.mnemonics.index(instruction['mnemonic'])
            
            if ( instruction['mnemonic'] == 'i2rfl' or
                 instruction['mnemonic'] == 'load' or
                 instruction['mnemonic'] == 'store' or
                 instruction['mnemonic'] == 'add' or
                 instruction['mnemonic'] == 'sub' or
                 instruction['mnemonic'] == 'and' or
                 instruction['mnemonic'] == 'or' or
                 instruction['mnemonic'] == 'xor' or
                 instruction['mnemonic'] == 'shl' or
                 instruction['mnemonic'] == 'shr'): recent_acu_instruction.destination_index = instruction['operand_1']
            else: recent_acu_instruction.destination_index = 0
            
            if ( instruction['mnemonic'] == 'load' or
                 instruction['mnemonic'] == 'store' or
                 instruction['mnemonic'] == 'add' or
                 instruction['mnemonic'] == 'sub' or
                 instruction['mnemonic'] == 'and' or
                 instruction['mnemonic'] == 'or' or
                 instruction['mnemonic'] == 'xor' or
                 instruction['mnemonic'] == 'shl' or
                 instruction['mnemonic'] == 'shr'): recent_acu_instruction.opa_index = instruction['operand_2']
            else: recent_acu_instruction.opa_index = 0
            
            if ( instruction['mnemonic'] == 'load' or
                 instruction['mnemonic'] == 'store' or
                 instruction['mnemonic'] == 'add' or
                 instruction['mnemonic'] == 'sub' or
                 instruction['mnemonic'] == 'and' or
                 instruction['mnemonic'] == 'or' or
                 instruction['mnemonic'] == 'xor' or
                 instruction['mnemonic'] == 'shl' or
                 instruction['mnemonic'] == 'shr'): recent_acu_instruction.opb_index = instruction['operand_3']
            else: recent_acu_instruction.opb_index = 0
            
            if ( instruction['mnemonic'] == 'i2rfl' ): recent_acu_instruction.immediate8 = instruction['operand_2']
            else: recent_acu_instruction.immediate8 = 0
            
            if ( instruction['mnemonic'] == 'bnz' or instruction['mnemonic'] == 'bnn' or instruction['mnemonic'] == 'jmp' or instruction['mnemonic'] == 'call' ):
                recent_acu_instruction.immediate12 = instruction['operand_1']
            else:
                recent_acu_instruction.immediate12 = 0
            
            if ( instruction['mnemonic'] == 'ei' ): recent_acu_instruction.immediate1 = instruction['operand_1']
            else: recent_acu_instruction.immediate1 = 0
            
            self.destination_imem.write(instruction['physical_address'], recent_acu_instruction)
            
            
            
    def get_instruction_bytecode(self, instruction):
        ret = ''
        ret += lvutil.signed_to_hexstring(4, autil.acu_instruction.mnemonics.index(instruction['mnemonic']))
        
        if ( instruction['mnemonic'] == 'load' or
             instruction['mnemonic'] == 'store' or
             instruction['mnemonic'] == 'add' or
             instruction['mnemonic'] == 'sub' or
             instruction['mnemonic'] == 'and' or
             instruction['mnemonic'] == 'or' or
             instruction['mnemonic'] == 'xor' or
             instruction['mnemonic'] == 'shl' or
             instruction['mnemonic'] == 'shr'):
            ret += lvutil.signed_to_hexstring(4, instruction['operand_1'])
            ret += lvutil.signed_to_hexstring(4, instruction['operand_2'])
            ret += lvutil.signed_to_hexstring(4, instruction['operand_3'])
            return ret
        
        if ( instruction['mnemonic'] == 'i2rfl' ):
            ret += lvutil.signed_to_hexstring(4, instruction['operand_1'])
            ret += lvutil.signed_to_hexstring(8, instruction['operand_2'])
            return ret
        
        if ( instruction['mnemonic'] == 'bnz' or
             instruction['mnemonic'] == 'bnn' or
             instruction['mnemonic'] == 'jmp' or
             instruction['mnemonic'] == 'call'):
            ret += lvutil.signed_to_hexstring(12, instruction['operand_1'])
            return ret
        
        if ( instruction['mnemonic'] == 'ret' ):
            ret += lvutil.signed_to_hexstring(12, 0)
            return ret
        
        if ( instruction['mnemonic'] == 'ei' ):
            ret += lvutil.signed_to_hexstring(12, instruction['operand_1'])
            return ret
            
            
            
    def generate_bytecode(self, bytecode_path, imem_physical_size):
        
        if ( self.highest_physical_address >= imem_physical_size ):
            raise Exception('Bytecode does not fit into the physical instruction memory.')
        
        imem_bytecode_file = open(bytecode_path, 'w')
        bootmem_bytecode_file = open(bytecode_path[:-4] + "_bootmem.abc", 'w')
        
        # Add empty line to bootmem bytecode file for meta-data inserted later...
        for i in range(5):
            bootmem_bytecode_file.write('--\n')
        
        lfsr = 0
        crc = 0
        for i in range(imem_physical_size):
            physical_address_found = False
            for instruction in self.instructions:
                if ( instruction['physical_address'] == i ):
                    physical_address_found = True
                    imem_bytecode_file.write(self.get_instruction_bytecode(instruction) + '\n')
                    bootmem_bytecode_file.write(self.get_instruction_bytecode(instruction)[-2:] + '\n')
                    bootmem_bytecode_file.write(self.get_instruction_bytecode(instruction)[0:2] + '\n')
                    (crc, lfsr) = crc_calculator.calculate_crc(8, 0x87, lfsr, 16, int(self.get_instruction_bytecode(instruction)[-4:], base=16), 0)
                    break
            
            if ( physical_address_found == False ):
                imem_bytecode_file.write('c000' + '\n')
                bootmem_bytecode_file.write('00' + '\n')
                bootmem_bytecode_file.write('c0' + '\n')
                (crc, lfsr) = crc_calculator.calculate_crc(8, 0x87, lfsr, 16, int('c000', base=16), 0)
                
        (crc, lfsr) = crc_calculator.calculate_crc(8, 0x87, lfsr, 16, int('0000', base=16), 1)
            
        imem_bytecode_file.close()
        
        # Add meta-data to bootmem init file
        for i in range(imem_physical_size):
            bootmem_bytecode_file.write('00' + '\n')
            bootmem_bytecode_file.write('c0' + '\n')
        
        bootmem_bytecode_file.seek(0)
        
        bootmem_bytecode_file.write(str(hex(imem_physical_size & 0xFF))[2:].zfill(2) + '\n')
        bootmem_bytecode_file.write(str(hex((imem_physical_size & 0xFF00) >> 8))[2:].zfill(2) + '\n')
        bootmem_bytecode_file.write(str(hex((imem_physical_size & 0xFF0000) >> 16))[2:].zfill(2) + '\n')
        bootmem_bytecode_file.write(
            str(hex(
                (imem_physical_size & 0xFF) +
                ((imem_physical_size & 0xFF00) >> 8) +
                ((imem_physical_size & 0xFF0000) >> 16)
            ))[2:].zfill(2) + '\n'
        )
        bootmem_bytecode_file.write(str(hex(crc))[2:].zfill(2) + '\n')
        bootmem_bytecode_file.close()
#---------------------------------------------------------------------------------------------------