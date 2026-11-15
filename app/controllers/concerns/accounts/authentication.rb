# Logowanie do panelu (na bazie generatora uwierzytelniania Rails 8).
module Accounts
  module Authentication
    extend ActiveSupport::Concern

    included do
      before_action :require_authentication
      helper_method :authenticated?
    end

    class_methods do
      def allow_unauthenticated_access(**options)
        skip_before_action :require_authentication, **options
      end
    end

    private
      def authenticated?
        resume_session
      end

      def require_authentication
        resume_session || request_authentication
      end

      def resume_session
        Current.session ||= find_session_by_cookie
        if Current.session
          Current.account ||= Accounts.default_account_for(Current.user)
          Current.membership ||= Current.user.memberships.find_by(account: Current.account)
        end
        Current.session
      end

      def find_session_by_cookie
        Session.find_by(id: cookies.signed[:session_id]) if cookies.signed[:session_id]
      end

      def request_authentication
        session[:return_to_after_authenticating] = request.url
        redirect_to new_session_path
      end

      def after_authentication_url
        session.delete(:return_to_after_authenticating) || root_url
      end

      def authenticate_user(email_address:, password:)
        User.authenticate_by(email_address:, password:)
      end

      def start_new_session_for(user)
        user.sessions.create!(user_agent: request.user_agent, ip_address: request.remote_ip).tap do |session|
          Current.session = session
          Current.account = Accounts.default_account_for(user)
          Current.membership = user.memberships.find_by(account: Current.account)
          cookies.signed.permanent[:session_id] = { value: session.id, httponly: true, same_site: :lax }
        end
      end

      def terminate_session
        Current.session&.destroy
        cookies.delete(:session_id)
      end
  end
end
