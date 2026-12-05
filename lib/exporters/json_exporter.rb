require "fileutils"
require "json"
require_relative "../app_error"

class JsonExporter
  def export(items, path)
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, JSON.pretty_generate(items.to_records))
  rescue SystemCallError => e
    raise AppError, "export error: #{e.message}"
  end
end
