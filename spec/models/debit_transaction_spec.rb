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

RSpec.describe DebitTransaction, type: :model do
  let(:wallet) { create(:user).wallet.tap { |w| w.update!(balance_cents: 5000) } }

  describe 'validations' do
    it 'is valid with source_wallet present' do
      tx = build(:debit_transaction, source_wallet: wallet, amount_cents: 1000, reference: SecureRandom.uuid)
      expect(tx).to be_valid
    end

    it 'is invalid if source_wallet is nil' do
      tx = build(:debit_transaction, source_wallet: nil, amount_cents: 1000, reference: SecureRandom.uuid)
      expect(tx).not_to be_valid
      expect(tx.errors[:source_wallet]).to be_present
    end

    it 'is invalid if target_wallet is present' do
      tx = build(:debit_transaction, source_wallet: wallet, target_wallet: wallet, amount_cents: 1000, reference: SecureRandom.uuid)
      expect(tx).not_to be_valid
    end
  end

  describe 'balance updates' do
    it 'decreases wallet balance after commit' do
      expect {
        create(:debit_transaction, source_wallet: wallet, amount_cents: 2000, reference: SecureRandom.uuid)
      }.to change { wallet.reload.balance_cents }.by(-2000)
    end

    it 'fails when balance is insufficient' do
      tx = build(:debit_transaction, source_wallet: wallet, amount_cents: 99999, reference: SecureRandom.uuid)
      expect(tx).not_to be_valid
      expect(tx.errors[:base]).to include('Insufficient balance')
    end
  end

  it 'allows only valid debits up to balance under concurrency' do
    threads = []
    results = []
    amounts = []

    10.times do
      amount = rand(1000..2000)
      amounts << amount

      threads << Thread.new do
        begin
          DebitTransaction.create!(source_wallet: wallet, amount_cents: amount, reference: SecureRandom.uuid)
          results << { status: :success, amount: amount }
        rescue ActiveRecord::RecordInvalid
          results << { status: :failed, amount: amount }
        end
      end
    end

    threads.each(&:join)
    wallet.reload

    expect(wallet.balance_cents).to be >= 0

    total_success = results.select { |r| r[:status] == :success }.sum { |r| r[:amount] }
    expect(total_success).to be <= 5000
  end

  context 'when multiple threads debit exactly the balance' do
    let(:cust_wallet) { create(:user).wallet.tap { |w| w.update!(balance_cents: 1000) } }

    it 'only allows one success if all debits > balance' do
      threads = []
      results = []

      5.times do
        threads << Thread.new do
          begin
            DebitTransaction.create!(source_wallet: cust_wallet, amount_cents: 1000, reference: SecureRandom.uuid)
            results << :success
          rescue ActiveRecord::RecordInvalid
            results << :failed
          end
        end
      end

      threads.each(&:join)
      cust_wallet.reload

      expect(results.count(:success)).to eq(1)
      expect(results.count(:failed)).to eq(4)
      expect(cust_wallet.balance_cents).to eq(0)
    end
  end
end
