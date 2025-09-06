class AddProfileFieldsToStudents < ActiveRecord::Migration[7.2]
  def change
    add_column :students, :date_of_birth, :date
    add_column :students, :instruments_of_interest, :string, array: true, default: []
    add_column :students, :playing_level, :integer
    add_column :students, :preferred_class_times, :json
    add_column :students, :learning_goals, :text
    add_column :students, :time_zone, :string

    # Add index for array column to improve performance on queries
    add_index :students, :instruments_of_interest, using: 'gin'
  end
end
