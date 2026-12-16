///|
/// Firestore unchanged_names bloom filters. The hash positions are the
/// protobuf-specified MD5/double-hash encoding; sizing is emulator-local and
/// fixed at ten bits per entry with seven hashes.

///|
let md5_shift : Array[Int32] = [
  7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 7, 12, 17, 22, 5, 9, 14, 20, 5, 9,
  14, 20, 5, 9, 14, 20, 5, 9, 14, 20, 4, 11, 16, 23, 4, 11, 16, 23, 4, 11, 16, 23,
  4, 11, 16, 23, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21, 6, 10, 15, 21,
]

///|
let md5_constant : Array[UInt32] = [
  0xd76aa478U, 0xe8c7b756U, 0x242070dbU, 0xc1bdceeeU, 0xf57c0fafU, 0x4787c62aU, 0xa8304613U,
  0xfd469501U, 0x698098d8U, 0x8b44f7afU, 0xffff5bb1U, 0x895cd7beU, 0x6b901122U, 0xfd987193U,
  0xa679438eU, 0x49b40821U, 0xf61e2562U, 0xc040b340U, 0x265e5a51U, 0xe9b6c7aaU, 0xd62f105dU,
  0x02441453U, 0xd8a1e681U, 0xe7d3fbc8U, 0x21e1cde6U, 0xc33707d6U, 0xf4d50d87U, 0x455a14edU,
  0xa9e3e905U, 0xfcefa3f8U, 0x676f02d9U, 0x8d2a4c8aU, 0xfffa3942U, 0x8771f681U, 0x6d9d6122U,
  0xfde5380cU, 0xa4beea44U, 0x4bdecfa9U, 0xf6bb4b60U, 0xbebfbc70U, 0x289b7ec6U, 0xeaa127faU,
  0xd4ef3085U, 0x04881d05U, 0xd9d4d039U, 0xe6db99e5U, 0x1fa27cf8U, 0xc4ac5665U, 0xf4292244U,
  0x432aff97U, 0xab9423a7U, 0xfc93a039U, 0x655b59c3U, 0x8f0ccc92U, 0xffeff47dU, 0x85845dd1U,
  0x6fa87e4fU, 0xfe2ce6e0U, 0xa3014314U, 0x4e0811a1U, 0xf7537e82U, 0xbd3af235U, 0x2ad7d2bbU,
  0xeb86d391U,
]

///|
fn uint32_rotate_left(value : UInt32, amount : Int32) -> UInt32 {
  (value << amount) | (value >> (32 - amount))
}

///|
fn md5_digest(data : Bytes) -> Bytes {
  let input_length = data.length()
  let padding_length = (55 - input_length % 64 + 64) % 64
  let padded_input = @buffer.Buffer()
  padded_input.write_bytesview(data[:])
  padded_input.write_byte(b'\x80')
  for _ in 0..<padding_length {
    padded_input.write_byte(b'\x00')
  }
  let bit_length = input_length.to_uint64() * 8UL
  for i in 0..<8 {
    padded_input.write_byte(((bit_length >> (i * 8)) & 0xffUL).to_byte())
  }
  let padded = padded_input.to_bytes()
  let mut a0 = 0x67452301U
  let mut b0 = 0xefcdab89U
  let mut c0 = 0x98badcfeU
  let mut d0 = 0x10325476U
  for chunk in 0..<(padded.length() / 64) {
    let base = chunk * 64
    let words : Array[UInt32] = []
    for word in 0..<16 {
      let offset = base + word * 4
      let mut value = 0U
      for byte_index in 0..<4 {
        value = value |
          (
            padded[offset + byte_index].to_int().reinterpret_as_uint() <<
            (byte_index * 8)
          )
      }
      words.push(value)
    }
    let mut a = a0
    let mut b = b0
    let mut c = c0
    let mut d = d0
    for round in 0..<64 {
      let mut mixer = 0U
      let mut word_index = 0
      if round < 16 {
        mixer = (b & c) | ((b ^ 0xffffffffU) & d)
        word_index = round
      } else if round < 32 {
        mixer = (d & b) | ((d ^ 0xffffffffU) & c)
        word_index = (5 * round + 1) % 16
      } else if round < 48 {
        mixer = b ^ c ^ d
        word_index = (3 * round + 5) % 16
      } else {
        mixer = c ^ (b | (d ^ 0xffffffffU))
        word_index = 7 * round % 16
      }
      mixer = mixer + a + md5_constant[round] + words[word_index]
      a = d
      d = c
      c = b
      b = b + uint32_rotate_left(mixer, md5_shift[round])
    }
    a0 = a0 + a
    b0 = b0 + b
    c0 = c0 + c
    d0 = d0 + d
  }
  let digest = @buffer.Buffer()
  digest.write_uint_le(a0)
  digest.write_uint_le(b0)
  digest.write_uint_le(c0)
  digest.write_uint_le(d0)
  digest.to_bytes()
}

///|
fn read_uint64_le(data : Bytes, offset : Int32) -> UInt64 {
  let mut value = 0UL
  for i in 0..<8 {
    value = value | (data[offset + i].to_int().to_uint64() << (i * 8))
  }
  value
}

///|
fn bloom_hash_indexes(
  name : String,
  bit_count : Int32,
  hash_count : Int32,
) -> Array[Int32] {
  let digest = md5_digest(@utf8.encode(name))
  let first = read_uint64_le(digest, 0)
  let second = read_uint64_le(digest, 8)
  let indexes : Array[Int32] = []
  for hash_index in 0..<hash_count {
    let hash = first + hash_index.to_uint64() * second
    indexes.push((hash % bit_count.to_uint64()).to_int())
  }
  indexes
}

///|
pub fn bloom_filter_might_contain(
  filter : @firestore.BloomFilter,
  name : String,
) -> Bool {
  match filter.bits {
    Some(bits) => {
      let bit_count = bits.bitmap.length() * 8 - bits.padding
      if bit_count <= 0 || filter.hash_count <= 0 {
        return false
      }
      for index in bloom_hash_indexes(name, bit_count, filter.hash_count) {
        let byte = bits.bitmap[index / 8].to_int()
        if (byte & (1 << (index % 8))) == 0 {
          return false
        }
      }
      true
    }
    None => false
  }
}

///|
fn unchanged_names_bloom_filter(
  names : Array[String],
) -> @firestore.BloomFilter {
  let filter : @firestore.BloomFilter = Default::default()
  if names.length() == 0 {
    let bits : @firestore.BitSequence = Default::default()
    filter.bits = Some(bits)
    filter.hash_count = 0
    return filter
  }
  let bit_count = if names.length() * 10 < 64 {
    64
  } else {
    names.length() * 10
  }
  let byte_count = (bit_count + 7) / 8
  let bitmap = Array::make(byte_count, b'\x00')
  filter.hash_count = 7
  for name in names {
    for index in bloom_hash_indexes(name, bit_count, filter.hash_count) {
      let byte_index = index / 8
      bitmap[byte_index] = (bitmap[byte_index].to_int() | (1 << (index % 8))).to_byte()
    }
  }
  let encoded = @buffer.Buffer()
  for byte in bitmap {
    encoded.write_byte(byte)
  }
  let bits : @firestore.BitSequence = Default::default()
  bits.bitmap = encoded.to_bytes()
  bits.padding = byte_count * 8 - bit_count
  filter.bits = Some(bits)
  filter
}
