class AddTeacherFieldsToProfiles < ActiveRecord::Migration[7.2]
  def change
    add_column :profiles, :online_lessons, :boolean, default: false, null: false
    add_column :profiles, :instruments_taught, :string, array: true, default: [], null: false
    add_column :profiles, :age_groups_taught, :string, array: true, default: [], null: false
    add_column :profiles, :teaching_availability, :jsonb, default: [], null: false
    add_column :profiles, :introduction, :text
    add_column :profiles, :teaching_method, :text
  end
end
