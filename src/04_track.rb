class MidiReader
  private

  def read_track
    id = read_bytes(4)
    raise "Expected MTrk, got #{id.inspect}" unless id == "MTrk"
    length = read_uint32
    end_pos = @pos + length

    events = []
    running_status = nil

    while @pos < end_pos
      delta = read_vlq
      event = read_event(running_status)
      running_status = event[:running_status] if event.key?(:running_status)
      event.delete(:running_status)
      event[:delta] = delta
      events << event
    end

    { events: events }
  end

  def read_event(running_status)
    status = @data[@pos].ord

    if status == 0xFF
      read_meta_event
    elsif status == 0xF0 || status == 0xF7
      read_sysex_event
    elsif status >= 0x80
      @pos += 1
      running_status = status
      read_channel_event(status)
    else
      # Running status: reuse previous status byte, don't advance pos
      raise "No running status available" unless running_status
      event = read_channel_event(running_status)
      event[:running_status] = running_status
      event
    end
  end
end
