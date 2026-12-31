module Authentication
  extend ActiveSupport::Concern

  included do
    before_action :require_authentication
  end

  class_methods do
    def allow_unauthenticated_access(**options)
      skip_before_action :require_authentication, **options
    end
  end

  private
    def require_authentication
      resume_session || render_error("Sign in to continue", :unauthorized)
    end

    def resume_session
      Current.session ||= Session.active.includes(:user).find_by(id: cookies.signed[:session_id])
    end

    def start_new_session_for(user)
      Current.session = user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip)
      cookies.signed[:session_id] = {
        value: Current.session.id, expires: Session::MAX_AGE, httponly: true, same_site: :lax, secure: Rails.env.production?
      }
    end

    def terminate_session
      Current.session.destroy
      Current.session = nil
      cookies.delete(:session_id)
    end
end
