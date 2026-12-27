# frozen_string_literal: true

require "spin_top"

puts "version=#{SpinTop::VERSION}"
puts "init_count=#{SpinTop.init_count}"
puts "ascii=#{SpinTop.label("ruby")}"
puts "trimmed=#{SpinTop.label("  spinel  ")}"
puts "unicode=#{SpinTop.label("ルビー ruby")}"
puts "tags=#{SpinTop.join_tags(["ruby", "", "  ", "ルビー", nil, "native"])}"
puts "empty_tags=#{SpinTop.join_tags([])}"

begin
  SpinTop.label("   ")
  puts "blank_error=missed"
rescue ArgumentError => e
  puts "blank_error=#{e.message}"
end

begin
  SpinTop.label(nil)
  puts "nil_error=missed"
rescue ArgumentError => e
  puts "nil_error=#{e.message}"
end
