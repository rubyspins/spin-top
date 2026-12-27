# frozen_string_literal: true

require "optparse"
require_relative "android"
require_relative "desktop"
require_relative "ios"
require_relative "model"
require_relative "switch"
require_relative "web"

module SpinTopTool
  ROOT = File.expand_path("../..", __dir__)

  # The command `spin-top`.
  class Command
    USAGE = <<~TEXT
      Usage: spin-top COMMAND [options] FILE

        run      build the game for this computer, and play it
        build    build the game for this computer
        web      build a web page
        switch   build a homebrew program for Nintendo Switch
        ios      build an app for the iOS simulator
        android  build an APK for Android phones
        model    write a model, an .obj, .gltf or .glb file, as Ruby
    TEXT
    TARGETS = { "run" => Desktop, "build" => Desktop, "web" => Web, "switch" => Switch, "ios" => Ios,
                "android" => Android }.freeze

    def initialize(out: $stdout, err: $stderr)
      @out = out
      @err = err
      @env = {}
    end

    # Answers the exit status.
    def run(arguments)
      name, program = parser.parse(arguments)
      return model(program) if name == "model" && program

      target = TARGETS[name]
      return usage unless target && program

      output = target.new(program).build
      return system(@env, [output, output]) ? 0 : 1 if name == "run"

      @out.puts output
      0
    rescue Error, OptionParser::ParseError => e
      @err.puts "spin-top: #{e.message}"
      1
    end

    private

    def model(path)
      model = Model.new(path)
      output = model.build
      model.warnings.each { |warning| @err.puts "spin-top: #{warning}" }
      @out.puts output
      0
    end

    def parser
      OptionParser.new(USAGE) do |options|
        options.on("--frames COUNT", Integer, "with run: end after so many frames, and say how long they took") do |count|
          @env.update("SPIN_TOP_FRAMES" => count.to_s, "SPIN_TOP_STATS" => "1")
        end
        options.on("--shot FILE", "with run and --frames: save the last frame as a BMP file") { |file| @env["SPIN_TOP_SHOT"] = file }
      end
    end

    def usage
      @err.puts parser.help
      2
    end
  end
end
