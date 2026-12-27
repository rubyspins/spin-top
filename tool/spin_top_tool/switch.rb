# frozen_string_literal: true

require "digest"
require "shellwords"
require_relative "build_lines"
require_relative "target"

module SpinTopTool
  # A homebrew program for Nintendo Switch, compiled with devkitPro in a Podman container.
  # Spinel's runtime is compiled once, and kept until its flags or its sources change.
  class Switch < Target
    IMAGE = "docker.io/devkitpro/devkita64:latest"
    KIT = "/opt/devkitpro"
    PORTS = "#{KIT}/portlibs/switch"
    ARCH = %w[-march=armv8-a+crc+crypto -mtune=cortex-a57 -mtp=soft -fPIE -ftls-model=local-exec].freeze
    # lib/newlib is sized for small boards. A console has the memory of a computer.
    SIZES = %w[-DSP_GC_STACK_MAX=65536 -DSP_GC_REMEMBERED_MAX=65536 -DSP_GC_PINNED_MAX=16384 -DSP_GC_THRESHOLD_INIT=1048576
               -DSP_GC_MARK_STACK_MAX=65536 -DSP_EXC_STACK_MAX=1024 -DSP_CATCH_STACK_MAX=1024 -DSP_POOL_DEFAULT_MAX=65536
               -DSP_POLYARR_POOL_MAX=4096].freeze
    DEFINES = %w[-D__SWITCH__ -DSPIN_TOP_SDL2 -w -O2 -ffunction-sections -fdata-sections].freeze
    LIBRARIES = %w[-lSDL2 -lGLESv2 -lEGL -lglapi -ldrm_nouveau -lstdc++ -lnx -lpthread -lm].freeze

    def output = File.join(directory, "#{name}.nro")

    def build
      FileUtils.mkdir_p(objects)
      lines = BuildLines.new(Shell.read(@spinel.binary, "--cc=#{compiler}", *@spinel.flags, @program, "--print-build"))
      Shell.run(@spinel.binary, "--cc=#{compiler}", *@spinel.flags, @program, "-c", "--no-line-map", "-o", source)
      File.write(makefile, rules(lines))
      Shell.run(*container, "make", "-s", "-j6", "-f", makefile)
      output
    end

    private

    def source = File.join(directory, "game.c")
    def makefile = File.join(directory, "Makefile")

    # Spinel asks the compiler about its C library, so it gets one that runs in the container.
    def compiler
      @compiler ||= File.join(directory, "gcc").tap do |path|
        FileUtils.mkdir_p(directory)
        File.write(path, "#!/bin/sh\nexec #{container.shelljoin} #{KIT}/devkitA64/bin/aarch64-none-elf-gcc \"$@\"\n")
        File.chmod(0o755, path)
      end
    end

    def parent = File.dirname(directory)
    def kept = File.join(parent, "runtime")

    # The container sees these folders under their own names, and only the build is written to.
    def container
      FileUtils.mkdir_p(kept)
      ["podman", "run", "--rm", "-i", "-v", "#{parent}:#{parent}",
       *[@spinel.root, ROOT, File.dirname(@program)].uniq.flat_map { |path| ["-v", "#{path}:#{path}:ro"] },
       "-w", directory, IMAGE]
    end

    def runtime = Dir[File.join(@spinel.root, "lib/*.c"), File.join(@spinel.root, "lib/regexp/*.c")].sort

    # Each file of C, and the object made of it.
    def made(lines, flags)
      own = [source, *NATIVE.map { |file| File.join(ROOT, "native/#{file}.c") }, *lines.objects.map { |file| file.sub(/\.o\z/, ".c") }]
      sum = Digest::SHA256.hexdigest([flags, *Dir[File.join(@spinel.root, "lib/**/*.{c,h,inc}")].sort.map { |file| File.binread(file) }].join)
      folder = File.join(kept, sum[0, 16])
      FileUtils.mkdir_p(folder)
      own.to_h { |file| [file, File.join(objects, object(file))] }.merge(runtime.to_h { |file| [file, File.join(folder, object(file))] })
    end

    def object(file) = "#{file.delete_prefix("/").tr("/", "_").delete_suffix(".c")}.o"

    def rules(lines)
      flags = [*ARCH, *DEFINES, *SIZES, *lines.flags, "-I#{@spinel.root}/lib/regexp/shim",
               *lines.includes.map { |path| "-I#{path}" }, "-isystem", "#{KIT}/libnx/include", "-I#{PORTS}/include"].shelljoin
      made = made(lines, flags)
      last = File.join(objects, "last.o")
      <<~MAKE
        CC = #{KIT}/devkitA64/bin/aarch64-none-elf-gcc
        #{name}.nro: #{name}.elf
        \t#{KIT}/tools/bin/nacptool --create #{name.capitalize} "SpinTop" 0.1.0 #{name}.nacp
        \t#{KIT}/tools/bin/elf2nro $< $@ --icon=#{KIT}/libnx/default_icon.jpg --nacp=#{name}.nacp
        #{name}.elf: #{[*made.values, last].join(" ")}
        \t$(CC) -specs=#{KIT}/libnx/switch.specs #{ARCH.join(" ")} -Wl,--gc-sections -L#{PORTS}/lib -L#{KIT}/libnx/lib #{made.values.join(" ")} #{LIBRARIES.join(" ")} #{last} -lc -o $@
        #{[*made, [File.join(@spinel.root, "lib/newlib/sp_newlib.c"), last]].map { |file, object| "#{object}: #{file}\n\t$(CC) #{flags} -c $< -o $@" }.join("\n")}
        #{NATIVE.map { |file| made.fetch(File.join(ROOT, "native/#{file}.c")) }.join(" ")}: #{Dir[File.join(ROOT, "native/*.h")].join(" ")}
      MAKE
    end
  end
end
