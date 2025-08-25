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

class Stock < ApplicationRecord
  has_one :wallet, as: :owner, dependent: :destroy

  validates :symbol, presence: true, uniqueness: { case_sensitive: false }
  validates :name, presence: true

  after_create -> { create_wallet }
end
