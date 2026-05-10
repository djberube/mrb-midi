require_relative 'midi_reader'

pass = 0
fail_count = 0

Dir.glob(File.join(__dir__, 'music', '*.mid')).sort.each do |path|
  name = File.basename(path)
  begin
    data = File.read(path, mode: 'rb')
    midi = MidiReader.parse(data)
    h = midi[:header]
    tracks = midi[:tracks]
    total_events = tracks.sum { |t| t[:events].size }
    puts "OK  #{name} | fmt=#{h[:format]} tracks=#{h[:track_count]} events=#{total_events} timing=#{h[:timing].inspect}"
    pass += 1
  rescue => e
    puts "FAIL #{name} | #{e.class}: #{e.message}"
    fail_count += 1
  end
end

puts "\n#{pass} passed, #{fail_count} failed"
