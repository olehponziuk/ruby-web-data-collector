require "fileutils"
require "logger"
require_relative "lib/engine"
require_relative "lib/pipeline_dsl"
require_relative "lib/settings"

FileUtils.mkdir_p("logs")
logger = Logger.new("logs/app.log")

begin
  settings = Settings.new("config/settings.yml")
  logger.level = settings.log_level

  if ARGV[0] == "show"
    puts DatabaseConnector.new(settings.database[:path], settings.database[:table]).all.to_a
  else
    pipeline = ARGV[0] ? PipelineDsl.load_file(ARGV[0]) : settings.pipeline
    result = Engine.new(logger, settings.timeout).run(pipeline)
    puts pipeline.name
    puts "Received: #{result[:received]}"
    puts "After filter: #{result[:selected]}"
    puts "New in database: #{result[:added]}, total: #{result[:total]}"
    puts "File: #{result[:file]}"
  end
rescue StandardError => e
  logger.error(e.full_message(highlight: false))
  puts "Error: #{e.message}"
  exit 1
end
