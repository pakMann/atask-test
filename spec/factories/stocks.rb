# == Schema Information
#
# Table name: stocks
#
#  id         :uuid             not null, primary key
#  symbol     :string           not null
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_stocks_on_symbol  (symbol) UNIQUE
#

FactoryBot.define do
  factory :stock do
    symbol { FFaker::Lorem.characters(4).upcase }
    name { FFaker::Product.product_name }
  end
end
