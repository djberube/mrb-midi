class MidiReader
  private

  def read_sysex_event
    type = read_byte
    length = read_vlq
    data = read_bytes(length)
    { type: type == 0xF0 ? :sysex : :sysex_continuation, data: data }
  end
end
