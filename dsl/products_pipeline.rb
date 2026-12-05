pipeline "Gaming GPUs" do
  source "http://site:8088/"

  extract ".product" do
    field :name, selector: ".product-title"
    field :price, selector: ".product-price"
    field :category, selector: ".product-category"
    field :url, selector: ".product-title", attribute: "href"
  end

  filter :price do |value|
    value.to_f > 0
  end

  filter :category do |value|
    value == "Gaming"
  end

  save_to :sqlite, table: "products"
  export :json, path: "output/products.json"
end
