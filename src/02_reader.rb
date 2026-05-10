class MidiReader
  def initialize(data)
    @data = data
    @pos = 0
  end

  def self.parse(data)
    new(data).parse
  end

  def parse
    header = read_header
    tracks = []
    header[:track_count].times do
      tracks << read_track
    end
    { header: header, tracks: tracks }
  end

  private

  def read_bytes(n)
    bytes = @data[@pos, n]
    @pos += n
    bytes
  end

  def read_uint32
    b = read_bytes(4)
    (b[0].ord << 24) | (b[1].ord << 16) | (b[2].ord << 8) | b[3].ord
  end

  def read_uint16
    b = read_bytes(2)
    (b[0].ord << 8) | b[1].ord
  end

  def read_byte
    b = @data[@pos].ord
    @pos += 1
    b
  end

  def read_vlq
    value = 0
    loop do
      b = read_byte
      value = (value << 7) | (b & 0x7F)
      break if (b & 0x80) == 0
    end
    value
  end
end
