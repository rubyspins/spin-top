# frozen_string_literal: true

require_relative "cross"

module SpinTopTool
  # A homebrew program for Nintendo Switch, compiled with devkitPro in a Podman container.
  class Switch < Cross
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

    private

    # The container sees these folders under their own names, and only the build is written to.
    def shell
      ["podman", "run", "--rm", "-i", "-v", "#{parent}:#{parent}",
       *[@spinel.root, ROOT, File.dirname(@program)].uniq.flat_map { |path| ["-v", "#{path}:#{path}:ro"] },
       "-w", directory, IMAGE]
    end

    def cc = ["#{KIT}/devkitA64/bin/aarch64-none-elf-gcc"]
    def flags = [*ARCH, *DEFINES, *SIZES, "-isystem", "#{KIT}/libnx/include", "-I#{PORTS}/include"]
    def extra = [File.join(@spinel.root, "lib/newlib/sp_newlib.c")]

    # Spinel's stand-ins for what newlib leaves out go after the libraries, which may have the real ones.
    def link(made)
      last = made.values_at(*extra)
      <<~MAKE
        #{name}.nro: #{name}.elf
        \t#{KIT}/tools/bin/nacptool --create #{name.capitalize} "SpinTop" 0.1.0 #{name}.nacp
        \t#{KIT}/tools/bin/elf2nro $< $@ --icon=#{KIT}/libnx/default_icon.jpg --nacp=#{name}.nacp
        #{name}.elf: #{made.values.join(" ")}
        \t$(CC) -specs=#{KIT}/libnx/switch.specs #{ARCH.join(" ")} -Wl,--gc-sections -L#{PORTS}/lib -L#{KIT}/libnx/lib #{(made.values - last).join(" ")} #{LIBRARIES.join(" ")} #{last.join(" ")} -lc -o $@
      MAKE
    end
  end
end
