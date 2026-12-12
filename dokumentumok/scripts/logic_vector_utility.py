#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
def signed_to_binstring(number_of_bits, arg):

    """The function takes a signed integer (arg) and an unsigned integer (number_of_bits) as parameters.
    The function returns a number_of_bits long string of zeros and ones representing arg in binary format.
    If arg is a negative number, the returned string is provided in two's complement format.
    If number_of_bits is not enough to represent arg, the function raises an exception."""

    if ( int(arg) >= 0 ):

        if ( 2**number_of_bits-1 < arg ):
            raise Exception('signed_to_binstring parameter error!')

        ret_value = bin(arg)[2:]
        while ( len(ret_value) < number_of_bits ):
            ret_value = '0' + ret_value
        return ret_value

    else:

        if ( arg < -1*(2**(number_of_bits-1)) ):
            raise Exception('signed_to_binstring parameter error!')

        tmp = 2**number_of_bits - (-1*arg)
        ret_value = bin(tmp)[2:]
        while ( len(ret_value) < number_of_bits ):
            ret_value = '1' + ret_value
        return ret_value
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
def binstring_to_unsigned(arg):
    ret = 0
    for i in range(len(arg)):
        if ( arg[i] == '1' ): ret += 2**(len(arg) - 1 - i)
        elif ( arg[i] != '0' ): raise Exception('binstring_to_unsigned argument error')
        
    return ret
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
def binstring_to_signed(arg):
    ret = 0;
    for i in range(len(arg)):
        if ( arg[i] == '1' ): ret += 2**(len(arg) - 1 - i)
        elif ( arg[i] != '0' ): raise Exception('binstring_to_signed argument error')    
        
    if ( arg[0] == '1' ): ret = ret - 2**len(arg)
    return ret
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
def signed_to_hexstring(number_of_bits, arg):

    """The function takes a signed integer (arg) and an unsigned integer (number_of_bits) as parameters.
    The function returns a number_of_bits/4 long string representing arg in hexadecimal format.
    If arg is a negative number, the returned string is provided in two's complement format.
    If number_of_bits is not enough to represent arg, the function raises an exception.
    If number_of_bits is not divisible by 4, the function raises an exception."""

    if ( number_of_bits % 4 ):
        raise Exception('signed_to_hexstring parameter error!')

    if ( int(arg) >= 0 ):

        if ( 2**number_of_bits-1 < arg ):
            raise Exception('signed_to_hexstring parameter error!')

        ret_value = hex(arg)[2:]
        while ( len(ret_value) < number_of_bits/4 ):
            ret_value = '0' + ret_value
        return ret_value

    else:

        if ( arg < -1*(2**(number_of_bits-1)) ):
            raise Exception('signed_to_hexstring parameter error!')

        tmp = 2**number_of_bits - (-1*arg)
        ret_value = hex(tmp)[2:]
        while ( len(ret_value) < number_of_bits/4 ):
            ret_value = 'F' + ret_value
        return ret_value
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
class logic_vector(object):

    def __init__(self, size = 0, binary_value = ''):

        # check size
        if ( size < 0 ): raise Exception('ERROR: logic_vector.__init__(): argument value error: size shall not be negative')
        self.size = size

        for i in range(len(binary_value)):
            if ( binary_value[i] != '0' and binary_value[i] != '1' ): raise Exception('ERROR: logic_vector.__init__(): argument value error: binary_value shall be a binary number')

        if ( len(binary_value) != size ): raise Exception('ERROR: logic_vector.__init__(): argument value error: number of digits in binary_value shall be not greater than size')
        self.binary_value = binary_value



    def __str__(self): return '0b' + self.binary_value + ' (' + str(self.size) + ' bits)'
    
    
    
    def set_value(self, value):
        if ( isinstance(value, str) ):
            if ( len(value) != self.size ): raise Exception('ERROR: logic_vector.set_value(): argument size error')
            self.binary_value = value
        elif ( isinstance(value, logic_vector) ):
            if ( len(value.binary_value) != self.size ): raise Exception('ERROR: logic_vector.set_value(): argument size error')
            self.binary_value = value.binary_value
        else: raise Exception('ERROR: logic_vector.set_value(): argument type error: value shall be a string or a logic_vector')
        



    def logic_and(opa, opb):

        # check argument sizes
        if ( opa.size != opb.size ): raise Exception('ERROR: logic_vector.logic_and(): arguments have to be of the same size')

        ret = logic_vector()
        ret.size = opa.size
        for i in range(opa.size):
            if ( opa.binary_value[i] == '1' and opb.binary_value[i] == '1' ): ret.binary_value += '1'
            else: ret.binary_value += '0'

        return ret;



    def logic_or(opa, opb):

        # check argument sizes
        if ( opa.size != opb.size ): raise Exception('ERROR: logic_vector.logic_and(): arguments have to be of the same size')

        ret = logic_vector()
        ret.size = opa.size
        for i in range(opa.size):
            if ( opa.binary_value[i] == '1' or opb.binary_value[i] == '1' ): ret.binary_value += '1'
            else: ret.binary_value += '0'

        return ret;



    def logic_xor(opa, opb):

        # check argument sizes
        if ( opa.size != opb.size ): raise Exception('ERROR: logic_vector.logic_and(): arguments have to be of the same size')

        ret = logic_vector()
        ret.size = opa.size
        for i in range(opa.size):
            if ( opa.binary_value[i] != opb.binary_value[i] ): ret.binary_value += '1'
            else: ret.binary_value += '0'

        return ret;



    def shl(opa, opb):
        if ( not isinstance(opb, unsigned_logic_vector) ): raise Exception('ERROR: logic_vector.shl(): opb shall be an unsigned_logic_vector')
        shift = opb.to_unsigned_logic_vector().unsigned_value
        unsigned_result = opa.to_unsigned_logic_vector().unsigned_value << shift
        unsigned_result = unsigned_result & unsigned_logic_vector(len(opa.binary_value), 2**len(opa.binary_value)-1).unsigned_value
        ret = logic_vector(len(opa.binary_value), signed_to_binstring(len(opa.binary_value), unsigned_result))
        return ret



    def shr(opa, opb):
        if ( not isinstance(opb, unsigned_logic_vector) ): raise Exception('ERROR: logic_vector.shr(): opb shall be an unsigned_logic_vector')
        shift = opb.to_unsigned_logic_vector().unsigned_value
        unsigned_result = opa.to_unsigned_logic_vector().unsigned_value >> shift
        ret = logic_vector(len(opa.binary_value), signed_to_binstring(len(opa.binary_value), unsigned_result))
        return ret



    def to_unsigned_logic_vector(self):
        ret_size = self.size
        ret_unsigned_value = 0
        for i in range(self.size):
            if ( self.binary_value[self.size-1-i] == '1' ): ret_unsigned_value += 2**i
        ret = unsigned_logic_vector(ret_size, ret_unsigned_value)
        return ret



    def to_signed_logic_vector(self):
        ret_size = self.size
        ret_unsigned_value = 0
        ret_signed_value = 0
        for i in range(self.size):
            if ( self.binary_value[self.size-1-i] == '1' ): ret_unsigned_value += 2**i
        if ( ret_unsigned_value >= 2**(self.size-1) ):
            ret_signed_value = -1 * (2**self.size - ret_unsigned_value)
            ret = signed_logic_vector(ret_size, ret_signed_value)
        else:
            ret = signed_logic_vector(ret_size, ret_unsigned_value)

        return ret
    
    
    
    def get_slice(self, range_high, range_low):
        if ( range_low < 0 or range_low >= self.size ): raise Exception('ERROR: logic_vector.get_slice(): argument value error: range_low')
        if ( range_high < 0 or range_high >= self.size ): raise Exception('ERROR: logic_vector.get_slice(): argument value error: range_high')
        if ( range_low > range_high ): raise Exception('ERROR: logic_vector.get_slice(): argument value error: range_low shall not be greater than range_high')
        binary_value = self.binary_value[::-1]
        binary_value = binary_value[range_low:range_high+1]
        binary_value = binary_value[::-1]
        ret = logic_vector(len(binary_value), binary_value)
        return ret
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
class unsigned_logic_vector(logic_vector):

    def __init__(self, size = 0, unsigned_value = 0):

        # check size
        if ( size < 0 ): raise Exception('ERROR: unsigned_logic_vector.__init__(): argument value error: size shall not be negative')
        self.size = size

        # check unsigned_value
        if ( not isinstance(unsigned_value, int) ): raise Exception('ERROR: unsigned_logic_vector.__init__(): argument type error: unsigned_value shall be int')
        if ( unsigned_value < 0 ): raise Exception('ERROR: unsigned_logic_vector.__init__(): argument value error: unsigned_value shall not be negative')
        self.unsigned_value = unsigned_value

        # reset binary_value
        try:
            self.binary_value = signed_to_binstring(self.size, unsigned_value)
        except Exception as e:
            raise Exception('Exception caught in unsigned_logic_vector.__init__(): ' + str(e))



    def __str__(self): return '0d' + str(self.unsigned_value) + ' = 0b' + self.binary_value + ' (' + str(self.size) + ' bits)'
    
    
    
    def set_value(self, value):
        if ( isinstance(value, str) ):
            if ( len(value) != self.size ): raise Exception('ERROR: unsigned_logic_vector.set_value(): string argument size error')
            self.binary_value = value
            self.unsigned_value = binstring_to_unsigned(value)
        elif ( isinstance(value, int) ):
            if ( value < 0 ): raise Exception('ERROR: unsigned_logic_value.set_value(): argument value error: value shall be an unsigned int')
            if ( value >= 2**self.size ): raise Exception('ERROR: unsigned_logic_value.set_value(): argument value error: value too large')
            self.unsigned_value = value
            self.binary_value = signed_to_binstring(self.size, value)
        else: raise Exception('ERROR: unsigned_logic_value argument type error: value shall be integer or string')



    def __add__(self, other):
        # check other type
        if ( not isinstance(other, unsigned_logic_vector) ): raise Exception('ERROR: unsigned_logic_vector.__add__(): argument type error: other shall be an unsigned_logic_vector')
        ret = unsigned_logic_vector(self.size, (self.unsigned_value + other.unsigned_value) & (2**self.size-1))
        return ret



    def __sub__(self, other):
        # check other type
        if ( not isinstance(other, unsigned_logic_vector) ): raise Exception('ERROR: unsigned_logic_vector.__add__(): argument type error: other shall be an unsigned_logic_vector')
        ret = unsigned_logic_vector(self.size, (self.unsigned_value - other.unsigned_value) & (2**self.size-1))
        return ret
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
class signed_logic_vector(logic_vector):

    def __init__(self, size = 0, signed_value = 0):

        # check size
        if ( size < 0 ): raise Exception('ERROR: unsigned_logic_vector.__init__(): argument value error: size shall not be negative')
        self.size = size

        # check signed_value
        if ( not isinstance(signed_value, int) ): raise Exception('ERROR: signed_logic_vector.__init__(): argument type error: signed_value shall be int')
        self.signed_value = signed_value

        # reset binary_value
        try:
            self.binary_value = signed_to_binstring(self.size, signed_value)
        except Exception as e:
            raise Exception('Exception caught in signed_logic_vector.__init__(): ' + str(e))



    def __str__(self): return '0d' + str(self.signed_value) + ' = 0b' + self.binary_value + ' (' + str(self.size) + ' bits)'
    
    
    
    def set_value(self, value):
        if ( isinstance(value, str) ):
            if ( len(value) != self.size ): raise Exception('ERROR: signed_logic_vector.set_value(): string argument size error')
            self.binary_value = value
            self.unsigned_value = binstring_to_signed(value)
        elif ( isinstance(value, int) ):
            if ( value >= 2**(self.size-1) or value < -1*2**(self.size-1) ): raise Exception('ERROR: signed_logic_value.set_value(): argument value error: value out of range')
            self.signed_value = value
            self.binary_value = signed_to_binstring(self.size, value)
        else: raise Exception('ERROR: signed_logic_value argument type error: value shall be integer or string')        



    def __add__(self, other):
        # check other type
        if ( not isinstance(other, signed_logic_vector) ): raise Exception('ERROR: signed_logic_vector.__add__(): argument type error: other shall be an signed_logic_vector')
        ret_size = self.size
        ret_signed_value = self.signed_value + other.signed_value
        if ( ret_signed_value >= 0 ): ret_signed_value = ret_signed_value & (2**self.size-1)
        else: ret_signed_value = -1 * (2**self.size - ((-1 * ret_signed_value) & (2**self.size-1)))
        ret = signed_logic_vector(ret_size, ret_signed_value)
        return ret



    def __sub__(self, other):
        # check other type
        if ( not isinstance(other, signed_logic_vector) ): raise Exception('ERROR: signed_logic_vector.__sub__(): argument type error: other shall be an signed_logic_vector')
        ret_size = self.size
        ret_signed_value = self.signed_value - other.signed_value
        if ( ret_signed_value >= 0 ): ret_signed_value = ret_signed_value & (2**self.size-1)
        else: ret_signed_value = -1 * (2**self.size - ((-1 * ret_signed_value) & (2**self.size-1)))
        ret = signed_logic_vector(ret_size, ret_signed_value)
        return ret
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------
#---------------------------------------------------------------------------------------------------