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
    [Capybara.current_session.server&.base_url, Capybara.app_host].compact.map do |url|
      uri = URI.parse(url)
      uri.path = ''
      uri.query = uri.fragment = uri.userinfo = nil
      uri.to_s
    end.uniq
  end
end

if Gem::Version.new(Capybara::VERSION) <= Gem::Version.new('3.40.0')
  Capybara::Selenium::Driver::ChromeDriver.prepend(CapybaraChromeStorageReset)
end
