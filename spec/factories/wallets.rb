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

FactoryBot.define do
  factory :wallet do
    association :owner, factory: :user
    balance_cents { 0 }
  end
end
