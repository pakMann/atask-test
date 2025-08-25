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

class DebitTransaction < Transaction
  validates :source_wallet, presence: true
  validates :target_wallet, absence: true
  validate :sufficient_balance

  private

  def sufficient_balance
    return unless source_wallet && amount_cents.present?

    if source_wallet.balance_cents < amount_cents
      errors.add(:base, 'Insufficient balance')
    end
  end

  def apply_balance_updates
    source_wallet.with_lock do
      source_wallet.decrement!(:balance_cents, amount_cents)
    end
  end
end
