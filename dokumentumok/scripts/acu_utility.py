#---------------------------------------------------------------------------------------------------
import logic_vector_utility as lvutil
#---------------------------------------------------------------------------------------------------
class acu_instruction(object):

    """A class representing an ACU machine instruction with all required data fields for assembler and ISA simulator functionalities."""



    mnemonics = [ 'i2rfl', 'load', 'store', 'add', 'sub', 'and', 'or', 'xor', 'shl', 'shr', 'bnz', 'bnn', 'jmp', 'call', 'ret', 'ei' ]



    def __init__(self,
                 address = 0,
                 label = '-',
                 opcode = 0,
                 destination_index = 0,
                 opa_index = 0,
                 opb_index = 0,
                 immediate12 = 0,
                 immediate8 = 0,
                 immediate1 = 0):

        if ( address < 0 or address > 65535 ):
            raise Exception('ERROR @ acu_instruction.__init__: argument value error: address shall be greater than or equal to 0, and less than 65536')
        else:
            self.address = address

        self.label = label

        if ( opcode < 0 or opcode > 15 ): raise Exception('ERROR @ acu_instruction.__init__: argument value error: opcode')
        self.opcode = opcode

        if ( destination_index < 0 or destination_index > 15 ): raise Exception('ERROR @ acu_instruction.__init__: argument value error: destination_index')
        self.destination_index = destination_index

        if ( opa_index < 0 or opa_index > 15 ): raise Exception('ERROR @ acu_instruction.__init__: argument value error: opa_index')
        self.opa_index = opa_index

        if ( opb_index < 0 or opb_index > 15 ): raise Exception('ERROR @ acu_instruction.__init__: argument value error: opb_index')
        self.opb_index = opb_index

        if ( immediate12 < -2048 or immediate12 > 2047 ): raise Exception('ERROR @ acu_instruction.__init__: argument value error: immediate12')
        self.immediate12 = immediate12

        if ( immediate8 < 0 or immediate8 > 255 ): raise Exception('ERROR @ acu_instruction.__init__: argument value error: immediate8')
        self.immediate8 = immediate8

        if ( immediate1 != 0 and immediate1 != 1 ): raise Exception('ERROR @ acu_instruction.__init__: argument value error: immediate1')
        self.immediate1 = immediate1



    def __str__(self):
        return 'address: %d\nlabel: %s\nopcode: %s\ndestination_index: %d\nopa_index: %d\nopb_index: %d\nimmediate12: 0x%s\nimmediate8: 0x%s\nimmediate1: %d' % ( self.address, self.label, acu_instruction.mnemonics[self.opcode], self.destination_index, self.opa_index, self.opb_index, lvutil.signed_to_hexstring(12, self.immediate12), lvutil.signed_to_hexstring(8, self.immediate8), self.immediate1 )



    def copy(destination, source):
        destination.address = source.address
        destination.label = source.label
        destination.opcode = source.opcode
        destination.destination_index = source.destination_index
        destination.opa_index = source.opa_index
        destination.opb_index = source.opb_index
        destination.immediate12 = source.immediate12
        destination.immediate8 = source.immediate8
        destination.immediate1 = source.immediate1
        
        
        
    def to_bytecode(self):
        ret = ''
        ret += lvutil.signed_to_hexstring(4, self.opcode)
        
        if ( self.opcode == acu_instruction.mnemonics.index('load') or
             self.opcode == acu_instruction.mnemonics.index('store') or
             self.opcode == acu_instruction.mnemonics.index('add') or
             self.opcode == acu_instruction.mnemonics.index('sub') or
             self.opcode == acu_instruction.mnemonics.index('and') or
             self.opcode == acu_instruction.mnemonics.index('or') or
             self.opcode == acu_instruction.mnemonics.index('xor') or
             self.opcode == acu_instruction.mnemonics.index('shl') or
             self.opcode == acu_instruction.mnemonics.index('shr')):
            ret += lvutil.signed_to_hexstring(4, self.destination_index)
            ret += lvutil.signed_to_hexstring(4, self.opa_index)
            ret += lvutil.signed_to_hexstring(4, self.opb_index)
            return ret
        
        if ( self.opcode == acu_instruction.mnemonics.index('i2rfl') ):
            ret += lvutil.signed_to_hexstring(4, self.destination_index)
            ret += lvutil.signed_to_hexstring(8, self.immediate8)
            return ret
        
        if ( self.opcode == acu_instruction.mnemonics.index('bnz') or
             self.opcode == acu_instruction.mnemonics.index('bnn') or
             self.opcode == acu_instruction.mnemonics.index('jmp') or
             self.opcode == acu_instruction.mnemonics.index('call')):
            ret += lvutil.signed_to_hexstring(12, self.immediate12)
            return ret
        
        if ( self.opcode == acu_instruction.mnemonics.index('ret') ):
            ret += lvutil.signed_to_hexstring(12, 0)
            return ret
        
        if ( self.opcode == acu_instruction.mnemonics.index('ei') ):
            ret += lvutil.signed_to_hexstring(12, self.ie)
            return ret
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
class acu_dmem(object):

    def __init__(self):
        self.content = []
        for i in range(65536): self.content.append(0)



    def __str__(self, range_low, range_high):
        ret = ''
        for i in range(range_low, range_high):
            ret += 'ACU DMEM content[' + str(i) + ']: ' + str(self.content[i]) + '\n'
        return ret



    def write(self, address, data):
        if ( address < 0 or address > 65535 ): raise Exception('ERROR: acu_dmem.write(): argument value error: address')
        if ( data < -32768 or data > 65535 ): raise Exception('ERROR: acu_dmem.write(): argument value error: data')
        self.content[address] = data



    def read(self, address):
        if ( address < 0 or address > 65535 ): raise Exception('ERROR: acu_dmem.read(): argument value error: address')
        return self.content[address]
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
class acu_imem(object):

    def __init__(self):
        self.content = []
        for i in range(65536): self.content.append(acu_instruction(0, '', 12, 0, 0, 0, 0, 0, 0))



    def __str__(self, range_low, range_high):
        ret = ''
        for i in range(range_low, range_high):
            ret += 'ACU IMEM content[' + str(i) + ']:\n' + self.content[i].__str__() + '\n---------------------------\n'
        return ret



    def write(self, address, data):
        if ( not isinstance(address, int) ): raise Exception('ERROR: acu_imem.write(): argument type error: address shall be an int')
        if ( not isinstance(data, acu_instruction) ): raise Exception('ERROR: acu_imem.write(): argument type error: data shall be an acu_instruction')
        if ( address < 0 or address >= 65536 ): raise Exception('ERROR: acu_dmem.write(): argument value error: address shall be non-negative and less than 65536')
        acu_instruction.copy(self.content[address], data)



    def read(self, address):
        if ( not isinstance(address, int) ): raise Exception('ERROR: acu_imem.read(): argument type error: address shall be an int')
        if ( address < 0 or address >= 65536 ): raise Exception('ERROR: acu_dmem.read(): argument value error: address shall be non-negative and less than 65536')
        ret = acu_instruction()
        acu_instruction.copy(ret, self.content[address])
        return ret
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------