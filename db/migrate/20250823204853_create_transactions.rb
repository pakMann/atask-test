class CreateTransactions < ActiveRecord::Migration[8.0]
  def change
    create_table :transactions, id: :uuid do |t|
      t.string :type
      t.integer :amount_cents
      t.references :source_wallet, null: true, foreign_key: { to_table: :wallets }, type: :uuid
      t.references :target_wallet, null: true, foreign_key: { to_table: :wallets }, type: :uuid
      t.uuid :reference, null: false

      t.timestamps
    end
  end
end
