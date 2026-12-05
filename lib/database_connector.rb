require "fileutils"
require "sqlite3"
require_relative "app_error"
require_relative "item_collection"

class DatabaseConnector
  def initialize(path, table)
    FileUtils.mkdir_p(File.dirname(path))
    @table = table
    @db = SQLite3::Database.new(path)
    @db.execute("CREATE TABLE IF NOT EXISTS #{table} (url TEXT PRIMARY KEY, name TEXT, price REAL, category TEXT)")
  rescue SQLite3::Exception, SystemCallError => e
    raise AppError, "database error: #{e.message}"
  end

  def save(items)
    before = count
    items.each do |item|
      @db.execute("INSERT OR REPLACE INTO #{@table} (url, name, price, category) VALUES (?, ?, ?, ?)",
                  [item.url, item.name, item.price, item.category])
    end
    count - before
  rescue SQLite3::Exception => e
    raise AppError, "database error: #{e.message}"
  end

  def all
    rows = @db.execute("SELECT url, name, price, category FROM #{@table}")
    ItemCollection.new(rows.map { |url, name, price, category| Item.new(url: url, name: name, price: price, category: category) })
  rescue SQLite3::Exception => e
    raise AppError, "database error: #{e.message}"
  end

  def count
    @db.get_first_value("SELECT COUNT(*) FROM #{@table}")
  end
end
