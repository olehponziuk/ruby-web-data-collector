require "yaml"
require_relative "app_error"
require_relative "pipeline"

class Settings
  REQUIRED = [
    %w[application name], %w[application log_level],
    %w[source url], %w[source timeout], %w[source item], %w[source fields],
    %w[database adapter], %w[database path], %w[database table],
    %w[output format], %w[output path]
  ].freeze

  def initialize(path)
    raise AppError, "file not found: #{path}" unless File.file?(path)

    @data = YAML.load_file(path, symbolize_names: true)
    missing = REQUIRED.reject { |section, key| @data.is_a?(Hash) && @data.dig(section.to_sym, key.to_sym) }
    raise AppError, "missing settings: #{missing.map { |keys| keys.join('.') }.join(', ')}" if missing.any?
  rescue Psych::SyntaxError => e
    raise AppError, "invalid YAML: #{e.message}"
  end

  def log_level
    @data[:application][:log_level]
  end

  def timeout
    @data[:source][:timeout]
  end

  def database
    @data[:database]
  end

  def pipeline
    min_price = @data.dig(:filter, :min_price).to_f
    Pipeline.new(
      name: @data[:application][:name],
      source: @data[:source][:url],
      item: @data[:source][:item],
      fields: @data[:source][:fields],
      filters: [[:price, ->(value) { value.to_f >= min_price }]],
      database: database,
      output: @data[:output]
    )
  end
end
