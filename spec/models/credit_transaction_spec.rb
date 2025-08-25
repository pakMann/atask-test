# == Schema Information
#
# Table name: transactions
#
#  id               :uuid             not null, primary key
#  type             :string
#  amount_cents     :integer
#  source_wallet_id :uuid
#  target_wallet_id :uuid
#  reference        :uuid             not null
#  created_at       :datetime         not null
#  updated_at       :datetime         not null
#
# Indexes
#
#  index_transactions_on_source_wallet_id  (source_wallet_id)
#  index_transactions_on_target_wallet_id  (target_wallet_id)
#

require 'rails_helper'

RSpec.describe CreditTransaction, type: :model do
  let(:wallet) { create(:user).wallet }

  describe 'validations' do
    subject { build(:credit_transaction, target_wallet: wallet, amount_cents: 100, reference: SecureRandom.uuid) }

    it { is_expected.to validate_presence_of(:target_wallet) }
    it { is_expected.to validate_absence_of(:source_wallet) }
    it { is_expected.to validate_numericality_of(:amount_cents).is_greater_than(0) }
    it { is_expected.to validate_presence_of(:reference) }
  end

  describe 'callbacks' do
    it 'increments target wallet balance after create' do
      expect {
        create(:credit_transaction, target_wallet: wallet, amount_cents: 500, reference: SecureRandom.uuid)
      }.to change { wallet.reload.balance_cents }.by(500)
    end
  end
end
