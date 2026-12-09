# frozen_string_literal: true

require 'digest'

module Senren
  # Ancestors with overflow-hidden clip the menu; round their rows instead.
  class DropdownMenuComponent < BaseComponent
    renders_one  :trigger
    renders_many :items, 'ItemTag'

    VARIANTS = { default: '' }.freeze
    SIZES    = { md: '' }.freeze

    # Opt out for icon-only triggers or caller chevrons to avoid a pre-JS duplicate.
    def initialize(indicator: true, class_name: nil, **html)
      super(variant: :default, size: :md, class_name: class_name, **html)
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
        senren_dom_id(identity, 'menu')
      end
    end

    class ItemTag < BaseComponent
      VARIANTS = { default: '' }.freeze
      SIZES = { md: '' }.freeze
      ITEM_ACTION = 'click->senren--dropdown-menu#close keydown->senren--dropdown-menu#onItemKey'

      BASE_CLASSES = 'block w-full text-left px-3 py-2 text-sm rounded-sm ' \
                     'hover:bg-[hsl(var(--senren-accent))] focus:bg-[hsl(var(--senren-accent))] ' \
                     'outline-none cursor-pointer'

      def initialize(href: nil, method: nil, destructive: false, class_name: nil, **)
        super(variant: :default, size: :md, class_name: class_name, **)
        @href = href
        @method = method
        @destructive = destructive
      end

      def call
        if @href
          link_to(content, safe_url(@href), role: 'menuitem', class: item_classes, **item_attrs)
        else
          tag.button(content, type: 'button', role: 'menuitem', class: item_classes, **item_attrs)
        end
      end

      private

      def item_classes
        [
          BASE_CLASSES,
          ('text-[hsl(var(--senren-destructive))]' if @destructive),
          class_name.presence,
          caller_class.presence
        ].compact.join(' ')
      end

      # Preserve caller actions; Turbo methods apply only to links.
      def item_attrs
        data = merge_data(caller_data, { action: ITEM_ACTION })
        data = data.merge(turbo_method: @method) if @method && @href

        html_attrs_without_class_and_data.merge(data: data)
      end
    end
  end
end
