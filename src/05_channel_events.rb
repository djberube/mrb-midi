class MidiReader
  private

  def read_channel_event(status)
    type = status & 0xF0
    channel = status & 0x0F
    param_count = CHANNEL_EVENT_SIZES[type] || 0

    data = []
    param_count.times { data << read_byte }

    case type
    when 0x80
      { type: :note_off, channel: channel, note: data[0], velocity: data[1] }
    when 0x90
      # Note On with velocity 0 is treated as Note Off by convention
      { type: data[1] == 0 ? :note_off : :note_on, channel: channel, note: data[0], velocity: data[1] }
    when 0xA0
      { type: :aftertouch, channel: channel, note: data[0], pressure: data[1] }
    when 0xB0
      { type: :control_change, channel: channel, controller: data[0], value: data[1] }
    when 0xC0
      { type: :program_change, channel: channel, program: data[0] }
    when 0xD0
      { type: :channel_pressure, channel: channel, pressure: data[0] }
    when 0xE0
      # Pitch bend: 14-bit signed value, LSB first
      { type: :pitch_bend, channel: channel, value: data[0] | (data[1] << 7) }
    else
      { type: :unknown_channel, status: status, data: data }
    end
  end
end
