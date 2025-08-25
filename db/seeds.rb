# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

require_relative '../lib/latest_stock_price/client'

puts '🌱 Seeding database...'

# Reset data
Transaction.destroy_all
Wallet.destroy_all
User.destroy_all
Team.destroy_all
Stock.destroy_all

# Users
puts 'Creating users...'
u1 = User.create!(email: 'alice@example.com', password: 'password123', password_confirmation: 'password123')
u2 = User.create!(email: 'bob@example.com',   password: 'password123', password_confirmation: 'password123')

# Teams
puts 'Creating teams...'
t1 = Team.create!(name: 'Team A')
t2 = Team.create!(name: 'Team B')

# Stocks (real data from API)
puts 'Fetching stock data...'
client = LatestStockPrice::Client.new
symbols = 'ITC.NS, TATADVRA.NS'

stocks_data = client.prices(symbols)
stocks_data.each do |data|
  Stock.create!(
    symbol: data['Symbol'],
    name:   data['Name']
  )
end

s1 = Stock.find_by(symbol: 'ITC.NS')
s2 = Stock.find_by(symbol: 'TATADVRA.NS')

puts '✅ Seeding finished!'
