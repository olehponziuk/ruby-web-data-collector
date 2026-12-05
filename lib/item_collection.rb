require_relative "item"

class ItemCollection
  include Enumerable

  def initialize(items = [])
    @items = []
    items.each { |item| add(item) }
  end

  def add(item)
    raise ArgumentError, "Item expected" unless item.is_a?(Item)

    @items << item
  end

  def size
    @items.size
  end

  def empty?
    @items.empty?
  end

  def each(&block)
    @items.each(&block)
  end

  def filter_by(&block)
    ItemCollection.new(@items.select(&block))
  end

  def sort_by_price
    ItemCollection.new(@items.sort_by { |item| item.price.to_f })
  end

  def to_records
    @items.map(&:to_h)
  end
end
