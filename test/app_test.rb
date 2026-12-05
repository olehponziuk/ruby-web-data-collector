require "logger"
require "minitest/autorun"
require "tmpdir"
require "webrick"
require_relative "../lib/engine"
require_relative "../lib/pipeline_dsl"
require_relative "../lib/settings"

class AppTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  URL = "file://#{ROOT}/site/index.html"

  def settings
    Settings.new("#{ROOT}/config/settings.yml")
  end

  def parse
    pipeline = settings.pipeline
    SimpleWebsiteParser.new(Logger.new(nil)).parse(URL, pipeline.item, pipeline.fields)
  end

  def test_collection
    items = ItemCollection.new([Item.new(name: "B", url: "b", price: 2), Item.new(name: "A", url: "a", price: 1)])
    assert_equal %w[A B], items.sort_by_price.map(&:name)
    assert_equal 1, items.filter_by { |item| item.price > 1 }.size
    assert_equal "B", items.find { |item| item.url == "b" }.name
    assert_raises(ArgumentError) { items.add("text") }
    assert_empty ItemCollection.new.to_records
  end

  def test_parser
    items = parse
    assert_equal 7, items.size
    assert_equal 104_999.0, items.first.price
    assert_nil items.find { |item| item.name == "NVIDIA B200" }.price
  end

  def test_network_error
    assert_raises(AppError) { SimpleWebsiteParser.new(Logger.new(nil)).parse("http://localhost:1/", ".product", {}) }
  end

  def test_database_has_no_duplicates
    Dir.mktmpdir do |dir|
      database = DatabaseConnector.new("#{dir}/test.sqlite3", "items")
      assert_equal 7, database.save(parse)
      assert_equal 0, database.save(parse)
      assert_equal 7, database.all.size
    end
  end

  def test_dsl_file
    pipeline = PipelineDsl.load_file("#{ROOT}/dsl/products_pipeline.rb")
    assert_equal "Gaming GPUs", pipeline.name
    assert_equal Item::FIELDS, pipeline.fields.keys
    assert_equal "products", pipeline.database[:table]
    assert_equal "output/products.json", pipeline.output[:path]
    PipelineValidator.check(pipeline)
  end

  def test_invalid_dsl
    pipeline = PipelineDsl.build("bad") { export :xml, path: "" }
    error = assert_raises(AppError) { PipelineValidator.check(pipeline) }
    ["source", "item selector", "no fields", "storage", "format", "path"].each { |text| assert_includes error.message, text }
  end

  def test_dsl_full_cycle
    Dir.mktmpdir do |dir|
      server = WEBrick::HTTPServer.new(Port: 0, DocumentRoot: "#{ROOT}/site", AccessLog: [], Logger: WEBrick::Log.new(File::NULL))
      Thread.new { server.start }
      pipeline = PipelineDsl.load_file("#{ROOT}/dsl/products_pipeline.rb")
      pipeline.source = "http://localhost:#{server.config[:Port]}/"
      pipeline.database[:path] = "#{dir}/test.sqlite3"
      pipeline.output[:path] = "#{dir}/products.json"
      result = Engine.new(Logger.new(nil), 5).run(pipeline)
      assert_equal [7, 4, 4], result.values_at(:received, :selected, :added)
      assert_equal 4, JSON.parse(File.read("#{dir}/products.json")).size
    ensure
      server&.shutdown
    end
  end
end
