# frozen_string_literal: true

require 'digest'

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

    # Derive a bounded panel ID from the raw trigger string, without parsing
    # HTML. Explicit root id: alone takes precedence. Identical inputs produce
    # identical IDs by design (plans/023, decisions 1-3); repeated instances
    # (e.g. an Actions menu per table row) must pass distinct id: values.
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
