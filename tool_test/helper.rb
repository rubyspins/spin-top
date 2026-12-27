# frozen_string_literal: true

$LOAD_PATH.unshift(File.expand_path("../tool", __dir__))
require "minitest/autorun"
require "stringio"
require "tmpdir"
require "spin_top_tool/command"

# A Spinel that writes down how it was called.
module FakeSpinel
  def with_spinel
    Dir.mktmpdir do |dir|
      FileUtils.mkdir_p(File.join(dir, "bin"))
      File.write(File.join(dir, "bin/spinel"), "#!/bin/sh\nprintf '%s\\n' \"$@\" > '#{dir}/called'\n")
      File.chmod(0o755, File.join(dir, "bin/spinel"))
      yield File.realpath(dir)
    end
  end
end
