module OpenSCAD
  # seen holds the files already pulled in at the top level, so each is only
  # copied once. indented includes are inside a module and are always expanded
  def self.expand(filename, seen = {})
    lines = File.readlines(filename)
    old_dir = Dir.getwd

    Dir.chdir File.dirname(filename)
    lines = lines.flat_map do |line|
      # please note we do not implement `use` at all
      if line =~ /(include|use)\s*<(.*)>/
        path = File.expand_path($2)
        if line =~ /^(include|use)/
          next [] if seen[path]
          seen[path] = true
        end
        included = expand(path, seen)
        included << "\n" unless included.empty? || included.last.end_with?("\n")
        included
      else
        line
      end
    end

    Dir.chdir old_dir

    lines
  end

  def self.expand_openSCAD_file(source, destination)
    lines = OpenSCAD::expand(source)

    f = File.open(destination, 'w')
    f.write lines.join
  end
end
