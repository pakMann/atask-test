class CreateStocks < ActiveRecord::Migration[8.0]
  def change
    create_table :stocks, id: :uuid do |t|
      t.string :symbol, null: false, index: { unique: true }
      t.string :name, null: false

      t.timestamps
    end
  end
end
