# == Schema Information
#
# Table name: users
#
#  id              :uuid             not null, primary key
#  email           :string           not null
#  password_digest :string           not null
#  created_at      :datetime         not null
#  updated_at      :datetime         not null
#
# Indexes
#
#  index_users_on_email  (email) UNIQUE
#

require 'rails_helper'

RSpec.describe User, type: :model do
  describe 'associations' do
    it { is_expected.to have_one(:wallet).dependent(:destroy) }
  end

  describe 'callbacks' do
    it 'auto creates wallet after user creation' do
      user = create(:user)
      expect(user.wallet).to be_present
      expect(user.wallet.balance_cents).to eq(0)
    end
  end

  describe 'password authentication' do
    let(:user) { create(:user, password: 'secret123', password_confirmation: 'secret123') }

    it 'authenticates with correct password' do
      expect(user.authenticate('secret123')).to eq(user)
    end

    it 'fails authentication with wrong password' do
      expect(user.authenticate('wrongpass')).to be_falsey
    end
  end
end
