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

RSpec.describe Transaction, type: :model do
  describe 'associations' do
    it { is_expected.to belong_to(:source_wallet).optional(true).class_name('Wallet') }
    it { is_expected.to belong_to(:target_wallet).optional(true).class_name('Wallet') }
  end

  describe 'validations' do
    it { is_expected.to validate_numericality_of(:amount_cents).is_greater_than(0) }
    it { is_expected.to validate_presence_of(:reference) }

    it 'is invalid with zero or negative amount' do
      expect(build(:credit_transaction, amount_cents: 0)).not_to be_valid
      expect(build(:credit_transaction, amount_cents: -1)).not_to be_valid
    end

    it 'is invalid without reference' do
      tx = build(:credit_transaction, reference: nil)
      expect(tx).not_to be_valid
      expect(tx.errors[:reference]).to be_present
    end
  end

  describe 'abstract behavior' do
    it 'raises NotImplementedError when saving base class' do
      tx = described_class.new(amount_cents: 1_000, reference: SecureRandom.uuid)
      expect { tx.save! }.to raise_error(NotImplementedError)
    end
  end

  describe 'subclass behavior' do
    let(:source_wallet) { create(:user).wallet }
    let(:target_wallet) { create(:team).wallet }

    it 'persists credit_transaction without raising' do
      tx = build(:credit_transaction, target_wallet: target_wallet, amount_cents: 1_500, reference: SecureRandom.uuid)
      expect { tx.save! }.not_to raise_error
      expect(tx).to be_persisted
      expect(tx.type).to eq('CreditTransaction')
    end

    it 'persists debit_transaction without raising' do
      source_wallet.update!(balance_cents: 2_000)
      tx = build(:debit_transaction, source_wallet: source_wallet, amount_cents: 700, reference: SecureRandom.uuid)
      expect { tx.save! }.not_to raise_error
      expect(tx).to be_persisted
      expect(tx.type).to eq('DebitTransaction')
    end
  end

  describe 'callbacks' do
    it 'calls apply_balance_updates on create for base class and raises' do
      tx = described_class.new(amount_cents: 500, reference: SecureRandom.uuid)
      expect(tx).to receive(:apply_balance_updates).and_call_original
      expect { tx.save! }.to raise_error(NotImplementedError)
    end

    it 'calls apply_balance_updates on subclass without raising' do
      tx = build(:credit_transaction, amount_cents: 800, target_wallet: create(:user).wallet, reference: SecureRandom.uuid)
      expect(tx).to receive(:apply_balance_updates)
      expect { tx.save! }.not_to raise_error
    end
  end
end
