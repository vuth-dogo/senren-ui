# frozen_string_literal: true

require 'digest'
require 'securerandom'

module Senren
  class PopoverComponent < BaseComponent
    renders_one :trigger
    renders_one :content_panel

    VARIANTS = { default: '' }.freeze
    SIZES    = { md: '' }.freeze

    # Set indicator: false for icon-only triggers or caller chevrons to avoid
    # a pre-JS duplicate. Caller HTML stays opaque: no runtime HTML parsing.
    # Stimulus moves the generated glyph into the control, or removes it when
    # the live trigger already contains a caller [data-senren-chevron].
    def initialize(indicator: true, **html)
      super(**html)
      @indicator = indicator
    end

    def indicator?
      @indicator
    end

    # Without id:, each instance gets a unique, memoized panel ID. Pass id:
    # for stable Turbo morphs, fragment caching and snapshots. Repeated cached
    # fragments must pass distinct IDs; labels never determine identity.
    def panel_id
      @panel_id ||= begin
        root_id = html_attrs[:id].presence || html_attrs['id'].presence
        identity = root_id ? Digest::SHA256.hexdigest("id:#{root_id}")[0, 12] : SecureRandom.hex(4)
        senren_dom_id(identity, 'panel')
      end
    end
  end
end
