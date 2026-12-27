# frozen_string_literal: true

module SpinTopTool
  # What a model file holds, whatever its format: triangles of points, a color for each, and where the points are in each pose.
  # Clips are [name, first pose, steps, milliseconds], as in lib/spin_top/model.rb.
  Shape = Struct.new(:triangles, :colors, :poses, :clips, :warnings) do
    def initialize = super([], [], [], [], [])

    # The text that SpinTop::Model reads. Points that stay together in every pose are one point.
    def to_s
      places = poses.map { |pose| pose.map { |point| point.map { |number| (number * 1000).round } } }
      columns = places.first.each_index.map { |point| places.map { |pose| pose[point] } }
      kept = columns.uniq
      numbers = kept.each_with_index.to_h
      faces = triangles.zip(colors).group_by(&:last).map do |color, pairs|
        "color #{format("%06x", color)}\nface #{pairs.flat_map(&:first).map { |point| numbers.fetch(columns[point]) }.join(" ")}\n"
      end
      [*faces, *clips.map { |clip| "clip #{clip.join(" ")}\n" },
       *poses.each_index.map { |pose| "pose #{kept.map { |column| column[pose].join(" ") }.join(" ")}\n" }].join
    end
  end
end
