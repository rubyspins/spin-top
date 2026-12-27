# frozen_string_literal: true

module SpinTop
  # The C in native/. Only the spin-top command builds it.
  module Native
    ffi_source <<~C
      #include <stdint.h>
      extern int st_open(const char *title, int width, int height);
      extern void st_run(void (*frame)(int, int, int));
      extern int st_sprite(int id, int width, int height, const int64_t *pixels);
      extern int st_mesh(int id, const int64_t *vertices, int count);
      extern void st_draw(const int64_t *list, int size);
      extern void st_sound(int wave, int from, int to, int ms, int volume, int delay);
      extern const char *st_error(void);
    C
    ffi_callback :st_frame, %i[int int int], :void
    ffi_func :st_open, %i[str int int], :int
    ffi_func :st_run, %i[st_frame], :void
    ffi_func :st_sprite, %i[int int int int_array], :int
    ffi_func :st_mesh, %i[int int_array int], :int
    ffi_func :st_draw, %i[int_array int], :void
    ffi_func :st_sound, %i[int int int int int int], :void
    ffi_func :st_error, [], :str
  end

  # The window, drawn and heard through Native.
  module Host
    @sprites = 0
    @meshes = 0

    def self.run(play, title)
      @play = play
      check(Native.st_open(title, play.screen.width, play.screen.height))
      Native.st_run(method(:frame))
    end

    # C calls this for each frame shown.
    def self.frame(steps, held, pressed)
      @play.frame(steps, held, pressed)
      send_sprites
      send_meshes
      send_sounds
      Native.st_draw(@play.screen.list, @play.screen.size)
    end

    def self.send_sprites
      while @sprites < Sprite.all.length
        sprite = Sprite.all[@sprites]
        check(Native.st_sprite(sprite.id, sprite.width, sprite.height, sprite.pixels))
        @sprites += 1
      end
    end

    def self.send_meshes
      while @meshes < Mesh.all.length
        mesh = Mesh.all[@meshes]
        check(Native.st_mesh(mesh.id, mesh.vertices, mesh.vertices.length / Mesh::VERTEX))
        @meshes += 1
      end
    end

    def self.send_sounds
      queue = Sound.queue
      return if queue.empty?

      index = 0
      while index < queue.length
        Native.st_sound(queue[index], queue[index + 1], queue[index + 2], queue[index + 3], queue[index + 4], queue[index + 5])
        index += Sound::FIELDS
      end
      queue.clear
    end

    def self.check(done)
      raise "SpinTop: #{Native.st_error}" if done == 0
    end
  end
end
