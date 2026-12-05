require "mechanize"
require_relative "app_error"
require_relative "item_collection"

class SimpleWebsiteParser
  def initialize(logger, timeout: 15)
    @logger = logger
    @agent = Mechanize.new
    @agent.open_timeout = timeout
    @agent.read_timeout = timeout
  end

  def parse(url, item_selector, fields)
    page = @agent.get(url)
    raise AppError, "#{url} is not an HTML page" unless page.is_a?(Mechanize::Page)

    collection = ItemCollection.new
    page.search(item_selector).each { |card| add_item(collection, card, fields, page.uri) }
    @logger.warn("No data on page #{url}") if collection.empty?
    collection
  rescue Mechanize::Error, Net::HTTP::Persistent::Error, Net::OpenTimeout, Net::ReadTimeout, SocketError, SystemCallError => e
    raise AppError, "network error: #{e.message}"
  end

  private

  def add_item(collection, card, fields, page_uri)
    values = fields.to_h { |name, options| [name, read(card, options)] }
    if values[:name].nil? || values[:url].nil?
      @logger.warn("Skipped element without name or url")
      return
    end

    values[:url] = URI.join(page_uri, values[:url]).to_s
    values[:price] = values[:price].to_s[/\d+(\.\d+)?/]&.to_f
    collection.add(Item.new(**values))
  end

  def read(card, options)
    node = card.at_css(options[:selector])
    return if node.nil?

    text = options[:attribute] ? node[options[:attribute]] : node.text
    text&.strip
  end
end
