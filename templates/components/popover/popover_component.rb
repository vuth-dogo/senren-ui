# frozen_string_literal: true

require 'digest'

module Senren
  class PopoverComponent < BaseComponent
    renders_one :trigger
    renders_one :content_panel

    VARIANTS = { default: '' }.freeze
    SIZES    = { md: '' }.freeze

    # Opt out for icon-only triggers or caller chevrons to avoid a pre-JS duplicate.
    def initialize(indicator: true, **html)
      super(**html)
      @indicator = indicator
    end

    def indicator?
      @indicator
    end

    # Plan 023: identical inputs share IDs; repeated instances need distinct id: values.
    def panel_id
      @panel_id ||= begin
        root_id = html_attrs[:id].presence || html_attrs['id'].presence
        seed = root_id ? "id:#{root_id}" : "trigger:#{trigger}"
        identity = Digest::SHA256.hexdigest(seed)[0, 12]
        senren_dom_id(identity, 'panel')
      end
    end
  end
end
