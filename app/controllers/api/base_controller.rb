class Api::BaseController < ApplicationController
  include Authentication

  rescue_from ActiveRecord::RecordNotFound do
    render_error "Not found", :not_found
  end

  # Two identical requests can both pass validation before either one saves.
  rescue_from ActiveRecord::RecordNotUnique do
    render_error "That already exists", :conflict
  end

  class << self
    # Limits by IP address, and by email address so that one inbox can't be flooded.
    def limit_attempts(to:, within:, by_email: false, **options)
      with = -> { render_error "Too many attempts. Try again later.", :too_many_requests }

      rate_limit(to:, within:, with:, name: "ip", **options)
      if by_email
        by = -> { params[:email_address].to_s.strip.downcase }
        rate_limit(to:, within:, with:, by:, name: "email", **options)
      end
    end
  end

  private
    def page_limit
      (params[:limit].presence || self.class::PAGE_LIMIT).to_i.clamp(1, 100)
    end

    def render_error(message, status)
      render json: { errors: { base: [ message ] } }, status:
    end

    def render_errors(errors)
      render json: { errors: errors.to_hash }, status: :unprocessable_entity
    end

    def render_invalid_link
      render_error "This link is invalid or has expired", :gone
    end

    def render_session(status: :ok)
      render json: session_json(Current.user), status:
    end

    def session_json(user)
      return { user: nil, teams: [] } unless user

      {
        user: user.slice(:id, :name, :email_address),
        teams: user.memberships.includes(team: :organization).order(:id).map { |membership|
          team = membership.team
          {
            id: team.id, name: team.name, role: membership.role,
            organization_id: team.organization_id, organization_name: team.organization.name
          }
        }
      }
    end
end
