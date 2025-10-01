class CreateUploads < ActiveRecord::Migration[7.1]
  def change
    create_table :uploads do |t|
      t.string :download_id
      t.datetime :expires_at
      t.integer :file_count
      t.bigint :total_size

      t.timestamps
    end
    add_index :uploads, :download_id, unique: true
  end
end
