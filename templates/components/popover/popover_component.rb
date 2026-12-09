# frozen_string_literal: true

require 'digest'
require 'nokogiri'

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

    # Inspect only: the opaque slot is rendered unchanged, never re-serialized.
    # Avoid a duplicate even in SSR; the controller also handles older markup.
    def indicator?
      @indicator && trigger_fragment.at_css('[data-senren-chevron]').nil?
    end

    # Keep identity independent of trigger tags, attributes and decorative SVGs.
    # Explicit root IDs distinguish equal labels (including icon-only controls).
    def panel_id
      root_id = html_attrs[:id].presence || html_attrs['id'].presence
      identity = root_id ? "id:#{root_id}" : "label:#{trigger_label}"
      senren_dom_id(Digest::SHA256.hexdigest(identity.to_s)[0, 12], 'panel')
    end

    private

    def trigger_fragment
      fragment = Nokogiri::HTML.fragment(trigger.to_s)
      fragment.css('template').remove
      fragment
    end

    def trigger_label
      fragment = trigger_fragment
      fragment.css('svg, [aria-hidden="true"], [hidden], script, style').remove
      fragment.text.squish
    end
  end
end
