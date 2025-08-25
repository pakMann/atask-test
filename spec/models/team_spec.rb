# == Schema Information
#
# Table name: teams
#
#  id         :uuid             not null, primary key
#  name       :string           not null
#  created_at :datetime         not null
#  updated_at :datetime         not null
#
# Indexes
#
#  index_teams_on_name  (name) UNIQUE
#

require 'rails_helper'

RSpec.describe Team, type: :model do
  describe 'associations' do
    it { is_expected.to have_one(:wallet).dependent(:destroy) }
  end

  describe 'callbacks' do
    it 'auto creates wallet after team creation' do
      team = create(:team)
      expect(team.wallet).to be_present
      expect(team.wallet.balance_cents).to eq(0)
    end
  end
end
