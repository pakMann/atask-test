# == Schema Information
#
# Table name: wallets
#
#  id            :uuid             not null, primary key
#  owner_type    :string           not null
#  owner_id      :uuid             not null
#  balance_cents :integer          default("0"), not null
#  created_at    :datetime         not null
#  updated_at    :datetime         not null
#
# Indexes
#
#  index_wallets_on_owner  (owner_type,owner_id) UNIQUE
#

require 'securerandom'

class Wallet < ApplicationRecord
  belongs_to :owner, polymorphic: true

  has_many :outgoing_transactions,
           class_name: 'DebitTransaction',
           foreign_key: :source_wallet_id,
           dependent: :nullify
  has_many :incoming_transactions,
           class_name: 'CreditTransaction',
           foreign_key: :target_wallet_id,
           dependent: :nullify

  validates :owner_type, presence: true
  validates :owner_id, presence: true, uniqueness: { scope: :owner_type }

  def transactions
    Transaction.where(source_wallet: self).or(Transaction.where target_wallet: self)
  end

  def deposit(amount_cents)
    incoming_transactions.create!(amount_cents: amount_cents, reference: SecureRandom.uuid)
  end

  def withdraw(amount_cents)
    outgoing_transactions.create!(amount_cents: amount_cents, reference: SecureRandom.uuid)
  end

  def transfer_to(target_wallet, amount_cents)
    raise ArgumentError, 'invalid target' if target_wallet.id == id
    raise ArgumentError, 'amount must be positive' unless amount_cents.to_i.positive?

    ref = SecureRandom.uuid

    ApplicationRecord.transaction do
      outgoing_transactions.create!(amount_cents: amount_cents, reference: ref)
      target_wallet.incoming_transactions.create!(amount_cents: amount_cents, reference: ref)
    end
  end

  # Fallback calculation
  def calculated_balance_cents
    incoming_transactions.sum(:amount_cents) - outgoing_transactions.sum(:amount_cents)
  end

  # Recalculate & persist balance
  def recalculate!
    update!(balance_cents: calculated_balance_cents)
  end

  # Class method for all wallets
  def self.recalculate_all!
    find_each do |wallet|
      wallet.recalculate!
    end
  end
end
