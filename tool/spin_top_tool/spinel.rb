# frozen_string_literal: true

require_relative "shell"

module SpinTopTool
  # The Spinel compiler, from SPINEL_ROOT or PATH.
  class Spinel
    attr_reader :root

    def initialize(root: ENV["SPINEL_ROOT"], path: ENV.fetch("PATH", ""))
      @root = root ? File.expand_path(root) : root_on(path)
      raise Error, "No Spinel in #{@root}: set SPINEL_ROOT to a built checkout" unless File.executable?(binary)
    end

    def binary = File.join(@root, "bin/spinel")

    # Compiles a game. links are what goes to the linker, one word each.
    def compile(program, output, links, *options)
      Shell.run(binary, *flags, *options, program, "-o", output, *links.flat_map { |link| ["--link", link] })
    end

    def flags = ["--strict-require", "-D", "SPIN_TOP_NATIVE", "-I", File.join(ROOT, "lib")]

    private

    def root_on(path)
      directory = path.split(File::PATH_SEPARATOR).find { |dir| File.executable?(File.join(dir, "spinel")) }
      raise Error, "No spinel on PATH: set SPINEL_ROOT to a built checkout" unless directory

      File.expand_path("../..", File.realpath(File.join(directory, "spinel")))
    end
  end
end
