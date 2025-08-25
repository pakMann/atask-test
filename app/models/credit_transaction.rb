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

class CreditTransaction < Transaction
  validates :target_wallet, presence: true
  validates :source_wallet, absence: true

  private

  def apply_balance_updates
    target_wallet.with_lock do
      target_wallet.increment!(:balance_cents, amount_cents)
    end
  end
end
