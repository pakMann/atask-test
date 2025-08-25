# README

## Installation

### Dependencies
- Ruby 3.4.3
- Postgresql
- `bundle install`

### Database
- `rails db:create`
- `rails db:migrate`
- `rails db:seed`

Users `alice@example.com` and `bob@example.com` will be created with password `password123`.
Team `Team A` and `Team B` will also be created.

## Usage

### Login/Logout
- `bin/dev`
- open the URL `http://localhost:3000`. You can login using one of the 2 accounts previously created through db seed.

### Wallet Operations (Deposit / Withdraw / Transfer)
⚠️⚠️⚠️I'm using cents for all transactions to avoid floating problem.⚠️⚠️⚠️

`rails console`

```
wallet1 = User.find_by(email: 'alice@example.com').wallet
wallet2 = Team.find_by(name: 'Team A').wallet
wallet3 = Stock.find_by(symbol: 'ITC.NS').wallet
```

#### Deposit
```
wallet1.balance_cents
# 0

wallet1.deposit(1_000 * 100)

wallet1.reload.balance_cents
# 100000
```

#### Transfer
```
wallet1.balance_cents
# 100000

wallet2.balance_cents
# 0

wallet1.transfer_to(wallet2, 500 * 100)

wallet1.reload.balance_cents
# 50000

wallet2.reload.balance_cents
# 50000
```

#### Withdraw
```
wallet2.balance_cents
# 50000

wallet2.withdraw(100 * 100)

wallet2.reload.balance_cents
# 40000

wallet3.balance_cents
# 0

wallet3.withdraw(100 * 100)
# error
```

### Stock Price

⚠️⚠️⚠️API key hardcoded in the `lib/latest_stock_price/client.rb` for easier use in development⚠️⚠️⚠️

```
rails console
stock = LatestStockPrice::Client.new
# or LatestStockPrice::Client.new(api_key: 'your_api_key')
```


#### Get Equities or All Price

`equities = stock.price_all`

#### Get Price for Single Equity

`price = stock.prices('ITC.NS')`

#### Get Prices for Multiple Equities

`prices = stock.prices('ITC.NS, TATADVRA.NS')`

## Test Suite

- rspec
- simplecov (see coverage at `coverage/index.html`)
