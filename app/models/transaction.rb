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

class Transaction < ApplicationRecord
  belongs_to :source_wallet, class_name: 'Wallet', optional: true
  belongs_to :target_wallet, class_name: 'Wallet', optional: true

  validates :amount_cents, numericality: { greater_than: 0 }
  validates :reference, presence: true

  after_commit :apply_balance_updates, on: :create

  private

  def apply_balance_updates
    raise NotImplementedError, 'Subclasses must implement #apply_balance_updates'
  end
end
