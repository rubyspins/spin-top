# frozen_string_literal: true

require_relative "error"
require_relative "model/gltf"
require_relative "model/obj"

module SpinTopTool
  # Writes a model file as Ruby, so that a game carries it inside on every platform.
  class Model
    MARK = "# Made by spin-top model from "
    READERS = { ".obj" => Obj, ".gltf" => Gltf, ".glb" => Gltf }.freeze

    attr_reader :warnings

    def initialize(path)
      @path = path
      raise Error, "No such model: #{path}" unless File.file?(path)

      @reader = READERS[File.extname(path).downcase] || raise(Error, "spin-top reads .obj, .gltf and .glb models, not #{File.basename(path)}")
      @warnings = []
    end

    # hare.glb becomes hare.rb beside it, with the constant HARE.
    def build
      raise Error, "#{output} is not a model, so it stays as it is" if File.file?(output) && !File.read(output).include?(MARK)

      shape = @reader.new(@path).read
      raise Error, "#{@path} has no triangles" if shape.triangles.empty?

      @warnings = shape.warnings
      File.write(output, <<~RUBY)
        # frozen_string_literal: true

        #{MARK}#{File.basename(@path)}.
        require "spin_top"

        #{constant} = SpinTop::Model.new(<<MODEL)
        #{shape}MODEL
      RUBY
      output
    end

    private

    def name = File.basename(@path, ".*").gsub(/[^A-Za-z0-9]+/, "_").downcase
    def output = File.join(File.dirname(@path), "#{name}.rb")
    def constant = name.match?(/\A[a-z]/) ? name.upcase : "MODEL_#{name.upcase}"
  end
end
