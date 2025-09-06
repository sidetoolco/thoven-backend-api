class Api::V1::TeacherFinderController < ApplicationController
  def index
    teachers = Profile.discoverable_teachers.includes(:user, :profile_picture_attachment, :video_introduction_attachment, :bundles)

    # Apply filters
    teachers = apply_filters(teachers)

    # Apply pagination
    page = (params[:page] || 1).to_i
    per_page = (params[:per_page] || 9).to_i
    per_page = [ per_page, 50 ].min # Cap at 50 per page for performance

    teachers = teachers.page(page).per(per_page)

    serialized_data = TeacherProfileSerializer.new(teachers, include: [ :bundles ]).serializable_hash
    render json: {
      data: serialized_data[:data],
      meta: {
        current_page: page,
        total_pages: teachers.total_pages,
        total_count: teachers.total_count,
        per_page: per_page
      }
    }
  end

  def show
    teacher = Profile.teachers.includes(:user, :profile_picture_attachment, :video_introduction_attachment, :bundles)
                    .find(params[:id])

    serialized_data = TeacherProfileSerializer.new(teacher, include: [ :bundles ]).serializable_hash
    render json: serialized_data
  rescue ActiveRecord::RecordNotFound
    render json: { error: "Teacher not found" }, status: :not_found
  end

  private

  def apply_filters(teachers)
    # Filter by instruments taught
    if params[:instruments].present?
      instruments = Array(params[:instruments])
      instruments.each do |instrument|
        teachers = teachers.where("? = ANY(instruments_taught)", instrument)
      end
    end

    # Filter by age groups taught
    if params[:age_groups].present?
      age_groups = Array(params[:age_groups])
      age_groups.each do |age_group|
        teachers = teachers.where("? = ANY(age_groups_taught)", age_group)
      end
    end

    # Filter by online lessons availability
    if params[:online_lessons].present?
      teachers = teachers.where(online_lessons: ActiveModel::Type::Boolean.new.cast(params[:online_lessons]))
    end

    # Filter by location (city/state)
    if params[:location].present?
      location = params[:location].downcase
      teachers = teachers.where("LOWER(city) = ? OR LOWER(state) = ?", location, location)
    end

    # Filter by name search
    if params[:search].present?
      search_term = params[:search].downcase
      teachers = teachers.where("LOWER(first_name) = ? OR LOWER(last_name) = ?", search_term, search_term)
    end

    # Sort options
    case params[:sort]
    when "name_asc"
      teachers = teachers.order(:first_name, :last_name)
    when "name_desc"
      teachers = teachers.order(first_name: :desc, last_name: :desc)
    when "created_at_desc"
      teachers = teachers.order(created_at: :desc)
    when "created_at_asc"
      teachers = teachers.order(:created_at)
    else
      # Default sort by creation date (newest first)
      teachers = teachers.order(created_at: :desc)
    end

    teachers
  end
end
