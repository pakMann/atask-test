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

require 'rails_helper'

RSpec.describe Wallet, type: :model do
  let(:user) { create(:user) }
  let(:wallet) { user.wallet }

  describe 'db schema' do
    it { is_expected.to have_db_column(:id).of_type(:uuid) }
    it { is_expected.to have_db_column(:owner_type).of_type(:string).with_options(null: false) }
    it { is_expected.to have_db_column(:owner_id).of_type(:uuid).with_options(null: false) }
    it { is_expected.to have_db_column(:balance_cents).of_type(:integer).with_options(default: 0, null: false) }
    it { is_expected.to have_db_index([:owner_type, :owner_id]).unique }
  end

  describe 'associations' do
    it { is_expected.to belong_to(:owner) }
    it { is_expected.to have_many(:outgoing_transactions).class_name('DebitTransaction').with_foreign_key(:source_wallet_id).dependent(:nullify) }
    it { is_expected.to have_many(:incoming_transactions).class_name('CreditTransaction').with_foreign_key(:target_wallet_id).dependent(:nullify) }
  end

  describe 'validations' do
    subject { build(:wallet, owner: create(:user)) }

    it { is_expected.to validate_presence_of(:owner_type) }
    it { is_expected.to validate_presence_of(:owner_id) }
    it { is_expected.to validate_uniqueness_of(:owner_id).scoped_to(:owner_type).ignoring_case_sensitivity }
  end

  describe 'defaults' do
    it 'starts with balance 0' do
      expect(wallet.balance_cents).to eq(0)
    end
  end

  describe '#deposit' do
    it 'creates a credit transaction with amount and reference' do
      tx = wallet.deposit(1_500)
      expect(tx).to be_persisted
      expect(tx).to be_a(CreditTransaction)
      expect(tx.amount_cents).to eq(1_500)
      expect(tx.reference).to be_present
    end

    it 'updates balance accordingly' do
      expect { wallet.deposit(2_000) }.to change { wallet.reload.balance_cents }.by(2_000)
    end

    it 'rejects non-positive amount' do
      expect { wallet.deposit(0) }.to raise_error(ActiveRecord::RecordInvalid)
      expect { wallet.deposit(-100) }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end

  describe '#withdraw' do
    before { wallet.update!(balance_cents: 3_000) }

    it 'creates a debit transaction with amount and reference' do
      tx = wallet.withdraw(700)
      expect(tx).to be_persisted
      expect(tx).to be_a(DebitTransaction)
      expect(tx.amount_cents).to eq(700)
      expect(tx.reference).to be_present
    end

    it 'updates balance accordingly' do
      expect { wallet.withdraw(500) }.to change { wallet.reload.balance_cents }.by(-500)
    end

    it 'fails when balance is insufficient (if validated on model)' do
      tx = build(:debit_transaction, source_wallet: wallet, amount_cents: 9_999)
      expect(tx).not_to be_valid
      expect(tx.errors[:base]).not_to be_empty
    end

    it 'rejects withdrawing zero or negative' do
      expect { wallet.withdraw(0) }.to raise_error(ActiveRecord::RecordInvalid)
      expect { wallet.withdraw(-50) }.to raise_error(ActiveRecord::RecordInvalid)
    end
  end

  describe '#transfer_to' do
    let(:team) { create(:team) }
    let(:target_wallet) { team.wallet }

    before { wallet.update!(balance_cents: 5_000) }

    it 'creates paired debit and credit with the same reference' do
      expect {
        wallet.transfer_to(target_wallet, 800)
      }.to change { wallet.reload.balance_cents }.by(-800)
       .and change { target_wallet.reload.balance_cents }.by(800)

      debit = DebitTransaction.order(:created_at).last
      credit = CreditTransaction.order(:created_at).last
      expect(debit.reference).to eq(credit.reference)
      expect(debit.amount_cents).to eq(800)
      expect(credit.amount_cents).to eq(800)
      expect(debit.source_wallet_id).to eq(wallet.id)
      expect(credit.target_wallet_id).to eq(target_wallet.id)
    end

    it 'rejects transfer to self' do
      expect { wallet.transfer_to(wallet, 100) }.to raise_error(ArgumentError, /invalid target/)
    end

    it 'rejects non-positive amounts' do
      expect { wallet.transfer_to(target_wallet, 0) }.to raise_error(ArgumentError)
      expect { wallet.transfer_to(target_wallet, -50) }.to raise_error(ArgumentError)
    end
  end

  describe '#transactions' do
    let!(:credit) { create(:credit_transaction, target_wallet: wallet, amount_cents: 500) }
    let!(:debit)  { create(:debit_transaction, source_wallet: wallet, amount_cents: 200) }

    it 'returns both incoming and outgoing transactions' do
      txs = wallet.transactions
      expect(txs).to include(credit, debit)
    end

    it 'does not include unrelated transactions' do
      other_user   = create(:user)
      other_wallet = other_user.wallet
      unrelated = create(:credit_transaction, target_wallet: other_wallet, amount_cents: 100)
      expect(wallet.transactions).not_to include(unrelated)
    end
  end

  describe '#calculated_balance_cents' do
    it 'returns 0 when no transactions' do
      expect(wallet.calculated_balance_cents).to eq(0)
    end

    it 'adds credits correctly' do
      create(:credit_transaction, target_wallet: wallet, amount_cents: 1_000)
      create(:credit_transaction, target_wallet: wallet, amount_cents: 500)
      expect(wallet.calculated_balance_cents).to eq(1_500)
    end

    it 'subtracts debits correctly from a credited wallet' do
      create(:credit_transaction, target_wallet: wallet, amount_cents: 1_000)
      create(:debit_transaction, source_wallet: wallet, amount_cents: 200)
      create(:debit_transaction, source_wallet: wallet, amount_cents: 300)
      expect(wallet.calculated_balance_cents).to eq(500)
    end

    it 'handles mixed transactions correctly' do
      create(:credit_transaction, target_wallet: wallet, amount_cents: 1_000)
      create(:debit_transaction, source_wallet: wallet, amount_cents: 200)
      expect(wallet.calculated_balance_cents).to eq(800)
    end
  end

  describe '#recalculate!' do
    it 'resets balance to match calculated_balance_cents' do
      create(:credit_transaction, target_wallet: wallet, amount_cents: 1_200)
      create(:debit_transaction, source_wallet: wallet, amount_cents: 200)

      # set wrong value
      wallet.update!(balance_cents: 999_999)

      expect {
        wallet.recalculate!
      }.to change { wallet.reload.balance_cents }.from(999_999).to(1_000)
    end

    it 'returns true after successful update' do
      expect(wallet.recalculate!).to eq(true)
    end

    it 'keeps balance at 0 if there are no transactions' do
      wallet.update!(balance_cents: 500)
      wallet.recalculate!
      expect(wallet.reload.balance_cents).to eq(0)
    end
  end

  describe '.recalculate_all!' do
    let!(:wallet1) { create(:user).wallet }
    let!(:wallet2) { create(:team).wallet }
    let!(:wallet3) { create(:user).wallet }

    it 'calls recalculate! on each wallet' do
      expect(Wallet).to receive(:find_each).and_yield(wallet1).and_yield(wallet2).and_yield(wallet3)
      [wallet1, wallet2, wallet3].each { |w| expect(w).to receive(:recalculate!).and_call_original }
      described_class.recalculate_all!
    end

    it 'updates all wallet balances to match calculated values' do
      described_class.recalculate_all!
      expect(wallet1.reload.balance_cents).to eq(wallet1.calculated_balance_cents)
      expect(wallet2.reload.balance_cents).to eq(wallet2.calculated_balance_cents)
      expect(wallet3.reload.balance_cents).to eq(wallet3.calculated_balance_cents)
    end
  end

  describe 'integration with transactions' do
    let(:team) { create(:team) }
    let(:team_wallet) { team.wallet }

    it 'updates balance after credit' do
      expect {
        create(:credit_transaction, target_wallet: wallet, amount_cents: 1_500)
      }.to change { wallet.reload.balance_cents }.by(1_500)
    end

    it 'updates balance after debit' do
      wallet.update!(balance_cents: 2_000)
      expect {
        create(:debit_transaction, source_wallet: wallet, amount_cents: 500)
      }.to change { wallet.reload.balance_cents }.by(-500)
    end

    # it 'updates both wallets after transfer' do
    #   wallet.update!(balance_cents: 2_000)
    #   expect {
    #     create(:transfer_transaction, source_wallet: wallet, target_wallet: team_wallet, amount_cents: 800)
    #   }.to change { wallet.reload.balance_cents }.by(-800)
    #    .and change { team_wallet.reload.balance_cents }.by(800)
    # end
  end
end

