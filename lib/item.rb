class Item
  FIELDS = %i[name price category url].freeze

  attr_reader(*FIELDS)

  def initialize(name:, url:, price: nil, category: nil)
    @name = name
    @price = price
    @category = category
    @url = url
  end

  def to_h
    { name: name, price: price, category: category, url: url }
  end

  def to_s
    "#{name} | #{price || '-'} | #{category}"
  end
end
