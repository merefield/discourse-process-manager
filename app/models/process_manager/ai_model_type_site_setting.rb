# frozen_string_literal: true

require "enum_site_setting"

module ProcessManager
  class AiModelTypeSiteSetting < EnumSiteSetting
    def self.valid_value?(value)
      values.any? { |entry| entry[:value] == value }
    end

    def self.values
      @values ||= [
        {
          name: "admin.site_settings.process_manager_ai_model_type.language_model",
          value: "language_model",
        },
        {
          name: "admin.site_settings.process_manager_ai_model_type.decision_model",
          value: "decision_model",
        },
      ]
    end

    def self.translate_names?
      true
    end
  end
end
