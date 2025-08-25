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

class Team < ApplicationRecord
  has_one :wallet, as: :owner, dependent: :destroy

  validates :name, presence: true, uniqueness: { case_sensitive: false }

  after_create -> { create_wallet }
end
