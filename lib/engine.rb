require_relative "database_connector"
require_relative "exporters/json_exporter"
require_relative "pipeline_validator"
require_relative "simple_website_parser"

class Engine
  def initialize(logger, timeout)
    @logger = logger
    @timeout = timeout
  end

  def run(pipeline)
    @logger.info("Start: #{pipeline.name}, source: #{pipeline.source}")
    PipelineValidator.check(pipeline)

    items = step("parsing") { SimpleWebsiteParser.new(@logger, timeout: @timeout).parse(pipeline.source, pipeline.item, pipeline.fields) }
    @logger.info("Received items: #{items.size}")

    selected = step("filtering") { filter(items, pipeline.filters).sort_by_price }
    added, total = step("saving") { save(selected, pipeline.database) }
    @logger.info("Saved items: #{selected.size}, new: #{added}")

    step("export") { JsonExporter.new.export(selected, pipeline.output[:path]) }
    @logger.info("Finished: #{pipeline.name}")

    { received: items.size, selected: selected.size, added: added, total: total, file: pipeline.output[:path] }
  end

  private

  def step(name)
    yield
  rescue StandardError => e
    @logger.error(e.full_message(highlight: false))
    raise AppError, "step #{name}: #{e.message}"
  end

  def filter(items, filters)
    filters.each do |field, condition|
      items = items.filter_by { |item| condition.call(item.public_send(field)) }
    end
    items
  end

  def save(items, database)
    connector = DatabaseConnector.new(database[:path], database[:table])
    [connector.save(items), connector.count]
  end
end
