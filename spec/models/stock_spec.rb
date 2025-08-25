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

require 'rails_helper'

RSpec.describe Stock, type: :model do
  describe 'associations' do
    it { is_expected.to have_one(:wallet).dependent(:destroy) }
  end

  describe 'callbacks' do
    it 'auto creates wallet after stock creation' do
      stock = create(:stock)
      expect(stock.wallet).to be_present
      expect(stock.wallet.balance_cents).to eq(0)
    end
  end
end
