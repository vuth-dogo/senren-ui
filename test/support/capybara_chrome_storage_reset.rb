# frozen_string_literal: true

require 'capybara'
require 'uri'

# Chrome 158 rejects the wildcard origin used by Capybara 3.40.0's reset!.
# Keep cookie/local-storage cleanup; remove when Capybara ships a fix.
module CapybaraChromeStorageReset
  private

  def execute_cdp(command, params = {})
    return super unless command == 'Storage.clearDataForOrigin' && params[:origin] == '*'

    super('Network.clearBrowserCookies')
    return unless params[:storageTypes].split(',').include?('local_storage')

    chrome_storage_reset_origins.each do |origin|
      super(command, params.merge(origin: origin))
    end
  end

  def chrome_storage_reset_origins
    reset_session = session || Capybara.current_session
    [reset_session.server&.base_url, session_options.app_host].compact.map do |url|
      uri = URI.parse(url)
      uri.path = ''
      uri.query = uri.fragment = nil
      uri.user = uri.password = nil
      uri.to_s
    end.uniq
  end
end

if Gem::Version.new(Capybara::VERSION) <= Gem::Version.new('3.40.0')
  Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeStorageReset)
end
