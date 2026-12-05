require "fileutils"
require "json"
require "logger"
require "webrick"
require_relative "lib/engine"
require_relative "lib/pipeline_dsl"
require_relative "lib/settings"

FileUtils.mkdir_p("logs")
settings = Settings.new("config/settings.yml")
logger = Logger.new("logs/app.log", level: settings.log_level)
engine = Engine.new(logger, settings.timeout)

routes = {
  "POST /run" => -> { engine.run(settings.pipeline) },
  "GET /items" => -> { DatabaseConnector.new(settings.database[:path], settings.database[:table]).all.to_records },
  "POST /dsl/run" => -> { engine.run(PipelineDsl.load_file("dsl/products_pipeline.rb")) },
  "GET /dsl/items" => lambda {
    database = PipelineDsl.load_file("dsl/products_pipeline.rb").database
    DatabaseConnector.new(database[:path], database[:table]).all.to_records
  },
  "GET /logs" => -> { File.readlines("logs/app.log", chomp: true).grep(/\A[A-Z], \[/).last(20) }
}

server = WEBrick::HTTPServer.new(Port: 5004, AccessLog: [])
server.mount_proc("/") do |request, response|
  response["Access-Control-Allow-Origin"] = "*"
  response.content_type = "application/json; charset=utf-8"
  action = routes["#{request.request_method} #{request.path}"]
  response.status = action ? 200 : 404
  response.body = JSON.pretty_generate(action ? action.call : { error: "not found" })
rescue StandardError => e
  logger.error(e.full_message(highlight: false))
  response.status = 500
  response.body = JSON.pretty_generate({ error: e.message })
end
trap("TERM") { server.shutdown }
server.start
