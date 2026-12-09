# frozen_string_literal: true

module Senren
  class PopoverComponent < BaseComponent
    renders_one :trigger
    renders_one :content_panel

    VARIANTS = { default: '' }.freeze
    SIZES    = { md: '' }.freeze

    # Set indicator: false for icon-only triggers. Caller trigger HTML stays
    # opaque; Stimulus moves the chevron inside its actual interactive control.
    def initialize(indicator: true, **html)
      super(**html)
      @indicator = indicator
    end

    def indicator? = @indicator

    def panel_id = senren_dom_id(html_attrs[:id], trigger, 'panel')
  end
end
