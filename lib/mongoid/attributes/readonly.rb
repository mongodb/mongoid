# frozen_string_literal: true

module Mongoid
  module Attributes

    # This module defines behavior for readonly attributes.
    module Readonly
      extend ActiveSupport::Concern

      included do
        class_attribute :readonly_attributes
        self.readonly_attributes = ::Set.new
      end

      # Are we able to write the attribute with the provided name?
      #
      # @example Can we write the attribute?
      #   model.attribute_writable?(:title)
      #
      # @param [ String, Symbol ] name The name of the field.
      #
      # @return [ true, false ] If the document is new, or if the field is not
      #   readonly.
      def attribute_writable?(name)
        return true if new_record?

        readonly = self.class.readonly_attributes
        return _loaded?(name) if readonly.empty?

        path = self.class.readonly_field_name(name)
        return false if readonly.include?(path)

        readonly.each do |field|
          # A readonly attribute that is a declared field with a dotted name
          # is that literal field, not a path prefix.
          next if field.include?('.') && self.class.fields.key?(field)

          # A path that is a declared field with a dotted name addresses that
          # literal field, not a descendant of the readonly attribute.
          return false if path.start_with?("#{field}.") && !self.class.fields.key?(path)
        end

        _loaded?(name)
      end

      private

      def as_writable_attribute!(name, value = :nil)
        normalized_name = self.class.readonly_field_name(name)
        if attribute_writable?(normalized_name)
          yield(normalized_name)
        else
          raise Errors::ReadonlyAttribute.new(name, value)
        end
      end

      def _loaded?(name)
        __selected_fields.nil? || projected_field?(name)
      end

      def projected_field?(name)
        projected = (__selected_fields || {}).keys.select { |f| __selected_fields[f] == 1 }
        projected.empty? || projected.include?(name)
      end

      module ClassMethods

        # Defines an attribute as readonly. This will ensure that the value for
        # the attribute is only set when the document is new or we are
        # creating. In other cases, the field write will be ignored with the
        # exception of #remove_attribute and #update_attribute, where an error
        # will get raised.
        #
        # @example Flag fields as readonly.
        #   class Band
        #     include Mongoid::Document
        #     field :name, type: String
        #     field :genre, type: String
        #     attr_readonly :name, :genre
        #   end
        #
        # @param [ Array<Symbol> ] names The names of the fields.
        def attr_readonly(*names)
          names.each do |name|
            readonly_attributes << readonly_field_name(name)
          end
        end

        # Returns the database field name for a readonly attribute, also
        # resolving an aliased first segment of a dotted path.
        #
        # @api private
        def readonly_field_name(name)
          name = name.to_s
          return database_field_name(name) if !name.include?('.') || fields.key?(name) || aliased_fields.key?(name)

          head, tail = name.split('.', 2)
          "#{aliased_fields.fetch(head, head)}.#{tail}"
        end
      end
    end
  end
end
