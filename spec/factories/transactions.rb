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

require 'securerandom'

FactoryBot.define do
  factory :transaction do
    amount_cents { rand(100..10_000) }

    factory :credit_transaction, class: 'CreditTransaction' do
      association :target_wallet, factory: :wallet
      reference { SecureRandom.uuid }
      source_wallet { nil }
    end

    factory :debit_transaction, class: 'DebitTransaction' do
      association :source_wallet, factory: :wallet
      reference { SecureRandom.uuid }
      target_wallet { nil }
    end
  end
end
