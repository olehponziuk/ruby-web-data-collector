require_relative "app_error"
require_relative "pipeline"

class PipelineDsl
  def self.load_file(path)
    raise AppError, "file not found: #{path}" unless File.file?(path)

    @pipeline = nil
    load(File.expand_path(path))
    @pipeline || raise(AppError, "no pipeline in file #{path}")
  rescue SyntaxError, NameError, ArgumentError => e
    raise AppError, "DSL file error: #{e.message}"
  end

  def self.build(name, &block)
    @pipeline = Pipeline.new(name: name, fields: {}, filters: [])
    new(@pipeline).instance_exec(&block)
    @pipeline
  end

  def initialize(pipeline)
    @pipeline = pipeline
  end

  def source(url)
    @pipeline.source = url
  end

  def extract(item, &block)
    @pipeline.item = item
    instance_exec(&block)
  end

  def field(name, selector:, attribute: nil)
    @pipeline.fields[name] = { selector: selector, attribute: attribute }
  end

  def filter(field, &condition)
    @pipeline.filters << [field, condition]
  end

  def save_to(adapter, table:, path: "data/items.sqlite3")
    @pipeline.database = { adapter: adapter, table: table, path: path }
  end

  def export(format, path:)
    @pipeline.output = { format: format, path: path }
  end
end

def pipeline(name, &block)
  PipelineDsl.build(name, &block)
end
