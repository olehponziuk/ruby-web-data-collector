require "nokogiri"
require "uri"
require_relative "app_error"
require_relative "item"

module PipelineValidator
  def self.check(pipeline)
    errors = []
    errors << "invalid source url" unless pipeline.source.to_s.match?(%r{\Ahttps?://\S+\z})
    errors << "invalid item selector" unless selector?(pipeline.item)
    errors << "no fields defined" if pipeline.fields.empty?
    errors << "fields name and url are required" unless %i[name url].all? { |name| pipeline.fields.key?(name) }
    pipeline.fields.each do |name, options|
      errors << "unknown field #{name}" unless Item::FIELDS.include?(name)
      errors << "invalid selector of field #{name}" unless selector?(options[:selector])
    end
    pipeline.filters.each { |name, _| errors << "unknown filter field #{name}" unless Item::FIELDS.include?(name) }
    errors << "unsupported storage" unless pipeline.database&.fetch(:adapter).to_s == "sqlite"
    errors << "invalid table name" unless pipeline.database&.fetch(:table).to_s.match?(/\A[a-z_]+\z/)
    errors << "unsupported export format" unless pipeline.output&.fetch(:format).to_s == "json"
    errors << "invalid file path" unless pipeline.output&.fetch(:path).to_s.end_with?(".json")
    raise AppError, "#{pipeline.name}: #{errors.join(', ')}" if errors.any?
  end

  def self.selector?(selector)
    return false if selector.to_s.empty?

    Nokogiri::CSS.xpath_for(selector)
    true
  rescue Nokogiri::CSS::SyntaxError
    false
  end
end
