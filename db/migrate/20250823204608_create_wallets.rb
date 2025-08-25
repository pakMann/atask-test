class CreateWallets < ActiveRecord::Migration[8.0]
  def change
    create_table :wallets, id: :uuid do |t|
      t.references :owner, polymorphic: true, null: false, type: :uuid, index: { unique: true }
      t.integer :balance_cents, null: false, default: 0

      t.timestamps
    end
  end
end
